# Data Dictionary

This project analyzes the **Criteo Uplift Prediction Dataset (v2.1)** (13,979,592 rows full population; 5% deterministic joint-stratified working sample of 698,980 rows), organized into a four-layer MySQL 8.0 analytical warehouse (`Raw → Staging → Feature → View`).

## 1. Raw (`criteo_raw`) & Staging (`criteo_staging`) Layers

| Column | MySQL Type | Description | Audit Findings |
| :--- | :--- | :--- | :--- |
| `user_id` | `BIGINT UNSIGNED` | Surrogate auto-increment primary key (`1..698,980`) | Unique, zero duplicates |
| `f0` – `f11` | `DOUBLE` | 12 anonymized continuous user covariates | Zero nulls; mode values cluster at extreme endpoints with 4 paired cold-start baselines: `(f4,f10)`, `(f5,f7)`, `(f2,f8)`, `(f0,f6)` |
| `treatment` | `TINYINT` | Randomized ad eligibility (`1` = Treated, `0` = Control) | Exact 85.00% vs. 15.00% split (SRM $\chi^2 = 0.000, p = 1.000$) |
| `exposure` | `TINYINT` | Effective ad impression (`1` = Exposed, `0` = Unexposed) | 0.00% control contamination; 3.60% treated exposure (96.40% one-sided non-compliance) |
| `visit` | `TINYINT` | Post-assignment site visit (`1` = Yes, `0` = No) | 4.70% overall (3.82% Control vs. 4.85% Treated) |
| `conversion` | `TINYINT` | Post-assignment purchase/conversion (`1` = Yes, `0` = No) | 0.29% overall (0.19% Control vs. 0.31% Treated); 0 funnel violations (`conversion=1 ⇒ visit=1`) |

## 2. Feature Layer (`criteo_features`) Engineered Columns

| Column | SQL Definition | Analytical Purpose |
| :--- | :--- | :--- |
| `z_f0` – `z_f11` | `(fX - AVG(fX)) / STDDEV_SAMP(fX)` | Standardized covariates for SQL EDA & balance diagnostics |
| `active_signal_count` | Count of covariates deviating from endpoint baseline (`tol = 1e-9`, range `2..12`) | **Domain-engineered user activity score**: ranks #4 in TreeSHAP and #1 in HTE interaction regression ($t = 9.55, p < 0.001$) |
| `user_activity_tier` | `1_Low_Activity` ($\le 3$) / `2_Mid_Activity` ($4\text{--}6$) / `3_High_Activity` ($\ge 7$) | High-activity conversion rate (`4.14%`) is **150x** cold-start (`0.028%`) |
| `f0_decile`, `f2_decile` | `NTILE(10) OVER (ORDER BY f0 / f2)` | Window-function decile bucketing for non-linear lift profiling |
| `experiment_segment` | `Control` / `Treated_Unexposed` / `Treated_Exposed` | Funnel & selection-bias decomposition |

## 3. Analytics Views Layer

- `vw_ab_funnel_summary`: User share, visit rate, conversion rate, and conditional `CVR | Visit` across experiment segments.
- `vw_activity_tier_uplift`: Control vs. Treated absolute lift (pp) and relative lift (%) stratified by `user_activity_tier`.
- `vw_f0_decile_uplift`: CTE + `DENSE_RANK()` decile lift ranking across `f0_decile`.
