//go:build linux && !android && cgo

// ztrace 是台账 #80（R-1：RestartNode 与并发 StartEngine）的**回归验证工具**。
//
// 用法（i3，不需要真机）：
//
//	go build -tags cgo -o /tmp/ztrace ./core/ztrace
//	/tmp/ztrace -mode wait -rounds 10      # 高频并发 StartEngine + 循环 RestartNode
//	/tmp/ztrace -mode stopped -rounds 10   # 只在 state==STOPPED 时调 StartEngine
//
// 期望（修复后）：hits=0、probes>0；修复前：要么 probes=0（永久阻塞），
// 要么 hits>0 且返回的指针与 e1 不同（第二个 Engine 抢槽）。
package main

import (
	"flag"
	"fmt"
	"os"
	"runtime"
	"sync"
	"sync/atomic"
	"time"

	"core/zerotier"
)

func main() {
	p1 := flag.Int("p1", 19993, "engine1 port")
	p2 := flag.Int("p2", 19994, "engine2 port")
	home := flag.String("home", "/tmp/zt-race", "home dir")
	rounds := flag.Int("rounds", 10, "restart rounds")
	mode := flag.String("mode", "wait", "wait|stopped")
	flag.Parse()
	_ = os.MkdirAll(*home, 0o700)

	e1, err := zerotier.StartEngine(zerotier.Config{NetworkID: "b6079f73c6c0eb31", Port: *p1}, nil, *home)
	if err != nil {
		fmt.Println("e1 start:", err)
		os.Exit(1)
	}
	fmt.Printf("e1=%p state=%s mode=%s\n", e1, zerotier.GetRuntimeStatus().State, *mode)

	var running atomic.Bool
	running.Store(true)
	var hits, probes, stopSeen atomic.Int64
	var once sync.Once

	go func() {
		for running.Load() {
			if *mode == "stopped" {
				if zerotier.GetRuntimeStatus().State != "STOPPED" {
					time.Sleep(50 * time.Microsecond)
					continue
				}
				stopSeen.Add(1)
			}
			e, err := zerotier.StartEngine(zerotier.Config{NetworkID: "b6079f73c6c0eb31", Port: *p2}, nil, *home)
			probes.Add(1)
			if e != nil && e != e1 {
				hits.Add(1)
				once.Do(func() {
					fmt.Printf("FIRST HIT concurrent engine=%p (e1=%p) err=%v state=%s\n", e, e1, err, zerotier.GetRuntimeStatus().State)
				})
			}
			time.Sleep(50 * time.Microsecond)
		}
	}()

	for i := 0; i < *rounds; i++ {
		rerr := e1.RestartNode("ztrace")
		fmt.Printf("round %d restart err=%v state=%s\n", i, rerr, zerotier.GetRuntimeStatus().State)
		time.Sleep(80 * time.Millisecond)
	}
	running.Store(false)
	time.Sleep(500 * time.Millisecond)

	st := zerotier.GetRuntimeStatus()
	fmt.Printf("RESULT mode=%s hits=%d probes=%d stopSeen=%d goroutines=%d final=%s node=%s\n",
		*mode, hits.Load(), probes.Load(), stopSeen.Load(), runtime.NumGoroutine(), st.State, st.NodeAddress)
	if probes.Load() == 0 {
		buf := make([]byte, 1<<16)
		n := runtime.Stack(buf, true)
		fmt.Println("---- goroutine dump ----")
		fmt.Println(string(buf[:n]))
	}
	e1.Stop()
}
