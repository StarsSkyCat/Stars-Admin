package response

import (
	"encoding/json/v2"
	"errors"
	"fmt"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestWrappedErrorsAndUnknownFailure(t *testing.T) {
	for _, test := range []struct {
		err          error
		status, code int
		message      string
	}{
		{fmt.Errorf("内部上下文: %w", ErrInvalidParam), 400, 1000, "Invalid request parameters"},
		{ErrNotFound, 404, 1001, "Resource not found"},
		{ErrDuplicateSubmit, 409, 1002, "Duplicate submission"},
		{errors.Join(errors.New("连接信息不能外泄"), ErrConflict), 409, 1003, "Resource conflict"},
		{ErrRateLimited, 429, 1004, "Too many requests"},
		{ErrForbidden, 403, 1005, "Access denied"},
		{ErrMethod, 405, 1006, "Method not allowed"},
		{errors.New("password=secret SQL SELECT"), 500, 1500, "Internal server error"},
		{&BizError{Code: 9000, message: "SQL"}, 500, 1500, "Internal server error"},
		{&BizError{Code: 2002, message: "secret"}, 401, 2002, "Incorrect username or password"},
		{ErrUnavailable, 503, 1501, "Service temporarily unavailable"},
		{ErrUnauthenticated, 401, 2000, "Sign-in required"},
		{ErrTokenExpired, 401, 2001, "Access token expired"},
		{ErrCredentials, 401, 2002, "Incorrect username or password"},
		{ErrAccountLocked, 403, 2003, "Account temporarily locked"},
		{ErrPermission, 403, 2004, "Insufficient permissions"},
		{ErrCaptcha, 400, 2005, "Incorrect or expired verification code"},
		{ErrAccountDisabled, 403, 2006, "Account or role disabled"},
		{ErrRefresh, 401, 2007, "Invalid refresh token"},
		{ErrPasswordChange, 403, 2008, "Password change required"},
	} {
		w := httptest.NewRecorder()
		c, _ := gin.CreateTestContext(w)
		Fail(c, test.err)
		var body Body[any]
		if err := json.Unmarshal(w.Body.Bytes(), &body); err != nil {
			t.Fatal(err)
		}
		if w.Code != test.status || body.Code != test.code || body.Msg != test.message || body.Data != nil || !c.IsAborted() {
			t.Fatalf("错误映射不正确：%d/%+v", w.Code, body)
		}
		if strings.Contains(w.Body.String(), "secret") || strings.Contains(w.Body.String(), "SQL") {
			t.Fatal("内部错误外泄")
		}
	}
}

func TestEmptyPageAndMarshalFailure(t *testing.T) {
	w := httptest.NewRecorder()
	c, _ := gin.CreateTestContext(w)
	OK(c, Page[int]{Page: 1, PageSize: 20})
	if !strings.Contains(w.Body.String(), `"list":[]`) {
		t.Fatal("空列表必须为数组")
	}
	w = httptest.NewRecorder()
	c, _ = gin.CreateTestContext(w)
	OK(c, make(chan int))
	if w.Code != 500 || !strings.Contains(w.Body.String(), `"code":1500,"msg":"Internal server error","data":null`) || c.GetInt("responseCode") != 1500 {
		t.Fatal("序列化失败必须返回统一错误")
	}
}

func TestPaginationAndSortWhitelist(t *testing.T) {
	q := PageQuery{}
	if err := q.Normalize(); err != nil || q.Page != 1 || q.PageSize != 20 {
		t.Fatal("分页默认值错误")
	}
	for _, q := range []PageQuery{{Page: -1}, {PageSize: 101}, {PageSize: -1}} {
		if q.Normalize() == nil {
			t.Fatal("分页越界未拒绝")
		}
	}
	for _, input := range []string{"id; DROP TABLE sys_user", "password desc", "id sideways"} {
		if _, _, err := (PageQuery{OrderBy: input}).Sort(map[string]string{"id": "sys_user.id"}); err == nil {
			t.Fatal("非法排序未拒绝")
		}
	}
	column, desc, err := (PageQuery{OrderBy: "id DESC"}).Sort(map[string]string{"id": "sys_user.id"})
	if err != nil || column != "sys_user.id" || !desc {
		t.Fatal("合法排序映射错误")
	}
}
