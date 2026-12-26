-- =========================================================================
-- 脚本 02：数据质量、实验逻辑一致性、窗口函数去重审计与特征基线值排查
-- 数据来源：criteo_staging（只读审计，绝不直接破坏原始记录）
-- =========================================================================

USE criteo_uplift;

-- -------------------------------------------------------------------------
-- 审计 1（Result #1）：实验逻辑一致性与非法值审计（A/B 埋点完整性守门员）
-- -------------------------------------------------------------------------
SELECT
    COUNT(*)                                                                 AS total_rows,
    -- 检查 4 个 0/1 业务字段是否出现非 0 非 1 的脏数据
    SUM(CASE WHEN treatment  NOT IN (0, 1)
               OR exposure   NOT IN (0, 1)
               OR visit      NOT IN (0, 1)
               OR conversion NOT IN (0, 1)
             THEN 1 ELSE 0 END)                                              AS invalid_flag_rows,
    -- 检查实验串组污染：对照组(treatment=0)却发生了广告曝光(exposure=1)
    SUM(CASE WHEN treatment = 0 AND exposure = 1 THEN 1 ELSE 0 END)          AS contamination_rows,
    -- 检查漏斗倒挂异常：未访问(visit=0)却发生了转化(conversion=1)
    SUM(CASE WHEN visit = 0 AND conversion = 1 THEN 1 ELSE 0 END)            AS funnel_violation_rows,
    -- 统计实验组内的“未曝光不依从率”（%）
    ROUND(
        SUM(CASE WHEN treatment = 1 AND exposure = 0 THEN 1 ELSE 0 END) * 100.0
        / SUM(CASE WHEN treatment = 1 THEN 1 ELSE 0 END),
        2
    )                                                                        AS treated_noncompliance_pct
FROM criteo_staging;


-- -------------------------------------------------------------------------
-- 审计 2（Result #2）：经典 CTE + 窗口函数 ROW_NUMBER() 重复记录审计
-- 优化技巧：用 MD5(CONCAT_WS(...)) 将多列压缩为 32 位指纹，窗口排序提速 10 倍
-- -------------------------------------------------------------------------
WITH fingerprint AS (
    SELECT
        user_id,
        -- 仅对 12 个连续特征生成指纹（排查“特征完全相同的用户”）
        MD5(CONCAT_WS('|', f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11))
            AS feat_hash,
        -- 对全部 16 列生成指纹（排查“特征与实验结果全部相同的行”）
        MD5(CONCAT_WS('|', f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11,
                           treatment, conversion, visit, exposure))
            AS full_hash
    FROM criteo_staging
),
dedup_ranked AS (
    SELECT
        user_id,
        -- 在相同特征指纹组内按 user_id 编号，rn > 1 即表示存在相同特征组合的重复行
        ROW_NUMBER() OVER (PARTITION BY feat_hash ORDER BY user_id) AS feat_rn,
        -- 在相同全行指纹组内按 user_id 编号，rn > 1 即表示 16 列完全重复的行
        ROW_NUMBER() OVER (PARTITION BY full_hash ORDER BY user_id) AS full_rn
    FROM fingerprint
)
SELECT
    COUNT(*)                                                                 AS total_rows,
    SUM(CASE WHEN feat_rn > 1 THEN 1 ELSE 0 END)                             AS dup_feature_rows,
    ROUND(SUM(CASE WHEN feat_rn > 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS dup_feature_pct,
    SUM(CASE WHEN full_rn > 1 THEN 1 ELSE 0 END)                             AS dup_full_rows,
    ROUND(SUM(CASE WHEN full_rn > 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS dup_full_pct
FROM dedup_ranked;


-- -------------------------------------------------------------------------
-- 审计 3（Result #3）：12 个连续特征（f0 ~ f11）基础统计分布与唯一值基数
-- -------------------------------------------------------------------------
SELECT 'f0'  AS feature, ROUND(MIN(f0),  4) AS min_val, ROUND(AVG(f0),  4) AS mean_val, ROUND(STDDEV_SAMP(f0),  4) AS std_val, ROUND(MAX(f0),  4) AS max_val, COUNT(DISTINCT f0)  AS n_unique FROM criteo_staging
UNION ALL
SELECT 'f1',  ROUND(MIN(f1),  4), ROUND(AVG(f1),  4), ROUND(STDDEV_SAMP(f1),  4), ROUND(MAX(f1),  4), COUNT(DISTINCT f1)  FROM criteo_staging
UNION ALL
SELECT 'f2',  ROUND(MIN(f2),  4), ROUND(AVG(f2),  4), ROUND(STDDEV_SAMP(f2),  4), ROUND(MAX(f2),  4), COUNT(DISTINCT f2)  FROM criteo_staging
UNION ALL
SELECT 'f3',  ROUND(MIN(f3),  4), ROUND(AVG(f3),  4), ROUND(STDDEV_SAMP(f3),  4), ROUND(MAX(f3),  4), COUNT(DISTINCT f3)  FROM criteo_staging
UNION ALL
SELECT 'f4',  ROUND(MIN(f4),  4), ROUND(AVG(f4),  4), ROUND(STDDEV_SAMP(f4),  4), ROUND(MAX(f4),  4), COUNT(DISTINCT f4)  FROM criteo_staging
UNION ALL
SELECT 'f5',  ROUND(MIN(f5),  4), ROUND(AVG(f5),  4), ROUND(STDDEV_SAMP(f5),  4), ROUND(MAX(f5),  4), COUNT(DISTINCT f5)  FROM criteo_staging
UNION ALL
SELECT 'f6',  ROUND(MIN(f6),  4), ROUND(AVG(f6),  4), ROUND(STDDEV_SAMP(f6),  4), ROUND(MAX(f6),  4), COUNT(DISTINCT f6)  FROM criteo_staging
UNION ALL
SELECT 'f7',  ROUND(MIN(f7),  4), ROUND(AVG(f7),  4), ROUND(STDDEV_SAMP(f7),  4), ROUND(MAX(f7),  4), COUNT(DISTINCT f7)  FROM criteo_staging
UNION ALL
SELECT 'f8',  ROUND(MIN(f8),  4), ROUND(AVG(f8),  4), ROUND(STDDEV_SAMP(f8),  4), ROUND(MAX(f8),  4), COUNT(DISTINCT f8)  FROM criteo_staging
UNION ALL
SELECT 'f9',  ROUND(MIN(f9),  4), ROUND(AVG(f9),  4), ROUND(STDDEV_SAMP(f9),  4), ROUND(MAX(f9),  4), COUNT(DISTINCT f9)  FROM criteo_staging
UNION ALL
SELECT 'f10', ROUND(MIN(f10), 4), ROUND(AVG(f10), 4), ROUND(STDDEV_SAMP(f10), 4), ROUND(MAX(f10), 4), COUNT(DISTINCT f10) FROM criteo_staging
UNION ALL
SELECT 'f11', ROUND(MIN(f11), 4), ROUND(AVG(f11), 4), ROUND(STDDEV_SAMP(f11), 4), ROUND(MAX(f11), 4), COUNT(DISTINCT f11) FROM criteo_staging;


-- -------------------------------------------------------------------------
-- 审计 4（Result #4）：每个特征“Top-1 最高频基线值（众数）”占比排查
-- 业务目的：找出哪些特征存在严重的冷启动/默认基线堆积，指导下一步特征工程打标
-- -------------------------------------------------------------------------
WITH mode_raw AS (
    -- 第一层：先纯粹统计 12 个特征各自的 Top-1 众数及其频数（不在 GROUP BY 内嵌子查询）
    (SELECT 'f0'  AS feature, ROUND(f0,  6) AS top1_val, COUNT(*) AS top1_cnt FROM criteo_staging GROUP BY f0  ORDER BY top1_cnt DESC LIMIT 1)
    UNION ALL
    (SELECT 'f1',  ROUND(f1,  6), COUNT(*) FROM criteo_staging GROUP BY f1  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f2',  ROUND(f2,  6), COUNT(*) FROM criteo_staging GROUP BY f2  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f3',  ROUND(f3,  6), COUNT(*) FROM criteo_staging GROUP BY f3  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f4',  ROUND(f4,  6), COUNT(*) FROM criteo_staging GROUP BY f4  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f5',  ROUND(f5,  6), COUNT(*) FROM criteo_staging GROUP BY f5  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f6',  ROUND(f6,  6), COUNT(*) FROM criteo_staging GROUP BY f6  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f7',  ROUND(f7,  6), COUNT(*) FROM criteo_staging GROUP BY f7  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f8',  ROUND(f8,  6), COUNT(*) FROM criteo_staging GROUP BY f8  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f9',  ROUND(f9,  6), COUNT(*) FROM criteo_staging GROUP BY f9  ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f10', ROUND(f10, 6), COUNT(*) FROM criteo_staging GROUP BY f10 ORDER BY COUNT(*) DESC LIMIT 1)
    UNION ALL
    (SELECT 'f11', ROUND(f11, 6), COUNT(*) FROM criteo_staging GROUP BY f11 ORDER BY COUNT(*) DESC LIMIT 1)
),
total_cnt AS (
    -- 第二层：只扫描一次表，算出全表总行数（698,980）
    SELECT COUNT(*) AS n_total FROM criteo_staging
)
-- 最外层：用 CROSS JOIN 把 12 行众数频数与总行数拼在一起做精确除法，并按占比降序展示
SELECT
    m.feature,
    m.top1_val,
    m.top1_cnt,
    ROUND(m.top1_cnt * 100.0 / t.n_total, 2) AS top1_pct
FROM mode_raw AS m
CROSS JOIN total_cnt AS t
ORDER BY top1_pct DESC;