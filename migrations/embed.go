// Package migrations 内嵌版本迁移，使 CLI 不依赖工作目录中的 SQL 文件。
package migrations

import (
	"bytes"
	"embed"
	"errors"
	"fmt"
	"maps"
	"slices"
	"strings"
	"sync"

	"github.com/golang-migrate/migrate/v4/source"
	bindata "github.com/golang-migrate/migrate/v4/source/go_bindata"
)

// files 同时包含单文件基线和后续成对的升降级脚本。
//
//go:embed *.sql
var files embed.FS

type migrationScripts struct {
	assets *bindata.AssetSource
	latest uint
}

var embeddedScripts = sync.OnceValues(loadScripts)

// LatestVersion 返回内嵌升级脚本的最高版本。
func LatestVersion() (uint, error) {
	scripts, err := embeddedScripts()
	return scripts.latest, err
}

// NewSource 为迁移管理器创建内嵌 SQL 源。
func NewSource() (source.Driver, error) {
	scripts, err := embeddedScripts()
	if err != nil {
		return nil, err
	}
	return bindata.WithInstance(scripts.assets)
}

func loadScripts() (migrationScripts, error) {
	entries, err := files.ReadDir(".")
	if err != nil {
		return migrationScripts{}, err
	}
	scripts := make(map[string][]byte, len(entries)*2)
	var latest uint
	for _, entry := range entries {
		name := entry.Name()
		body, err := files.ReadFile(name)
		if err != nil {
			return migrationScripts{}, err
		}
		steps := map[string][]byte{name: body}
		if !strings.HasSuffix(name, ".up.sql") && !strings.HasSuffix(name, ".down.sql") {
			// 回退段放在 SQL 注释内，避免直接查看或执行升级脚本时触发回退。
			up, rollback, found := bytes.Cut(body, []byte("/* +migrate Down\n"))
			down, closed := bytes.CutSuffix(rollback, []byte("*/\n"))
			if !found || !closed || len(up) == 0 || len(down) == 0 {
				return migrationScripts{}, fmt.Errorf("迁移 %s 缺少完整的升级或回退段", name)
			}
			base := strings.TrimSuffix(name, ".sql")
			steps = map[string][]byte{base + ".up.sql": up, base + ".down.sql": down}
		}
		for step, sql := range steps {
			migration, err := source.DefaultParse(step)
			if err != nil {
				return migrationScripts{}, fmt.Errorf("迁移文件名无效 %s: %w", step, err)
			}
			if _, exists := scripts[step]; exists {
				return migrationScripts{}, fmt.Errorf("迁移文件重复 %s", step)
			}
			scripts[step] = sql
			if migration.Direction == source.Up {
				latest = max(latest, migration.Version)
			}
		}
	}
	if latest == 0 {
		return migrationScripts{}, errors.New("没有可执行的正式迁移")
	}
	assets := bindata.Resource(slices.Sorted(maps.Keys(scripts)), func(name string) ([]byte, error) {
		return scripts[name], nil
	})
	return migrationScripts{assets: assets, latest: latest}, nil
}
