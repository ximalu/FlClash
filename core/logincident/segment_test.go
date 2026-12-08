package logincident

import (
	"testing"
	"time"
)

func TestSegmentName(t *testing.T) {
	day := time.Date(2026, 12, 8, 0, 0, 0, 0, time.UTC)
	if got, want := SegmentName(day, 1, 3), "2026-12-08-001-003.log"; got != want {
		t.Fatalf("SegmentName = %q, want %q", got, want)
	}
	if got, want := SegmentPath("/home/x/logs/incidents", day, 12, 345), "/home/x/logs/incidents/2026-12-08-012-345.log"; got != want {
		t.Fatalf("SegmentPath = %q, want %q", got, want)
	}
}
