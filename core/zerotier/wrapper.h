#pragma once
// FlClashTier M1: thin C ABI wrapper around ZeroTier C API.
// Go talks to this C ABI only; never to ZeroTier C++ ABI directly.
//
// Layout:
//   core/zerotier/wrapper.h            <- this header (C ABI)
//   core/zerotier/cpp_src/wrapper.cpp  <- C++ implementation (precompiled to
//                                         wrapper_android.o by build_tool /
//                                         wrapper_linux.o by the Linux test script)
//   core/zerotier/include/ZeroTierOne.h      (from ZeroTierOne 1.10.5, BSL 1.1)
//   core/zerotier/planet_data.h              (official planet bytes, xxd -i)
//   core/zerotier/lib/libzerotiercore-{android,linux}.a
//
// Build tags on the Go side:
//   zt_android.go  //go:build android && cgo   LDFLAGS -> android .a
//   zt_linux.go    //go:build linux && !android LDFLAGS -> linux .a
#include <stdint.h>
#include <sys/socket.h>

#ifdef __cplusplus
extern "C" {
#endif

// Opaque handle to a ZeroTier Node (maps to ZT_Node*).
typedef struct flclashtier_zt_node flclashtier_zt_node;

// Create a ZeroTier Node (registers all callbacks, wires the embedded planet
// and identity persistence). Returns NULL on failure.
flclashtier_zt_node* flclashtier_zt_node_new(void);

// Destroy a ZeroTier Node. NULL-safe.
void flclashtier_zt_node_delete(flclashtier_zt_node* node);

// ZeroTier library version string (major.minor.revision), caller must not free.
const char* flclashtier_zt_version(void);

// 换网后用：把 core 里所有 peer 物理路径标为不可用，并立刻经由当前 root 重新
// HELLO（= 冷启动那次重新打洞），但不销毁 node、identity、managed routes。
// family: 0 = 全部地址族, 4 = 仅 IPv4, 6 = 仅 IPv6。返回 0 表示成功。
// 只存在于打过 FlClashTier 补丁的 libzerotiercore（ZT_Node_resetPeerPaths）。
int flclashtier_zt_reset_peer_paths(int family);

// 换网后的**软**版本：给每个已记住的对端端点发一次探测（ECHO），但不清 lr、
// 不丢端点记忆。端口限制型 NAT 下硬 reset 会忘掉唯一能开洞的端点，然后卡到
// ZT_PEER_PATH_EXPIRATION（243 s）；软探测可以反复打（Go 侧爆发 6 次）。
// 返回发出的探测数，-1 = 没有运行中的 node。
int flclashtier_zt_reprobe_peer_paths(int family);

// 经 root 转发一次 HELLO（重新会合）：让对端学到我们的新公网端点。不清 lr、
// 不删 path。返回发出的 HELLO 数，-1 = 没有 node，0 = 还没有 root 路径。
int flclashtier_zt_rehello_peers(void);

// 只重置**一个** peer 的路径（按 node address）并立即经 root 向它补一次 HELLO。
// 用于单向故障：我们仍能收到该 peer 的 keepalive（所以 peer 看着健康），但发给
// 它的业务帧落在它已经不监听的端点上。全局 reset 会把健康 peer 的端点记忆一起
// 丢掉，所以需要这个精确版本。返回 0 成功、-1 没有 node、-2 找不到该 peer。
int flclashtier_zt_reset_peer_path(uint64_t peer_id, int family);

// FlClashTier 观测（只读）：C 侧热路径上的原子计数器。
// Go 每 ~1 s 轮询一次，把“事件发生时刻”变成日志；C 侧不回调宿主。
// 这些计数只证明本地把包交给了 socket，不证明对端收到 ——
// 对端事实以 i3 侧 peerwatch1s / t2cap 为准。
// ev: 0=sa_report 1=sa_adopt 2=push_out 3=push_skip 4=hello_out 5=echo_out
// aux1: push_out -> hops; sa_* -> IpScope; 其余 -1
// aux2: push_out -> 该包内端点数; 其余 -1
uint64_t flclashtier_zt_obs_count(int ev);
int64_t  flclashtier_zt_obs_last_ms(int ev);
int32_t  flclashtier_zt_obs_aux1(int ev);
int32_t  flclashtier_zt_obs_aux2(int ev);


// 把本机一个本地接口地址告诉 ZT core（ZT_Node_addLocalInterfaceAddress）。
// 为什么要手动告诉：core 不会自己枚举 Android 的网卡地址，它靠对端 SelfAwareness
// 报告反推我们的外部端点 —— 而反推要求**已经有包进出**。蜂窝网络有 IPv6 却从不走 v6，
// 就是因为 core 不知道本机有这么个 v6 地址。family: 4 或 6；bytes 指向 4/16 字节。
// 返回 0 = 新增成功；1 = 未加入（已存在，或 core 判为不可用于 path，如 fe80::/10），
// -1 = 没有 node，-2 = family 非法，-3 = core 调用失败。
int flclashtier_zt_add_local_interface_address(int family, const uint8_t* bytes);

// 内核补丁能力水位：1 = 只有硬 reset，2 = +软探测，3 = +经 root 转发 HELLO。启动时打一行日志，
// 避免「补丁没进包」只表现为稳定地 243 s 恢复。
int flclashtier_zt_patch_level(void);

// ZeroTier node address (40-bit, as uint64).
uint64_t flclashtier_zt_node_address(void);

// Set path used to persist the ZeroTier identity (secret). If unset, a new
// identity is generated on every start (node address changes). Call before
// flclashtier_zt_node_new().
void flclashtier_zt_set_identity_path(const char* path);

// ---------------------------------------------------------------------------
// Network config snapshot (routes / assigned addresses / status / MAC).
// C-side, thread-safe. Go pulls a copy via flclashtier_zt_snapshot_export().
// ---------------------------------------------------------------------------
#define FLCLASHTIER_ZT_MAX_ROUTES 128
#define FLCLASHTIER_ZT_MAX_ASSIGNED 16

typedef struct {
    uint8_t  family;     // 4 / 6 / 0 = none
    uint8_t  prefixLen;  // from sockaddr port field (netmask bits)
    uint8_t  addr[16];   // network order (4 or 16 bytes)
} flclashtier_zt_assigned;

typedef struct {
    uint8_t  family;     // 4 / 6 / 0 = none
    uint8_t  prefixLen;
    uint8_t  target[16]; // network address (network order)
    uint8_t  via[16];    // gateway (all-zero = direct)
    uint16_t flags;
    uint16_t metric;
} flclashtier_zt_route;

typedef struct {
    uint64_t nwid;
    int      operation;  // ZT_VirtualNetworkConfigOperation
    int      status;     // ZT_VirtualNetworkStatus (1 = OK)
    uint64_t netconfRevision;
    uint64_t mac;        // virtual MAC (lower 48 bits)
    uint32_t mtu;        // network MTU
    uint32_t assignedCount;
    flclashtier_zt_assigned assigned[FLCLASHTIER_ZT_MAX_ASSIGNED];
    uint32_t routeCount;
    flclashtier_zt_route routes[FLCLASHTIER_ZT_MAX_ROUTES];
} flclashtier_zt_snapshot;

// Export the latest snapshot into caller-provided memory (Go-owned buffer).
// Returns the snapshot generation (increments on every config event).
uint64_t flclashtier_zt_snapshot_export(flclashtier_zt_snapshot* out);

// ---------------------------------------------------------------------------
// Wire plane (M1-3)
// ---------------------------------------------------------------------------
// Go creates the UDP socket (so it can VpnService.protect() the fd on
// Android), then hands the raw fd to C. C holds only an int, not a Go
// pointer, so cgo pointer rules are satisfied.
void flclashtier_zt_set_socket_fd(int fd);
int  flclashtier_zt_get_socket_fd(void);

// Feed a received UDP payload (remoteAddress + data) into ZT_Node_processWirePacket.
// Returns ZT_ResultCode; nextDeadline is filled if non-NULL.
int flclashtier_zt_process_wire_packet(const struct sockaddr_storage* remoteAddr,
                                       const void* data, unsigned int len,
                                       int64_t now, int64_t* nextDeadline);

// Drive ZT_Node_processBackgroundTasks (timeouts/retries/path probes).
int flclashtier_zt_process_background_tasks(int64_t now, int64_t* nextDeadline);

// Join / leave a ZeroTier network.
int flclashtier_zt_join(uint64_t nwid);
int flclashtier_zt_leave(uint64_t nwid);

// ---------------------------------------------------------------------------
// Frame plane (M1)
// ---------------------------------------------------------------------------
#define FLCLASHTIER_ZT_FRAME_MAX 4096
#define FLCLASHTIER_ZT_FRAME_QUEUE 512

typedef struct {
    uint64_t nwid;
    uint64_t srcMac;
    uint64_t dstMac;
    uint16_t etherType;
    uint16_t vlanId;
    uint32_t len;
    uint8_t  data[FLCLASHTIER_ZT_FRAME_MAX];
} flclashtier_zt_frame;

// Pull the oldest received virtual frame. Returns 1 if a frame was copied,
// 0 if the queue is empty. Frames are dropped (oldest first) when the queue
// is full; see flclashtier_zt_frame_dropped().
int flclashtier_zt_frame_pull(flclashtier_zt_frame* out);

// Physical wire send statistics: total sendto() calls that succeeded, and the
// failures broken down by errno class. Without these the physical UDP send
// path is a black box (a full socket returns EAGAIN/ENOBUFS and the packet is
// silently gone).
// Capacity of the C-side received-frame ring queue (compile-time constant made
// visible to Go so tests and status can assert it).
int flclashtier_zt_frame_queue_capacity(void);

// sendto() errno histogram (index = errno, last slot = overflow).
void flclashtier_zt_send_errno_stats(uint64_t* out, int slots);
void flclashtier_zt_send_family_stats(uint64_t* v4ok, uint64_t* v4err,
                                      uint64_t* v6ok, uint64_t* v6err);
void flclashtier_zt_set_socket_fd6(int fd);
int flclashtier_zt_socket_fd6(void);
int flclashtier_zt_last_send_errno(void);

void flclashtier_zt_wire_send_stats(uint64_t* ok, uint64_t* eagain,
                                    uint64_t* enobufs, uint64_t* other);
// Bytes successfully handed to sendto() by the ZT wire layer (used by the
// network page RX/TX rates; proxy traffic never enters it).
void flclashtier_zt_wire_tx_bytes(uint64_t* out);
// Number of frames currently waiting in the RX queue.
int flclashtier_zt_frame_pending(void);
// Total frames dropped because the RX queue was full.
uint64_t flclashtier_zt_frame_dropped(void);

// Send a virtual network frame (wraps ZT_Node_processVirtualNetworkFrame).
// frameData is copied by the core during the call (transient Go pointer OK).
int flclashtier_zt_send_frame(uint64_t nwid, uint64_t srcMac, uint64_t dstMac,
                              uint16_t etherType, uint16_t vlanId,
                              const void* data, unsigned int len,
                              int64_t* nextDeadline);

// Multicast subscription (wraps ZT_Node_multicastSubscribe/Unsubscribe).
// adi is the multicast ADI. For IPv4 ARP resolution groups pass the queried
// IPv4 address as a big-endian uint32 (ZeroTier derives the group that way);
// for everything else pass 0.
int flclashtier_zt_multicast_subscribe(uint64_t nwid, uint64_t multicastGroup, uint32_t adi);
int flclashtier_zt_multicast_unsubscribe(uint64_t nwid, uint64_t multicastGroup, uint32_t adi);

// ---------------------------------------------------------------------------
// Peer plane (网络页「对端连接」)
// ---------------------------------------------------------------------------
// Point-in-time snapshot of ZT_Node_peers(), deep-copied into fixed-size C
// memory (no Go pointers, no pointers into the core's result buffer).
//
// ⚠️ Raw evidence only — NO direct/relay verdict:
//   * trustedPathId in the core's own ZT_PeerPhysicalPath is the LOCAL
//     trusted-path configuration for that endpoint (Node.cpp:
//     getOutboundPathTrust), it does not mark relayed paths.
//   * The core's own CLI prints RELAY only when its TCP fallback tunnel is up,
//     or as a fallback when no path is "preferred" (one.cpp) — and
//     "preferred" merely means the path is younger than
//     ZT_PEER_PATH_EXPIRATION, not that it is delivering traffic.
//   Also note: Node::peers() only copies paths passing Path::valid(), so
//   `expired` is always 0 here and expired paths never appear at all.
#define FLCLASHTIER_ZT_MAX_PEERS 64
// Per-peer path detail cap. ZT_MAX_PEER_NETWORK_PATHS is 64 and
// FLCLASHTIER_ZT_MAX_PEERS is 64, so a full expansion would be 4096 rows per
// snapshot. We export at most 8 rows per peer and report the rest in
// pathsOmitted (never silently dropped).
#define FLCLASHTIER_ZT_MAX_PATHS_PER_PEER 8

// One physical path as the core reports it. Raw evidence only:
// - lastSendMs is written by BOTH real sends and the 14 s heartbeat / reprobe
//   timer (Peer::doPingAndKeepalive -> Path::sent), so it is NOT proof that a
//   data frame went out on this path.
// - lastReceiveMs is refreshed only for hop==0 (direct) packets; a relayed
//   frame does not update it (Peer::received, Peer.cpp).
// - expired is always 0 here: Node::peers() drops paths failing Path::valid().
typedef struct {
    char     addr[64];       // remote IP as text ("?" if unprintable)
    uint16_t port;           // remote port, host order
    uint8_t  family;         // 4 / 6 / 0 (unknown)
    uint8_t  scope;          // ZT_InetAddressScope
    uint8_t  preferred;      // 1 = the core would currently pick this path
    uint8_t  pad_[3];
    uint64_t localSocket;    // core's PhySocket id (same value as ZT_PeerPhysicalPath.localSocket)
    uint32_t localPort;
    uint32_t pad2_;
    uint64_t lastSendMs;     // 0 = never
    uint64_t lastReceiveMs;  // 0 = never
} flclashtier_zt_path;

typedef struct {
    uint64_t address;        // 40-bit node address
    int32_t  latencyMs;      // -1 = unknown
    int32_t  versionMajor;   // -1 = unknown
    int32_t  versionMinor;
    int32_t  versionRev;
    int32_t  role;           // ZT_PeerRole (0 LEAF / 1 MOON / 2 PLANET)
    uint32_t pathCount;      // non-expired paths the core reports
    uint32_t preferredPaths; // subset the core would currently send on
    uint32_t pathsWithRx;    // subset that received at least one packet
    uint64_t lastReceiveMs;  // newest path lastReceive (0 = never)
    uint64_t lastSendMs;     // newest path lastSend (0 = never)
    uint32_t pathDetailCount; // rows written to pathDetail[] (<= cap)
    uint32_t pathsOmitted;    // pathCount - pathDetailCount (never silently dropped)
    flclashtier_zt_path pathDetail[FLCLASHTIER_ZT_MAX_PATHS_PER_PEER];
} flclashtier_zt_peer;

typedef struct {
    int32_t ok;              // 1 = query ran, 0 = no live node / core returned NULL
    int32_t count;           // peers written (<= FLCLASHTIER_ZT_MAX_PEERS)
    int32_t truncated;       // 1 = the core reported more peers than we copied
    int32_t peerCount;       // real core count when truncated (0 otherwise)
    flclashtier_zt_peer peers[FLCLASHTIER_ZT_MAX_PEERS];
} flclashtier_zt_peer_list;

// Snapshot the peer list. Serialized on the same node mutex as every other
// ZT_Node_* entry point, so it can never race node_delete. Returns 1 when the
// query ran (count may be 0), 0 when there is no node or the core returned
// NULL. `out` is always zeroed first.
int flclashtier_zt_peers_export(flclashtier_zt_peer_list* out);

// Read-only core counter export (9.2). Writes min(n, 18) values and returns
// how many were written. Field order and counting positions are documented in
// kb/projects/flclashtier/metrics-export-semantics.md; index order is ABI
// (append only). Values are cumulative for the process lifetime: an engine
// rebuild (ZT_Node_delete/new) does NOT reset them.
int flclashtier_zt_metrics(uint64_t* out, int n);

// ---------------------------------------------------------------------------
// sendto 失败事实（给 Go 侧日志管线）。
//
// 只记录**硬失败**（ENETUNREACH / EHOSTUNREACH / EPERM / EAFNOSUPPORT /
// EBADF）—— 缓冲/拥塞类（EAGAIN / ENOBUFS）由 errno histogram 承担；如果它们
// 也进这个环，一次拥塞就会把真正关键的那几条冲掉。
//
// 写端（ZT 线程内）只做原子自增 + 定长拷贝：不加锁、不调用 Go、不分配。
// 读端由 Go 侧的 200 ms 轮询一次取走；**不在这条路径上做任何判断**。
//
// 256 槽（2026-12-12）：32 槽在故障爆发时就地滚掉，读端 200 ms 一次只能取到
// 最后几条；扩容后同样的间隔能抱住一整秒的爆发。环里被覆盖的条数仍计入
// `missed`（不静默），并由 D1 摘要一起落盘。
#define FLCLASHTIER_ZT_SENDERR_SLOTS 256

typedef struct {
    uint64_t seq;       // 1 起单调递增（读端用它判断有没有被覆盖）
    uint32_t fd;
    int32_t  err;
    uint16_t port;      // 目的端口（主机序）
    uint8_t  family;    // AF_INET / AF_INET6 / 0
    uint8_t  pad_;
    uint8_t  addr[16];  // 目的地址原始字节（4 或 16 字节）
} flclashtier_zt_senderr;

// 记录一次 sendto 失败（供 wirePacketSendFunction 与测试直接调用）。
void flclashtier_zt_senderr_note(int fd, int err, const struct sockaddr_storage* ra);

// 同上，但目的地址用 4 字节网络序整数传入（Go 侧/测试用，避免在 Go 里拼 struct）。
void flclashtier_zt_senderr_note4(int fd, int err, uint32_t addr_be, uint16_t port);

// 取走 seq > *lastSeq 的条目，最多 max 条；返回写入条数，*lastSeq 前移到已消费位置。
// 被覆盖而丢失的条数累加到 *missed（不静默丢）。
int flclashtier_zt_senderr_drain(uint64_t* lastSeq, flclashtier_zt_senderr* out,
                                 int max, uint64_t* missed);

#ifdef __cplusplus
}
#endif
