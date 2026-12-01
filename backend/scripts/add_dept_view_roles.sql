-- 组立、采购、生管、品质：可以看抽检项目的「送检登记」「抽检登记」。
-- 权限位（view_submit / view_inspect）已经在程序里。这里补角色本身。
--
--   组立  看送检、看抽检，并可处理异常
--   采购  只看送检、只看抽检
--   生管  只看送检、只看抽检
--   品质  原有「处理异常」保留，另外打开看送检、看抽检（不能登记送检/抽检）
--
-- 用法：
--   mysql -u用户 -p qc_hub < backend/scripts/add_dept_view_roles.sql
--   或在客户端里整份执行。
--
-- 不改送检员、检验员、项目主管，也不自动把人挂上。
-- 执行后到「权限管理」，在抽检项目上把对应的人设成这些角色。
-- 课室留空 = 能看全部送检单位。

-- 已有角色补上两个「只看」权限位，缺省关闭。下面再单独打开需要的角色。
UPDATE roles
SET permissions = JSON_SET(
  COALESCE(permissions, JSON_OBJECT()),
  '$.view_submit', FALSE,
  '$.view_inspect', FALSE
)
WHERE name NOT IN ('外部门查看', '组立', '采购', '生管')
  AND (
    permissions IS NULL
    OR JSON_EXTRACT(permissions, '$.view_submit') IS NULL
    OR JSON_EXTRACT(permissions, '$.view_inspect') IS NULL
  );

INSERT INTO roles (name, description, permissions, is_system, created_at, updated_at)
SELECT '组立', '组立同事：查看送检和抽检，并可处理异常',
  JSON_OBJECT(
    'read', true, 'create', false, 'update', false, 'delete', false,
    'submit', false, 'view_submit', true,
    'inspect', false, 'view_inspect', true,
    'handle', true, 'reclassify', false
  ),
  1, UTC_TIMESTAMP(), UTC_TIMESTAMP()
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM roles WHERE name = '组立');

INSERT INTO roles (name, description, permissions, is_system, created_at, updated_at)
SELECT '采购', '采购：只看送检登记和抽检登记，不能新增或修改',
  JSON_OBJECT(
    'read', true, 'create', false, 'update', false, 'delete', false,
    'submit', false, 'view_submit', true,
    'inspect', false, 'view_inspect', true,
    'handle', false, 'reclassify', false
  ),
  1, UTC_TIMESTAMP(), UTC_TIMESTAMP()
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM roles WHERE name = '采购');

INSERT INTO roles (name, description, permissions, is_system, created_at, updated_at)
SELECT '生管', '生管：只看送检登记和抽检登记，不能新增或修改',
  JSON_OBJECT(
    'read', true, 'create', false, 'update', false, 'delete', false,
    'submit', false, 'view_submit', true,
    'inspect', false, 'view_inspect', true,
    'handle', false, 'reclassify', false
  ),
  1, UTC_TIMESTAMP(), UTC_TIMESTAMP()
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM roles WHERE name = '生管');

-- 品质角色已存在：只补上「看送检 / 看抽检」，处理异常的权限不动。
UPDATE roles
SET
  description = '处理异常，并可查看送检登记和抽检登记',
  permissions = JSON_SET(
    COALESCE(permissions, JSON_OBJECT()),
    '$.read', TRUE,
    '$.view_submit', TRUE,
    '$.view_inspect', TRUE,
    '$.submit', FALSE,
    '$.inspect', FALSE
  ),
  updated_at = UTC_TIMESTAMP()
WHERE name = '品质';

SELECT id, name, description,
       JSON_EXTRACT(permissions, '$.view_submit') AS view_submit,
       JSON_EXTRACT(permissions, '$.view_inspect') AS view_inspect,
       JSON_EXTRACT(permissions, '$.handle') AS handle,
       JSON_EXTRACT(permissions, '$.submit') AS submit,
       JSON_EXTRACT(permissions, '$.inspect') AS inspect
FROM roles
WHERE name IN ('组立', '采购', '生管', '品质', '外部门查看')
ORDER BY id;
