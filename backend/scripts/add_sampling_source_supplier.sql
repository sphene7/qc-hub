-- 送检单：内部 / 外协来源 + 供应商
-- 后端启动也会自动补列；本脚本供手工执行（列已存在时跳过对应语句）
SET NAMES utf8mb4;

-- ALTER TABLE sampling_submissions ADD COLUMN source VARCHAR(20) NULL COMMENT '来源：内部/外协';
-- ALTER TABLE sampling_submissions ADD INDEX ix_sampling_submissions_source (source);
-- ALTER TABLE sampling_submissions ADD COLUMN supplier VARCHAR(100) NULL COMMENT '供应商（外协）';

UPDATE `sampling_submissions`
SET `source` = '内部'
WHERE `source` IS NULL OR `source` = '';
