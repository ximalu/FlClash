package tun

import (
	"errors"
	"os"
	"path/filepath"
	"testing"
	"time"

	"golang.org/x/sys/unix"
)

// 唤醒能力是 stop 的前提：阻塞中的 Read 必须能被 SetReadDeadline 叫醒。
func TestWrapPollableFileDeadlineWakesBlockedRead(t *testing.T) {
	fds, err := unix.Socketpair(unix.AF_UNIX, unix.SOCK_DGRAM|unix.SOCK_CLOEXEC, 0)
	if err != nil {
		t.Fatalf("socketpair: %v", err)
	}
	defer unix.Close(fds[1])
	f, pollable := wrapPollableFile(fds[0], "test-sock")
	if !pollable {
		t.Fatal("AF_UNIX socketpair fd must be pollable")
	}
	defer f.Close()

	done := make(chan error, 1)
	go func() {
		buf := make([]byte, 16)
		_, err := f.Read(buf)
		done <- err
	}()
	time.Sleep(50 * time.Millisecond)
	if err := f.SetReadDeadline(time.Now()); err != nil {
		t.Fatalf("SetReadDeadline: %v", err)
	}
	select {
	case err := <-done:
		if !errors.Is(err, os.ErrDeadlineExceeded) {
			t.Fatalf("blocked Read woke with %v, want deadline exceeded", err)
		}
	case <-time.After(time.Second):
		t.Fatal("blocked Read was not woken by SetReadDeadline")
	}
}

// 非 pollable fd（普通文件）必须退回阻塞语义且仍能正常读；不能停在
// 「os.File 以为是阻塞、fd 却是 O_NONBLOCK」的坏状态。
func TestWrapPollableFileFallsBackForRegularFile(t *testing.T) {
	path := filepath.Join(t.TempDir(), "reg")
	if err := os.WriteFile(path, []byte("hi"), 0o600); err != nil {
		t.Fatal(err)
	}
	fd, err := unix.Open(path, unix.O_RDWR|unix.O_CLOEXEC, 0)
	if err != nil {
		t.Fatal(err)
	}
	wrapped, pollable := wrapPollableFile(fd, "reg")
	if pollable {
		t.Fatal("regular file must not be reported pollable")
	}
	buf := make([]byte, 8)
	n, err := wrapped.Read(buf)
	if err != nil || string(buf[:n]) != "hi" {
		t.Fatalf("read after fallback: n=%d err=%v", n, err)
	}
	if err := wrapped.Close(); err != nil {
		t.Fatalf("close: %v", err)
	}
}
