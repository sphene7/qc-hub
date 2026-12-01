-- 新增角色「组立」：可看送检登记、抽检登记，并可处理异常。
-- 启动后端时也会自动补这个角色，并把部门名称含「组立」的账号挂上
-- （已是检验员 / 送检员 / 品质 / 项目主管的不改）。
--
-- 用法：
--   mysql -u用户 -p qc_hub < backend/scripts/add_assembly_handle_role.sql

INSERT INTO roles (name, description, permissions, is_system, created_at, updated_at)
SELECT
  '组立',
  '组立同事：查看送检和抽检，并可处理异常',
  JSON_OBJECT(
    'read', true,
    'create', false,
    'update', false,
    'delete', false,
    'submit', false,
    'view_submit', true,
    'inspect', false,
    'view_inspect', true,
    'handle', true,
    'reclassify', false
  ),
  1,
  UTC_TIMESTAMP(),
  UTC_TIMESTAMP()
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM roles WHERE name = '组立');

-- 部门名含「组立」、且当前不是登记/品质/主管角色的人，挂到抽检项目上。
INSERT INTO project_members (project_id, user_id, role, role_id, permissions, created_at)
SELECT
  p.id,
  u.id,
  'read',
  r.id,
  JSON_OBJECT(
    'read', true,
    'create', false,
    'update', false,
    'delete', false,
    'submit', false,
    'view_submit', true,
    'inspect', false,
    'view_inspect', true,
    'handle', true,
    'reclassify', false,
    'dept', ''
  ),
  UTC_TIMESTAMP()
FROM users u
JOIN departments d ON d.id = u.department_id AND d.name LIKE '%组立%' AND d.active = 1
JOIN roles r ON r.name = '组立'
JOIN projects p ON p.name LIKE '%抽检%'
LEFT JOIN project_members m ON m.project_id = p.id AND m.user_id = u.id
WHERE u.role <> 'super_admin'
  AND m.id IS NULL;

UPDATE project_members m
JOIN users u ON u.id = m.user_id
JOIN departments d ON d.id = u.department_id AND d.name LIKE '%组立%'
JOIN roles r ON r.name = '组立'
JOIN projects p ON p.id = m.project_id AND p.name LIKE '%抽检%'
LEFT JOIN roles cur ON cur.id = m.role_id
SET
  m.role = 'read',
  m.role_id = r.id,
  m.permissions = JSON_SET(
    COALESCE(m.permissions, JSON_OBJECT()),
    '$.read', true,
    '$.view_submit', true,
    '$.view_inspect', true,
    '$.handle', true
  )
WHERE cur.name = '外部门查看';
