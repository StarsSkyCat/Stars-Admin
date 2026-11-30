// Package audit 提供认证阶段的最小登录日志写入能力。
package audit

import (
	"context"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/StarsSkyCat/Stars-Admin/internal/core/model"
	"github.com/StarsSkyCat/Stars-Admin/internal/core/response"
	"gorm.io/gorm"
)

type loginLog struct {
	model.LogBase
	Username string
	IP       string
	Status   int
	Msg      string
	LoginAt  time.Time
}

func (loginLog) TableName() string { return "sys_login_log" }

type idSource interface{ Next() (int64, error) }

// Service 使用独立的事件字段白名单，不采集原始请求或令牌。
type Service struct {
	db       *gorm.DB
	ids      idSource
	repo     repository
	worker   *worker
	sessions Sessions
	users    Users
}

// New 创建登录日志业务。
func New(db *gorm.DB, ids idSource) *Service { return &Service{db: db, ids: ids, repo: repository{db}} }

// Login 持久化认证结果码，不接收客户端密码和令牌。
func (s *Service) Login(ctx context.Context, username, ip string, resultCode int) error {
	id, err := s.ids.Next()
	if err != nil {
		return err
	}
	status := 2
	if resultCode == 0 {
		status = 1
	} else if response.ErrorMessage(resultCode) == "" {
		resultCode = response.ErrInternal.Code
	}
	if !utf8.ValidString(username) {
		username = ""
	}
	if utf8.RuneCountInString(username) > 64 {
		username = string([]rune(username)[:64])
	}
	return s.repo.login(ctx, &loginLog{ID: model.ID(id), Username: username, IP: ip, Status: status, Msg: "code:" + strconv.Itoa(resultCode), LoginAt: time.Now().UTC()})
}

// 旧版日志仅有中文摘要，读取时按已知文案恢复错误码。
var legacyLoginCodes = map[string]int{
	"参数错误": 1000, "资源不存在": 1001, "重复提交": 1002,
	"资源状态或唯一性冲突": 1003, "请求过于频繁": 1004, "访问被拒绝": 1005,
	"请求方法不受支持": 1006, "服务内部错误": 1500, "服务暂不可用": 1501,
	"请先登录": 2000, "令牌已过期": 2001, "用户名或密码错误": 2002,
	"账号暂时锁定": 2003, "没有操作权限": 2004, "验证码错误或已过期": 2005,
	"账号或角色已停用": 2006, "刷新令牌失效": 2007, "首次登录或密码重置后须修改密码": 2008,
}

func (r loginLog) result() (int, string) {
	if r.Status == 1 {
		return 0, "Sign-in successful"
	}
	code := legacyLoginCodes[r.Msg]
	if encoded, ok := strings.CutPrefix(r.Msg, "code:"); ok {
		code, _ = strconv.Atoi(encoded)
	}
	if message := response.ErrorMessage(code); message != "" {
		return code, message
	}
	return response.ErrInternal.Code, "Sign-in failed"
}
