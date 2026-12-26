-- =========================================================================
-- 脚本 04：探索性业务分析（EDA）与可复用分析视图（Analytics View 层）
-- 数据来源：criteo_features（沉淀 3 个持久化业务视图，并输出核心业务报表）
-- =========================================================================

USE criteo_uplift;

-- -------------------------------------------------------------------------
-- 视图 1：实验全链路漏斗视图（拆解 Control / 实验未曝光 / 实验已曝光）
-- -------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_ab_funnel_summary AS
SELECT
    experiment_segment,                                                      -- 实验状态分段
    COUNT(*)                                                                 AS n_users,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)                       AS user_share_pct,
    ROUND(AVG(visit) * 100, 3)                                               AS visit_rate_pct,
    ROUND(AVG(conversion) * 100, 4)                                          AS conversion_rate_pct,
    -- 计算“访问 -> 转化”条件漏斗转化率（转化人数 / 访问人数）
    ROUND(SUM(conversion) * 100.0 / NULLIF(SUM(visit), 0), 2)                AS cvr_given_visit_pct
FROM criteo_features
GROUP BY experiment_segment;


-- -------------------------------------------------------------------------
-- 视图 2：不同用户活跃分层的 A/B 真实因果增益视图（提前用 SQL 检验人群异质性 HTE）
-- 高阶技巧：AVG(CASE WHEN treatment=1 THEN visit END) 会自动忽略 NULL，一行算出分组均值
-- -------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_activity_tier_uplift AS
WITH tier_agg AS (
    SELECT
        user_activity_tier,
        COUNT(*)                                                             AS n_users,
        -- 实验组实际曝光率（即依从率 Compliance Rate）
        AVG(CASE WHEN treatment = 1 THEN exposure   END)                     AS treated_exposure_rate,
        -- 对照组 vs 实验组 访问率
        AVG(CASE WHEN treatment = 0 THEN visit      END)                     AS ctrl_visit_rate,
        AVG(CASE WHEN treatment = 1 THEN visit      END)                     AS treat_visit_rate,
        -- 对照组 vs 实验组 转化率
        AVG(CASE WHEN treatment = 0 THEN conversion END)                     AS ctrl_conv_rate,
        AVG(CASE WHEN treatment = 1 THEN conversion END)                     AS treat_conv_rate
    FROM criteo_features
    GROUP BY user_activity_tier
)
SELECT
    user_activity_tier,
    n_users,
    ROUND(treated_exposure_rate * 100, 2)                                    AS treated_exposure_pct,
    ROUND(ctrl_visit_rate  * 100, 3)                                         AS ctrl_visit_pct,
    ROUND(treat_visit_rate * 100, 3)                                         AS treat_visit_pct,
    -- 访问绝对增益（单位：百分点 pp）与相对提升（%）
    ROUND((treat_visit_rate - ctrl_visit_rate) * 100, 3)                     AS visit_uplift_pp,
    ROUND((treat_visit_rate - ctrl_visit_rate) * 100.0 / NULLIF(ctrl_visit_rate, 0), 2)
                                                                             AS visit_rel_lift_pct,
    ROUND(ctrl_conv_rate  * 100, 4)                                          AS ctrl_conv_pct,
    ROUND(treat_conv_rate * 100, 4)                                          AS treat_conv_pct,
    -- 转化绝对增益（单位：百分点 pp）与相对提升（%）
    ROUND((treat_conv_rate - ctrl_conv_rate) * 100, 4)                       AS conv_uplift_pp,
    ROUND((treat_conv_rate - ctrl_conv_rate) * 100.0 / NULLIF(ctrl_conv_rate, 0), 2)
                                                                             AS conv_rel_lift_pct
FROM tier_agg;


-- -------------------------------------------------------------------------
-- 视图 3：按 f0 十分位分箱的增益排名视图（经典 CTE + DENSE_RANK 窗口函数）
-- 业务目的：定位广告增量效果最强的 Top 分位人群区间
-- -------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_f0_decile_uplift AS
WITH decile_agg AS (
    SELECT
        f0_decile,
        COUNT(*)                                                             AS n_users,
        AVG(CASE WHEN treatment = 1 THEN exposure   END)                     AS treated_exposure_rate,
        AVG(CASE WHEN treatment = 0 THEN visit      END)                     AS ctrl_visit_rate,
        AVG(CASE WHEN treatment = 1 THEN visit      END)                     AS treat_visit_rate,
        AVG(CASE WHEN treatment = 0 THEN conversion END)                     AS ctrl_conv_rate,
        AVG(CASE WHEN treatment = 1 THEN conversion END)                     AS treat_conv_rate
    FROM criteo_features
    GROUP BY f0_decile
)
SELECT
    f0_decile,
    n_users,
    ROUND(treated_exposure_rate * 100, 2)                                    AS treated_exposure_pct,
    ROUND(ctrl_visit_rate  * 100, 3)                                         AS ctrl_visit_pct,
    ROUND(treat_visit_rate * 100, 3)                                         AS treat_visit_pct,
    ROUND((treat_visit_rate - ctrl_visit_rate) * 100, 3)                     AS visit_uplift_pp,
    ROUND((treat_conv_rate  - ctrl_conv_rate)  * 100, 4)                     AS conv_uplift_pp,
    -- 使用 DENSE_RANK() 按访问绝对增益从高到低排名，快速识别广告最敏感区间
    DENSE_RANK() OVER (ORDER BY (treat_visit_rate - ctrl_visit_rate) DESC)   AS visit_uplift_rank
FROM decile_agg;


-- -------------------------------------------------------------------------
-- 输出 3 张最终业务视图报表（Result #1 ~ Result #3）
-- -------------------------------------------------------------------------

-- Result #1：全链路漏斗汇总
SELECT * FROM vw_ab_funnel_summary
ORDER BY FIELD(experiment_segment, 'Control', 'Treated_Unexposed', 'Treated_Exposed');

-- Result #2：不同活跃层级的广告因果增益拆解
SELECT * FROM vw_activity_tier_uplift
ORDER BY user_activity_tier;

-- Result #3：f0 十分位广告增益与 Top 排名
SELECT * FROM vw_f0_decile_uplift
ORDER BY f0_decile;