//go:build android && cgo

package tun

import (
	"core/zerotier"
	"errors"
	"github.com/metacubex/mihomo/constant"
	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/listener/sing_tun"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	"net"
	"net/netip"
	"strings"
	"sync"
	"time"

	"golang.org/x/sys/unix"
)

// stopper 抽象 pump 与 flowRouter 的关闭接口（tun.go 统一收尾）。
// shutdown 返回时数据面应当已经停稳：flowRouter 的实现等 frameLoop 退出、
// 归还 frames 消费权并 eng.Stop()（见 flow.go teardown）。
type stopper interface{ shutdown() }

// Session 是一次已建立的 TUN 数据面：sing_tun listener + 数据面
// （flowRouter 或 M0 pump）。Close 幂等，同步停掉 listener 与数据面。
//
// 为什么要它（台账 #113）：旧代码只把 *sing_tun.Listener 交回 TunHandler，
// 拆 VPN 时 listener.Close() 只关掉 sing_tun 那端；flowRouter 的 4 个 loop
// 没有任何外部入口能叫停（AF_UNIX DGRAM 关对端不会让 Read 报错，实测），
// 旧 router 带着 eng.Frames() 的消费权活过下一次 establishment —— 两个
// frameLoop 平分入向帧，旧的往已失效的 TUN fd 写（EIO）得丢 ≈ 50%。
type Session struct {
	Listener *sing_tun.Listener

	closeOnce sync.Once
	stopDP    func() // 阻塞到数据面停稳
}

// Address 转发到 sing_tun listener（TUN 内部地址字符串）。
func (s *Session) Address() string { return s.Listener.Address() }

// Close 关 listener（sing_tun 那端）并同步停数据面（含 ZT engine）。
func (s *Session) Close() error {
	s.closeOnce.Do(func() {
		if s.Listener != nil {
			_ = s.Listener.Close()
		}
		if s.stopDP != nil {
			s.stopDP()
		}
	})
	return nil
}

func Start(fd int, stack string, address, dns string, protect func(int) bool) *Session {
	var prefix4 []netip.Prefix
	var prefix6 []netip.Prefix
	tunStack, ok := constant.StackTypeMapping[strings.ToLower(stack)]
	if !ok {
		tunStack = constant.TunSystem
	}
	for _, a := range strings.Split(address, ",") {
		a = strings.TrimSpace(a)
		if len(a) == 0 {
			continue
		}
		prefix, err := netip.ParsePrefix(a)
		if err != nil {
			log.Errorln("TUN:", err)
			return nil
		}
		if prefix.Addr().Is4() {
			prefix4 = append(prefix4, prefix)
		} else {
			prefix6 = append(prefix6, prefix)
		}
	}

	var dnsHijack []string
	for _, d := range strings.Split(dns, ",") {
		d = strings.TrimSpace(d)
		if len(d) == 0 {
			continue
		}
		dnsHijack = append(dnsHijack, net.JoinHostPort(d, "53"))
	}

	// FlClashTier M1 数据面：
	//   - zerotier.json 配置了 network-id → flowRouter（ZT 分支 + mihomo 分支）
	//   - 否则 → M0 pump（纯透传，零改动，mihomo-only 场景与上游一致）
	// mihomo 分支在两种模式下完全相同：socketpair 一端交给 sing_tun。
	var dp stopper
	mihomoFd := 0

	// TUN 内部 IPv4 地址（如 172.19.0.1）——adapter 用它做 ZT 出口的
	// SNAT/DNAT，因为 TUN 网段在 ZT 网络里不可路由。
	var tunIPv4 netip.Addr
	if len(prefix4) > 0 {
		tunIPv4 = prefix4[0].Addr()
	}

	home := constant.Path.HomeDir()
	if cfg, err := zerotier.LoadConfig(home); err != nil {
		log.Warnln("TUN zerotier config:", err)
	} else if !cfg.Enabled() {
		// 本次配置不启用组网：主动结束上一次会话可能残留的引擎（#85）。
		// 只依赖旧 flow router 的 shutdown 不可靠——它的 TUN fd 若静默失效，
		// 读循环不会退出，引擎就会一直 RUNNING 而新 TUN 是 pump（没有 ZT 转发路径）：
		// 界面显示「运行中」、实际发不出包，正是用户 2026-12-03 看到的现象。
		if zerotier.StopActiveEngine() {
			log.Infoln("TUN: ZeroTier disabled by config — stopped the leftover engine")
		}
	} else if cfg.Enabled() {
		// P0-3 + #113 生命周期：
		// 旧 flow router 已由 handleStopTun → Session.Close 同步停掉（不等 fd 报错）。
		// 这里再等一次 engine 槽位释放只是兜底；**超时不能静默继续** —— 往一个
		// RUNNING 的 engine 上再挂一个 flow router 就是双帧消费者的成因。
		if !zerotier.WaitEngineStopped(3 * time.Second) {
			zerotier.Warnf("[TUN] WaitEngineStopped(3s) timeout — forcing stop of the leftover engine")
			zerotier.StopActiveEngine()
		}
		if !zerotier.WaitEngineStopped(3 * time.Second) {
			zerotier.Warnf("[TUN] engine still RUNNING after stop — refusing to attach a second flow router (ZT data plane skipped)")
		} else if eng, err := zerotier.StartEngine(*cfg, protect, home); err != nil {
			log.Warnln("TUN zerotier engine:", err)
		} else if fr, err := newFlowRouter(fd, eng, tunIPv4); err != nil {
			log.Warnln("TUN flow router:", err)
			zerotier.Warnf("[TUN] flow router create failed: %v", err)
			if !errors.Is(err, zerotier.ErrFramesConsumerBusy) {
				// 创建失败（socketpair 等）→ 停掉刚起的 engine，不留空转引擎。
				// 消费权被占是另一回事：那说明还有旧消费者握着这个 engine，
				// 绝不能把它手里的 engine 停掉，也不能再挂第二个。
				eng.Stop()
			}
		} else {
			dp = fr
			mihomoFd = fr.mihomoFd
			log.Infoln("TUN: ZeroTier flow router active (network %s)", cfg.NetworkID)
		}
	}
	if mihomoFd == 0 {
		p, mfd, err := newPump(fd)
		if err != nil {
			log.Errorln("TUN pump create:", err)
			return nil
		}
		dp = p
		mihomoFd = mfd
	}

	options := LC.Tun{
		Enable:              true,
		Device:              "FlClash",
		Stack:               tunStack,
		DNSHijack:           dnsHijack,
		AutoRoute:           false,
		AutoDetectInterface: false,
		Inet4Address:        prefix4,
		Inet6Address:        prefix6,
		MTU:                 9000,
		FileDescriptor:      mihomoFd,
	}

	listener, err := sing_tun.New(options, tunnel.Tunnel)

	if err != nil {
		log.Errorln("TUN:", err)
		// sing_tun 尚未接管 mihomoFd（New 失败），必须显式关闭，否则泄漏。
		_ = unix.Close(mihomoFd)
		if dp != nil {
			dp.shutdown()
		}
		return nil
	}

	// sing_tun 启动成功后，真实 TUN fd 归数据面所有；
	// listener.Close() 会关闭 socketpair 的 mihomo 端，数据面由 Session.Close
	// 同步停稳（不再靠「关对端让 loop 自己报错」）。
	stopDP := func() {}
	if dp != nil {
		stopDP = dp.shutdown
	}
	return &Session{Listener: listener, stopDP: stopDP}
}
