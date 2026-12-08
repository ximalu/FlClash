package logarchive

// Sync 把当前分卷刷到磁盘。
//
// 为什么单独一个方法：Close 在 POSIX 上只保证数据进页缓存，断电时仍可能丢尾部。
// 日志管线在 VPN 停止时会先 Sync 再 Close —— 那一刻丢的不是“日志”，是事故最后
// 几秒的证据。
func (s *FileSink) Sync() error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.f == nil {
		return nil
	}
	return s.f.Sync()
}
