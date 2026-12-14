# 日志数据契约 v1（冻结）

> 状态：**冻结于 2026-12-12**，作为容量库/导出层开工的前置。
> 改动规则：新增字段 = 兼容（不改 `format`）；改语义/删字段/改流名 = **必须 `format` +1** 并同步本文与 `FORMAT.md`。
> 未冻结的（容量、保留期、导出粒度）见 §6，不属于本契约。

---

## 1. 流定义（冻结）

| 流名 | 生产者 | 内容 |
|---|---|---|
| `zt-events` | Go 管线 | ZT 生命周期、socket/node 代次、incident、换网场次、系统状态 `[SYS]` |
| `zt-datapath` | Go 管线 | 1 s（换网窗）/ 10 s 数据面计数快照；10 s 对端摘要 `[ZT] peers`（D2） |
| `zt-diag` | Go 管线 | 诊断 JSON 快照（引擎/计数器/socket 状态） |
| `app-diag` | Kotlin 适配器 | Android 系统状态与 App 生命周期快照 |

**流名是契约的一部分**：文件名、日包段标题、导出 header 的 `streams` 字段都依赖它。

## 2. 记录语法（冻结）

```
<YYYY-MM-DD HH:MM:SS>Z [<TAG>] <正文> | <k=v 空格分隔>
```

- 行首 19 字节后**必须**是 `Z`。
- 元数据键固定集合：`w m b r s n i q trunc`（含义见 `FORMAT.md` §3）。
- 正文单行；JSON 载荷从第一个 `{` 起解析。

## 3. 时间语义（冻结）

| 用途 | 基准 | 说明 |
|---|---|---|
| 行首时间 | **UTC** | 带 `Z`；不做本地时间 |
| `w=` / `m=` | 墙钟 / 进程单调 | 跨进程只比 `w` 与 `b` |
| 分卷切分 | **创建时的本地墙钟** 00:00 / 12:00 | 文件名只是标签，见下 |
| 日包日界 | `Layout.Location`（归档时刻的本地日） | 与分卷同一偏移 |

**已定（2026-12-12 审计后冻结）**：设备时区偏移由 Dart 启动时推送（`setLogTimezone`），
Go 用它切分卷与日包。因此：

- `logs/live/<stream>-<YYYYMMDD>-<0|1>.log` 里的日期/半卷是**创建时的本地墙钟**，不是 UTC 日。
- **读取端一律以正文行首 UTC 时间戳判定窗口**；文件名只作标签/排序/分组。
  禁止用“UTC”或“读取时的设备时区”反推分卷窗口 —— 那会把当前活动分卷判成窗外（P0-1）。
- 设备改时区后：旧文件标签不重写，新文件按新时区命名；窗口判定不受影响（因为看正文）。
- 空卷/无时间戳的卷不参与任何窗口：没内容就没证据可丢。

## 4. 序号语义（冻结）

- `q=` 是**每流、每 run** 自增，从 1 开始；新 run 重置。
- 断号 = 丢行；`q` 只增不减。
- 内存环（深字段）不写 `q`。
- 判断"这一卷完整吗"必须同时看 `q` 连续性与 `[SEG]` footer，缺一不可。

## 5. 完整性标记（冻结）

| 标记 | 含义 | 边界 |
|---|---|---|
| `trunc=1` | 正文超预算被截断 | 字段缺失是真缺失，不是空值 |
| `[SEG] … closed=rotate\|close` | 本卷正常关闭 | **有 footer ≠ 绝对完整**（footer 之后仍可能写入）；**无 footer ≠ 内容全丢**（崩溃来不及写） |

**`[SEG]` 字段语义（2026-12-12 冻结）**

```
[SEG] stream=<s> file=<name> run=<runID> offset=<open 字节> sbytes=<本会话字节>
      bytes=<close 时整文件字节> lines=<本会话行数> first=<本会话首行> last=<本会话末行>
      q=<本会话 qmin>..<qmax> closed=<rotate|close>
```

- `lines` / `first` / `last` / `q` / `sbytes` **只属于本条所代表的写入会话**；
  同一文件可以有多条 `[SEG]`（VPN 停止后重启、跨 12:00 换卷），这是正常现象。
- `offset` 是**字节偏移**（不是行号）；`offset + sbytes` = 该会话的字节区间终点。
- `bytes` 是关闭前整文件总量，用于对数，不代表本会话。
- `run` 是管线 RunID；非管线构造（测试/工具）为 0。

**核对规则（有前提）**：仅当「单写者 + 只追加 + 无截断/覆盖 + 无并发进程」成立时，
同一 `file` 的 `sum(sbytes)` 与最后一条 `bytes` 之差 = 未及自述的字节（进程被杀）。
`wipeLogs` 会截断文件，截断前写入的旧 `[SEG]` 不再参与对数；并发多进程写同一文件不受支持。
| `[ZT-SWITCH] … derived=1` | 派生记录 | `start` 不是起点、`count` 不是 rebind 数 |
| 空 `[SEG] lines=0` | 该流当天没有事件 | 与"该流未接入"（完全没有 `[SEG]`）不同 |

## 6. 明确未冻结（容量库/导出层开工前再定）

1. 保留期与容量淘汰规则（当前 7 天 + 64 MB，将被容量库替换）。
2. 压缩时机与形态（当前日包 gzip）。
3. 导出粒度与游标（当前位置型方案为草案）。
4. ~~分卷/日界的时区基准~~ → 已定，见 §3。
5. `app-diag` 适配器的具体通道（Kotlin 直写 vs 经 Go）。

## 7. 与旧日志的关系（冻结）

- 不读、不兼容旧格式；旧日志在升级前独立导出保存。
- `zt-events.log` / `zt-diag.log` / `zt-datapath.log` 已停写，仅作历史副本存在。
- 升级后清空旧目录，新库从空状态开始。

---

## 8. 详细档（D1–D7）信封（2026-12-12 增补，冻结）

**结论：D1–D7 属于核心交付，不是可选增强。** 它回答的是「为什么慢/为什么没恢复」，
而基础档只回答「发生了什么」。两者缺一，日志系统不完整。

为避免补齐时返工，先把信封定死（字段可以后加，信封不能改）：

| 项 | 决定 | 理由 |
|---|---|---|
| 归属流 | **全部进 `zt-diag`**，不新增第五条流 | 新增流要改契约、导出 header、日包段序、Dart 导出表；D 记录本质是诊断快照 |
| 记录形态 | 单行 JSON | 与现有 diag 一致，解析器已支持 |
| 单行上限 | **4096 B（不变）**，超限必须写 `*Omitted` 计数 | 静默截断会让「字段缺失」冒充真值；路径表用 top-N + `pathsOmitted` |
| 节奏 | D1 1/s（限流）；D2/D4 10 s + 变化时；D3 5 min；D5 5 min；D6 变化时；D7 事件驱动（已实现） | 与现有 datapath 采样同源，不额外唤醒 |
| 版本 | 加字段不改 `format`；改字段语义/删字段才 +1 | 与 §1 一致 |

**数据源就绪度（2026-12-12 核查）**：

- D2：**已实现**。数据原本就在`status.peers[].paths`（`wrapper.cpp:675-689` → `status.go:161`），
  缺的是节奏；现由 `BuildPeerDigest` 产出 10 s 紧凑记录（zt-diag `d=2`，每 peer 只导 1 条
  preferred 路径 + `pathsOmitted`），并在 zt-datapath 写一行同源的 `[ZT] peers …` 文本。
- D3：**已在快照里**。`metrics` 段由 `coreMetricValues()` 写入 18 个 verb + `nodeGen/socketGen`
  （`diag.go:186-203`），有单测；同样缺节奏。
- 节奏取舍（已定）：把整份 JSON 提到 10 s 会让体积 ×6（约 50–100 MB/天），不可接受。
  取舍：完整 JSON 维持 60 s；D2 另发紧凑记录（zt-diag `d=2` + datapath 一行文本），10 s 一次，
  实测 150–400 B/记录（随 LEAF 数线性）。体积已计入容量预算（约 3–7 MB/天）。
- D6：Kotlin `PhysicalNetworkTracker` 已有候选网络与能力表，缺的是导出；
- D7：已由 `[SYS]` 覆盖；
- D1：**已实现**。C 环 32→256 槽；Go 侧 200 ms 取走、1 s 结算一个窗口（zt-diag `d=1`），
  按（端点, errno）聚合 top-16 + `endpointsOmitted`，环溢出计入 `missed`；没失败不落盘。
- D4：**已实现**。adapter 在 NAT 改写处按对端 ZT IP 计 tx/rx（`peerframes.go`），
  10 s 窗口求差后写 zt-diag `d=4`（top-8 + `peersOmitted` + `dropped`），没业务不落盘。
- D5：**已实现**。statistic 包直接读（conns/newConns/累计流量/内存真值）+ 日志行分类计数
  dial/DNS 失败（非权威，已注记），5 min 心跳写 zt-diag `d=5`。

**因此「先出肉身」是错误判断**：七项里四项数据源已现成，剩下三项是接线而非新架构。
本批按上表实现，不再把 D 归入未来。

### D 记录 ↔ JSON 键对照表（2026-12-15 C3 补，冻结）

| D | 流 / 标签 | reason | 节奏 | 必填键 | 可选 / 计数键 | 生产者 |
|---|---|---|---|---|---|---|
| D1 | `zt-diag` / `[ZT-DIAG]` | `sendto-fail` | 1 s（仅窗口内有硬失败时） | `t`, `reason`, `d`, `windowMs`, `fails`, `missed`, `byErrno[{errno,name,n}]`, `top[{ep,fam,errno,n}]`, `endpointsOmitted` | — | `zerotier/sendfail.go`（`SendFailSummary.JSON`） |
| D2 | `zt-diag` / `[ZT-DIAG]` | `peer-digest` | 10 s 硬心跳 + 结构变化 ≥1 s | `t`, `reason`, `d`, `known`, `peers[].{addr,paths,pref,rxS}` | `prefPath{addr,port,fam,rxS,txS}` / `prefPathMissing` / `pathsOmitted` | `zerotier/peerdigest.go` |
| D3 | `zt-diag` / `[ZT-DIAG]` | `periodic` / `health:*` / 事件 | 60 s（异常 15 s，健康变化即时） | `t`, `reason`, `status`, `sendErrno`, `goroutines`, `sock`, `metrics{18 verb + nodeGen/socketGen}` | `restarting`, `framesTx`, `framesRx` | `zerotier/diag.go`（`DiagSnapshot` / `metricsSnapshot`） |
| D4 | `zt-diag` / `[ZT-DIAG]` | `peer-frames` | 10 s（仅窗口内有帧时） | `t`, `reason`, `d`, `windowMs`, `peers`, `tx`, `rx`, `top[{addr,tx,rx}]`, `peersOmitted`, `dropped` | — | `zerotier/peerframes.go` |
| D5 | `zt-diag` / `[ZT-DIAG]` | `mihomo` | 5 min（零值也写） | `t`, `reason`, `d`, `windowMs`, `conns`, `newConns`, `upTotal`, `downTotal`, `memMB`, `dialErr`, `dnsErr`（后两项为日志行分类，非权威） | — | `tun/mihomo_digest_pure.go` |
| D6 | `app-diag` / `[APP]` 快照内 `zt.netSel` | —（随 Kotlin 快照） | 随 Kotlin 快照节奏 | `zt.netSel.{known,notLosing,validated,list[]}`；`list[]` 元素 `{id,transports[],iface,validated,losing,score,chosen}` | — | `PhysicalNetworkTracker.kt` → `EmitAppDiag` 原样透传 |
| D7 | `zt-events` / `[SYS]` | — | 事件驱动 | `[SYS] <系统状态事件>`（管线可用） | 管线未开时退回旧 `logs/zt-events.log` | `zerotier/eventlog.go`（`NoteAppEvent`） |

口径精度：`t` 为 ISO8601 带偏移（Go `…Z`，Kotlin `…+08:00`）；单行 JSON ≤4096 B；
表中列为“必填键”的键缺失即消费端报错（新增字段可忽略，删字段/改语义必须升 `format`）。
