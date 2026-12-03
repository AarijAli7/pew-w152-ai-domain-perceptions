# Public Perceptions of AI Across Professional Domains Among U.S. Adults

[![DOI](https://zenodo.org/badge/github/1481729370.svg)](https://doi.org/10.5281/zenodo.24771389)

Analysis code and outputs for a secondary analysis of the Pew Research Center American Trends Panel (ATP) Wave 152 (fieldwork 12–18 August 2024, N = 5,410).

The study compares perceptions of AI in three domains — Health/Medicine, News/Journalism and Arts/Creative work — on three judgments: perceived AI performance relative to humans, anticipated impact over the next 20 years and anticipated employment change (9 outcome items in total).

The repository has two parts:

- **`06_revision_python/` (version 1.1.0) – the analyses reported in the paper.** Weighted estimates with respondent-level bootstrap confidence intervals, weighted multinomial logistic regression with robust (sandwich) standard errors, sample-flow and balance checks, three sensitivity analyses (collapsed categories, partial proportional odds, multiple imputation), and the scripts that build the manuscript tables, Figures 1–3 and Online Resources 2–4. See `06_revision_python/README.md`.
- **`02_codes/` – the initial MATLAB analysis (version 1.0.0).** Kept unchanged for transparency. The Python code reproduces its multinomial coefficients exactly (step 04).

## Data

The raw data are **not included** in this repository, because Pew Research Center's terms of use do not allow redistribution.

1. Download ATP Wave 152 from Pew Research Center: https://www.pewresearch.org/dataset/american-trends-panel-wave-152/
2. Save the CSV export as `01_data/ATP W152.csv`. The scripts read this exact file name.

## Requirements

- Python analysis (`06_revision_python/`): Python 3.11 or later with the packages in `requirements.txt` (`pip install -r requirements.txt`). Tested with Python 3.13.
- MATLAB analysis (`02_codes/`): MATLAB R2023a or later with the Statistics and Machine Learning Toolbox (`fitmnr`, `friedman`, `ranksum`, `signrank`).

## Folder structure

```
01_data/             place ATP W152.csv here (not tracked)
02_codes/            MATLAB scripts of the initial analysis (run order below)
03_outputs/          CSV outputs of the MATLAB analysis
                     _superseded_Step06_initial_models/  first multinomial run, kept for transparency
04_figures/          Figures 1-3 of the initial analysis (PNG, PDF, 600-dpi TIF)
05_tables/           Tables 1-3 of the initial analysis
06_revision_python/  Python analysis reported in the paper (code/, outputs/; see its README)
```

All paths are relative to the repository root. For the MATLAB analysis, run each script as a whole file (Run button or `run('02_codes/<script>.m')`), not as a selected section, so that the script can locate its own folder.

## Run order (MATLAB, initial analysis)

| Script | Output |
|---|---|
| Step01_Mapping_Audit | 03_outputs/Step01_Selected_Variable_Existence_Audit.csv |
| Step01B_Demographic_Code_Audit | 03_outputs/Step01B_Demographic_Code_Audit.csv |
| Step02A / 02B / 02C _Descriptives | 03_outputs/Step02A-C_*.csv (weighted distributions of the 9 outcomes) |
| Step02D_Create_Manuscript_Descriptive_Table | 05_tables/Table1_Descriptive_Distribution.xlsx / .docx |
| Step02E_Predictor_Cohort_Characteristics | 03_outputs/Step02E_Predictor_Cohort_Characteristics.csv |
| Step02F_Descriptive_Bootstrap_CI | 03_outputs/Step02F_Descriptive_Bootstrap_95CI_All_Outcomes.csv (2,000 resamples, seed 152) |
| Step03A / 03B / 03C _Comparative_* | 03_outputs/Step03*_Comparative_Tests.csv (Friedman, Wilcoxon, Holm) |
| Step04_All_9_Ordinal_Regressions | 03_outputs/Step04_*.csv (proportional-odds models, not retained) |
| Step05_Proportional_Odds_Assumption_All9 | 03_outputs/Step05_Proportional_Odds_Assumption_All9.csv |
| Step06_All_9_Multinomial_Regressions | 03_outputs/_superseded_Step06_initial_models/ |
| Step06B_Multinomial_Regression_Stability_Audit | 03_outputs/Step06B_*.csv (**final models**, sparse-cell and stability audits) |
| Step07_Multinomial_Model_Fit_Diagnostics | 03_outputs/Step07_Multinomial_Model_Fit_Diagnostics.csv |
| Step08_Create_Final_Table3_Multinomial | 05_tables/Table3_Multinomial_Regression.xlsx / .csv |
| Figure01 / 02 / 03 _*_Forest | 04_figures/ |

## Notes

- **Step06 vs Step06B.** The first multinomial run (Step06) included the sparse gender category "In some other way" (n = 31) and showed parameter instability. Step06B excludes that category; its results are the final models reported in the paper.
- **Step05.** The proportional-odds assumption was rejected for all 9 outcomes (p ≤ .011). The non-parallel model reached the iteration limit in Models 1, 4, 5, 6 and 8 and was near-singular in Model 9; see the `Fit_Status` and `Fit_Warnings` columns.
- **Tables not written by a script.** `05_tables/Table2_Cohort_Characteristics.csv` is a copy of `03_outputs/Step02E_Predictor_Cohort_Characteristics.csv`, and `05_tables/Table3_Multinomial_Regression.docx` was formatted by hand from the Step08 CSV.
- **Weights.** All weighted estimates use `WEIGHT_W152`.
- **Superseded in the paper.** The paper reports the Python results in `06_revision_python/`: robust standard errors replace the model-based MATLAB standard errors (which treat the weights as frequency counts), bootstrap contrasts replace the unweighted Friedman/Wilcoxon tests (kept as a sensitivity analysis), and the MATLAB likelihood-ratio fit statistics (Step07) are replaced by robust Wald tests.

## Citation

If you use this code, please cite it using `CITATION.cff` (GitHub's "Cite this repository" button) and the associated article (citation to be added on publication). Please also cite the dataset:

Pew Research Center (2024) American Trends Panel Wave 152 [Dataset]. https://www.pewresearch.org/dataset/american-trends-panel-wave-152/

## Authors

Muhammad Aarij Ali (Shaheed Zulfikar Ali Bhutto Institute of Science and Technology, Islamabad) and Midhah Fatima (National Defence University, Islamabad).

## License

Code is released under the MIT License (see `LICENSE`). The Pew Research Center data are not covered by this license and remain subject to Pew Research Center's terms of use.
