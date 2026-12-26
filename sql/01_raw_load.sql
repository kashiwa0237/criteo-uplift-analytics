-- =========================================================================
-- 脚本 01b：在 criteo_raw 已导入 698,980 行的前提下，构建 Staging 保护表并验收
-- =========================================================================

-- 切换到项目数据库
USE criteo_uplift;

-- 第 1 步：创建 Staging 暂存表（仅克隆 Raw 表结构，绝不修改 Raw 原表）
DROP TABLE IF EXISTS criteo_staging;
CREATE TABLE criteo_staging LIKE criteo_raw;

-- 第 2 步：在插数前先增加自增代理主键 user_id（速度最快）
ALTER TABLE criteo_staging
    ADD COLUMN user_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY FIRST,
    COMMENT = 'Staging 层：带代理主键的工作表，后续清洗与审计均在此表进行';

-- 第 3 步：将 Raw 原表全量数据写入 Staging 工作表
INSERT INTO criteo_staging (
    f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11,
    treatment, conversion, visit, exposure
)
SELECT
    f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11,
    treatment, conversion, visit, exposure
FROM criteo_raw;

-- 第 4 步：核对两张表行数是否均为 698,980，以及核心比率是否完全一致
SELECT
    'criteo_raw'     AS table_name,
    COUNT(*)         AS row_cnt,
    AVG(treatment)   AS treatment_rate,
    AVG(exposure)    AS exposure_rate,
    AVG(visit)       AS visit_rate,
    AVG(conversion)  AS conversion_rate
FROM criteo_raw
UNION ALL
SELECT
    'criteo_staging' AS table_name,
    COUNT(*)         AS row_cnt,
    AVG(treatment)   AS treatment_rate,
    AVG(exposure)    AS exposure_rate,
    AVG(visit)       AS visit_rate,
    AVG(conversion)  AS conversion_rate
FROM criteo_staging;

-- 第 5 步：预览 Staging 表前 5 条记录（确认带 user_id 主键且数值正常）
SELECT * FROM criteo_staging LIMIT 5;