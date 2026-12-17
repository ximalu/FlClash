package tun

import (
	"os"
	"time"

	"golang.org/x/sys/unix"
)

// wrapPollableFile 把裸 fd 包成 *os.File，并在 fd 支持 epoll 时让它「可唤醒」：
// 先把 fd 置 O_NONBLOCK 再 os.NewFile，Go 的 runtime poller 接管后，另一个
// goroutine 调 SetReadDeadline / Close 就能把阻塞在 Read 上的 loop 叫醒。
//
// 为什么需要（2026-12-17 在 Go 1.26 / Linux 上实测）：
//   - os.NewFile 包住「阻塞态」的 fd（TUN fd / socketpair）后，对端 close 或
//     本端 os.File.Close 都不能唤醒已经阻塞的 Read（读永久挂着）。旧代码只能
//     靠「读写自己报错」进 shutdown，外部停 VPN 时根本没有入口能把 loop 叫停。
//   - 先 SetNonblock(fd, true) 再 os.NewFile：SetReadDeadline 可用、Close 能把
//     Read 唤醒（"file already closed"）。
//   - 若 fd 注册不进 epoll（普通文件等），os 包按阻塞语义回退；此时把
//     O_NONBLOCK 恢复原样，避免停在「os.File 认为阻塞、fd 实际 EAGAIN」的坏态。
//
// 返回值 pollable=true 表示调用方可以用 SetReadDeadline 唤醒该文件的 Read。
func wrapPollableFile(fd int, name string) (*os.File, bool) {
	if err := unix.SetNonblock(fd, true); err == nil {
		f := os.NewFile(uintptr(fd), name)
		if f != nil {
			if f.SetReadDeadline(time.Time{}) == nil {
				return f, true
			}
			// epoll 注册失败：os 包按阻塞文件对待，恢复 fd 的阻塞模式。
			_ = unix.SetNonblock(fd, false)
			return f, false
		}
	}
	return os.NewFile(uintptr(fd), name), false
}
