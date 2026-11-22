-- 累积基线包含原 000001 至 000005 的完整结构。

BEGIN;

-- 普通实体保留软删除后的业务唯一键，关联表解绑采用物理删除。
CREATE TABLE sys_dept (
    id bigint CONSTRAINT pk_dept PRIMARY KEY CONSTRAINT ck_dept_id CHECK (id > 0),
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500),
    parent_id bigint NOT NULL DEFAULT 0 CONSTRAINT ck_dept_parent CHECK (parent_id >= 0 AND parent_id <> id),
    ancestors varchar(500) NOT NULL DEFAULT '0', name varchar(64) NOT NULL,
    sort integer NOT NULL DEFAULT 0, leader varchar(64), phone varchar(20),
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_dept_status CHECK (status IN (1, 2))
);
CREATE INDEX idx_dept_parent_id ON sys_dept(parent_id);
CREATE INDEX idx_dept_deleted_at ON sys_dept(deleted_at);
COMMENT ON TABLE sys_dept IS '部门；根父级为 0，祖级路径不含自身';

CREATE TABLE sys_user (
    id bigint CONSTRAINT pk_user PRIMARY KEY CONSTRAINT ck_user_id CHECK (id > 0),
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500),
    username varchar(64) NOT NULL CONSTRAINT uk_user_username UNIQUE
        CONSTRAINT ck_user_username CHECK (username = lower(username) AND length(username) > 0),
    nickname varchar(64) NOT NULL, password varchar(100) NOT NULL,
    email varchar(128), phone varchar(20), avatar varchar(255),
    gender smallint NOT NULL DEFAULT 0 CONSTRAINT ck_user_gender CHECK (gender IN (0, 1, 2)),
    dept_id bigint CONSTRAINT fk_user_dept REFERENCES sys_dept(id) ON DELETE RESTRICT,
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_user_status CHECK (status IN (1, 2)),
    login_ip varchar(64), login_at timestamp, pwd_updated_at timestamp
);
CREATE INDEX idx_user_dept_id ON sys_user(dept_id);
CREATE INDEX idx_user_phone ON sys_user(phone);
CREATE INDEX idx_user_deleted_at ON sys_user(deleted_at);
COMMENT ON TABLE sys_user IS '用户；初始及重置密码的 pwd_updated_at 为空';

CREATE TABLE sys_role (
    id bigint CONSTRAINT pk_role PRIMARY KEY CONSTRAINT ck_role_id CHECK (id > 0),
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500), name varchar(64) NOT NULL,
    code varchar(64) NOT NULL CONSTRAINT uk_role_code UNIQUE
        CONSTRAINT ck_role_code CHECK (code = lower(code) AND length(code) > 0),
    sort integer NOT NULL DEFAULT 0,
    data_scope smallint NOT NULL DEFAULT 5 CONSTRAINT ck_role_scope CHECK (data_scope BETWEEN 1 AND 5),
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_role_status CHECK (status IN (1, 2))
);
CREATE INDEX idx_role_deleted_at ON sys_role(deleted_at);
COMMENT ON TABLE sys_role IS '角色；数据范围 1全部 2自定义 3本部门 4本部门及以下 5本人';

CREATE TABLE sys_menu (
    id bigint CONSTRAINT pk_menu PRIMARY KEY CONSTRAINT ck_menu_id CHECK (id > 0),
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500),
    parent_id bigint NOT NULL DEFAULT 0 CONSTRAINT ck_menu_parent CHECK (parent_id >= 0 AND parent_id <> id),
    name varchar(64) NOT NULL,
    type smallint NOT NULL CONSTRAINT ck_menu_type CHECK (type IN (1, 2, 3)),
    path varchar(255), component varchar(255), perm varchar(128), icon varchar(64),
    sort integer NOT NULL DEFAULT 0,
    visible smallint NOT NULL DEFAULT 1 CONSTRAINT ck_menu_visible CHECK (visible IN (1, 2)),
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_menu_status CHECK (status IN (1, 2))
);
CREATE INDEX idx_menu_parent_id ON sys_menu(parent_id);
CREATE INDEX idx_menu_perm ON sys_menu(perm);
CREATE INDEX idx_menu_deleted_at ON sys_menu(deleted_at);
COMMENT ON TABLE sys_menu IS '目录、菜单与按钮；类型 1目录 2菜单 3按钮';

CREATE TABLE sys_post (
    id bigint CONSTRAINT pk_post PRIMARY KEY CONSTRAINT ck_post_id CHECK (id > 0),
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500),
    code varchar(64) NOT NULL CONSTRAINT uk_post_code UNIQUE
        CONSTRAINT ck_post_code CHECK (code = lower(code) AND length(code) > 0),
    name varchar(64) NOT NULL, sort integer NOT NULL DEFAULT 0,
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_post_status CHECK (status IN (1, 2))
);
CREATE INDEX idx_post_deleted_at ON sys_post(deleted_at);
COMMENT ON TABLE sys_post IS '岗位';

CREATE TABLE sys_user_role (
    id bigint CONSTRAINT pk_user_role PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    user_id bigint NOT NULL CONSTRAINT fk_user_role_user REFERENCES sys_user(id) ON DELETE RESTRICT,
    role_id bigint NOT NULL CONSTRAINT fk_user_role_role REFERENCES sys_role(id) ON DELETE RESTRICT,
    CONSTRAINT uk_user_role UNIQUE(user_id, role_id)
);
CREATE INDEX idx_user_role_role_id ON sys_user_role(role_id);

CREATE TABLE sys_user_post (
    id bigint CONSTRAINT pk_user_post PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    user_id bigint NOT NULL CONSTRAINT fk_user_post_user REFERENCES sys_user(id) ON DELETE RESTRICT,
    post_id bigint NOT NULL CONSTRAINT fk_user_post_post REFERENCES sys_post(id) ON DELETE RESTRICT,
    CONSTRAINT uk_user_post UNIQUE(user_id, post_id)
);
CREATE INDEX idx_user_post_post_id ON sys_user_post(post_id);

CREATE TABLE sys_role_menu (
    id bigint CONSTRAINT pk_role_menu PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    role_id bigint NOT NULL CONSTRAINT fk_role_menu_role REFERENCES sys_role(id) ON DELETE RESTRICT,
    menu_id bigint NOT NULL CONSTRAINT fk_role_menu_menu REFERENCES sys_menu(id) ON DELETE RESTRICT,
    CONSTRAINT uk_role_menu UNIQUE(role_id, menu_id)
);
CREATE INDEX idx_role_menu_menu_id ON sys_role_menu(menu_id);

CREATE TABLE sys_role_dept (
    id bigint CONSTRAINT pk_role_dept PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    role_id bigint NOT NULL CONSTRAINT fk_role_dept_role REFERENCES sys_role(id) ON DELETE RESTRICT,
    dept_id bigint NOT NULL CONSTRAINT fk_role_dept_dept REFERENCES sys_dept(id) ON DELETE RESTRICT,
    CONSTRAINT uk_role_dept UNIQUE(role_id, dept_id)
);
CREATE INDEX idx_role_dept_dept_id ON sys_role_dept(dept_id);

CREATE TABLE sys_dict_type (
    id bigint CONSTRAINT pk_dict_type PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500), name varchar(64) NOT NULL,
    type varchar(64) NOT NULL CONSTRAINT uk_dict_type_type UNIQUE
        CONSTRAINT ck_dict_type_type CHECK (type = lower(type) AND length(type) > 0),
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_dict_type_status CHECK (status IN (1, 2))
);
CREATE INDEX idx_dict_type_deleted_at ON sys_dict_type(deleted_at);

CREATE TABLE sys_dict_data (
    id bigint CONSTRAINT pk_dict_data PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500),
    dict_type varchar(64) NOT NULL CONSTRAINT fk_dict_data_type REFERENCES sys_dict_type(type) ON DELETE RESTRICT,
    label varchar(64) NOT NULL, value varchar(64) NOT NULL,
    sort integer NOT NULL DEFAULT 0, tag varchar(64), is_default boolean NOT NULL DEFAULT false,
    status smallint NOT NULL DEFAULT 1 CONSTRAINT ck_dict_data_status CHECK (status IN (1, 2)),
    CONSTRAINT uk_dict_data_type_value UNIQUE(dict_type, value)
);
CREATE INDEX idx_dict_data_deleted_at ON sys_dict_data(deleted_at);

CREATE TABLE sys_config (
    id bigint CONSTRAINT pk_config PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500), name varchar(64) NOT NULL,
    key varchar(128) NOT NULL CONSTRAINT uk_config_key UNIQUE,
    value text NOT NULL, is_system boolean NOT NULL DEFAULT false
);
CREATE INDEX idx_config_deleted_at ON sys_config(deleted_at);
COMMENT ON TABLE sys_config IS '普通业务参数；禁止存储密码、密钥和令牌';

CREATE TABLE sys_file (
    id bigint CONSTRAINT pk_file PRIMARY KEY,
    created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    updated_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    deleted_at timestamp, remark varchar(500),
    name varchar(255) NOT NULL, original_name varchar(255) NOT NULL, path varchar(500) NOT NULL,
    size bigint NOT NULL CONSTRAINT ck_file_size CHECK (size >= 0),
    mime varchar(128), storage varchar(32) NOT NULL DEFAULT 'local', hash varchar(64)
);
CREATE INDEX idx_file_owner_storage_hash ON sys_file(created_by, storage, hash);
CREATE INDEX idx_file_deleted_at ON sys_file(deleted_at);
COMMENT ON TABLE sys_file IS '文件；created_by 为所有者，存储相对路径不直接对外暴露';

-- 日志为只追加记录，不含实体软删除和更新公共字段。
CREATE TABLE sys_oper_log (
    id bigint CONSTRAINT pk_oper_log PRIMARY KEY,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    user_id bigint NOT NULL DEFAULT 0, username varchar(64) NOT NULL DEFAULT '',
    module varchar(64) NOT NULL, action varchar(128) NOT NULL, trace_id varchar(64),
    method varchar(16) NOT NULL, url varchar(500) NOT NULL, ip varchar(64),
    request text, response text,
    status smallint NOT NULL CONSTRAINT ck_oper_log_status CHECK (status IN (1, 2)),
    error_msg text, cost_ms integer NOT NULL CONSTRAINT ck_oper_log_cost CHECK (cost_ms >= 0),
    oper_at timestamp NOT NULL
);
CREATE INDEX idx_oper_log_oper_at ON sys_oper_log(oper_at);
CREATE INDEX idx_oper_log_user_id ON sys_oper_log(user_id);
CREATE INDEX idx_oper_log_trace_id ON sys_oper_log(trace_id);

CREATE TABLE sys_login_log (
    id bigint CONSTRAINT pk_login_log PRIMARY KEY,
    created_at timestamp NOT NULL DEFAULT (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'),
    username varchar(64) NOT NULL, ip varchar(64), location varchar(128),
    browser varchar(64), os varchar(64),
    status smallint NOT NULL CONSTRAINT ck_login_log_status CHECK (status IN (1, 2)),
    msg varchar(255), login_at timestamp NOT NULL
);
CREATE INDEX idx_login_log_username ON sys_login_log(username);
CREATE INDEX idx_login_log_login_at ON sys_login_log(login_at);


-- 持久会话版本防止 Redis 撤销失败或进程重启后旧令牌恢复。
ALTER TABLE sys_user ADD COLUMN auth_version bigint NOT NULL DEFAULT 1
    CONSTRAINT ck_user_auth_version CHECK (auth_version > 0);

-- 组件内部主键为 identity；业务关联始终是授权事实来源。
CREATE TABLE casbin_rule (
    id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    ptype varchar(100) NOT NULL,
    v0 varchar(255) NOT NULL DEFAULT '', v1 varchar(255) NOT NULL DEFAULT '',
    v2 varchar(255) NOT NULL DEFAULT '', v3 varchar(255) NOT NULL DEFAULT '',
    v4 varchar(255) NOT NULL DEFAULT '', v5 varchar(255) NOT NULL DEFAULT '',
    CONSTRAINT uk_casbin_rule UNIQUE(ptype, v0, v1, v2, v3, v4, v5),
    CONSTRAINT ck_casbin_ptype CHECK (ptype IN ('p', 'g'))
);

-- 文件去重仅约束同一所有者的有效记录，删除后允许重新上传。
CREATE UNIQUE INDEX uk_file_owner_storage_hash_active ON sys_file(created_by, storage, hash) WHERE deleted_at IS NULL AND hash IS NOT NULL;
-- 持久补偿任务在物理删除成功后移除，应用重启可继续处理。
CREATE TABLE sys_file_cleanup (
 id bigint CONSTRAINT pk_file_cleanup PRIMARY KEY,
 created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
 created_at timestamp NOT NULL, updated_at timestamp NOT NULL,
 path varchar(500) NOT NULL, storage varchar(32) NOT NULL DEFAULT 'local',
 attempts integer NOT NULL DEFAULT 0 CONSTRAINT ck_file_cleanup_attempts CHECK (attempts >= 0),
 next_attempt timestamp NOT NULL
);
CREATE INDEX idx_file_cleanup_next_attempt ON sys_file_cleanup(next_attempt);
-- 任务配置由应用注册函数白名单解释，不执行任意命令。
CREATE TABLE job_task (
 id bigint CONSTRAINT pk_job_task PRIMARY KEY,
 created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
 created_at timestamp NOT NULL, updated_at timestamp NOT NULL, deleted_at timestamp, remark varchar(500),
 name varchar(64) NOT NULL, task_group varchar(64) NOT NULL DEFAULT 'default',
 cron varchar(64) NOT NULL, target varchar(255) NOT NULL, params text,
 misfire_policy smallint NOT NULL DEFAULT 2 CONSTRAINT ck_job_task_misfire CHECK(misfire_policy IN (1,2)),
 concurrent boolean NOT NULL DEFAULT false,
 status smallint NOT NULL DEFAULT 2 CONSTRAINT ck_job_task_status CHECK(status IN (1,2))
);
CREATE INDEX idx_job_task_deleted_at ON job_task(deleted_at);
CREATE TABLE job_log (
 id bigint CONSTRAINT pk_job_log PRIMARY KEY, created_at timestamp NOT NULL,
 task_id bigint NOT NULL, name varchar(64) NOT NULL, task_group varchar(64) NOT NULL,
 target varchar(255) NOT NULL, params text NOT NULL,
 status smallint NOT NULL CONSTRAINT ck_job_log_status CHECK(status IN (1,2)),
 error_msg text NOT NULL DEFAULT '', cost_ms integer NOT NULL CONSTRAINT ck_job_log_cost CHECK(cost_ms>=0),
 started_at timestamp NOT NULL
);
CREATE INDEX idx_job_log_task_id ON job_log(task_id);
CREATE INDEX idx_job_log_started_at ON job_log(started_at);
CREATE TABLE gen_table (
 id bigint CONSTRAINT pk_gen_table PRIMARY KEY,
 created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
 created_at timestamp NOT NULL, updated_at timestamp NOT NULL, deleted_at timestamp, remark varchar(500),
 table_name varchar(128) NOT NULL CONSTRAINT uk_gen_table_name UNIQUE,
 table_comment varchar(255), module_name varchar(64) NOT NULL,
 feature_name varchar(64) NOT NULL, business_name varchar(64) NOT NULL,
 author varchar(64), gen_type varchar(16) NOT NULL DEFAULT 'zip' CONSTRAINT ck_gen_type CHECK(gen_type IN ('zip','local')),
 options text NOT NULL, synced_at timestamp
);
CREATE INDEX idx_gen_table_deleted_at ON gen_table(deleted_at);
CREATE TABLE gen_table_column (
 id bigint CONSTRAINT pk_gen_column PRIMARY KEY,
 created_by bigint NOT NULL DEFAULT 0, updated_by bigint NOT NULL DEFAULT 0,
 created_at timestamp NOT NULL, updated_at timestamp NOT NULL, deleted_at timestamp, remark varchar(500),
 table_id bigint NOT NULL CONSTRAINT fk_gen_column_table REFERENCES gen_table(id) ON DELETE RESTRICT,
 column_name varchar(128) NOT NULL, column_comment varchar(255), db_type varchar(128) NOT NULL,
 go_type varchar(64) NOT NULL, go_field varchar(64) NOT NULL, json_field varchar(64) NOT NULL,
 is_pk boolean NOT NULL, is_required boolean NOT NULL, is_insert boolean NOT NULL, is_edit boolean NOT NULL,
 is_list boolean NOT NULL, is_query boolean NOT NULL, is_nullable boolean NOT NULL,
 max_length integer, numeric_precision integer, numeric_scale integer, column_default text,
 query_type varchar(16) NOT NULL DEFAULT 'EQ' CONSTRAINT ck_gen_query_type CHECK(query_type IN ('EQ','NE','LIKE','BETWEEN')),
 html_type varchar(16) NOT NULL DEFAULT 'input', dict_type varchar(64), sort integer NOT NULL DEFAULT 0,
 change_kind varchar(16) NOT NULL DEFAULT 'same' CONSTRAINT ck_gen_change CHECK(change_kind IN ('same','added','removed','changed')),
 CONSTRAINT uk_gen_column UNIQUE(table_id,column_name)
);
CREATE INDEX idx_gen_column_table_id ON gen_table_column(table_id);
CREATE INDEX idx_gen_column_deleted_at ON gen_table_column(deleted_at);

COMMIT;
/* +migrate Down
-- 回退基线会删除全部业务表及其数据。

BEGIN;
DROP TABLE IF EXISTS gen_table_column;
DROP TABLE IF EXISTS gen_table;
DROP TABLE IF EXISTS job_log;
DROP TABLE IF EXISTS job_task;
DROP TABLE IF EXISTS sys_file_cleanup;
DROP INDEX IF EXISTS uk_file_owner_storage_hash_active;
DROP TABLE casbin_rule;
ALTER TABLE sys_user DROP COLUMN auth_version;
DROP TABLE sys_login_log;
DROP TABLE sys_oper_log;
DROP TABLE sys_file;
DROP TABLE sys_config;
DROP TABLE sys_dict_data;
DROP TABLE sys_dict_type;
DROP TABLE sys_role_dept;
DROP TABLE sys_role_menu;
DROP TABLE sys_user_post;
DROP TABLE sys_user_role;
DROP TABLE sys_post;
DROP TABLE sys_menu;
DROP TABLE sys_role;
DROP TABLE sys_user;
DROP TABLE sys_dept;

COMMIT;
*/
