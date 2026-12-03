"""
Step 06 - Manuscript tables 2-4 and model-level tests (revision analysis)

Builds the numbers used in the revised manuscript from the step01-05 outputs, plus two quantities
not computed earlier:
  - a robust joint Wald test that all 29 predictor coefficients (all outcome contrasts) are zero,
    for each of the nine models (replaces the earlier likelihood-ratio test, which treated the
    survey weights as frequency counts);
  - Holm adjustment of the 24 "more concerned than excited vs equally" contrasts across the nine
    models (the one association the paper describes as consistent).

Inputs : ../../01_data/ATP W152.csv; ../outputs/step02_main_table.csv, step03_sample_flow.csv,
         step03_balance_summary.csv, step04_model_diagnostics.csv, step04_coefficients_robust.csv,
         step05a_model_summary.csv, step05b_ppo_model_summary.csv, step05c_mi_model_summary.csv,
         step05d_concern_summary.csv
Outputs: ../outputs/step06_table2_domain_contrasts.csv
         ../outputs/step06_table3_samples_models.csv
         ../outputs/step06_table4_sensitivity.csv
         ../outputs/step06_concern_holm.csv
         ../outputs/step06_manuscript_tables.json   (formatted cells for the manuscript builder)
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import numpy as np
import pandas as pd
from scipy import stats

from rev_common import CONCERN, MODELS, OUT, analytic_sample, design, fit_mnl, load

# ---- Table 2: domain estimates and contrasts (step02, unchanged values) ----
t2 = pd.read_csv(OUT / "step02_main_table.csv")
t2.to_csv(OUT / "step06_table2_domain_contrasts.csv", index=False)

# ---- joint robust Wald tests ----
T = load()
wald = []
for mid, fam, dom, item, var, spec in MODELS:
    D = analytic_sample(T, var, spec)
    X, names = design(D)
    y = D[var].to_numpy()
    Y = np.column_stack([(y == c).astype(float) for c, _ in spec["cats"]])
    f = fit_mnl(X, Y, D["WEIGHT_W152"].to_numpy(float))
    k, J = X.shape[1], Y.shape[1]
    idx = [j * k + p for j in range(J) for p in range(1, k)]
    b = f["B"].T.reshape(-1)[idx]
    V = f["V_rob"][np.ix_(idx, idx)]
    chi = float(b @ np.linalg.solve(V, b))
    wald.append({"Model": mid, "Wald_chi2_robust": chi, "Wald_df": len(idx),
                 "Wald_p": float(stats.chi2.sf(chi, len(idx)))})
wald = pd.DataFrame(wald)

# ---- Table 3: analytic samples and model diagnostics ----
flow = pd.read_csv(OUT / "step03_sample_flow.csv")
diag = pd.read_csv(OUT / "step04_model_diagnostics.csv")
bal = pd.read_csv(OUT / "step03_balance_summary.csv")
t3 = flow[["Model", "Outcome_family", "Domain", "Item", "Asked_of", "N_asked", "Excl_not_sure_or_refused_outcome",
           "Excl_covariates_any", "N_analytic", "Pct_of_asked_retained"]].merge(
    diag[["Model", "Kish_effective_N", "N_parameters", "Smallest_outcome_category", "Smallest_outcome_category_n",
          "Min_cell_outcome_x_covariate", "N_cells_lt_10", "N_cells_total"]], on="Model").merge(wald, on="Model").merge(
    bal[["Model", "B1_max_abs_SMD", "B2_max_abs_SMD"]], on="Model")
t3.to_csv(OUT / "step06_table3_samples_models.csv", index=False)

# ---- Holm across the 24 concern contrasts ----
c = pd.read_csv(OUT / "step04_coefficients_robust.csv")
cc = c[c.Predictor == CONCERN][["Model", "Item", "Outcome_Category", "Reference_Outcome", "Adjusted_Ratio",
                                 "CI95_Lower_robust", "CI95_Upper_robust", "p_robust"]].copy()
p = cc.p_robust.to_numpy(); m = len(p); order = np.argsort(p)
adj = np.empty(m); run = 0
for r, i in enumerate(order):
    run = max(run, min(1, (m - r) * p[i])); adj[i] = run
cc["p_Holm_24"] = adj
cc.to_csv(OUT / "step06_concern_holm.csv", index=False)

# ---- Table 4: sensitivity summary ----
s5d = pd.read_csv(OUT / "step05d_concern_summary.csv")
tot = s5d.groupby(["Analysis", "Contrast"], sort=False)[
    ["N_estimates", "Sig_p_lt_.05_less_favourable", "Sig_p_lt_.05_more_favourable"]].sum().reset_index()
a = pd.read_csv(OUT / "step05a_model_summary.csv")
b = pd.read_csv(OUT / "step05b_ppo_model_summary.csv")
mi = pd.read_csv(OUT / "step05c_mi_model_summary.csv")
cmp = pd.read_csv(OUT / "step04_comparison_with_step06B.csv")
extra = pd.DataFrame([
    {"Analysis": "Main (multinomial, robust SE)", "Models_valid": "9/9",
     "Coefficients_p_lt_.05": f"{int((cmp.p_robust < .05).sum())}/{len(cmp)}",
     "Note": f"With model-based SEs (original analysis): {int((cmp.p_Step06B < .05).sum())}/{len(cmp)} aRORs with p < .05"},
    {"Analysis": "Collapsed categories", "Models_valid": f"{int(a.Converged_collapsed.sum())}/9",
     "Coefficients_p_lt_.05": "", "Note": f"Cells < 10: {int(a.Cells_lt10_original.sum())} \u2192 {int(a.Cells_lt10_collapsed.sum())}; "
                                           f"p < .05 status changed for {int(a.Sig_lost.sum() + a.Sig_gained.sum())} of "
                                           f"{int(a.Shared_terms.sum())} aRORs present in both codings"},
    {"Analysis": "Multiple imputation", "Models_valid": "9/9",
     "Coefficients_p_lt_.05": f"{int(mi.Sig05_MI.sum())}/{len(cmp)}",
     "Note": f"{int(mi.Added_by_imputation.min())}\u2013{int(mi.Added_by_imputation.max())} respondents added per model; "
             f"largest fraction of missing information {mi.Max_FMI.max():.2f}"},
    {"Analysis": "Partial proportional odds", "Models_valid": f"{int(b.Status.str.startswith('ok').sum())}/9",
     "Coefficients_p_lt_.05": "", "Note": f"Valid models {int(b.Status.str.startswith('ok').sum())}/9; {int(b.N_free_predictors.min())}\u2013{int(b.N_free_predictors.max())} predictors with threshold-specific coefficients per model"},
])
t4 = tot.merge(extra, on="Analysis", how="left")
t4.to_csv(OUT / "step06_table4_sensitivity.csv", index=False)

pd.set_option("display.width", 250)
print(t3.to_string(index=False))
print(cc[["Model", "Outcome_Category", "Adjusted_Ratio", "p_robust", "p_Holm_24"]].to_string(index=False))
print(t4.to_string(index=False))

# ---- JSON with formatted cell text for the manuscript builder (step06_build_manuscript.js) ----
import json


def fmt_int(x):
    return f"{int(round(x)):,}"


ct = pd.read_csv(OUT / "step02_domain_contrasts.csv")


def holm_txt(fam_, ind, contrast):
    r = ct[(ct.Outcome_family == fam_) & (ct.Indicator == ind) & (ct.Contrast == contrast)]
    assert len(r) == 1, (fam_, ind, contrast)
    p = float(r.p_Holm.iloc[0])
    return "p < .001" if p < .001 else "p = " + f"{p:.3f}"[1:]


CONTRASTS = [("Med-News pp (95% CI)", "Health/Medicine minus News/Journalism"),
             ("Med-Arts pp (95% CI)", "Health/Medicine minus Arts/Creative"),
             ("News-Arts pp (95% CI)", "News/Journalism minus Arts/Creative")]
t2_rows = [{"family": r.Outcome_family, "indicator": r.Indicator,
            "cells": [r["Health/Medicine"], r["News/Journalism"], r["Arts/Creative"]] +
                     [f"{r[col]}; {holm_txt(r.Outcome_family, r.Indicator, con)}" for col, con in CONTRASTS]}
           for _, r in t2.iterrows()]
form = {"Form 1+Form 2": "all", "Form 1": "F1", "Form 2": "F2"}
t3_rows = [{"model": r.Model.replace("Model ", ""), "item": r.Item, "form": form[r.Asked_of],
            "cells": [fmt_int(r.N_asked), fmt_int(r.Excl_not_sure_or_refused_outcome), fmt_int(r.Excl_covariates_any),
                      f"{fmt_int(r.N_analytic)} ({r.Pct_of_asked_retained:.0f})", fmt_int(r.Kish_effective_N),
                      f"{int(r.Smallest_outcome_category_n)}",
                      f"{int(r.N_cells_lt_10)}/{int(r.N_cells_total)}",
                      f"{r.Wald_chi2_robust:.0f} ({int(r.Wald_df)})",
                      f"{r.B1_max_abs_SMD:.2f}", f"{r.B2_max_abs_SMD:.2f}"]}
           for _, r in t3.iterrows()]
t4_rows = []
for an in t4.Analysis.unique():
    g = t4[t4.Analysis == an]
    con = g[g.Contrast.str.startswith("More concerned")].iloc[0]
    exc = g[g.Contrast.str.startswith("More excited")].iloc[0]
    t4_rows.append({"analysis": an, "cells": [
        f"{int(con['Sig_p_lt_.05_less_favourable'])}/{int(con.N_estimates)}",
        f"{int(exc['Sig_p_lt_.05_more_favourable'])}/{int(exc.N_estimates)}",
        con["Coefficients_p_lt_.05"] if isinstance(con["Coefficients_p_lt_.05"], str) and con["Coefficients_p_lt_.05"] else "–",
        con.Note]})
fb = pd.read_csv(OUT / "step03_balance_forms.csv")
form_bal = {"max_abs_smd_weighted": round(float(fb.SMD_weighted.abs().max()), 3),
            "n_categories": int(len(fb)), "n_ge_0.10": int((fb.SMD_weighted.abs() >= 0.10).sum())}
json.dump({"table2": t2_rows, "table3": t3_rows, "table4": t4_rows, "form_balance": form_bal},
          open(OUT / "step06_manuscript_tables.json", "w"), ensure_ascii=False, indent=1)
