"""
Step 05a - Sensitivity analysis: sparse covariate categories collapsed (revision analysis)

Fixed collapsing rules, set before fitting and applied identically to all nine models.
Outcome categories are never collapsed. The analytic samples are the same as in step04.
    Ideology        : Very conservative + Conservative -> Conservative; Moderate (reference);
                      Liberal + Very liberal -> Liberal                              (5 -> 3 groups)
    Race/ethnicity  : Other non-Hispanic + Asian non-Hispanic -> Asian or other non-Hispanic (5 -> 4)
    AI interaction  : Almost constantly + Several times a day -> At least several times a day (5 -> 4)
    AI control      : A great deal + Quite a bit -> A great deal/quite a bit          (5 -> 4)
    AI awareness    : Nothing at all + A little -> A little or nothing (reference)     (3 -> 2)
    Income          : unchanged (three tiers; no tier had a cell < 10 outside Model 05 "Very positive")
    Age, gender, education, party, concern vs excitement: unchanged.
These are the covariates with outcome-by-category cells of unweighted n < 10 in step04
(step04_sparse_cells_lt10.csv).

Model: weighted multinomial logit, robust (sandwich) SEs, as in step04 (rev_common.fit_mnl).

Outputs: ../outputs/step05a_coefficients_collapsed.csv
         ../outputs/step05a_original_vs_collapsed.csv   (predictors defined identically in both fits)
         ../outputs/step05a_model_summary.csv
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import numpy as np
import pandas as pd
from scipy import stats

from rev_common import (CONCERN, COVARIATES, EXCITED, MODELS, OUT, Z975, analytic_sample, design,
                        fit_mnl, load)

COLLAPSED = []
for name, var, valid, dums in COVARIATES:
    if name == "Ideology":
        dums = [((1, 2), "Ideology: Conservative (incl. very) vs Moderate"),
                ((4, 5), "Ideology: Liberal (incl. very) vs Moderate")]
    elif name == "Race/ethnicity":
        dums = [(2, "Race: Black non-Hispanic vs White non-Hispanic"),
                (3, "Race: Hispanic vs White non-Hispanic"),
                ((4, 5), "Race: Asian or other non-Hispanic vs White non-Hispanic")]
    elif name == "AI interaction":
        dums = [(4, "AI interaction: Several times/week vs Less often"),
                (3, "AI interaction: About once/day vs Less often"),
                ((1, 2), "AI interaction: At least several times/day vs Less often")]
    elif name == "AI control":
        dums = [(4, "AI control: Not too much vs None"),
                (3, "AI control: Some vs None"),
                ((1, 2), "AI control: A great deal/quite a bit vs None")]
    elif name == "AI awareness":
        dums = [(1, "AI awareness: A lot vs A little or nothing")]
    COLLAPSED.append((name, var, valid, dums))

T = load()
rows, summ = [], []
for mid, fam, dom, item, var, spec in MODELS:
    D = analytic_sample(T, var, spec)
    y = D[var].to_numpy()
    Y = np.column_stack([(y == c).astype(float) for c, _ in spec["cats"]])
    w = D["WEIGHT_W152"].to_numpy(float)
    J = len(spec["cats"])
    cells_lt10 = {}
    for tag, cov in (("original", COVARIATES), ("collapsed", COLLAPSED)):
        X, names = design(D, cov)
        f = fit_mnl(X, Y, w)
        k = X.shape[1]
        se = np.sqrt(np.diag(f["V_rob"])).reshape(J, k).T
        for j, (_, clab) in enumerate(spec["cats"]):
            for p in range(1, k):
                b, s = f["B"][p, j], se[p, j]
                rows.append({"Model": mid, "Item": item, "Model_N": len(D), "Coding": tag,
                             "Outcome_Category": clab, "Reference_Outcome": spec["ref"][1],
                             "Predictor": names[p], "Beta": b, "SE_robust": s, "Adjusted_Ratio": np.exp(b),
                             "CI95_Lower": np.exp(b - Z975 * s), "CI95_Upper": np.exp(b + Z975 * s),
                             "p_robust": 2 * stats.norm.sf(abs(b / s))})
        # sparse cells: outcome x dummy-defined category (reference category included)
        n_lt10, cmin = 0, 10 ** 9
        for _, cvar, valid, dums in cov:
            x = D[cvar].to_numpy()
            groups = [np.isin(x, c if isinstance(c, tuple) else (c,)) for c, _ in dums]
            groups.append(~np.any(groups, axis=0))           # reference category
            for g in groups:
                for oc in [spec["ref"][0]] + [c for c, _ in spec["cats"]]:
                    m = int((g & (y == oc)).sum()); n_lt10 += m < 10; cmin = min(cmin, m)
        cells_lt10[tag] = (n_lt10, cmin, f["converged"], k * J)
    summ.append({"Model": mid, "Item": item, "N": len(D),
                 "Parameters_original": cells_lt10["original"][3], "Parameters_collapsed": cells_lt10["collapsed"][3],
                 "Cells_lt10_original": cells_lt10["original"][0], "Min_cell_original": cells_lt10["original"][1],
                 "Cells_lt10_collapsed": cells_lt10["collapsed"][0], "Min_cell_collapsed": cells_lt10["collapsed"][1],
                 "Converged_original": cells_lt10["original"][2], "Converged_collapsed": cells_lt10["collapsed"][2]})

coef = pd.DataFrame(rows)
summ = pd.DataFrame(summ)

# original vs collapsed for predictors defined identically in both codings
o = coef[coef.Coding == "original"].drop(columns="Coding")
c = coef[coef.Coding == "collapsed"].drop(columns="Coding")
comp = o.merge(c, on=["Model", "Item", "Model_N", "Outcome_Category", "Reference_Outcome", "Predictor"],
               suffixes=("_original", "_collapsed"))
comp["Beta_change"] = comp.Beta_collapsed - comp.Beta_original
comp["Same_sign"] = np.sign(comp.Beta_collapsed) == np.sign(comp.Beta_original)
comp["Sig05_original"] = comp.p_robust_original < .05
comp["Sig05_collapsed"] = comp.p_robust_collapsed < .05
comp["Significance_change"] = np.select(
    [comp.Sig05_original & ~comp.Sig05_collapsed, ~comp.Sig05_original & comp.Sig05_collapsed],
    ["lost", "gained"], "no change")

for m in summ.Model:
    g = comp[comp.Model == m]
    summ.loc[summ.Model == m, "Shared_terms"] = len(g)
    summ.loc[summ.Model == m, "Max_abs_beta_change"] = round(g.Beta_change.abs().max(), 3)
    summ.loc[summ.Model == m, "Sign_changes"] = int((~g.Same_sign).sum())
    summ.loc[summ.Model == m, "Sig_lost"] = int((g.Significance_change == "lost").sum())
    summ.loc[summ.Model == m, "Sig_gained"] = int((g.Significance_change == "gained").sum())
    cc = c[(c.Model == m) & (c.Predictor == CONCERN)]
    summ.loc[summ.Model == m, "Concern_sig_same_direction"] = (
        f"{int(((cc.p_robust < .05) & (cc.Beta < 0)).sum())}/{len(cc)}")
    ce = c[(c.Model == m) & (c.Predictor == EXCITED)]
    summ.loc[summ.Model == m, "Excited_sig"] = f"{int((ce.p_robust < .05).sum())}/{len(ce)}"

coef.to_csv(OUT / "step05a_coefficients_collapsed.csv", index=False)
comp.to_csv(OUT / "step05a_original_vs_collapsed.csv", index=False)
summ.to_csv(OUT / "step05a_model_summary.csv", index=False)

pd.set_option("display.width", 250)
print(summ.to_string(index=False))
print("\nSignificance changes:\n", comp.Significance_change.value_counts().to_string())
print(comp[comp.Significance_change != "no change"][["Model", "Outcome_Category", "Predictor",
                                                      "p_robust_original", "p_robust_collapsed"]].to_string(index=False))
