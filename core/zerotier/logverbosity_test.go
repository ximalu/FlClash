package zerotier

import "testing"

func TestLogVerbosityDefaultsAndClamps(t *testing.T) {
	t.Cleanup(func() { SetLogVerbosity(LogVerbosityBrief) })
	SetLogVerbosity("")
	if got := LogVerbosity(); got != LogVerbosityBrief {
		t.Fatalf("default = %q, want brief", got)
	}
	if LogDetailEnabled() {
		t.Fatal("detail enabled by default")
	}
	if got := SetLogVerbosity("nonsense"); got != LogVerbosityBrief {
		t.Fatalf("clamp = %q, want brief", got)
	}
	if got := SetLogVerbosity(LogVerbosityDetail); got != LogVerbosityDetail {
		t.Fatalf("set detail = %q", got)
	}
	if !LogDetailEnabled() || LogVerbosity() != LogVerbosityDetail {
		t.Fatal("detail not visible in getter")
	}
	if got := SetLogVerbosity(LogVerbosityBrief); got != LogVerbosityBrief || LogDetailEnabled() {
		t.Fatalf("back to brief failed: %q", got)
	}
}
