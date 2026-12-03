"""
Shared definitions for the step 05 sensitivity scripts (revision analysis).

Contains the nine-model specification and covariate coding of Step06B / step04, a design-matrix
builder that also accepts collapsed covariate codings, and two weighted estimators with robust
(sandwich) SEs:
    fit_mnl   - baseline-category (multinomial) logit, Newton-Raphson
    fit_gologit - generalized ordered logit with any subset of predictors held parallel
                  (partial proportional odds; all parallel = proportional odds; none = gologit)
Robust variance: n/(n-1) * H^-1 (sum_i w_i^2 s_i s_i') H^-1, respondents as independent units.
"""

from pathlib import Path

import numpy as np
import pandas as pd
from scipy import optimize, special

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DATA = ROOT / "01_data" / "ATP W152.csv"
OUT = HERE.parent / "outputs"
OUT.mkdir(parents=True, exist_ok=True)

Z975 = 1.959963984540054

# Outcome categories: (code, label); reference first. ORDER gives the low-to-high order for ordinal models.
CAP = dict(ref=(2, "AI worse"), cats=[(1, "AI better"), (3, "About the same")],
           order=[2, 3, 1], order_labels=["AI worse", "About the same", "AI better"])
IMP = dict(ref=(5, "Very negative"),
           cats=[(1, "Very positive"), (2, "Somewhat positive"), (3, "Equal positive/negative"), (4, "Somewhat negative")],
           order=[5, 4, 3, 2, 1],
           order_labels=["Very negative", "Somewhat negative", "Equal positive/negative", "Somewhat positive", "Very positive"])
JOB = dict(ref=(2, "Fewer jobs"), cats=[(1, "More jobs"), (3, "Little/no difference")],
           order=[2, 3, 1], order_labels=["Fewer jobs", "Little/no difference", "More jobs"])

MODELS = [
    ("Model 01", "Human-AI comparative performance", "Health/Medicine", "Medical diagnosis", "HUMANVAI_a_W152", CAP),
    ("Model 02", "Human-AI comparative performance", "News/Journalism", "News-story writing", "HUMANVAI_b_W152", CAP),
    ("Model 03", "Human-AI comparative performance", "Arts/Creative", "Song writing", "HUMANVAI_d_W152", CAP),
    ("Model 04", "Anticipated future impact", "Health/Medicine", "Medical care", "AIFUTRIMPCT_a_W152", IMP),
    ("Model 05", "Anticipated future impact", "News/Journalism", "News people get", "AIFUTRIMPCT_j_W152", IMP),
    ("Model 06", "Anticipated future impact", "Arts/Creative", "Arts and entertainment", "AIFUTRIMPCT_f_W152", IMP),
    ("Model 07", "Anticipated employment impact", "Health/Medicine", "Medical doctors", "AIJOBIMPCT_e_W152", JOB),
    ("Model 08", "Anticipated employment impact", "News/Journalism", "Journalists", "AIJOBIMPCT_g_W152", JOB),
    ("Model 09", "Anticipated employment impact", "Arts/Creative", "Musicians", "AIJOBIMPCT_i_W152", JOB),
]

# Covariate: name, variable, valid codes, [(code, Step06B predictor label)] for the non-reference dummies
COVARIATES = [
    ("Age", "F_AGECAT", [1, 2, 3, 4], [(2, "Age: 30-49 vs 18-29"), (3, "Age: 50-64 vs 18-29"), (4, "Age: 65+ vs 18-29")]),
    ("Gender", "F_GENDER", [1, 2], [(2, "Gender: Woman vs Man")]),
    ("Education", "F_EDUCCAT", [1, 2, 3], [(2, "Education: Some college vs High school or less"),
                                           (1, "Education: College graduate+ vs High school or less")]),
    ("Income", "F_INC_TIER2", [1, 2, 3], [(2, "Income: Middle vs Lower"), (3, "Income: Upper vs Lower")]),
    ("Race/ethnicity", "F_RACETHNMOD", [1, 2, 3, 4, 5], [(2, "Race: Black non-Hispanic vs White non-Hispanic"),
                                                         (3, "Race: Hispanic vs White non-Hispanic"),
                                                         (4, "Race: Other vs White non-Hispanic"),
                                                         (5, "Race: Asian non-Hispanic vs White non-Hispanic")]),
    ("Ideology", "F_IDEO", [1, 2, 3, 4, 5], [(1, "Ideology: Very conservative vs Moderate"),
                                             (2, "Ideology: Conservative vs Moderate"),
                                             (4, "Ideology: Liberal vs Moderate"),
                                             (5, "Ideology: Very liberal vs Moderate")]),
    ("Party", "F_PARTYSUM_FINAL", [1, 2], [(2, "Party: Democrat/Lean Democrat vs Republican/Lean Republican")]),
    ("AI awareness", "AI_HEARD_W152", [1, 2, 3], [(2, "AI awareness: A little vs Nothing at all"),
                                                  (1, "AI awareness: A lot vs Nothing at all")]),
    ("Concern vs excitement", "CNCEXC_W152", [1, 2, 3], [(1, "Concern: More excited than concerned vs Equal"),
                                                         (2, "Concern: More concerned than excited vs Equal")]),
    ("AI interaction", "USEAI_W152", [1, 2, 3, 4, 5], [(4, "AI interaction: Several times/week vs Less often"),
                                                       (3, "AI interaction: About once/day vs Less often"),
                                                       (2, "AI interaction: Several times/day vs Less often"),
                                                       (1, "AI interaction: Almost constantly vs Less often")]),
    ("AI control", "AICONTROL1_W152", [1, 2, 3, 4, 5], [(4, "AI control: Not too much vs None"),
                                                        (3, "AI control: Some vs None"),
                                                        (2, "AI control: Quite a bit vs None"),
                                                        (1, "AI control: A great deal vs None")]),
]
CONCERN = "Concern: More concerned than excited vs Equal"
EXCITED = "Concern: More excited than concerned vs Equal"


def load():
    return pd.read_csv(DATA, low_memory=False)


def valid_covariates(T):
    ok = T["WEIGHT_W152"].notna().to_numpy().copy()
    for _, var, valid, _ in COVARIATES:
        ok &= T[var].isin(valid).to_numpy()
    return ok


def analytic_sample(T, var, spec):
    codes = [spec["ref"][0]] + [c for c, _ in spec["cats"]]
    keep = T[var].isin(codes).to_numpy() & valid_covariates(T)
    return T.loc[keep].reset_index(drop=True)


def design(D, covariates=COVARIATES):
    """Intercept + dummies. covariates entries: (name, var, valid, [(code or tuple of codes, label)])."""
    cols, names = [np.ones(len(D))], ["Intercept"]
    for _, var, _, dums in covariates:
        x = D[var].to_numpy()
        for code, lab in dums:
            codes = code if isinstance(code, tuple) else (code,)
            cols.append(np.isin(x, codes).astype(float))
            names.append(lab)
    return np.column_stack(cols), names


def _mnl_parts(X, Y, w, B):
    eta = X @ B
    m = np.maximum(eta.max(axis=1, keepdims=True), 0)
    ex = np.exp(eta - m)
    P = ex / (np.exp(-m) + ex.sum(axis=1, keepdims=True))
    R = Y - P
    k, J = B.shape
    H = np.zeros((k * J, k * J))
    for a in range(J):
        for b in range(J):
            c = P[:, a] * ((a == b) - P[:, b]) * w
            H[a * k:(a + 1) * k, b * k:(b + 1) * k] = (X * c[:, None]).T @ X
    g = (X * w[:, None]).T @ R
    return P, R, g, H


def fit_mnl(X, Y, w, max_iter=100, robust=True, ridge=0.0, start=None):
    """Weighted multinomial logit. Y: n x J indicators of the non-reference outcomes.
    ridge > 0 adds a small L2 penalty (used only for imputation models); start = optional start values."""
    n, k = X.shape
    J = Y.shape[1]
    B = np.zeros((k, J)) if start is None else start.copy()
    pen = np.full(k, ridge); pen[0] = 0
    for it in range(1, max_iter + 1):
        P, R, g, H = _mnl_parts(X, Y, w, B)
        g = g - pen[:, None] * B
        H = H + np.diag(np.tile(pen, J))
        step = np.linalg.solve(H, g.T.reshape(-1)).reshape(J, k).T
        B += step
        if np.abs(g).max() < 1e-8 and np.abs(step).max() < 1e-10:
            break
    P, R, g, H = _mnl_parts(X, Y, w, B)
    g = g - pen[:, None] * B
    H = H + np.diag(np.tile(pen, J))
    Hinv = np.linalg.inv(H)
    out = dict(B=B, V_model=Hinv, iters=it, max_grad=float(np.abs(g).max()), converged=bool(np.abs(g).max() < 1e-6))
    if robust:
        S = np.concatenate([X * (w * R[:, a])[:, None] for a in range(J)], axis=1)
        out["V_rob"] = n / (n - 1) * Hinv @ (S.T @ S) @ Hinv
    p_ref = 1 - P.sum(axis=1)
    out["ll"] = float(np.sum(w * ((np.log(np.clip(P, 1e-300, None)) * Y).sum(axis=1)
                                  + np.log(np.clip(p_ref, 1e-300, None)) * (1 - Y.sum(axis=1)))))
    return out


# ------------------------------------------------------------------
# Generalized ordered logit / partial proportional odds
#   P(Y > j | x) = logistic(alpha_j + x'beta_j),  j = 1..J-1  (Y coded 0..J-1, low to high)
#   predictor p parallel  -> beta_pj = beta_p for all j
# ------------------------------------------------------------------
def _go_unpack(theta, k, Jm1, free):
    """free: boolean array (k-1,) for predictors (excluding intercept) whose betas vary by threshold."""
    alpha = theta[:Jm1]
    pos = Jm1
    Bm = np.zeros((k - 1, Jm1))
    for p in range(k - 1):
        if free[p]:
            Bm[p] = theta[pos:pos + Jm1]; pos += Jm1
        else:
            Bm[p] = theta[pos]; pos += 1
    return alpha, Bm


def _go_jacobian(k, Jm1, free):
    """Matrix M mapping theta to the full (alpha_j, beta_pj) vector laid out by threshold:
    full[j*(k) + 0] = alpha_j, full[j*k + 1 + p] = beta_pj."""
    npar = Jm1 + sum(Jm1 if f else 1 for f in free)
    M = np.zeros((k * Jm1, npar))
    for j in range(Jm1):
        M[j * k, j] = 1
    pos = Jm1
    for p in range(k - 1):
        if free[p]:
            for j in range(Jm1):
                M[j * k + 1 + p, pos + j] = 1
            pos += Jm1
        else:
            for j in range(Jm1):
                M[j * k + 1 + p, pos] = 1
            pos += 1
    return M


def _go_probs(Xp, alpha, Bm):
    """Return cumulative G (n x Jm1) = P(Y>j) and category probs (n x J)."""
    G = special.expit(alpha[None, :] + Xp @ Bm)
    n, Jm1 = G.shape
    Pc = np.empty((n, Jm1 + 1))
    Pc[:, 0] = 1 - G[:, 0]
    for j in range(1, Jm1):
        Pc[:, j] = G[:, j - 1] - G[:, j]
    Pc[:, Jm1] = G[:, Jm1 - 1]
    return G, Pc


def _go_obs_scores(theta, Xp, y, k, Jm1, free, M):
    """Per-respondent scores w.r.t. theta (unweighted), and log-likelihood contributions."""
    alpha, Bm = _go_unpack(theta, k, Jm1, free)
    G, Pc = _go_probs(Xp, alpha, Bm)
    n = len(y)
    py = Pc[np.arange(n), y]
    dG = G * (1 - G)                       # n x Jm1
    # d log P(y) / d eta_j :  P(y) = G_{y-1} - G_y  (G_{-1}=1, G_{Jm1}=0)
    D = np.zeros((n, Jm1))
    for j in range(Jm1):
        D[:, j] = (np.where(y == j + 1, dG[:, j], 0) - np.where(y == j, dG[:, j], 0))
    D = D / np.clip(py, 1e-300, None)[:, None]
    Xi = np.column_stack([np.ones(n), Xp])  # n x k
    full = np.concatenate([Xi * D[:, [j]] for j in range(Jm1)], axis=1)   # n x k*Jm1
    return full @ M, np.log(np.clip(py, 1e-300, None)), py


def fit_gologit(X, y, w, free, start=None):
    """X includes intercept in column 0. y coded 0..J-1 low->high. free: bool array for X[:,1:]."""
    n, k = X.shape
    Xp = X[:, 1:]
    Jm1 = int(y.max())
    free = np.asarray(free, bool)
    M = _go_jacobian(k, Jm1, free)
    npar = M.shape[1]

    def nll(theta):
        S, ll, _ = _go_obs_scores(theta, Xp, y, k, Jm1, free, M)
        return -np.sum(w * ll), -(S * w[:, None]).sum(axis=0)

    if start is None:
        cum = np.array([np.average(y > j, weights=w) for j in range(Jm1)])
        start = np.zeros(npar); start[:Jm1] = special.logit(cum)
    res = optimize.minimize(nll, start, jac=True, method="BFGS",
                            options=dict(gtol=1e-7, maxiter=5000))
    theta = res.x
    # Newton polish with numerical Hessian of the analytic gradient
    def grad(t):
        return nll(t)[1]
    for _ in range(3):
        Hn = _num_hessian(grad, theta)
        try:
            theta = theta - np.linalg.solve(Hn, grad(theta))
        except np.linalg.LinAlgError:
            break
    S, ll, py = _go_obs_scores(theta, Xp, y, k, Jm1, free, M)
    g = -(S * w[:, None]).sum(axis=0)
    H = _num_hessian(grad, theta)
    H = (H + H.T) / 2
    alpha, Bm = _go_unpack(theta, k, Jm1, free)
    _, Pc = _go_probs(Xp, alpha, Bm)
    out = dict(theta=theta, alpha=alpha, Bm=Bm, ll=float(np.sum(w * ll)), npar=npar,
               max_grad=float(np.abs(g).max()), n_negative_prob=int((Pc < 0).any(axis=1).sum()),
               min_prob=float(Pc.min()), M=M, free=free)
    try:
        Hinv = np.linalg.inv(H)
        out["V_rob"] = n / (n - 1) * Hinv @ ((S * w[:, None]).T @ (S * w[:, None])) @ Hinv
        out["hess_ok"] = bool(np.all(np.linalg.eigvalsh(H) > 0))
    except np.linalg.LinAlgError:
        out["V_rob"] = None
        out["hess_ok"] = False
    out["converged"] = bool(out["max_grad"] < 1e-4 and out["hess_ok"] and out["n_negative_prob"] == 0)
    return out


def _num_hessian(grad, theta, eps=1e-5):
    p = len(theta)
    H = np.empty((p, p))
    for i in range(p):
        e = np.zeros(p); e[i] = eps
        H[:, i] = (grad(theta + e) - grad(theta - e)) / (2 * eps)
    return H


def gologit_beta_table(fit, names, Jm1):
    """Full beta_pj and robust SE for each predictor and threshold, from fit_gologit."""
    k = len(names)
    M = fit["M"]
    full = M @ fit["theta"]
    Vf = M @ fit["V_rob"] @ M.T if fit["V_rob"] is not None else np.full((k * Jm1, k * Jm1), np.nan)
    rows = []
    for j in range(Jm1):
        for p in range(k):
            idx = j * k + p
            rows.append((j, names[p], full[idx], np.sqrt(Vf[idx, idx]) if Vf[idx, idx] >= 0 else np.nan))
    return rows, full, Vf
