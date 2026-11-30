// Package response 定义统一的 JSON 响应、错误码与分页结构。
package response

import (
	"encoding/json/v2"
	"errors"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"
)

// Body 是所有 JSON API 的统一响应体。
type Body[T any] struct {
	Code int    `json:"code" example:"0"`
	Msg  string `json:"msg" example:"ok"`
	Data T      `json:"data"`
}

// Status 是存活、就绪和连通检查的公开响应数据。
type Status struct {
	Status string `json:"status" example:"ok"`
}

// Page 是分页响应，空列表编码为数组。
type Page[T any] struct {
	List     []T   `json:"list"`
	Total    int64 `json:"total"`
	Page     int   `json:"page"`
	PageSize int   `json:"pageSize"`
}

// BizError 只携带允许公开的业务文案，不包含内部原因。
type BizError struct {
	Code    int
	status  int
	message string
}

func (e *BizError) Error() string { return e.message }

var (
	ErrInvalidParam    = &BizError{1000, http.StatusBadRequest, "Invalid request parameters"}
	ErrNotFound        = &BizError{1001, http.StatusNotFound, "Resource not found"}
	ErrDuplicateSubmit = &BizError{1002, http.StatusConflict, "Duplicate submission"}
	ErrConflict        = &BizError{1003, http.StatusConflict, "Resource conflict"}
	ErrRateLimited     = &BizError{1004, http.StatusTooManyRequests, "Too many requests"}
	ErrForbidden       = &BizError{1005, http.StatusForbidden, "Access denied"}
	ErrMethod          = &BizError{1006, http.StatusMethodNotAllowed, "Method not allowed"}
	ErrInternal        = &BizError{1500, http.StatusInternalServerError, "Internal server error"}
	ErrUnavailable     = &BizError{1501, http.StatusServiceUnavailable, "Service temporarily unavailable"}
	ErrUnauthenticated = &BizError{2000, http.StatusUnauthorized, "Sign-in required"}
	ErrTokenExpired    = &BizError{2001, http.StatusUnauthorized, "Access token expired"}
	ErrCredentials     = &BizError{2002, http.StatusUnauthorized, "Incorrect username or password"}
	ErrAccountLocked   = &BizError{2003, http.StatusForbidden, "Account temporarily locked"}
	ErrPermission      = &BizError{2004, http.StatusForbidden, "Insufficient permissions"}
	ErrCaptcha         = &BizError{2005, http.StatusBadRequest, "Incorrect or expired verification code"}
	ErrAccountDisabled = &BizError{2006, http.StatusForbidden, "Account or role disabled"}
	ErrRefresh         = &BizError{2007, http.StatusUnauthorized, "Invalid refresh token"}
	ErrPasswordChange  = &BizError{2008, http.StatusForbidden, "Password change required"}
)

var publicErrors = map[int]*BizError{
	ErrInvalidParam.Code: ErrInvalidParam, ErrNotFound.Code: ErrNotFound,
	ErrDuplicateSubmit.Code: ErrDuplicateSubmit, ErrConflict.Code: ErrConflict, ErrRateLimited.Code: ErrRateLimited,
	ErrForbidden.Code: ErrForbidden, ErrMethod.Code: ErrMethod,
	ErrInternal.Code: ErrInternal, ErrUnavailable.Code: ErrUnavailable,
	ErrUnauthenticated.Code: ErrUnauthenticated, ErrTokenExpired.Code: ErrTokenExpired, ErrCredentials.Code: ErrCredentials,
	ErrAccountLocked.Code: ErrAccountLocked, ErrPermission.Code: ErrPermission, ErrCaptcha.Code: ErrCaptcha,
	ErrAccountDisabled.Code: ErrAccountDisabled, ErrRefresh.Code: ErrRefresh, ErrPasswordChange.Code: ErrPasswordChange,
}

func publicError(err error) *BizError {
	if business, ok := errors.AsType[*BizError](err); ok && business != nil {
		if registered := publicErrors[business.Code]; registered != nil {
			return registered
		}
	}
	return ErrInternal
}

// ResultCode 返回可公开的结果码，nil 表示成功。
func ResultCode(err error) int {
	if err == nil {
		return 0
	}
	return publicError(err).Code
}

// ErrorMessage 返回指定错误码的英文说明，未知码返回空字符串。
func ErrorMessage(code int) string {
	if business := publicErrors[code]; business != nil {
		return business.message
	}
	return ""
}

// OK 通过统一出口编码成功响应。
func OK[T any](c *gin.Context, data T) {
	write(c, http.StatusOK, Body[T]{Code: 0, Msg: "ok", Data: data})
}

// Fail 识别包装后的业务错误，未知错误不透出内部细节。
func Fail(c *gin.Context, err error) {
	business := publicError(err)
	c.Abort()
	write(c, business.status, Body[any]{Code: business.Code, Msg: business.message, Data: nil})
}

func write[T any](c *gin.Context, status int, body Body[T]) {
	code, message := body.Code, body.Msg
	data, err := json.Marshal(body)
	if err != nil {
		status, code, message = ErrInternal.status, ErrInternal.Code, ErrInternal.message
		data, _ = json.Marshal(Body[any]{Code: code, Msg: message})
		c.Abort()
	}
	c.Set("responseCode", code)
	c.Set("responseMessage", message)
	c.Data(status, "application/json; charset=utf-8", data)
}

// PageQuery 对公共分页参数进行边界校验。
type PageQuery struct {
	Page     int    `form:"page"`
	PageSize int    `form:"pageSize"`
	OrderBy  string `form:"orderBy"`
}

// Normalize 应用默认值，拒绝负数与超出上限的请求。
func (q *PageQuery) Normalize() error {
	if q.Page == 0 {
		q.Page = 1
	}
	if q.PageSize == 0 {
		q.PageSize = 20
	}
	if q.Page < 1 || q.PageSize < 1 || q.PageSize > 100 || q.Page > 1_000_000_000 {
		return ErrInvalidParam
	}
	return nil
}

// Sort 将客户端排序项映射为服务器可信列名和方向。
func (q PageQuery) Sort(columns map[string]string) (column string, descending bool, err error) {
	if q.OrderBy == "" {
		return "", false, nil
	}
	parts := strings.Fields(q.OrderBy)
	if len(parts) < 1 || len(parts) > 2 {
		return "", false, ErrInvalidParam
	}
	column, ok := columns[parts[0]]
	if !ok {
		return "", false, ErrInvalidParam
	}
	if len(parts) == 2 {
		switch strings.ToLower(parts[1]) {
		case "asc":
		case "desc":
			descending = true
		default:
			return "", false, ErrInvalidParam
		}
	}
	return column, descending, nil
}
