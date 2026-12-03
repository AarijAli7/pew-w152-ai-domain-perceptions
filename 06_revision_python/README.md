# 06_revision_python – analysis reported in the paper (v1.1.0)

Python code and outputs for all estimates, tables and figures in the paper
*Public Perceptions of AI Across Professional Domains Among U.S. Adults*.

## Setup

1. Put `ATP W152.csv` (and, for step 01, `ATP W152 Codebook.xlsx`) in `01_data/` (see `01_data/README.md`).
2. `pip install -r requirements.txt` (repository root).
3. Run the scripts in the order below from any working directory, e.g.
   `python 06_revision_python/code/step01_design_check.py`.
   All paths are relative to the script location. Outputs are written to `06_revision_python/outputs/`.

Step 04 also reads `03_outputs/Step06B_All_9_Multinomial_Regression_Corrected.csv` (MATLAB results, in this
repository) to check that the Python coefficients reproduce them, and step 03 reads
`03_outputs/Step06B_Multinomial_Model_Summary_Corrected.csv` to check the model sample sizes.

## Scripts

| Script | What it does | Paper |
|---|---|---|
| `rev_common.py` | Shared model and covariate definitions; weighted multinomial logit and generalized ordered logit with robust (sandwich) SEs | – |
| `step01_design_check.py` | Design variables in the public file; Kish design effect, effective N, margin of error | Sect. 2.5 |
| `step02_domain_contrasts.py` | Weighted % and between-domain differences; respondent bootstrap within form (B = 5,000, seed 20261203), Holm within each indicator; unweighted rank tests as sensitivity | Table 2; Online Resource 2 |
| `step03_sample_flow_balance.py` | Sample flow for each model; SMD balance between forms and between included and excluded respondents | Table 3; Sect. 3.1; Online Resource 4 (S4.1–S4.2) |
| `step04_multinomial_robust.py` | Nine weighted multinomial models with robust SEs; diagnostics; check against MATLAB Step06B | Sect. 3.3; Figs. 1–3; Online Resource 3 |
| `step05a_collapsed_categories.py` | Sensitivity 1: sparse covariate categories collapsed | Table 4; Online Resource 4 (S4.3) |
| `step05b_partial_proportional_odds.py` | Sensitivity 2 (exploratory): partial proportional-odds models | Table 4; Online Resource 4 (S4.4) |
| `step05c_multiple_imputation.py` | Sensitivity 3 (secondary): multiple imputation of missing covariates (M = 20, seed 20261203; about 10 min) | Table 4; Online Resource 4 (S4.5) |
| `step05d_concern_summary.py` | Concern vs excitement across all analyses | Table 4; Online Resource 4 (S4.6) |
| `step06_tables.py` | Numbers for Tables 2–4; robust Wald tests; Holm adjustment of the 24 concern contrasts | Tables 2–4; Sect. 3.3 |
| `step06_figures.py` | Figures 1–3 (600 dpi TIFF and PNG) | Figs. 1–3 |
| `step06_online_resources.py` | Online Resources 2–4 as .docx (written to `06_revision_python/manuscript/`, not tracked) | Online Resources 2–4 |

## Variance estimation

- Percentages and differences: respondents resampled with replacement within each questionnaire form, original
  weights kept, 5,000 replicates, percentile 95% CIs; approximate p values from the bootstrap SE.
- Regression: weighted pseudo-maximum likelihood; linearization (sandwich) variance
  `V = n/(n-1) · H⁻¹ (Σ wᵢ² sᵢ sᵢᵀ) H⁻¹`, each respondent its own PSU, no strata. The public file has no replicate
  weights, strata or PSUs, so these are approximations to design-based variances.

## Reproducibility

All scripts are deterministic (fixed seeds). Running them in order reproduces every file in `outputs/`.
Figures use Arial if installed and otherwise the metrically identical Liberation Sans.
