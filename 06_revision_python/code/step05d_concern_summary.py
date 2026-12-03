"""
Step 05d - Concern vs excitement across the main and sensitivity analyses (revision analysis)

Collects, for each of the nine models, how often the two concern/excitement contrasts are
significant (p < .05) and in which direction, in:
    main      : step04  weighted multinomial logit, robust SEs (complete cases)
    collapsed : step05a same, sparse covariate categories collapsed
    MI        : step05c same, missing covariates multiply imputed (secondary)
    PPO       : step05b partial proportional-odds model (thresholds instead of baseline contrasts)
For the multinomial analyses the direction is relative to the reference outcome (AI worse /
Very negative / Fewer jobs); "favourable" = beta > 0 (higher odds of the non-reference, more
favourable category). For PPO, beta > 0 = higher odds of a more favourable answer at that threshold.

Inputs : step04_coefficients_robust.csv, step05a_coefficients_collapsed.csv,
         step05b_ppo_coefficients.csv, step05c_mi_coefficients.csv   (all in ../outputs)
Output : ../outputs/step05d_concern_summary.csv
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import pandas as pd

from rev_common import CONCERN, EXCITED, OUT

src = {
    "Main (multinomial, robust SE)": (pd.read_csv(OUT / "step04_coefficients_robust.csv"), "Beta", "p_robust"),
    "Collapsed categories": (pd.read_csv(OUT / "step05a_coefficients_collapsed.csv").query("Coding == 'collapsed'"),
                             "Beta", "p_robust"),
    "Multiple imputation": (pd.read_csv(OUT / "step05c_mi_coefficients.csv"), "Beta_MI", "p_MI"),
    "Partial proportional odds": (pd.read_csv(OUT / "step05b_ppo_coefficients.csv"), "Beta", "p_robust"),
}
rows = []
for analysis, (d, bcol, pcol) in src.items():
    for pred, lab in ((CONCERN, "More concerned vs equally"), (EXCITED, "More excited vs equally")):
        for m, g in d[d.Predictor == pred].groupby("Model"):
            rows.append({"Analysis": analysis, "Contrast": lab, "Model": m,
                         "N_estimates": len(g),
                         "Sig_p_lt_.05_less_favourable": int(((g[pcol] < .05) & (g[bcol] < 0)).sum()),
                         "Sig_p_lt_.05_more_favourable": int(((g[pcol] < .05) & (g[bcol] > 0)).sum()),
                         "Not_sig": int((g[pcol] >= .05).sum()),
                         "Beta_min": round(g[bcol].min(), 3), "Beta_max": round(g[bcol].max(), 3)})
out = pd.DataFrame(rows)
out.to_csv(OUT / "step05d_concern_summary.csv", index=False)

tot = out.groupby(["Contrast", "Analysis"], sort=False)[
    ["N_estimates", "Sig_p_lt_.05_less_favourable", "Sig_p_lt_.05_more_favourable", "Not_sig"]].sum()
pd.set_option("display.width", 200)
print(tot.to_string())
