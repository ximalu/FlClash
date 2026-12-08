// Package archive 是 FlClashTier 日志归档（导出 + 上传 + 校验）的唯一实现（#95）。
//
// 为什么单独成包，而不是写在 core 的 package main 里：
//   - 它是纯逻辑（读文件 / 组格式 / gzip / WebDAV），不依赖 android、不依赖 cgo，
//     也不依赖 mihomo 或 zerotier —— 这样就能在 Linux 上直接跑单测，
//     格式漂移能被测试而不是靠肉眼发现。
//   - 调用方（package main 的 archiveLogs / Kotlin receiver 触发的路径）只负责
//     「谁触发的 + 版本号」以及成功后的清零动作。
//
// 设计约束（2026-12-08 定）：
//  1. 导出内容的唯一来源 = <home>/logs/ 下的滚动日志文件（含 .1 历史档）。
//     Dart 内存缓冲不参与导出：它覆盖的时段与上一份已上传导出重叠，
//     并进来只会让相邻两份大面积重复。
//  2. 失败语义：PUT 之后必须回读远端字节数并与本地一致，调用方**校验通过才**
//     清零本机日志（#79）。
package archive

import (
	"compress/gzip"
	"encoding/json"
	"encoding/xml"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"
)

// Logger 可注入（由 core 接到 zerotier 日志通道，落到 zt-events.log）。
var Logger func(level, format string, args ...any)

func logf(level, format string, args ...any) {
	if Logger != nil {
		Logger(level, format, args...)
	}
}

// Params 是调用方唯一需要提供的东西。
type Params struct {
	HomeDir     string `json:"homeDir"`
	Trigger     string `json:"trigger"`     // manual | broadcast
	AppVersion  string `json:"appVersion"`  // 例：0.9.44+2026120304
	Platform    string `json:"platform"`    // 例：android AQ3A.250226.002
	PackageName string `json:"packageName"` // 例：com.flclashtier；空则用 com.flclashtier
}

// Result 结构化返回：UI 与日志都用同一份结论，避免两边各判一次。
type Result struct {
	Ok          bool   `json:"ok"`
	ErrorKind   string `json:"errorKind,omitempty"` // no-config | local-io | http | verify
	Message     string `json:"message,omitempty"`
	HTTPCode    int    `json:"httpCode,omitempty"`
	LocalFile   string `json:"localFile,omitempty"`
	RemotePath  string `json:"remotePath,omitempty"`
	LocalBytes  int64  `json:"localBytes"`
	RemoteBytes int64  `json:"remoteBytes"`
	AuxCount    int    `json:"auxCount"`
	ExportedAt  string `json:"exportedAt,omitempty"`
}

// DAVConfig 由 Dart 侧在保存 WebDAV 设置时镜像写入 <home>/dav.json。
// 口令是解码后的明文，仅落在 App 私有目录，不随备份包导出。
type DAVConfig struct {
	URI     string `json:"uri"`
	User    string `json:"user"`
	Pass    string `json:"pass"`
	Root    string `json:"root"`    // 默认 /FlClashTier
	LogsDir string `json:"logsDir"` // 默认 logs
}

// auxFiles 与 lib/views/logs.dart 的常量表逐字一致：顺序、文件名、段标题都不许改。
var auxFiles = []struct {
	Name  string
	Title string
}{
	{"zt-events.log", "ZT events log"},
	{"zt-events.log.1", "ZT events log (prev)"},
	{"zt-datapath.log", "ZT datapath log"},
	{"zt-datapath.log.1", "ZT datapath log (prev)"},
	{"zt-diag.log", "ZT diag snapshots"},
	{"zt-diag.log.1", "ZT diag snapshots (prev)"},
	{"app-diag.log", "App/network diag snapshots"},
}

const (
	keepFiles = 10 // 与 Dart 侧 _pruneExportDir 一致
	dtFormat  = "2006-01-02 15:04:05"
)

type auxEntry struct {
	name  string
	title string
	text  string
}

var (
	auxLineTSRe = regexp.MustCompile(`^(\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:?\d{2})?)`)
	auxJSONTSRe = regexp.MustCompile(`"t"\s*:\s*"([^"]+)"`)
	// ErrNoConfig 表示还没配置过 WebDAV。
	ErrNoConfig = errors.New("dav.json missing or incomplete")
)

// Upload 是完整的一次归档：组包 → gzip → PUT → 回读校验。
// 成功只代表「远端确实存在且字节数一致」，清零由调用方执行。
func Upload(p Params) Result {
	cfg, err := LoadDAVConfig(p.HomeDir)
	if err != nil {
		return fail("no-config", err)
	}

	text, auxCount, err := BuildText(p)
	if err != nil {
		return fail("local-io", err)
	}
	res := Result{AuxCount: auxCount, ExportedAt: time.Now().Format(dtFormat)}

	localPath, err := writeExportFile(p.HomeDir, text)
	if err != nil {
		return fail("local-io", err)
	}
	st, err := os.Stat(localPath)
	if err != nil {
		return fail("local-io", err)
	}
	res.LocalFile = localPath
	res.LocalBytes = st.Size()

	remotePath := strings.TrimSuffix(cfg.Root, "/") + "/" + strings.Trim(cfg.LogsDir, "/") + "/" + RemoteName(time.Now())
	res.RemotePath = remotePath

	code, err := davPut(cfg, remotePath, localPath)
	res.HTTPCode = code
	if err != nil {
		res.ErrorKind = "http"
		res.Message = err.Error()
		logf("warn", "[ARCH] trigger=%s upload failed http=%d: %v", p.Trigger, code, err)
		return res
	}

	remoteBytes, err := davRemoteSize(cfg, remotePath)
	if err != nil {
		res.ErrorKind = "verify"
		res.Message = err.Error()
		logf("warn", "[ARCH] trigger=%s verify failed: %v", p.Trigger, err)
		return res
	}
	res.RemoteBytes = remoteBytes
	if remoteBytes != res.LocalBytes {
		res.ErrorKind = "verify"
		res.Message = fmt.Sprintf("remote %d != local %d", remoteBytes, res.LocalBytes)
		logf("warn", "[ARCH] trigger=%s size mismatch: %s", p.Trigger, res.Message)
		return res
	}

	res.Ok = true
	logf("info", "[ARCH] trigger=%s ok bytes=%d aux=%d remote=%s", p.Trigger, res.LocalBytes, res.AuxCount, remotePath)
	return res
}

func fail(kind string, err error) Result {
	logf("warn", "[ARCH] failed kind=%s: %v", kind, err)
	return Result{ErrorKind: kind, Message: err.Error()}
}

// BuildText 组出导出包正文：文件头 + 各 aux 段。返回 aux 数量。
func BuildText(p Params) (string, int, error) {
	auxes := make([]auxEntry, 0, len(auxFiles))
	for _, spec := range auxFiles {
		text, err := readAuxText(filepath.Join(p.HomeDir, "logs", spec.Name))
		if err != nil {
			return "", 0, err
		}
		if text == "" {
			continue // 文件不存在 → 不写 summary 行，只体现在 auxCount
		}
		auxes = append(auxes, auxEntry{name: spec.Name, title: spec.Title, text: text})
	}

	var b strings.Builder
	b.WriteString("===== FlClashTier log export =====\n")
	b.WriteString("appVersion: " + p.AppVersion + "\n")
	b.WriteString("packageName: " + packageName(p.PackageName) + "\n")
	b.WriteString("exportedAt: " + time.Now().Format(dtFormat) + "\n")
	b.WriteString("scope: zeroTier\n")
	b.WriteString("platform: " + p.Platform + "\n")
	// 内存缓冲不参与导出（#95）：写 0 而不是省略，让「没有缓冲」与「缓冲为空」可区分。
	b.WriteString("bufferEntries: 0\n")
	fmt.Fprintf(&b, "auxCount: %d\n", len(auxes))
	for _, aux := range auxes {
		first, last := ScanRange(aux.text)
		fmt.Fprintf(&b, "aux: %s bytes=%d lines=%d first=%s last=%s\n",
			aux.name, len(aux.text), CountLines(aux.text), first, last)
	}
	// 来源可辨：自动导出与手动导出不许混为一谈（#95）。
	b.WriteString("exportTrigger: " + normalizeTrigger(p.Trigger) + "\n")
	b.WriteString("===== end of header =====\n")

	for _, aux := range auxes {
		b.WriteString("\n\n===== " + aux.title + " =====\n")
		b.WriteString(aux.text)
	}
	return b.String(), len(auxes), nil
}

func packageName(v string) string {
	if strings.TrimSpace(v) == "" {
		return "com.flclashtier"
	}
	return v
}

func normalizeTrigger(t string) string {
	switch t {
	case "manual", "broadcast":
		return t
	default:
		return "unknown"
	}
}

func readAuxText(path string) (string, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		if os.IsNotExist(err) {
			return "", nil
		}
		return "", err
	}
	return string(data), nil
}

// CountLines 与 Dart 的 LineSplitter().convert(text).length 等价：末尾换行不多算一行。
func CountLines(text string) int {
	if text == "" {
		return 0
	}
	n := strings.Count(text, "\n")
	if !strings.HasSuffix(text, "\n") {
		n++
	}
	return n
}

// ScanRange 取首个/末个时间戳（原样返回，不解析、不改时区）：
// zt-events / datapath 行首是 `YYYY-MM-DD HH:MM:SSZ`，app-diag 是 JSON 里的 "t"。
func ScanRange(text string) (string, string) {
	first, last := "-", "-"
	for _, line := range strings.Split(text, "\n") {
		ts := timestampOf(line)
		if ts == "" {
			continue
		}
		if first == "-" {
			first = ts
		}
		last = ts
	}
	return first, last
}

func timestampOf(line string) string {
	if m := auxLineTSRe.FindStringSubmatch(line); m != nil {
		return m[1]
	}
	if m := auxJSONTSRe.FindStringSubmatch(line); m != nil {
		return m[1]
	}
	return ""
}

func writeExportFile(home, text string) (string, error) {
	dir := filepath.Join(home, "logs", "export")
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return "", err
	}
	path := filepath.Join(dir, "FlClashTier_"+time.Now().Format("20060102_150405")+".log.gz")

	f, err := os.OpenFile(path, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, 0o600)
	if err != nil {
		return "", err
	}
	zw := gzip.NewWriter(f)
	if _, err := io.WriteString(zw, text); err != nil {
		zw.Close()
		f.Close()
		return "", err
	}
	if err := zw.Close(); err != nil {
		f.Close()
		return "", err
	}
	if err := f.Close(); err != nil {
		return "", err
	}
	prune(dir, keepFiles)
	return path, nil
}

func prune(dir string, keep int) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return
	}
	names := make([]string, 0, len(entries))
	for _, e := range entries {
		if !e.IsDir() && strings.HasSuffix(e.Name(), ".log.gz") {
			names = append(names, e.Name())
		}
	}
	sort.Strings(names) // 文件名带时间戳 → 字典序即时间序
	for len(names) > keep {
		_ = os.Remove(filepath.Join(dir, names[0]))
		names = names[1:]
	}
}

// RemoteName 与 Dart 的 _remoteLogName() 一致：FlClashTier_YYYY-MM-DD_HHmm.log.gz
func RemoteName(t time.Time) string {
	return fmt.Sprintf("FlClashTier_%04d-%02d-%02d_%02d%02d.log.gz",
		t.Year(), int(t.Month()), t.Day(), t.Hour(), t.Minute())
}

// LoadDAVConfig 读 <home>/dav.json。
func LoadDAVConfig(home string) (DAVConfig, error) {
	var cfg DAVConfig
	data, err := os.ReadFile(filepath.Join(home, "dav.json"))
	if err != nil {
		return cfg, ErrNoConfig
	}
	if err := json.Unmarshal(data, &cfg); err != nil {
		return cfg, fmt.Errorf("dav.json invalid: %w", err)
	}
	if strings.TrimSpace(cfg.URI) == "" || strings.TrimSpace(cfg.User) == "" {
		return cfg, ErrNoConfig
	}
	if cfg.Root == "" {
		cfg.Root = "/FlClashTier"
	}
	if cfg.LogsDir == "" {
		cfg.LogsDir = "logs"
	}
	return cfg, nil
}

func newClient() *http.Client {
	return &http.Client{
		Timeout: 120 * time.Second,
		Transport: &http.Transport{
			DialContext:           (&net.Dialer{Timeout: 10 * time.Second}).DialContext,
			ResponseHeaderTimeout: 30 * time.Second,
			Proxy:                 nil, // 明确不走代理：目标在 ZT 内网
		},
	}
}

func davURL(cfg DAVConfig, remotePath string) string {
	base := strings.TrimSuffix(strings.TrimSpace(cfg.URI), "/")
	if !strings.HasPrefix(remotePath, "/") {
		remotePath = "/" + remotePath
	}
	return base + remotePath
}

func davPut(cfg DAVConfig, remotePath, localPath string) (int, error) {
	f, err := os.Open(localPath)
	if err != nil {
		return 0, err
	}
	defer f.Close()
	st, err := f.Stat()
	if err != nil {
		return 0, err
	}
	req, err := http.NewRequest(http.MethodPut, davURL(cfg, remotePath), f)
	if err != nil {
		return 0, err
	}
	req.ContentLength = st.Size()
	req.SetBasicAuth(cfg.User, cfg.Pass)
	req.Header.Set("Content-Type", "application/gzip")
	resp, err := newClient().Do(req)
	if err != nil {
		return 0, err
	}
	defer resp.Body.Close()
	_, _ = io.Copy(io.Discard, resp.Body)
	if resp.StatusCode < 200 || resp.StatusCode > 299 {
		return resp.StatusCode, fmt.Errorf("unexpected status %d", resp.StatusCode)
	}
	return resp.StatusCode, nil
}

// davRemoteSize 先用 PROPFIND(Depth:0) 读 Content-Length，失败再退 HEAD。
func davRemoteSize(cfg DAVConfig, remotePath string) (int64, error) {
	size, err := davPropfindSize(cfg, remotePath)
	if err == nil {
		return size, nil
	}
	if head, headErr := davHeadSize(cfg, remotePath); headErr == nil {
		return head, nil
	}
	return 0, err
}

func davPropfindSize(cfg DAVConfig, remotePath string) (int64, error) {
	body := `<?xml version="1.0" encoding="utf-8"?><d:propfind xmlns:d="DAV:"><d:prop><d:getcontentlength/></d:prop></d:propfind>`
	req, err := http.NewRequest("PROPFIND", davURL(cfg, remotePath), strings.NewReader(body))
	if err != nil {
		return 0, err
	}
	req.SetBasicAuth(cfg.User, cfg.Pass)
	req.Header.Set("Depth", "0")
	req.Header.Set("Content-Type", "application/xml")
	resp, err := newClient().Do(req)
	if err != nil {
		return 0, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusMultiStatus && (resp.StatusCode < 200 || resp.StatusCode > 299) {
		return 0, fmt.Errorf("propfind status %d", resp.StatusCode)
	}
	dec := xml.NewDecoder(io.LimitReader(resp.Body, 64*1024))
	for {
		tok, err := dec.Token()
		if err == io.EOF {
			break
		}
		if err != nil {
			return 0, err
		}
		if se, ok := tok.(xml.StartElement); ok && se.Name.Local == "getcontentlength" {
			var raw string
			if err := dec.DecodeElement(&raw, &se); err != nil {
				return 0, err
			}
			var n int64
			_, err := fmt.Sscanf(strings.TrimSpace(raw), "%d", &n)
			return n, err
		}
	}
	return 0, errors.New("propfind returned no getcontentlength")
}

func davHeadSize(cfg DAVConfig, remotePath string) (int64, error) {
	req, err := http.NewRequest(http.MethodHead, davURL(cfg, remotePath), nil)
	if err != nil {
		return 0, err
	}
	req.SetBasicAuth(cfg.User, cfg.Pass)
	resp, err := newClient().Do(req)
	if err != nil {
		return 0, err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode > 299 {
		return 0, fmt.Errorf("head status %d", resp.StatusCode)
	}
	return resp.ContentLength, nil
}
