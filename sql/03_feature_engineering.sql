-- =========================================================================
-- 脚本 03：SQL 特征工程 —— 构建标准化与业务分层特征宽表（criteo_features）
-- 数据来源：criteo_staging（不修改原表，生成全新的特征工程层宽表）
-- =========================================================================

USE criteo_uplift;

-- 第 1 步：若旧特征表已存在则删除，确保脚本可重复幂等执行
DROP TABLE IF EXISTS criteo_features;

-- 第 2 步：使用多层 CTE + 窗口函数一次性生成特征宽表 criteo_features
CREATE TABLE criteo_features AS
WITH stats AS (
    -- 第一层 CTE：只扫描一次全表，动态计算 12 个特征的均值、样本标准差与端点极值
    SELECT
        AVG(f0)  AS avg_f0,  STDDEV_SAMP(f0)  AS std_f0,  MIN(f0)  AS min_f0,
        AVG(f1)  AS avg_f1,  STDDEV_SAMP(f1)  AS std_f1,  MIN(f1)  AS min_f1,
        AVG(f2)  AS avg_f2,  STDDEV_SAMP(f2)  AS std_f2,  MIN(f2)  AS min_f2,
        AVG(f3)  AS avg_f3,  STDDEV_SAMP(f3)  AS std_f3,  MAX(f3)  AS max_f3,
        AVG(f4)  AS avg_f4,  STDDEV_SAMP(f4)  AS std_f4,  MIN(f4)  AS min_f4,
        AVG(f5)  AS avg_f5,  STDDEV_SAMP(f5)  AS std_f5,  MAX(f5)  AS max_f5,
        AVG(f6)  AS avg_f6,  STDDEV_SAMP(f6)  AS std_f6,  MAX(f6)  AS max_f6,
        AVG(f7)  AS avg_f7,  STDDEV_SAMP(f7)  AS std_f7,  MIN(f7)  AS min_f7,
        AVG(f8)  AS avg_f8,  STDDEV_SAMP(f8)  AS std_f8,  MAX(f8)  AS max_f8,
        AVG(f9)  AS avg_f9,  STDDEV_SAMP(f9)  AS std_f9,  MIN(f9)  AS min_f9,
        AVG(f10) AS avg_f10, STDDEV_SAMP(f10) AS std_f10, MIN(f10) AS min_f10,
        AVG(f11) AS avg_f11, STDDEV_SAMP(f11) AS std_f11, MAX(f11) AS max_f11
    FROM criteo_staging
),
enriched AS (
    -- 第二层 CTE：计算 Z-score 标准化特征、12 维端点偏离激活信号，以及 NTILE(10) 分箱
    SELECT
        s.user_id,
        -- 保留原始 12 维特征
        s.f0, s.f1, s.f2, s.f3, s.f4, s.f5,
        s.f6, s.f7, s.f8, s.f9, s.f10, s.f11,
        -- 保留实验分组与核心结果指标
        s.treatment,
        s.exposure,
        s.visit,
        s.conversion,

        -- 1. Z-score 标准化特征：(原始值 - 均值) / 样本标准差
        ROUND((s.f0  - st.avg_f0)  / NULLIF(st.std_f0,  0), 6) AS z_f0,
        ROUND((s.f1  - st.avg_f1)  / NULLIF(st.std_f1,  0), 6) AS z_f1,
        ROUND((s.f2  - st.avg_f2)  / NULLIF(st.std_f2,  0), 6) AS z_f2,
        ROUND((s.f3  - st.avg_f3)  / NULLIF(st.std_f3,  0), 6) AS z_f3,
        ROUND((s.f4  - st.avg_f4)  / NULLIF(st.std_f4,  0), 6) AS z_f4,
        ROUND((s.f5  - st.avg_f5)  / NULLIF(st.std_f5,  0), 6) AS z_f5,
        ROUND((s.f6  - st.avg_f6)  / NULLIF(st.std_f6,  0), 6) AS z_f6,
        ROUND((s.f7  - st.avg_f7)  / NULLIF(st.std_f7,  0), 6) AS z_f7,
        ROUND((s.f8  - st.avg_f8)  / NULLIF(st.std_f8,  0), 6) AS z_f8,
        ROUND((s.f9  - st.avg_f9)  / NULLIF(st.std_f9,  0), 6) AS z_f9,
        ROUND((s.f10 - st.avg_f10) / NULLIF(st.std_f10, 0), 6) AS z_f10,
        ROUND((s.f11 - st.avg_f11) / NULLIF(st.std_f11, 0), 6) AS z_f11,

        -- 2. 基于审计发现的“历史行为激活信号总数”（0~12 分，使用 1e-9 容差防浮点误差）
        (
            (CASE WHEN s.f0  > st.min_f0  + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f1  > st.min_f1  + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f2  > st.min_f2  + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f3  < st.max_f3  - 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f4  > st.min_f4  + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f5  < st.max_f5  - 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f6  < st.max_f6  - 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f7  > st.min_f7  + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f8  < st.max_f8  - 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f9  > st.min_f9  + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f10 > st.min_f10 + 1e-9 THEN 1 ELSE 0 END) +
            (CASE WHEN s.f11 < st.max_f11 - 1e-9 THEN 1 ELSE 0 END)
        ) AS active_signal_count,

        -- 3. 使用窗口函数 NTILE(10) 对两个最高基数连续特征做十等分分箱（1=最低十分位，10=最高十分位）
        NTILE(10) OVER (ORDER BY s.f0) AS f0_decile,
        NTILE(10) OVER (ORDER BY s.f2) AS f2_decile,

        -- 4. 构造业务可读的因果实验分组标签
        CASE
            WHEN s.treatment = 0                   THEN 'Control'
            WHEN s.treatment = 1 AND s.exposure = 0 THEN 'Treated_Unexposed'
            ELSE 'Treated_Exposed'
        END AS experiment_segment
    FROM criteo_staging AS s
    CROSS JOIN stats AS st
)
-- 最外层：在 enriched 基础上，根据 active_signal_count 映射为 4 档业务活跃度分层
SELECT
    e.*,
    CASE
        WHEN e.active_signal_count = 0           THEN '0_Pure_ColdStart'
        WHEN e.active_signal_count BETWEEN 1 AND 3 THEN '1_Low_Activity'
        WHEN e.active_signal_count BETWEEN 4 AND 6 THEN '2_Mid_Activity'
        ELSE '3_High_Activity'
    END AS user_activity_tier
FROM enriched AS e;

-- 第 3 步：为新建的特征宽表补充主键与分析索引，大幅提升后续视图与查询速度
ALTER TABLE criteo_features
    ADD PRIMARY KEY (user_id),
    ADD INDEX idx_treat_exp (treatment, exposure),
    ADD INDEX idx_activity_tier (user_activity_tier),
    ADD INDEX idx_f0_decile (f0_decile),
    COMMENT = 'Feature 层：包含标准化特征、历史活跃信号分箱与业务分层标签的分析宽表';

-- 第 4 步（Result #1）：验收特征宽表行数与 Z-score 标准化质量（均值应约 0，标准差应约 1）
SELECT
    COUNT(*)                        AS total_rows,
    ROUND(AVG(z_f0), 6)             AS mean_z_f0,
    ROUND(STDDEV_SAMP(z_f0), 6)     AS std_z_f0,
    ROUND(AVG(z_f9), 6)             AS mean_z_f9,
    ROUND(STDDEV_SAMP(z_f9), 6)     AS std_z_f9,
    MIN(active_signal_count)        AS min_active_cnt,
    MAX(active_signal_count)        AS max_active_cnt
FROM criteo_features;

-- 第 5 步（Result #2）：按“用户历史活跃分层”分组，首次检验我们构造特征的业务区分度！
SELECT
    user_activity_tier,
    COUNT(*)                                                                AS n_users,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM criteo_features), 2)     AS user_share_pct,
    ROUND(AVG(exposure) * 100, 2)                                           AS exposure_rate_pct,
    ROUND(AVG(visit) * 100, 2)                                              AS visit_rate_pct,
    ROUND(AVG(conversion) * 100, 4)                                         AS conversion_rate_pct
FROM criteo_features
GROUP BY user_activity_tier
ORDER BY user_activity_tier;