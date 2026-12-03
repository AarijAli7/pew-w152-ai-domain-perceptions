"""
Step 01 - Survey design information check (revision analysis)

Purpose
    Determine which variance-estimation approach the public Pew ATP Wave 152 file supports:
      1. replicate weights          -> replicate-weight variance estimation
      2. strata / PSU identifiers   -> Taylor linearisation (design-based)
      3. final weight only          -> respondent-level bootstrap / robust (sandwich) SEs,
                                       described as approximations, not full design-based variance

Inputs  (relative to this script)
    ../../01_data/ATP W152.csv
    ../../01_data/ATP W152 Codebook.xlsx

Outputs (../outputs/)
    step01_variable_scan.csv       every variable whose name or label suggests weights or design info
    step01_weight_summary.csv      weight distribution and Kish design effect, overall and by form
    step01_decision.txt            the variance approach used in the revision and its stated limitation
"""

from pathlib import Path
import re

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent                      # ...\PEW RESEARCH USA - FINAL
DATA = ROOT / "01_data" / "ATP W152.csv"
CODEBOOK = ROOT / "01_data" / "ATP W152 Codebook.xlsx"
OUT = HERE.parent / "outputs"
OUT.mkdir(parents=True, exist_ok=True)

T = pd.read_csv(DATA, low_memory=False)
cb = pd.read_excel(CODEBOOK)
cb["Variable"] = cb["Variable"].ffill()
labels = (cb.dropna(subset=["Variable_Label"])
            .drop_duplicates("Variable")
            .set_index("Variable")["Variable_Label"])

# ------------------------------------------------------------------
# 1. Scan every variable name and label for weight / design keywords
# ------------------------------------------------------------------
name_pattern = re.compile(r"weight|wt|rep|strat|psu|clus|form|region|metro", re.I)
label_pattern = re.compile(r"\bweights?\b|replicate|strat(um|a)\b|\bpsu\b|primary sampling|cluster", re.I)
rows = []
for v in T.columns:
    lab = str(labels.get(v, ""))
    if name_pattern.search(v) or label_pattern.search(lab):
        rows.append({
            "Variable": v,
            "Label": lab,
            "N_unique": T[v].nunique(dropna=True),
            "Role": (
                "final survey weight" if v == "WEIGHT_W152" else
                "random form assignment (split-form design)" if v == "FORM_W152" else
                "weighting/benchmark dimension (not a sampling stratum or PSU)" if v in ("F_CREGION", "F_METRO") else
                "not a design variable"
            ),
        })
scan = pd.DataFrame(rows)
scan.to_csv(OUT / "step01_variable_scan.csv", index=False)

n_weight_vars = int(sum(bool(re.search(r"weight|wt", c, re.I)) for c in T.columns))
replicate = [c for c in T.columns if re.search(r"rep(wt|_?w|licate)", c, re.I)]
strata_psu = [c for c in T.columns if re.search(r"strat|psu|cluster", c, re.I)]

# ------------------------------------------------------------------
# 2. Weight summary and Kish design effect (overall and by form)
#    deff_Kish = n * sum(w^2) / (sum w)^2 ; n_eff = n / deff
# ------------------------------------------------------------------
def summarise(w, group):
    w = np.asarray(w, dtype=float)
    n = w.size
    deff = n * np.sum(w ** 2) / np.sum(w) ** 2
    return {
        "Group": group,
        "N": n,
        "Weight_sum": round(w.sum(), 3),
        "Weight_min": round(w.min(), 4),
        "Weight_p01": round(np.percentile(w, 1), 4),
        "Weight_median": round(np.median(w), 4),
        "Weight_p99": round(np.percentile(w, 99), 4),
        "Weight_max": round(w.max(), 4),
        "Weight_CV": round(w.std(ddof=0) / w.mean(), 4),
        "Kish_deff": round(deff, 4),
        "Effective_N": round(n / deff, 1),
        "MOE_SRS_pp": round(100 * 1.96 * np.sqrt(0.25 / n), 2),
        "MOE_with_deff_pp": round(100 * 1.96 * np.sqrt(0.25 * deff / n), 2),
    }

w = T["WEIGHT_W152"]
summ = [summarise(w, "Full sample")]
for f in sorted(T["FORM_W152"].dropna().unique()):
    summ.append(summarise(w[T["FORM_W152"] == f], f"Form {int(f)}"))
summ = pd.DataFrame(summ)
summ.to_csv(OUT / "step01_weight_summary.csv", index=False)

full = summ.iloc[0]
pew_moe = 1.6   # Pew methodology report: margin of sampling error, full sample, 95%

# ------------------------------------------------------------------
# 3. Decision record
# ------------------------------------------------------------------
decision = f"""STEP 01 - SURVEY DESIGN CHECK: DECISION RECORD
Data: Pew Research Center ATP Wave 152 public file (N = {len(T):,}; {T.shape[1]} variables)

FINDINGS
- Weight variables in the public file: {n_weight_vars} (WEIGHT_W152, the final wave weight).
- Replicate weights: {'none' if not replicate else ', '.join(replicate)}.
- Strata / PSU / cluster identifiers: {'none' if not strata_psu else ', '.join(strata_psu)}.
- FORM_W152 is a random split-form assignment ("randomly assign panelists to one of two forms ...
  and weight within form"); it is not a sampling stratum.
- F_CREGION and F_METRO are weighting benchmark dimensions, not sampling strata or PSUs.
- Pew methodology: multi-stage weighting (base weight for recruitment probability, calibration for
  recruitment nonresponse and attrition, wave-level calibration, trimming at about the 1st/99th
  percentiles). Pew reports a full-sample margin of sampling error of +/-{pew_moe} percentage points.
- Kish design effect from the weights (full sample): {full.Kish_deff}
  (effective N = {full.Effective_N}; MOE at p = .5: SRS {full.MOE_SRS_pp} pp, with Kish deff {full.MOE_with_deff_pp} pp,
  Pew-reported {pew_moe} pp).

DECISION
The public file provides only the final person weight. Replicate-weight and Taylor-linearisation
(strata/PSU) variance estimation are therefore not possible. The revision uses:
  - Weighted estimates and percentage-point differences with respondent-level bootstrap 95%
    percentile CIs (5,000 resamples), resampling whole respondents so that paired items stay together.
  - Survey-weighted multinomial regression with robust (sandwich) standard errors.

WORDING FOR THE MANUSCRIPT (to be finalised after the analyses)
"The public release provides final survey weights but not replicate weights or strata/PSU
identifiers. Weighted estimates are therefore reported with respondent-level bootstrap 95%
percentile CIs, which account for within-respondent dependence across paired items, and
regression standard errors are robust (sandwich) estimates. Neither constitutes full design-based
variance estimation."
"""
(OUT / "step01_decision.txt").write_text(decision, encoding="utf-8")
print(decision)
print(summ.to_string(index=False))
