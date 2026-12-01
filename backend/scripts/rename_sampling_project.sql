-- 把抽检项目显示名从「变焦产品抽检记录表2026...」改成「成品镜头抽检记录表」。
-- 只改 projects.name，以及 spec 里的标题。不改项目 ID，授权和业务数据都还在。
-- 表名、单号、课室名称不动。
--
-- 用法：
--   mysql -u用户 -p qc_hub < backend/scripts/rename_sampling_project.sql
--
-- 先看会改到哪一行。确认只有抽检这一本之后，再执行下面的 UPDATE。

SELECT id, project_id, name,
       JSON_UNQUOTE(JSON_EXTRACT(spec, '$.title')) AS spec_title,
       JSON_UNQUOTE(JSON_EXTRACT(spec, '$.filename')) AS spec_filename
FROM projects
WHERE name LIKE '变焦产品抽检记录表%'
   OR JSON_UNQUOTE(JSON_EXTRACT(spec, '$.title')) LIKE '变焦产品抽检记录表%'
   OR JSON_UNQUOTE(JSON_EXTRACT(spec, '$.filename')) LIKE '变焦产品抽检记录表%';

UPDATE projects
SET
  name = '成品镜头抽检记录表',
  spec = JSON_SET(spec, '$.title', '成品镜头抽检记录表'),
  updated_at = UTC_TIMESTAMP()
WHERE name LIKE '变焦产品抽检记录表%'
   OR JSON_UNQUOTE(JSON_EXTRACT(spec, '$.title')) LIKE '变焦产品抽检记录表%'
   OR JSON_UNQUOTE(JSON_EXTRACT(spec, '$.filename')) LIKE '变焦产品抽检记录表%';

SELECT id, project_id, name,
       JSON_UNQUOTE(JSON_EXTRACT(spec, '$.title')) AS spec_title
FROM projects
WHERE name = '成品镜头抽检记录表'
   OR JSON_UNQUOTE(JSON_EXTRACT(spec, '$.title')) = '成品镜头抽检记录表';
