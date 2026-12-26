# Criteo Uplift Analytics: End-to-End Causal Inference, Uplift Modeling & Deep Counterfactuals

![Python](https://img.shields.io/badge/Python-3.12-2E6F9E?style=flat-square)
![MySQL](https://img.shields.io/badge/MySQL-8.0-1B365D?style=flat-square)
![PyTorch](https://img.shields.io/badge/PyTorch-Counterfactual_DL-D1495B?style=flat-square)
![CausalML](https://img.shields.io/badge/Causal_ML-scikit--uplift_%7C_X--Learner-2A9D8F?style=flat-square)
![License: MIT](https://img.shields.io/badge/Code_License-MIT-64748B?style=flat-square)
![Data License](https://img.shields.io/badge/Data_License-CC_BY--NC--SA_4.0-E09F3E?style=flat-square)

An end-to-end advertising incrementality and uplift modeling portfolio built on the **Criteo Uplift Prediction Dataset (v2.1)** (`13.98M` randomized trial observations). The project integrates **out-of-core DuckDB sampling**, a **4-layer MySQL 8.0 analytical warehouse**, **econometric A/B testing (SRM, SMD, 2SLS LATE, CUPED, HTE)**, **Random Forest + TreeSHAP**, **causal meta-learners (S/T/ClassTransform/X-Learner)**, and **PyTorch multi-task counterfactual neural networks (TARNet & DragonNet)**—culminating in an actionable marketing budget ROI simulation.

---

## Executive Summary

| Pipeline Stage | Core Methodology | Key Quantitative Findings |
| :--- | :--- | :--- |
| **Data Audit & Sampling** | DuckDB streaming SQL + 4D joint stratification | Audited **13,979,592 rows** in 13.3s (zero nulls, zero contamination, zero funnel violations); extracted a 5% unbiased sample (**698,980 rows**) matching population metrics to 6 decimal places |
| **SQL Warehouse & Feature Engineering** | MySQL 8.0 (`Raw → Staging → Audit → Feature → View`) | Discovered 4 paired endpoint cold-start baselines across `f0–f11`; engineered `active_signal_count`, separating high-activity users (`4.14%` CVR, **150x** cold-start) |
| **A/B Diagnostics & Causal Regression** | SRM, SMD, Propensity AUC, 2SLS IV, CUPED, HTE | Passed all randomization guardrails (SRM $p=1.00$, max $\|SMD\|=0.0493$, Propensity AUC $=0.5099$); CUPED reduced `visit` SE by **13.56%** (**25.28% equivalent traffic saved**); 2SLS IV ($F=22,211.4$) corrected 96.4% non-compliance to recover **LATE = +28.71 pp (visit) / +3.20 pp (conversion)** |
| **Causal ML vs. Deep Learning** | 7-model holdout benchmark (`Test N = 209,694`) | On `visit`, **RF X-Learner** won global Qini (**0.0944**, +13.5% vs. response baseline, +25.2% vs. T-Learner) while **PyTorch DragonNet** led Top-10% lift (**+5.76 pp**). On sparse `conversion` (`0.29%`), shared-representation **PyTorch DragonNet (0.1392)** outperformed all tree uplift models by **+20% to +163%** |
| **Budget Optimization** | Top-K% targeting ROI simulation | Targeting the **Top 30% persuadable users** saves **70% of ad spend**, captures **90.0% of total incremental visits**, and delivers a **3.00x unit budget ROI** while excluding negative-lift organic visitors (`-0.26 pp`) |

---

## Repository Structure

```text
criteo-uplift-analytics/
├── sql/                                         # MySQL 8.0 4-layer analytical warehouse
│   ├── 01_raw_load.sql                          # Schema DDL, raw table & staging protection
│   ├── 02_data_cleaning_audit.sql               # Integrity checks, MD5+ROW_NUMBER() dedup & baseline audit
│   ├── 03_feature_engineering.sql               # Z-scores, active_signal_count & NTILE(10) deciles
│   └── 04_exploratory_data_analysis.sql         # Reusable analytics views & DENSE_RANK() lift tables
├── notebooks/                                   # Production English reproducible notebooks
│   ├── 01_eda_and_stratified_sampling.ipynb     # 13.98M DuckDB audit + 5% stratified sampling
│   ├── 02_ab_testing_and_causal_inference.ipynb # SRM, SMD, Propensity AUC, 2SLS LATE, CUPED & HTE
│   ├── 03_rf_baseline_and_shap.ipynb            # Unified 70/30 split, RF response baseline & TreeSHAP
│   ├── 04_rf_uplift_modeling.ipynb              # S/T/ClassTransform & X-Learner uplift benchmark
│   ├── 05_pytorch_counterfactual_benchmark.ipynb# PyTorch TARNet/DragonNet + 7-model PK & ROI sim
│   └── 06_publication_visualizations.ipynb      # One-click generator for all 8 editorial 300-DPI figures
├── src/
│   └── plot_style.py                            # Shared colorblind-safe editorial Matplotlib theme
├── docs/
│   └── data_dictionary.md                       # Complete warehouse schema & feature definitions
├── outputs/
│   ├── figures/                                 # 8 publication-grade English figures (300 DPI)
│   └── tables/                                  # Statistical test & model benchmark CSV summaries
├── requirements.txt
└── README.md
```

---

## Key Analytical Findings & Visualizations

### 1. Non-Compliance Selection Bias & SQL-Engineered Activity Heterogeneity
Only **3.60%** of treated users actually saw an ad (`96.40%` one-sided non-compliance). Because real-time bidding preferentially exposes high-intent users, `Treated_Unexposed` exhibits a *lower* visit rate (`3.49%`) than `Control` (`3.82%`), whereas `Treated_Exposed` spikes to `41.46%`. Stratifying by our SQL-engineered `user_activity_tier` immediately reveals massive heterogeneity: high-activity users achieve **+6.22 pp** visit lift compared to **+0.08 pp** for cold-start users.

![Non-Compliance Selection Bias & Activity Tier Heterogeneity](outputs/figures/fig1_ab_funnel_and_activity_tiers.png)

---

### 2. Experiment Randomization Guardrails & CUPED Variance Reduction
All three randomization guardrails pass: SRM $\chi^2 = 0.000$ ($p = 1.000$), all 13 covariates satisfy $|SMD| < 0.05$ (`max = 0.0493`), and a 5-fold Logistic Regression propensity classifier yields `ROC-AUC = 0.5099 ± 0.0017`. Adjusting for pre-experiment covariates via CUPED-equivalent OLS shrinks standard errors by **13.56%** for `visit` (**25.28% equivalent traffic saved**) and **6.39%** for `conversion` (**12.37% traffic saved**).

![Covariate Balance Love Plot & CUPED Variance Reduction](outputs/figures/fig2_ab_health_love_plot_and_cuped.png)

---

### 3. Econometric Non-Compliance Correction (ITT vs. 2SLS LATE vs. Naive Bias)
Using randomized `treatment` as an instrumental variable for `exposure` (first-stage robust $F = 22,211.4$), 2SLS recovers unbiased Complier Average Causal Effects (LATE) with `HC3` robust confidence intervals—exposing **+32% to +64% upward selection bias** in naive exposure comparisons:

| Outcome Metric | Control | Treated | Unbiased ITT (95% CI) | 2SLS LATE (95% CI) | Naive Exposure Diff (Biased) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Site Visit** | 3.82% | 4.85% | **+1.03 pp** `[0.91, 1.16]` | **+28.71 pp** `[25.18, 32.24]` | +37.92 pp *(+32% bias)* |
| **Conversion** | 0.19% | 0.31% | **+0.12 pp** `[0.09, 0.15]` | **+3.20 pp** `[2.37, 4.04]` | +5.25 pp *(+64% bias)* |

![ITT vs 2SLS LATE vs Naive Selection Bias](outputs/figures/fig3_itt_vs_late_vs_naive.png)

---

### 4. Calibrated Random Forest Baseline & TreeSHAP Attributions
On the unified holdout set (`N = 209,694`), regularized Random Forest baselines achieve **ROC-AUC = 0.9448 / PR-AUC = 0.5124** (10.9x random baseline) on `visit` and **ROC-AUC = 0.9543 / PR-AUC = 0.2213** (76x random) on `conversion`, with near-exact probability calibration. TreeSHAP confirms our SQL-engineered `active_signal_count` ranks **#4 overall**, with directional patterns matching the endpoint cold-start baseline structure discovered in MySQL.

![TreeSHAP Feature Attributions](outputs/figures/step4_rf_shap_summary.png)

---

### 5. Random Forest Uplift Meta-Learners & Persuadable vs. Sleeping-Dog Segmentation
Under Criteo's 85:15 treatment imbalance, independent `T-Learner` suffers from high control-arm variance (`Qini = 0.0754`), whereas propensity-weighted **`RF_X_Learner`** achieves **Qini = 0.0944** (+13.5% over response baseline; +25.2% over T-Learner). Decile diagnostics show **Decile 1 yields +5.76 pp lift (5.6x ATE)**, while **Decile 10 isolates high-intent organic visitors (`9.00%` control visit rate) who experience negative ad lift (`-0.26 pp`)**—a segment traditional response models wastefully target.

![Random Forest Uplift Qini Comparison](outputs/figures/step5_rf_uplift_qini_comparison.png)
![Observed Visit Uplift by Decile](outputs/figures/step5_rf_uplift_deciles.png)

---

### 6. PyTorch Deep Counterfactuals (TARNet & DragonNet) vs. Tree Models
Implemented shared-representation multi-task networks with 1:1 group-balanced factual BCE loss in PyTorch. On `visit`, **DragonNet (`0.0876`)** outperforms **TARNet (`0.0838`)** and wins **Top-10% lift (`+5.757 pp`)**. Crucially, on extremely sparse `conversion` (`0.29%`), **shared-representation DragonNet (`0.1392`) outperforms every tree uplift learner by +20% to +163%**, demonstrating how shared representations stabilize CATE estimation when control positives are scarce.

| Rank | Model | Family | Visit Qini | Visit Top-10% (pp) | Visit Top-30% (pp) | Conversion Qini |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: |
| 1 | **RF X-Learner** | RF Uplift | **0.0944** | +5.755 | **+3.099** | 0.1161 |
| 2 | **PyTorch DragonNet** | Deep Counterfactual | **0.0876** | **+5.757** | +2.922 | **0.1392** *(Best Uplift)* |
| 3 | RF ClassTransform | RF Uplift | 0.0861 | +5.254 | +2.892 | — |
| 4 | PyTorch TARNet | Deep Counterfactual | 0.0838 | +5.691 | +2.920 | 0.1241 |
| 5 | RF Response Baseline | Traditional ML | 0.0831 | +5.378 | +2.849 | 0.1696 |
| 6 | RF S-Learner | RF Uplift | 0.0787 | +5.426 | +2.906 | — |
| 7 | RF T-Learner | RF Uplift | 0.0754 | +5.698 | +2.839 | 0.0529 |

![Cross-Architecture Qini Benchmark](outputs/figures/step6_all_models_qini_pk.png)

---

### 7. Precision Targeting Budget Optimization & ROI Simulation
Simulating budget reach constraints with the champion `RF_X_Learner` shows a clear business sweet spot:
- **Top 30% Reach**: Cuts advertising spend by **70%** while capturing **90.0%** of total incremental visits (**3.00x unit budget ROI**).
- **Top 10% Reach**: Cuts spend by **90%** while retaining **55.7%** of incremental visits (**5.57x ROI**).

![Budget Optimization & ROI Curve](outputs/figures/step6_budget_roi_curve.png)

---

## Reproducibility

1. Download [Criteo Uplift Prediction Dataset v2.1](https://ailab.criteo.com/criteo-uplift-prediction-dataset/) to `data/raw/criteo-research-uplift-v2.1.csv.gz`.
2. Install dependencies: `pip install -r requirements.txt`.
3. Run `notebooks/01_eda_and_stratified_sampling.ipynb` to audit the full dataset and export the 5% sample.
4. Execute `sql/01_raw_load.sql` through `sql/04_exploratory_data_analysis.sql` in MySQL 8.0.
5. Run `notebooks/02` through `notebooks/06` sequentially to reproduce all econometric tests, models, and 300-DPI figures.

---

## Dataset Source, License & Citation

- **Dataset**: [Criteo Uplift Prediction Dataset (v2.1)](https://ailab.criteo.com/criteo-uplift-prediction-dataset/), released by **Criteo AI Lab**.
- **Dataset License**: Governed by the **Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International Public License ([CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/))** for non-commercial research and educational use.
- **Data Hosting Notice**: To comply with the dataset license and GitHub file size limits, **raw and intermediate datasets are not hosted in this repository**. Only reproducible SQL/Python code, aggregated summary tables, and visualizations are included.

If you use this dataset or reproduce this benchmark, please cite the original Criteo AI Lab paper:

```bibtex
@inproceedings{Diemert2018,
  author    = {Diemert, Eustache and Betlei, Artem and Renaudin, Christophe and Amini, Massih-Reza},
  title     = {A Large Scale Benchmark for Uplift Modeling},
  booktitle = {Proceedings of the AdKDD and TargetAd Workshop, KDD, London, United Kingdom, August 20, 2018},
  publisher = {ACM},
  year      = {2018}
}
```

---

## References & Acknowledgments

### Academic Literature
- **Criteo Benchmark**: Diemert, E., Betlei, A., Renaudin, C., & Amini, M.-R. (2018). *A Large Scale Benchmark for Uplift Modeling*. AdKDD / KDD.
- **CUPED Variance Reduction**: Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). *Improving the Sensitivity of Online Controlled Experiments by Utilizing Pre-Experiment Data*. WSDM.
- **X-Learner Meta-Learner**: Künzel, S. R., Sekhon, J. S., Bickel, P. J., & Yu, B. (2019). *Metalearners for estimating heterogeneous treatment effects using machine learning*. PNAS, 116(10), 4156–4165.
- **TARNet**: Shalit, U., Johansson, F. D., & Sontag, D. (2017). *Estimating individual treatment effect: generalization bounds and algorithms*. ICML.
- **DragonNet**: Shi, C., Blei, D., & Veitch, V. (2019). *Adapting Neural Networks for the Estimation of Treatment Effects*. NeurIPS.

### Open-Source Ecosystem
Built with [DuckDB](https://duckdb.org/), [MySQL 8.0](https://www.mysql.com/), [Statsmodels](https://www.statsmodels.org/), [Scikit-learn](https://scikit-learn.org/), [scikit-uplift](https://github.com/maks-sh/scikit-uplift), [SHAP](https://github.com/shap/shap), and [PyTorch](https://pytorch.org/).

---

## License

- **Code & Documentation**: Released under the [MIT License](LICENSE).
- **Dataset**: Copyright © Criteo AI Lab, distributed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
