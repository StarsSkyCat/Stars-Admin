package main

import (
	"encoding/json/v2"
	"errors"
)

func (c client) runningTask(access string) error {
	out, err := c.request("POST", "/api/job/tasks", map[string]any{"name": "shutdown-smoke", "cron": "0 0 0 1 1 *", "target": "demoTask", "params": `{"message":"smoke-secret-not-for-logs","delayMs":60000}`}, access, 200, 0)
	if err != nil {
		return err
	}
	var task struct {
		ID     string `json:"id"`
		Status int    `json:"status"`
	}
	if err := json.Unmarshal(out.Data, &task); err != nil || task.ID == "" || task.Status != 2 {
		return errors.New("生产任务未默认暂停")
	}
	out, err = c.request("POST", "/api/job/tasks/"+task.ID+"/run", nil, access, 200, 0)
	if err != nil {
		return err
	}
	var run struct {
		State string `json:"state"`
	}
	if err := json.Unmarshal(out.Data, &run); err != nil || run.State != "queued" {
		return errors.New("生产任务未投递")
	}
	return nil
}
