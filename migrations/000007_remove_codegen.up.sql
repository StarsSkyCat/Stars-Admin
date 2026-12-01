BEGIN;

CREATE TEMP TABLE removed_codegen_menus ON COMMIT DROP AS
SELECT id, parent_id, status <> 1 OR deleted_at IS NOT NULL AS disabled, visible <> 1 AS hidden
FROM sys_menu
WHERE rtrim(path, '/') IN ('/gen/table', '/gen/table/index')
   OR ltrim(rtrim(component, '/'), '/') IN ('gen/table', 'gen/table/index')
   OR perm LIKE 'gen:table:%';

-- 将自定义节点移到最近的保留父节点，继承被移除祖先的停用和隐藏状态。
WITH RECURSIVE ancestors (id, parent_id, disabled, hidden) AS (
    SELECT id, parent_id, disabled, hidden FROM removed_codegen_menus
    UNION
    SELECT child.id, parent.parent_id, child.disabled OR parent.disabled, child.hidden OR parent.hidden
    FROM ancestors AS child
    JOIN removed_codegen_menus AS parent ON parent.id = child.parent_id
)
UPDATE sys_menu AS menu
SET parent_id = ancestor.parent_id,
    status = CASE WHEN ancestor.disabled THEN 2 ELSE menu.status END,
    visible = CASE WHEN ancestor.hidden THEN 2 ELSE menu.visible END
FROM ancestors AS ancestor
WHERE menu.parent_id = ancestor.id
  AND NOT EXISTS (SELECT FROM removed_codegen_menus AS removed WHERE removed.id = menu.id)
  AND NOT EXISTS (SELECT FROM removed_codegen_menus AS removed WHERE removed.id = ancestor.parent_id);

-- 目录如仍服务于自定义页面则保留。
INSERT INTO removed_codegen_menus (id, parent_id)
SELECT directory.id, directory.parent_id
FROM sys_menu AS directory
WHERE directory.type = 1 AND rtrim(directory.path, '/') = '/gen'
  AND NOT EXISTS (SELECT FROM removed_codegen_menus AS removed WHERE removed.id = directory.id)
  AND NOT EXISTS (
      SELECT FROM sys_menu AS child
      WHERE child.parent_id = directory.id
        AND NOT EXISTS (SELECT FROM removed_codegen_menus AS removed WHERE removed.id = child.id)
  );

DELETE FROM sys_role_menu
USING removed_codegen_menus
WHERE menu_id = removed_codegen_menus.id;

DELETE FROM casbin_rule
WHERE ptype = 'p' AND (
    v1 LIKE 'gen:table:%' OR v1 IN (
        SELECT menu.perm
        FROM sys_menu AS menu
        JOIN removed_codegen_menus AS removed USING (id)
        WHERE menu.perm IS NOT NULL AND menu.perm <> ''
          AND NOT EXISTS (
              SELECT FROM sys_menu AS retained
              WHERE retained.perm = menu.perm
                AND NOT EXISTS (SELECT FROM removed_codegen_menus WHERE id = retained.id)
          )
    )
);

DELETE FROM sys_menu
USING removed_codegen_menus
WHERE sys_menu.id = removed_codegen_menus.id;

DROP TABLE gen_table_column;
DROP TABLE gen_table;

COMMIT;
