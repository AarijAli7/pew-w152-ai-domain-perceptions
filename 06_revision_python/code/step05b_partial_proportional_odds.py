"""
Step 05b - Sensitivity analysis: partial proportional-odds models (revision analysis)

Why: the proportional-odds (PO) assumption was rejected in all nine ordinal models (Step05), and
the main analysis therefore uses multinomial logit. A partial proportional-odds (PPO) model keeps
the ordering of the outcome and lets only the predictors that violate PO vary across thresholds.

Outcome order (low -> high, least -> most favourable to AI):
    Comparative performance : AI worse < About the same < AI better
    Future impact           : Very negative < Somewhat negative < Equal < Somewhat positive < Very positive
    Employment impact       : Fewer jobs < Little/no difference < More jobs
Model: P(Y > j | x) = logistic(alpha_j + x'beta_j); same 29 predictors, weights, analytic samples
and robust (sandwich) SEs as step04. Positive beta = higher odds of a more favourable answer.

Fixed procedure, applied to all nine models:
    1. Brant-type test: fit a separate weighted binary logit for each threshold (Y > j); for each
       predictor, robust Wald test that its coefficients are equal across thresholds, using the joint
       sandwich covariance of the stacked binary fits. Predictors with p < .05 are made free.
       (The unconstrained generalized ordered logit was not used as a starting point because in
       several models it gives negative predicted probabilities, so its likelihood and tests are
       not valid.)
    2. Fit the PPO model with those predictors free and all others parallel.
    3. If the fit is not valid (see below), make the free predictor with the largest Brant p-value
       parallel and refit; repeat until the fit is valid or no predictor is free (= PO model).
    Also fitted: the full PO model (all parallel), for reference.
A fit is reported as failed if it does not converge (max |gradient| >= 1e-4 or Hessian not
positive definite) or gives a negative predicted category probability for any respondent.

Outputs: ../outputs/step05b_ppo_coefficients.csv     (final PPO: beta for each threshold, robust SE, p)
         ../outputs/step05b_ppo_model_summary.csv    (status, free predictors, fit, concern check)
         ../outputs/step05b_brant_tests.csv          (Brant-type test for every predictor)
         ../outputs/step05b_ppo_fit_log.csv          (each PPO fit attempted and its validity)
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import numpy as np
import pandas as pd
from scipy import stats

from rev_common import (CONCERN, EXCITED, MODELS, OUT, Z975, _go_jacobian, analytic_sample, design,
                        fit_gologit, fit_mnl, gologit_beta_table, load)

ALPHA = 0.05


def brant_tests(X, y, w, Jm1):
    """Separate weighted binary logits for each threshold; robust Wald test of equal slopes."""
    n, k = X.shape
    Bs, Hinvs, Ss = [], [], []
    for j in range(Jm1):
        d = (y > j).astype(float)[:, None]
        f = fit_mnl(X, d, w, robust=False)
        b = f["B"][:, 0]
        pr = 1 / (1 + np.exp(-(X @ b)))
        Ss.append(X * (w * (d[:, 0] - pr))[:, None])
        Hinvs.append(f["V_model"]); Bs.append(b)
    S = np.concatenate(Ss, axis=1)
    Hinv = np.zeros((k * Jm1, k * Jm1))
    for j in range(Jm1):
        Hinv[j * k:(j + 1) * k, j * k:(j + 1) * k] = Hinvs[j]
    V = n / (n - 1) * Hinv @ (S.T @ S) @ Hinv
    bvec = np.concatenate(Bs)
    out = {}
    for p in range(1, k):
        idx = [j * k + p for j in range(Jm1)]
        C = np.zeros((Jm1 - 1, Jm1))
        for r in range(Jm1 - 1):
            C[r, r], C[r, r + 1] = 1, -1
        dd = C @ bvec[idx]
        chi = float(dd @ np.linalg.solve(C @ V[np.ix_(idx, idx)] @ C.T, dd))
        out[p] = (chi, Jm1 - 1, float(stats.chi2.sf(chi, Jm1 - 1)),
                  "; ".join(f"{bvec[j * k + p]:.2f}" for j in range(Jm1)))
    return out


def remap_start(fit, free_new, k, Jm1):
    """Start values for a new parallel/free pattern from an existing fit (least squares)."""
    full = fit["M"] @ fit["theta"]
    return np.linalg.lstsq(_go_jacobian(k, Jm1, free_new), full, rcond=None)[0]


T = load()
coef_rows, summ, log, log_brant = [], [], [], []
for mid, fam, dom, item, var, spec in MODELS:
    D = analytic_sample(T, var, spec)
    X, names = design(D)
    k = X.shape[1]
    yr = D[var].to_numpy()
    y = np.array([spec["order"].index(v) for v in yr])
    Jm1 = int(y.max())
    w = D["WEIGHT_W152"].to_numpy(float)
    n = len(D)

    po = fit_gologit(X, y, w, np.zeros(k - 1, bool))
    full_fit = fit_gologit(X, y, w, np.ones(k - 1, bool), start=remap_start(po, np.ones(k - 1, bool), k, Jm1))
    Ymn = np.column_stack([(yr == c).astype(float) for c, _ in spec["cats"]])
    mnl = fit_mnl(X, Ymn, w, robust=False)

    bt = brant_tests(X, y, w, Jm1)
    for p, (chi, df, pv, bs) in bt.items():
        log_brant.append({"Model": mid, "Predictor": names[p], "Binary_logit_betas_by_threshold": bs,
                          "Wald_chi2": chi, "df": df, "p": pv, "Free_initially": pv < ALPHA})
    free = np.array([bt[p][2] < ALPHA for p in range(1, k)])
    n_initial_free = int(free.sum())
    attempt = 0
    while True:
        attempt += 1
        fit = fit_gologit(X, y, w, free, start=remap_start(po, free, k, Jm1))
        log.append({"Model": mid, "Attempt": attempt, "N_free": int(free.sum()), "Valid": fit["converged"],
                    "Max_abs_gradient": fit["max_grad"], "Hessian_PD": fit["hess_ok"],
                    "Respondents_negative_prob": fit["n_negative_prob"], "Min_category_prob": fit["min_prob"]})
        if fit["converged"] or not free.any():
            break
        worst = max((p for p in range(1, k) if free[p - 1]), key=lambda p: bt[p][2])
        free = free.copy(); free[worst - 1] = False
    if fit["converged"]:
        status = "ok" if attempt == 1 else f"ok after making {attempt - 1} predictor(s) parallel"
    else:
        status = (f"failed: max|grad|={fit['max_grad']:.1e}, Hessian PD={fit['hess_ok']}, "
                  f"respondents with negative probability={fit['n_negative_prob']}")

    rows, _, _ = gologit_beta_table(fit, names, Jm1)
    for j, pname, b, s in rows:
        if pname == "Intercept":
            continue
        pi = names.index(pname)
        coef_rows.append({"Model": mid, "Item": item, "Model_N": n,
                          "Threshold": f"{' / '.join(spec['order_labels'][j + 1:])} vs {' / '.join(spec['order_labels'][:j + 1])}",
                          "Threshold_index": j + 1, "Predictor": pname,
                          "Parallel": not free[pi - 1], "Beta": b, "SE_robust": s, "Odds_ratio": np.exp(b),
                          "CI95_Lower": np.exp(b - Z975 * s), "CI95_Upper": np.exp(b + Z975 * s),
                          "p_robust": 2 * stats.norm.sf(abs(b / s))})
    cdf = pd.DataFrame([r for r in coef_rows if r["Model"] == mid])
    cc = cdf[cdf.Predictor == CONCERN]
    ce = cdf[cdf.Predictor == EXCITED]

    def aic(f, npar):
        return -2 * f["ll"] + 2 * npar
    summ.append({
        "Model": mid, "Item": item, "N": n, "Outcome_categories": Jm1 + 1, "Status": status,
        "Full_gologit_negative_prob_respondents": full_fit["n_negative_prob"],
        "PO_negative_prob_respondents": po["n_negative_prob"],
        "N_failing_Brant_p_lt_.05": n_initial_free, "N_free_predictors": int(free.sum()), "N_parallel_predictors": int((~free).sum()),
        "Free_predictors": "; ".join(names[p] for p in range(1, k) if free[p - 1]),
        "Parameters_PO": po["npar"], "Parameters_PPO": fit["npar"], "Parameters_MNL": k * (Jm1),
        "Pseudo_AIC_PO": aic(po, po["npar"]), "Pseudo_AIC_PPO": aic(fit, fit["npar"]),
        "Pseudo_AIC_MNL": aic(mnl, k * Jm1),
        "Concern_parallel": bool(cc.Parallel.iloc[0]),
        "Concern_sig_negative": f"{int(((cc.p_robust < .05) & (cc.Beta < 0)).sum())}/{len(cc)}",
        "Concern_beta_range": f"{cc.Beta.min():.2f} to {cc.Beta.max():.2f}",
        "Excited_parallel": bool(ce.Parallel.iloc[0]),
        "Excited_sig_positive": f"{int(((ce.p_robust < .05) & (ce.Beta > 0)).sum())}/{len(ce)}",
        "Excited_beta_range": f"{ce.Beta.min():.2f} to {ce.Beta.max():.2f}",
    })
    print(mid, status, "free:", int(free.sum()), flush=True)

coef = pd.DataFrame(coef_rows)
summ = pd.DataFrame(summ)
coef.to_csv(OUT / "step05b_ppo_coefficients.csv", index=False)
summ.to_csv(OUT / "step05b_ppo_model_summary.csv", index=False)
pd.DataFrame(log).to_csv(OUT / "step05b_ppo_fit_log.csv", index=False)
pd.DataFrame(log_brant).to_csv(OUT / "step05b_brant_tests.csv", index=False)

pd.set_option("display.width", 250); pd.set_option("display.max_colwidth", 120)
print(summ.drop(columns=["Free_predictors"]).to_string(index=False))
print(summ[["Model", "Free_predictors"]].to_string(index=False))
