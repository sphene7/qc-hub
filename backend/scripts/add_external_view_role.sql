-- 新增角色「外部门查看」：只能看送检登记、抽检登记，不能新增或修改。
-- 给组立、采购、生管、品质的账号使用。执行后到「权限管理」把人挂上这个角色。
-- 课室留空 = 能看全部送检单位；填了某个课就只能看那一个课。
--
-- 用法（任选）：
--   mysql -u用户 -p qc_hub < backend/scripts/add_external_view_role.sql
--   或在客户端里整份执行。
--
-- 不改已有账号的授权。送检员、检验员、项目主管原来的登记权限保持不变。

-- 已有角色补上两个「只看」权限位，默认关闭。
UPDATE roles
SET permissions = JSON_SET(
  COALESCE(permissions, JSON_OBJECT()),
  '$.view_submit', FALSE,
  '$.view_inspect', FALSE
)
WHERE name <> '外部门查看'
  AND (
    permissions IS NULL
    OR JSON_EXTRACT(permissions, '$.view_submit') IS NULL
    OR JSON_EXTRACT(permissions, '$.view_inspect') IS NULL
  );

INSERT INTO roles (name, description, permissions, is_system, created_at, updated_at)
SELECT
  '外部门查看',
  '组立、采购、生管、品质：只看送检登记和抽检登记，不能新增或修改',
  JSON_OBJECT(
    'read', true,
    'create', false,
    'update', false,
    'delete', false,
    'submit', false,
    'view_submit', true,
    'inspect', false,
    'view_inspect', true,
    'handle', false,
    'reclassify', false
  ),
  1,
  UTC_TIMESTAMP(),
  UTC_TIMESTAMP()
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM roles WHERE name = '外部门查看');

-- 重复执行时把该角色收回「只看」这两项，避免被手工改丢。
UPDATE roles
SET
  description = '组立、采购、生管、品质：只看送检登记和抽检登记，不能新增或修改',
  is_system = 1,
  permissions = JSON_OBJECT(
    'read', true,
    'create', false,
    'update', false,
    'delete', false,
    'submit', false,
    'view_submit', true,
    'inspect', false,
    'view_inspect', true,
    'handle', false,
    'reclassify', false
  ),
  updated_at = UTC_TIMESTAMP()
WHERE name = '外部门查看';

SELECT id, name, description,
       JSON_EXTRACT(permissions, '$.view_submit') AS view_submit,
       JSON_EXTRACT(permissions, '$.view_inspect') AS view_inspect,
       JSON_EXTRACT(permissions, '$.submit') AS submit,
       JSON_EXTRACT(permissions, '$.inspect') AS inspect
FROM roles
ORDER BY id;
