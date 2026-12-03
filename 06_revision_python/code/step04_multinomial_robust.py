"""
Step 04 - Refit the nine final multinomial models with robust (sandwich) standard errors (revision analysis)

Specification (identical to Step06B)
    Weighted multinomial (baseline-category) logit, WEIGHT_W152, complete cases on the outcome
    (substantive categories only) and the 11 covariates (29 dummy predictors + intercept).
    Reference outcomes: "AI would do this worse", "Very negative", "Fewer jobs".
    Reference predictor categories: Age 18-29, Man, High school or less, Lower income,
    White non-Hispanic, Moderate, Rep/Lean Rep, AI heard "Nothing at all", "Equally concerned and
    excited", AI interaction "Less often", AI control "None".
    Gender "In some other way" (n = 31) is excluded, as in Step06B.

Estimation
    Weighted maximum (pseudo-)likelihood by Newton-Raphson with the exact Hessian, using the raw
    WEIGHT_W152 values (point estimates and robust SEs do not depend on the scale of the weights).
    Convergence criteria: max |gradient| < 1e-8 and max |step| < 1e-10, at most 100 iterations.

Standard errors
    Robust (sandwich, linearisation) SEs treating each respondent as an independent unit:
        V = n/(n-1) * H^-1 (sum_i w_i^2 s_i s_i') H^-1,
    where H is the weighted negative Hessian and s_i the unweighted score of respondent i.
    These SEs allow for the variation in the weights and for misspecification; they are not full
    design-based SEs (the public file has no replicate weights or strata/PSU).
    For comparison, model-based SEs are also reported: H^-1 with the raw weights (summing to the
    weighted N), as in Step06B (MATLAB); these reproduce the Step06B SEs. Model-based SEs treat the
    weights as frequency counts, so they are not valid for survey weights; the robust SE does not
    depend on the scale of the weights.
    Wald 95% CIs and two-sided p-values use the robust SE.

Diagnostics saved per model
    convergence (iterations, max |gradient|), number of parameters, N, weighted N, Kish effective N,
    Hessian condition number, smallest outcome category, smallest outcome-by-predictor-category cell
    (unweighted), number of cells < 10, largest |beta| and largest robust SE.

Cross-checks
    Coefficients are compared with Step06B (max |difference| reported; must be < 1e-4).
    The claim "More concerned than excited vs Equal" is re-checked with robust SEs in every
    outcome contrast of every model.

Inputs : ../../01_data/ATP W152.csv
         ../../03_outputs/Step06B_All_9_Multinomial_Regression_Corrected.csv  (cross-check only)
Outputs: ../outputs/step04_coefficients_robust.csv
         ../outputs/step04_model_diagnostics.csv
         ../outputs/step04_comparison_with_step06B.csv
         ../outputs/step04_concern_check.csv
         ../outputs/step04_sparse_cells_lt10.csv   (outcome x covariate cells with unweighted n < 10)
"""

from pathlib import Path

import numpy as np
import pandas as pd
from scipy import stats

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DATA = ROOT / "01_data" / "ATP W152.csv"
STEP06B = ROOT / "03_outputs" / "Step06B_All_9_Multinomial_Regression_Corrected.csv"
OUT = HERE.parent / "outputs"
OUT.mkdir(parents=True, exist_ok=True)

T = pd.read_csv(DATA, low_memory=False)

# model id, family, domain, item, variable, reference code, ordered non-reference codes with labels
CAP = [(1, "AI better"), (3, "About the same")]
IMP = [(1, "Very positive"), (2, "Somewhat positive"), (3, "Equal positive/negative"), (4, "Somewhat negative")]
JOB = [(1, "More jobs"), (3, "Little/no difference")]
MODELS = [
    ("Model 01", "Human-AI comparative performance", "Health/Medicine", "Medical diagnosis", "HUMANVAI_a_W152", 2, "AI worse", CAP),
    ("Model 02", "Human-AI comparative performance", "News/Journalism", "News-story writing", "HUMANVAI_b_W152", 2, "AI worse", CAP),
    ("Model 03", "Human-AI comparative performance", "Arts/Creative", "Song writing", "HUMANVAI_d_W152", 2, "AI worse", CAP),
    ("Model 04", "Anticipated future impact", "Health/Medicine", "Medical care", "AIFUTRIMPCT_a_W152", 5, "Very negative", IMP),
    ("Model 05", "Anticipated future impact", "News/Journalism", "News people get", "AIFUTRIMPCT_j_W152", 5, "Very negative", IMP),
    ("Model 06", "Anticipated future impact", "Arts/Creative", "Arts and entertainment", "AIFUTRIMPCT_f_W152", 5, "Very negative", IMP),
    ("Model 07", "Anticipated employment impact", "Health/Medicine", "Medical doctors", "AIJOBIMPCT_e_W152", 2, "Fewer jobs", JOB),
    ("Model 08", "Anticipated employment impact", "News/Journalism", "Journalists", "AIJOBIMPCT_g_W152", 2, "Fewer jobs", JOB),
    ("Model 09", "Anticipated employment impact", "Arts/Creative", "Musicians", "AIJOBIMPCT_i_W152", 2, "Fewer jobs", JOB),
]

# covariate: variable, valid codes, reference code, [(code, Step06B predictor label)] in Step06B order
COVARIATES = [
    ("Age", "F_AGECAT", [1, 2, 3, 4], 1, [(2, "Age: 30-49 vs 18-29"), (3, "Age: 50-64 vs 18-29"), (4, "Age: 65+ vs 18-29")]),
    ("Gender", "F_GENDER", [1, 2], 1, [(2, "Gender: Woman vs Man")]),
    ("Education", "F_EDUCCAT", [1, 2, 3], 3, [(2, "Education: Some college vs High school or less"),
                                              (1, "Education: College graduate+ vs High school or less")]),
    ("Income", "F_INC_TIER2", [1, 2, 3], 1, [(2, "Income: Middle vs Lower"), (3, "Income: Upper vs Lower")]),
    ("Race/ethnicity", "F_RACETHNMOD", [1, 2, 3, 4, 5], 1, [(2, "Race: Black non-Hispanic vs White non-Hispanic"),
                                                            (3, "Race: Hispanic vs White non-Hispanic"),
                                                            (4, "Race: Other vs White non-Hispanic"),
                                                            (5, "Race: Asian non-Hispanic vs White non-Hispanic")]),
    ("Ideology", "F_IDEO", [1, 2, 3, 4, 5], 3, [(1, "Ideology: Very conservative vs Moderate"),
                                                (2, "Ideology: Conservative vs Moderate"),
                                                (4, "Ideology: Liberal vs Moderate"),
                                                (5, "Ideology: Very liberal vs Moderate")]),
    ("Party", "F_PARTYSUM_FINAL", [1, 2], 1, [(2, "Party: Democrat/Lean Democrat vs Republican/Lean Republican")]),
    ("AI awareness", "AI_HEARD_W152", [1, 2, 3], 3, [(2, "AI awareness: A little vs Nothing at all"),
                                                     (1, "AI awareness: A lot vs Nothing at all")]),
    ("Concern vs excitement", "CNCEXC_W152", [1, 2, 3], 3, [(1, "Concern: More excited than concerned vs Equal"),
                                                            (2, "Concern: More concerned than excited vs Equal")]),
    ("AI interaction", "USEAI_W152", [1, 2, 3, 4, 5], 5, [(4, "AI interaction: Several times/week vs Less often"),
                                                          (3, "AI interaction: About once/day vs Less often"),
                                                          (2, "AI interaction: Several times/day vs Less often"),
                                                          (1, "AI interaction: Almost constantly vs Less often")]),
    ("AI control", "AICONTROL1_W152", [1, 2, 3, 4, 5], 5, [(4, "AI control: Not too much vs None"),
                                                           (3, "AI control: Some vs None"),
                                                           (2, "AI control: Quite a bit vs None"),
                                                           (1, "AI control: A great deal vs None")]),
]
CONCERN = "Concern: More concerned than excited vs Equal"
EXCITED = "Concern: More excited than concerned vs Equal"

valid_cov = T["WEIGHT_W152"].notna().to_numpy().copy()
for _, var, valid, _, _ in COVARIATES:
    valid_cov &= T[var].isin(valid).to_numpy()

PRED_NAMES = ["Intercept"] + [lab for *_, dums in COVARIATES for _, lab in dums]


def design(D):
    cols = [np.ones(len(D))]
    for _, var, _, _, dums in COVARIATES:
        for code, _ in dums:
            cols.append((D[var].to_numpy() == code).astype(float))
    return np.column_stack(cols)


def fit_mnl(X, Y, w, max_iter=100):
    """Weighted baseline-category logit. Y: n x J indicator matrix of non-reference outcomes."""
    n, k = X.shape
    J = Y.shape[1]
    B = np.zeros((k, J))
    for it in range(1, max_iter + 1):
        eta = X @ B
        m = np.maximum(eta.max(axis=1, keepdims=True), 0)
        ex = np.exp(eta - m)
        P = ex / (np.exp(-m) + ex.sum(axis=1, keepdims=True))
        R = Y - P
        g = (X * w[:, None]).T @ R                            # k x J
        H = np.zeros((k * J, k * J))
        for a in range(J):
            for b in range(J):
                c = P[:, a] * ((a == b) - P[:, b]) * w
                H[a * k:(a + 1) * k, b * k:(b + 1) * k] = (X * c[:, None]).T @ X
        step = np.linalg.solve(H, g.T.reshape(-1)).reshape(J, k).T
        B += step
        if np.abs(g).max() < 1e-8 and np.abs(step).max() < 1e-10:
            break
    # final quantities at the solution
    eta = X @ B
    m = np.maximum(eta.max(axis=1, keepdims=True), 0)
    ex = np.exp(eta - m)
    P = ex / (np.exp(-m) + ex.sum(axis=1, keepdims=True))
    R = Y - P
    g = (X * w[:, None]).T @ R
    H = np.zeros((k * J, k * J))
    for a in range(J):
        for b in range(J):
            c = P[:, a] * ((a == b) - P[:, b]) * w
            H[a * k:(a + 1) * k, b * k:(b + 1) * k] = (X * c[:, None]).T @ X
    Hinv = np.linalg.inv(H)
    S = np.concatenate([X * (w * R[:, a])[:, None] for a in range(J)], axis=1)   # weighted scores, n x kJ
    V_rob = n / (n - 1) * Hinv @ (S.T @ S) @ Hinv
    p_ref = 1 - P.sum(axis=1)
    ll = float(np.sum(w * (np.log(np.clip(P, 1e-300, None)) * Y).sum(axis=1)
                      + w * np.log(np.clip(p_ref, 1e-300, None)) * (1 - Y.sum(axis=1))))
    return dict(B=B, V_model=Hinv, V_rob=V_rob, iters=it, max_grad=float(np.abs(g).max()),
                cond=float(np.linalg.cond(H)), ll=ll)


coef_rows, diag_rows, sparse_rows = [], [], []
for mid, fam, dom, item, var, ref, ref_lab, cats in MODELS:
    keep = T[var].isin([ref] + [c for c, _ in cats]).to_numpy() & valid_cov
    D = T.loc[keep].reset_index(drop=True)
    X = design(D)
    y = D[var].to_numpy()
    Y = np.column_stack([(y == c).astype(float) for c, _ in cats])
    w_raw = D["WEIGHT_W152"].to_numpy(float)
    n = len(D)
    w = w_raw
    f = fit_mnl(X, Y, w)
    k, J = X.shape[1], len(cats)
    se_m = np.sqrt(np.diag(f["V_model"])).reshape(J, k).T
    se_r = np.sqrt(np.diag(f["V_rob"])).reshape(J, k).T
    for j, (_, clab) in enumerate(cats):
        for p in range(k):
            b, s = f["B"][p, j], se_r[p, j]
            z = b / s
            coef_rows.append({
                "Model": mid, "Family": fam, "Domain": dom, "Item": item, "Model_N": n,
                "Outcome_Category": clab, "Reference_Outcome": ref_lab, "Predictor": PRED_NAMES[p],
                "Beta": b, "SE_robust": s, "SE_model_based": se_m[p, j], "SE_ratio_robust_to_model": s / se_m[p, j],
                "Adjusted_Ratio": np.exp(b), "CI95_Lower_robust": np.exp(b - 1.959964 * s),
                "CI95_Upper_robust": np.exp(b + 1.959964 * s), "z_robust": z,
                "p_robust": 2 * stats.norm.sf(abs(z))})

    # sparse-cell diagnostics (unweighted): outcome category x every covariate category
    cells = []
    olab = dict([(ref, ref_lab)] + cats)
    for cname, cvar, valid, _, _ in COVARIATES:
        ct = pd.crosstab(D[cvar], D[var]).reindex(index=valid, columns=[ref] + [c for c, _ in cats], fill_value=0)
        cells.extend(ct.to_numpy().ravel().tolist())
        for code in valid:
            for oc in ct.columns:
                if ct.loc[code, oc] < 10:
                    sparse_rows.append({"Model": mid, "Item": item, "Covariate": cname, "Covariate_code": code,
                                        "Outcome_Category": olab[oc], "Cell_n": int(ct.loc[code, oc]),
                                        "Covariate_category_n": int(ct.loc[code].sum())})
    cells = np.array(cells)
    outc = pd.Series(y).value_counts()
    diag_rows.append({
        "Model": mid, "Item": item, "Outcome_variable": var, "N_analytic": n,
        "Weighted_N_raw": round(w_raw.sum(), 1),
        "Kish_effective_N": round(w_raw.sum() ** 2 / np.sum(w_raw ** 2), 1),
        "N_outcome_categories": J + 1, "N_parameters": k * J,
        "Respondents_per_parameter": round(n / (k * J), 1),
        "Converged": bool(f["max_grad"] < 1e-6), "Iterations": f["iters"], "Max_abs_gradient": f["max_grad"],
        "Hessian_condition_number": f["cond"], "Weighted_log_likelihood": f["ll"],
        "Smallest_outcome_category_n": int(outc.min()),
        "Smallest_outcome_category": dict([(ref, ref_lab)] + cats)[outc.idxmin()],
        "Min_cell_outcome_x_covariate": int(cells.min()), "N_cells_lt_10": int((cells < 10).sum()),
        "N_cells_lt_5": int((cells < 5).sum()), "N_cells_total": int(cells.size),
        "Max_abs_beta_excl_intercept": float(np.abs(f["B"][1:]).max()),
        "Max_SE_robust": float(se_r[1:].max()),
        "Median_SE_ratio_robust_to_model": float(np.median(se_r[1:] / se_m[1:])),
        "Max_SE_ratio_robust_to_model": float((se_r[1:] / se_m[1:]).max())})

coef = pd.DataFrame(coef_rows)
diag = pd.DataFrame(diag_rows)

# ------------------------------------------------------------------
# Cross-check with Step06B (MATLAB)
# ------------------------------------------------------------------
old = pd.read_csv(STEP06B)
new = coef[coef.Predictor != "Intercept"]
mm = new.merge(old[["Model", "Outcome_Category", "Predictor", "Beta", "SE", "p_Value"]],
               on=["Model", "Outcome_Category", "Predictor"], how="outer", suffixes=("", "_Step06B"),
               indicator=True)
assert (mm["_merge"] == "both").all(), "predictor/outcome rows do not line up with Step06B"
mm["Beta_abs_diff"] = (mm.Beta - mm.Beta_Step06B).abs()
mm["SE_model_abs_diff"] = (mm.SE_model_based - mm.SE).abs()
assert mm.Beta_abs_diff.max() < 1e-4, f"betas differ from Step06B: {mm.Beta_abs_diff.max()}"
assert mm.SE_model_abs_diff.max() < 1e-4, f"model-based SEs differ from Step06B: {mm.SE_model_abs_diff.max()}"
mm["Sig05_Step06B"] = mm.p_Value < .05
mm["Sig05_robust"] = mm.p_robust < .05
mm["Significance_change"] = np.select(
    [mm.Sig05_Step06B & ~mm.Sig05_robust, ~mm.Sig05_Step06B & mm.Sig05_robust],
    ["lost (p<.05 -> p>=.05)", "gained (p>=.05 -> p<.05)"], "no change")
comp = mm[["Model", "Item", "Outcome_Category", "Predictor", "Beta", "Beta_Step06B", "Beta_abs_diff",
           "SE", "SE_model_based", "SE_model_abs_diff", "SE_robust", "SE_ratio_robust_to_model",
           "p_Value", "p_robust", "Significance_change"]].rename(
    columns={"SE": "SE_Step06B", "p_Value": "p_Step06B"})

# ------------------------------------------------------------------
# Re-check the concern claim
# ------------------------------------------------------------------
cc = coef[coef.Predictor.isin([CONCERN, EXCITED])][
    ["Model", "Item", "Outcome_Category", "Reference_Outcome", "Predictor", "Beta", "SE_robust",
     "Adjusted_Ratio", "CI95_Lower_robust", "CI95_Upper_robust", "p_robust"]].copy()
cc["Direction"] = np.where(cc.Beta > 0, "higher odds than reference outcome", "lower odds than reference outcome")
cc["Sig05_robust"] = cc.p_robust < .05

coef.to_csv(OUT / "step04_coefficients_robust.csv", index=False)
diag.to_csv(OUT / "step04_model_diagnostics.csv", index=False)
comp.to_csv(OUT / "step04_comparison_with_step06B.csv", index=False)
cc.to_csv(OUT / "step04_concern_check.csv", index=False)
pd.DataFrame(sparse_rows).to_csv(OUT / "step04_sparse_cells_lt10.csv", index=False)

pd.set_option("display.width", 250)
print(diag[["Model", "N_analytic", "Kish_effective_N", "N_parameters", "Converged", "Iterations",
            "Max_abs_gradient", "Smallest_outcome_category_n", "Min_cell_outcome_x_covariate",
            "N_cells_lt_10", "Median_SE_ratio_robust_to_model", "Max_SE_ratio_robust_to_model"]].to_string(index=False))
print("\nMax |beta - Step06B| :", mm.Beta_abs_diff.max())
print("Max |model SE - Step06B SE| :", mm.SE_model_abs_diff.max())
print("\nSignificance changes at .05:\n", comp.Significance_change.value_counts().to_string())
print(comp[comp.Significance_change != "no change"][["Model", "Outcome_Category", "Predictor", "p_Step06B", "p_robust"]].to_string(index=False))
print("\nConcern check (robust):")
print(cc.to_string(index=False))
