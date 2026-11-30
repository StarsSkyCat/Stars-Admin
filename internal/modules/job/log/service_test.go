package log

import (
	"sync"
	"testing"
	"time"

	"github.com/StarsSkyCat/Stars-Admin/internal/core/scheduler"
	"go.uber.org/zap"
)

func TestJobLogFullQueueIsObservableAndNonBlocking(t *testing.T) {
	s := &Service{queue: make(chan scheduler.Event, 1), log: zap.NewNop()}
	s.Submit(scheduler.Event{})
	var wg sync.WaitGroup
	start := time.Now()
	for range 10 {
		wg.Go(func() {
			for range 1000 {
				s.Submit(scheduler.Event{})
			}
		})
	}
	wg.Wait()
	if time.Since(start) > time.Second || s.Dropped() != 10000 {
		t.Fatal("满队列阻塞或丢弃计数错误")
	}
}

func TestTaskLogPublicError(t *testing.T) {
	for _, test := range []struct {
		status                int
		stored, code, message string
	}{
		{1, "", "", ""},
		{2, "任务已取消", "canceled", "Task canceled"},
		{2, "timeout", "timeout", "Task timed out"},
		{2, "门禁占用，已跳过", "skipped", "Task skipped because an execution is already in progress"},
		{2, "任务发生 panic", "panic", "Task failed unexpectedly"},
		{2, "secret", "failed", "Task execution failed"},
	} {
		code, message := taskError(test.status, test.stored)
		if code != test.code || message != test.message {
			t.Fatalf("任务结果不正确：%q %q", code, message)
		}
	}
}
