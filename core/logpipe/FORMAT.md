# 日志格式 v2

> 生效：`feat/log-library` 之后的版本。`[ZT] run start … format=2` 标记格式版本。
> **政策**：不承担历史格式兼容。升级前把旧日志导出保存 → 升级 → 清空旧目录 → 新库从空开始。
> 本文是唯一的字段定义来源；实现与文档不一致时，以本文为准并修实现。

---

## 1. 文件布局

| 路径 | 内容 | 切分 |
|---|---|---|
| `logs/live/<stream>-<YYYYMMDD>-<0\|1>.log` | 写入端唯一落点 | 每 12 h 一卷；文件名日期/半卷是**创建时的本地墙钟**（`Layout.Location`）：`0`=本地 00:00–11:59，`1`=本地 12:00–23:59。读取端一律用正文 UTC 时间戳判窗口 |
| `logs/archive/<YYYY-MM-DD>.log.gz` | 日包（当天各流按顺序拼接） | 按 `Layout.Location` 的日界 |
| `logs/export/*.log.gz` | 一次性导出包（header + aux 段 + live 段） | 每次导出一个文件，保留 10 份 |

写入端只有一条：`logpipe`。旧滚动文件（`zt-datapath.log` / `zt-diag.log`）已停写；
`zt-events.log`（bind 行）与 `app-diag.log`（Kotlin 直写）是过渡期仅存的两个例外。

---

## 2. 行语法

```
<UTC 时间>Z [<TAG>] <正文> | <元数据>
```

示例：

```
2026-12-12 01:23:45Z [ZT-SOCKET] rebind-ok reason="connectivity changed" prevGen=84 newGen=85 | w=1797029025000 m=88213 b=a1b2c3d4 r=7 s=85 n=6 i=0 q=421
```

- 行首固定 20 字节：`2006-01-02 15:04:05` + `Z`。**必须带 `Z`**；不带就是格式错误。
- `[TAG]` 是事件类别，见 §4。取件端按 `^(.{19})Z? \[` 兼容旧行（旧行没有 Z）。
- 正文是单行文本；结构化载荷（diag）是**一整条 JSON**，不换行。
- 元数据在 ` | ` 之后，`key=value` 空格分隔；空值省略该键。

---

## 3. 元数据字段

| 键 | 类型 | 含义 | 生命周期 |
|---|---|---|---|
| `w` | int64 | 墙钟 epoch 毫秒（UTC） | 绝对时间；会被用户改时钟影响 |
| `m` | int64 | 单调毫秒（自本进程管线启动） | 只在本进程内可比 |
| `b` | hex8 | bootId（系统启动标识） | 跨进程、同一开机周期内相同 |
| `r` | uint16 | runId（一次 VPN 运行实例） | 每次启动 VPN +1；重启 App 不复位计数逻辑 |
| `s` | uint64 | socketGen（socket 代次） | 每次 rebind 变化 |
| `n` | uint64 | nodeGen（node 代次） | 每次 node 重建变化 |
| `i` | uint16 | incidentId（故障过程编号，0=不在段内） | 一次故障过程一个号 |
| `q` | uint64 | **每流**自增行号 | 每流每 run 从 1 开始；断号 = 真丢行 |
| `trunc` | 1 | 正文超预算被截断 | 出现即表示该行不完整 |

**判断缺口**：同一 `(b, r, stream)` 内 `q` 不连续 → 中间有行丢失；`q` 重置只会在新 run 发生。

---

## 4. 事件字典

| TAG | 触发 | 关键字段 |
|---|---|---|
| `ZT` | VPN 启动 | `run=` `verbosity=` `format=2` `tz=<UTC\|+08:00>`（**实际日界时区**，不是硬编码） |
| `ZT` | 数据面采样 | `datapath wire rx=…p/…B proc=… | frames rx= snat= dnat= … | tun ok=… | …` |
| `ZT-SOCKET` | socket 绑定/重建 | `rebind-ok/failed reason= prevGen= newGen=` |
| `ZT-NODE` | node 重建 | `restart-ok/failed reason= prevGen= newGen=` |
| `ZT-INC` | 故障过程开/收 | `open id= reason= firstFail=` / 结束时 `id= state=` |
| `ZT-NET` | 网络变化 | `transport from= to=` / `local addresses …` |
| `ZT-SWITCH` | 换网场次摘要 | 见 §5（**derived**） |
| `ZT-DIAG` | 诊断快照 | 正文是 JSON（§6） |
| `ZT-ARCH` | 归档结果 | `built= missing= evicted=` |
| `ZT-LOG` | 日志自身异常 | `senderr ring overflow dropped=` |
| `ZT` | 对端摘要（D2，10 s 心跳；换网窗内随 datapath 1 s） | `peers n=… <ztaddr>(paths=…,pref=…,rx=…s,prefAddr=…,prefRx=…s,prefTx=…s)`；见 §6.1 |
| `SYS` | 系统状态（Android 广播/轮询） | 见 §4.1 |

### 4.1 `[SYS]` 系统状态事件

由 Kotlin `LogEvents` 采集（广播 + 起跑快照），经 `Core.invokeMethod(ztEvent)` 交给 Go 打时间戳。
**事件时刻 = 系统状态变化时刻**，不是宏动作时刻。

| 正文 | 触发 | 回答什么 |
|---|---|---|
| `[sys] start wifi=1 screen=1 doze=0 powersave=0 charger=1` | VPN 启动 | 起跑基线：后面所有变化都对比这一行 |
| `[wifi] state=DISABLED\|DISABLING\|ENABLED\|ENABLING` | `WIFI_STATE_CHANGED_ACTION` | **用户关了 Wi-Fi**（不是 ZT 坏了） |
| `[wifi] net=CONNECTED\|DISCONNECTED` | `NETWORK_STATE_CHANGED_ACTION` | 连上了/断开了某张 Wi-Fi，但射频没关 |
| `[sys] airplane=1\|0` | `ACTION_AIRPLANE_MODE_CHANGED` | 飞行模式：全部网络被系统切断 |
| `[power] screen=on\|off doze=0\|1` | `ACTION_SCREEN_ON/OFF` | 熄屏 / 进入待机的前兆 |
| `[power] doze=1\|0` | `ACTION_DEVICE_IDLE_MODE_CHANGED` | Doze 进入/退出（事件驱动，不再靠轮询） |
| `[power] powersave=1\|0` | `ACTION_POWER_SAVE_MODE_CHANGED` | 省电模式：厂商会冻结后台 |
| `[power] charger=on\|off` | `ACTION_POWER_CONNECTED/DISCONNECTED` | 充电策略变化（影响 Doze 与网络保持） |
| `[app] upgraded` | `ACTION_MY_PACKAGE_REPLACED` | 版本边界：新格式日志的起点 |

判读纪律：**这些行只描述系统状态，不解释 ZT 行为**。`[wifi] state=DISABLED` 说明用户关了 Wi-Fi，
不能反推 ZT 的恢复机制；反过来，日志里没有 `[SYS]` 行也不等于系统状态没变（广播可能被系统合并/丢）。

---

## 5. 语义红线（读之前先看这节）

### 5.1 三个通道不能互相替代

| 通道 | 回答 | 不能回答 |
|---|---|---|
| `datapath … wire rx` | 物理层还收不收包 | 业务是否通 |
| `… snat` | 有没有出向业务 | 对端是否收到 |
| `… dnat` | 有没有入向业务帧 | 谁发的、走哪条路 |

**恢复只认 `dnat`**。`wire` 一直有接收 ≠ 已恢复（历史 64 个现场里 63 个如此）。

### 5.2 `[ZT-SWITCH]` 是派生记录（`derived=1`）

| 字段 | 真实含义 | 不能当成 |
|---|---|---|
| `start` | 本场次记录建立时刻 | 故障起点（可晚于真实起点，实测最大 772 s） |
| `count` | 场次内计数器快照 | rebind 次数（实测与 rebind 行数不等） |
| `firstDnat` | 相对 `start` 的偏移 | 完整中断时长 |

**故障起点**用 `[最后正常采样, 首个异常事件]` 区间表达，不要用 `start`。

### 5.3 计数是累计值

`snat` / `dnat` / `frames rx` / `tun ok` 都是**进程内累计**，跨进程不可直接相减；
跨代次（`s`/`n` 变化）相减会得到负数——那是 epoch 边界，不是「流量归零」。

---

## 6. JSON 载荷（`[ZT-DIAG]` / `app-diag`）

- 一整条 JSON 占一行，不换行；解析时从第一个 `{` 起读（前缀由管线补）。
- 时间字段 `t` 是 ISO8601 且**必须带偏移**：Go 侧 `…Z`，Kotlin 侧 `…+08:00`。
- 未知字段只忽略、不报错；新增字段不改版本号，删除/改语义必须升 `format`。

Go 侧 `[ZT-DIAG]` 正文键：`t` `reason` `status` `sendErrno` `goroutines` `sock` `metrics`
（`restarting` `framesTx` `framesRx` 在非 nil 引擎时存在）。

### 6.1 D2 对端摘要（`d=2`，10 s）

`reason=peer-digest` 的记录只回答两件事：对端的包还在不在进来、preferred 的物理路径指向谁。

```json
{"t":"2026-12-12T02:03:04.567Z","reason":"peer-digest","d":2,"known":true,
 "peers":[{"addr":"a5cd13296e","paths":2,"pref":1,"rxS":200,
           "prefPath":{"addr":"113.101.1.2","port":9993,"fam":4,"rxS":200,"txS":3},
           "pathsOmitted":1}]}
```

| 键 | 含义 | 不能当成 |
|---|---|---|
| `rxS` | 距该 peer 最后一个入向包多少秒（-1 = 从未收到） | 业务是否通（看 datapath 的 `dnat`） |
| `prefPath` | core 标为 preferred 的那条路径：端点 + 它自己的收发年龄 | direct 证据（中继场景下地址是中继的） |
| `prefPathMissing` | core 说有 preferred、但路径明细里没有标记 | 「没有 preferred 路径」 |
| `pathsOmitted` | core 报告的路径数减去本记录导出的条数（当前只导出 preferred） | 路径总数 |

节奏：10 s 硬心跳；结构变化（端点/路径数/preferred 数变）≥1 s 后立即追加一行。
判读：`rxS` 持续上升 = 没有入向包（H2 方向）；`rxS` 在动而 `dnat` 不涨 = 收到了但不回/不回（H3 方向）。


---

### 6.2 D1 sendto 失败窗口（`d=1`，1 s）

`reason=sendto-fail` 的记录只在窗口内**有 sendto 硬失败**时出现（常态一行不写）。
硬失败 = `ENETUNREACH` / `EHOSTUNREACH` / `EPERM` / `EAFNOSUPPORT` / `EBADF`
（缓冲/拥塞类 EAGAIN/ENOBUFS 仍只进 errno 直方图，避免把关键项冲掉）。

```json
{"t":"2026-12-12T02:03:04.000Z","reason":"sendto-fail","d":1,"windowMs":1000,
 "fails":9,"missed":0,"byErrno":[{"errno":113,"name":"EHOSTUNREACH","n":9}],
 "top":[{"ep":"113.101.1.2:9993","fam":4,"errno":113,"n":9}],"endpointsOmitted":0}
```

| 键 | 含义 | 不能当成 |
|---|---|---|
| `windowMs` | 本窗口长度（正常 1000） | 故障持续时间（可能远长于一个窗口） |
| `fails` | 窗口内硬失败条数 | 丢包总数（只含硬失败） |
| `missed` | C 环被覆盖而没取到的条数 | 0 = 没丢事实；**>0 说明频率超出环容量** |
| `top` | 按（端点, errno）聚合的前 16 名 | 完整端点表（超出部分看 `endpointsOmitted`） |
| `endpointsOmitted` | 未进入 `top` 的**端点数**（D1 的单位是端点，不是 path） | 条数 |

判读：同一端点连续多窗口 `ENETUNREACH` = 这条物理路径持续死；
多个端点同时 `EHOSTUNREACH` = 上层路由/默认网络没了；
`EAFNOSUPPORT` 重复出现 = socket 地址族与目标不匹配（家宽无 v6 常见）。

### 6.3 D4 per-peer 业务帧（`d=4`，10 s）

`reason=peer-frames`：窗口内**只要有帧**就写一条（没业务一行不写）。
统计点在 adapter：出向（TUN→ZT）按**目的** IP 计 `tx`，入向（ZT→TUN）按**源** IP 计 `rx`。

```json
{"t":"2026-12-12T02:03:04.000Z","reason":"peer-frames","d":4,"windowMs":10000,
 "peers":2,"tx":140,"rx":138,
 "top":[{"addr":"192.168.196.81","tx":120,"rx":118},{"addr":"192.168.196.30","tx":20,"rx":20}],
 "peersOmitted":0,"dropped":0}
```

| 键 | 含义 | 不能当成 |
|---|---|---|
| `addr` | 对端的 **ZT 分配 IP**（不是 node address：L2 层本地拿不到映射） | 设备身份 |
| `tx`/`rx` | 本窗口内经 adapter 的业务帧数（已 NAT 改写的那类） | 对端实际收到/发出的帧数（中间还有 ZT 加密与重传） |
| `peers` | 本窗有活动的对端数 | 网络成员总数 |
| `peersOmitted` | 未进入 `top` 的对端数 | 条数 |
| `dropped` | 表满（64）而未能归入对端的帧数，累计值 | 0 = 无丢记；**>0 说明对端数超预期** |

判读：全局 `snat/dnat` 前进但某对端 `tx` 停了 = 流量只剩其他对端；
两边同时停 = 业务整体停了（看 `dnat` 与 `wire rx` 分层判）。

### 6.4 D5 mihomo 摘要（`d=5`，5 min）

`reason=mihomo`：心跳性质，**零值也写一行**（否则「mihomo 没在干活」会被误读成「没日志」）。

```json
{"t":"2026-12-12T02:05:00.000Z","reason":"mihomo","d":5,"windowMs":300000,
 "conns":4,"newConns":2,"upTotal":1048576,"downTotal":8388608,"memMB":37,
 "dialErr":3,"dnsErr":1}
```

| 键 | 含义 | 不能当成 |
|---|---|---|
| `conns` / `newConns` | 当前活动连接数 / 本窗新建的连接数 | 连接成功率 |
| `upTotal` / `downTotal` | mihomo 统计的累计字节（跨窗口可相减） | ZT 的流量（那是 `datapath wire`） |
| `memMB` | mihomo 统计的内存（MB，整数） | 进程总内存 |
| `dialErr` / `dnsErr` | **从 mihomo 日志行分类计数**的拨号/DNS 失败增量 | 权威失败计数（mihomo 无失败计数器；仅提示） |

判读：`conns` 归零 + `dialErr` 涨 = 代理侧不可用；
`dnsErr` 集中出现而 `dialErr` 不多 = 解析层出问题（看配置的 DNS 策略）。

## 7. 行预算与截断

| 流 | 行上限 | 超出行为 |
|---|---|---|
| `zt-events` | 240 B | 截断 + `trunc=1` |
| `zt-datapath` | 2048 B | 截断 + `trunc=1`（25 个计数 + phys + peerRx 一行约 600–800 B） |
| `zt-diag` / `app-diag` | 4096 B | 截断 + `trunc=1` |

截断后**不再有第二次机会**：需要完整载荷的事件应改用 JSON 流，而不是塞进事件行。

---

## 8. 解析示例

```python
import re, json
LINE = re.compile(r'^(?P<ts>\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)Z? \[(?P<tag>[^\]]+)\] (?P<msg>.*?)(?: \| (?P<meta>.*))?$')

def parse(line):
    m = LINE.match(line)
    if not m:
        return None
    meta = dict(kv.split('=', 1) for kv in (m['meta'] or '').split() if '=' in kv)
    body = m['msg']
    payload = None
    if '{' in body:
        payload = json.loads(body[body.index('{'):])
    return {'ts': m['ts'] + 'Z', 'tag': m['tag'], 'msg': body,
            'meta': {k: int(v) if v.isdigit() else v for k, v in meta.items()},
            'json': payload}
```

---

## 9. 版本演进规则

- 新增字段：不改 `format`，消费端必须忽略未知键。
- 改字段语义 / 删除字段：`format` +1，旧包按旧版本解析。
- 不为兼容旧格式增加读取分支；旧日志以文件形式保存，靠专用脚本离线解析。
