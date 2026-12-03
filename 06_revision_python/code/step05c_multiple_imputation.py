"""
Step 05c - Secondary sensitivity analysis: multiple imputation of missing covariates (revision analysis)

Purpose: the complete-case models (step04) drop 228-478 respondents per model because of an
unusable covariate value (mainly income, then party), and those respondents differ from the
included ones (step03, balance B2). This analysis re-estimates the nine models after imputing the
missing covariate values. It does NOT address respondents excluded because the outcome itself was
"Not sure" or refused: they remain excluded, as in the main analysis.

Sample per model: asked the item, substantive outcome, non-missing weight, and gender not
"In some other way" (that category is excluded by definition in all models, not treated as missing).

Treated as missing and imputed: "Refused" (99) / "Don't know/Refused/Web blank" on any covariate,
and party summary code 9 ("DK/Refused/No lean"). In W152, code 9 consists of respondents who did not
give a party lean when asked (independents / something else who refused the lean question) or
refused party ID altogether (F_PARTY_FINAL x F_PARTYLN_FINAL), so it is treated as missing.

Imputation (multivariate imputation by chained equations, written out here):
    - each incomplete covariate is imputed from a multinomial (or binary) logit on the dummies of
      all other covariates, the outcome categories of that model, and log(WEIGHT_W152);
    - "proper" imputation: coefficients are drawn from N(estimate, covariance) before categories
      are drawn from the predicted probabilities (a small ridge penalty, 0.01, keeps the
      imputation models stable for sparse categories);
    - starting values drawn from the observed marginal distribution; 10 iterations per imputation;
    - M = 20 imputations; seed 20261203; imputation is done separately for each of the nine models
      (the outcome must be in the imputation model).
Analysis model in each completed dataset: same weighted multinomial logit, 29 predictors, robust SEs
(step04). Pooled with Rubin's rules; degrees of freedom by Rubin (1987); fraction of missing
information (FMI) reported.

Outputs: ../outputs/step05c_mi_coefficients.csv          (pooled estimates)
         ../outputs/step05c_mi_vs_complete_case.csv     (comparison with step04)
         ../outputs/step05c_mi_model_summary.csv
         ../outputs/step05c_mi_missingness.csv          (missing values imputed per covariate and model)
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import numpy as np
import pandas as pd
from scipy import stats

from rev_common import (CONCERN, COVARIATES, EXCITED, MODELS, OUT, Z975, design, fit_mnl, load)

M_IMP, N_ITER, SEED, RIDGE = 20, 10, 20261203, 0.01
STEP04 = OUT / "step04_coefficients_robust.csv"

rng = np.random.default_rng(SEED)
T = load()


def dummies(x, codes):
    """All but the first code as dummies."""
    return np.column_stack([(x == c).astype(float) for c in codes[1:]])


def impute_model(D, var, spec):
    names = [c[0] for c in COVARIATES]
    vals = {nm: D[v].to_numpy().astype(float) for nm, v, _, _ in COVARIATES}
    valid = {nm: vl for nm, _, vl, _ in COVARIATES}
    miss = {nm: ~np.isin(vals[nm], valid[nm]) for nm in names}
    yv = D[var].to_numpy()
    ycodes = [spec["ref"][0]] + [c for c, _ in spec["cats"]]
    Ydum = dummies(yv, ycodes)
    logw = np.log(D["WEIGHT_W152"].to_numpy(float))[:, None]
    incomplete = [nm for nm in names if miss[nm].any()]
    warm = {}
    # starting values from the observed marginal
    cur = {nm: vals[nm].copy() for nm in names}
    for nm in incomplete:
        obs = cur[nm][~miss[nm]]
        cur[nm][miss[nm]] = rng.choice(obs, size=miss[nm].sum(), replace=True)
    for _ in range(N_ITER):
        for nm in incomplete:
            others = [dummies(cur[o], valid[o]) for o in names if o != nm]
            Z = np.column_stack([np.ones(len(D))] + others + [Ydum, logw])
            codes = valid[nm]
            o = ~miss[nm]
            Yt = dummies(cur[nm][o], codes)
            f = fit_mnl(Z[o], Yt, np.ones(o.sum()), robust=False, ridge=RIDGE, start=warm.get(nm))
            warm[nm] = f["B"]
            k, J = f["B"].shape
            draw = rng.multivariate_normal(f["B"].T.reshape(-1), f["V_model"], method="eigh")
            Bd = draw.reshape(J, k).T
            eta = np.column_stack([np.zeros(miss[nm].sum()), Z[miss[nm]] @ Bd])
            P = np.exp(eta - eta.max(axis=1, keepdims=True)); P /= P.sum(axis=1, keepdims=True)
            u = rng.random(len(P))[:, None]
            idx = (P.cumsum(axis=1) < u).sum(axis=1)
            cur[nm][miss[nm]] = np.array(codes)[np.minimum(idx, len(codes) - 1)]
    Dc = D.copy()
    for nm, v, _, _ in COVARIATES:
        Dc[v] = cur[nm]
    return Dc, {nm: int(miss[nm].sum()) for nm in names}


coef_rows, summ, miss_rows = [], [], []
for mid, fam, dom, item, var, spec in MODELS:
    ycodes = [spec["ref"][0]] + [c for c, _ in spec["cats"]]
    keep = (T[var].isin(ycodes) & T["WEIGHT_W152"].notna() & (T["F_GENDER"] != 3)).to_numpy()
    D = T.loc[keep].reset_index(drop=True)
    n = len(D)
    yv = D[var].to_numpy()
    Y = np.column_stack([(yv == c).astype(float) for c, _ in spec["cats"]])
    w = D["WEIGHT_W152"].to_numpy(float)
    J = len(spec["cats"])
    Bs, Vs = [], []
    for m in range(M_IMP):
        Dc, nmiss = impute_model(D, var, spec)
        X, names = design(Dc)
        f = fit_mnl(X, Y, w)
        assert f["converged"], f"{mid} imputation {m + 1} did not converge"
        Bs.append(f["B"].T.reshape(-1)); Vs.append(f["V_rob"])
    k = X.shape[1]
    Bs, Vs = np.array(Bs), np.array(Vs)
    qbar = Bs.mean(axis=0)
    U = Vs.mean(axis=0)
    Bv = np.cov(Bs.T, ddof=1)
    Ttot = U + (1 + 1 / M_IMP) * Bv
    u_d, b_d, t_d = np.diag(U), np.diag(Bv), np.diag(Ttot)
    r = (1 + 1 / M_IMP) * b_d / u_d
    df = (M_IMP - 1) * (1 + 1 / r) ** 2
    fmi = (r + 2 / (df + 3)) / (r + 1)
    se = np.sqrt(t_d)
    for j, (_, clab) in enumerate(spec["cats"]):
        for p in range(1, k):
            i = j * k + p
            tq = stats.t.ppf(0.975, df[i])
            coef_rows.append({"Model": mid, "Item": item, "N_MI": n, "Outcome_Category": clab,
                              "Reference_Outcome": spec["ref"][1], "Predictor": names[p],
                              "Beta_MI": qbar[i], "SE_MI": se[i], "Adjusted_Ratio_MI": np.exp(qbar[i]),
                              "CI95_Lower_MI": np.exp(qbar[i] - tq * se[i]),
                              "CI95_Upper_MI": np.exp(qbar[i] + tq * se[i]),
                              "df_Rubin": df[i], "FMI": fmi[i],
                              "p_MI": 2 * stats.t.sf(abs(qbar[i] / se[i]), df[i])})
    miss_rows.append({"Model": mid, "Item": item, "N_MI": n, **{f"Missing_{k_}": v for k_, v in nmiss.items()},
                      "Respondents_with_any_missing": int((~np.all([D[v].isin(vl).to_numpy() for _, v, vl, _ in COVARIATES], axis=0)).sum())})
    print(mid, "done", flush=True)

mi = pd.DataFrame(coef_rows)
cc4 = pd.read_csv(STEP04)
cc4 = cc4[cc4.Predictor != "Intercept"][["Model", "Outcome_Category", "Predictor", "Model_N", "Beta", "SE_robust", "p_robust"]]
comp = mi.merge(cc4, on=["Model", "Outcome_Category", "Predictor"], how="left").rename(
    columns={"Model_N": "N_complete_case", "Beta": "Beta_CC", "SE_robust": "SE_CC", "p_robust": "p_CC"})
assert comp.Beta_CC.notna().all()
comp["Beta_change"] = comp.Beta_MI - comp.Beta_CC
comp["Same_sign"] = np.sign(comp.Beta_MI) == np.sign(comp.Beta_CC)
comp["Significance_change"] = np.select(
    [(comp.p_CC < .05) & (comp.p_MI >= .05), (comp.p_CC >= .05) & (comp.p_MI < .05)], ["lost", "gained"], "no change")

summ = []
for (mid, item), g in comp.groupby(["Model", "Item"]):
    c = g[g.Predictor == CONCERN]; e = g[g.Predictor == EXCITED]
    summ.append({"Model": mid, "Item": item, "N_complete_case": int(g.N_complete_case.iloc[0]),
                 "N_MI": int(g.N_MI.iloc[0]), "Added_by_imputation": int(g.N_MI.iloc[0] - g.N_complete_case.iloc[0]),
                 "Max_abs_beta_change": round(g.Beta_change.abs().max(), 3),
                 "Median_abs_beta_change": round(g.Beta_change.abs().median(), 3),
                 "Sign_changes": int((~g.Same_sign).sum()),
                 "Sign_changes_with_p_lt_.05_in_either": int((~g.Same_sign & ((g.p_CC < .05) | (g.p_MI < .05))).sum()),
                 "Sig05_CC": int((g.p_CC < .05).sum()), "Sig05_MI": int((g.p_MI < .05).sum()),
                 "Sig_lost": int((g.Significance_change == "lost").sum()),
                 "Sig_gained": int((g.Significance_change == "gained").sum()),
                 "Max_FMI": round(g.FMI.max(), 3),
                 "Concern_sig_negative_MI": f"{int(((c.p_MI < .05) & (c.Beta_MI < 0)).sum())}/{len(c)}",
                 "Excited_sig_MI": f"{int((e.p_MI < .05).sum())}/{len(e)}"})
summ = pd.DataFrame(summ)

mi.to_csv(OUT / "step05c_mi_coefficients.csv", index=False)
comp.to_csv(OUT / "step05c_mi_vs_complete_case.csv", index=False)
summ.to_csv(OUT / "step05c_mi_model_summary.csv", index=False)
pd.DataFrame(miss_rows).to_csv(OUT / "step05c_mi_missingness.csv", index=False)

pd.set_option("display.width", 250)
print(summ.to_string(index=False))
print(pd.DataFrame(miss_rows).to_string(index=False))
print(comp[comp.Significance_change != "no change"][["Model", "Outcome_Category", "Predictor", "p_CC", "p_MI"]].to_string(index=False))
