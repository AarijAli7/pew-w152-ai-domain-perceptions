"""
Step 02 - Weighted cross-domain contrasts with respondent-level bootstrap CIs (revision analysis)

Primary estimand
    Weighted population percentage for each domain item, and the weighted percentage-point (pp)
    difference between domains, for six indicators:
        Human-AI comparative performance : % "AI would do this better", % "AI would do this worse"
        Anticipated future impact         : % positive (very/somewhat), % negative (very/somewhat)
        Anticipated employment impact     : % fewer jobs, % more jobs
    Denominator: all respondents who were asked the item (all observed response categories,
    including "Not sure" and "Refused/Web blank"), as in the descriptive results of the manuscript.

Design
    Human-AI performance items (HUMANVAI_a/b/d) were asked of all respondents  -> all contrasts paired.
    Future-impact and employment items: medicine on Form 1; news and arts on Form 2
        -> medicine vs news and medicine vs arts compare different respondents (independent);
           news vs arts compares the same respondents (paired).

Uncertainty
    Respondent-level bootstrap, B = 5,000, resampling whole respondents with replacement separately
    within each questionnaire form (forms were randomly assigned and weighted within form). Every
    estimate is recomputed with WEIGHT_W152 in each replicate; paired items stay together because
    whole respondents are resampled. 95% CIs are simple percentile intervals. Approximate two-sided
    p-values use the bootstrap standard error (z = estimate / SE_boot); Holm adjustment is applied
    within each family of three pairwise contrasts (one family per indicator).
    These intervals are weighted, respondent-level bootstrap intervals; they are not full
    design-based variance estimates (the public file has no replicate weights or strata/PSU).

Sensitivity (secondary, labelled as such)
    Unweighted rank-based tests as in the original analysis: Friedman + Wilcoxon signed-rank for the
    paired performance items; Wilcoxon rank-sum (between forms) and signed-rank (within Form 2) for
    future-impact and employment items; substantive responses only; Holm within outcome family.

Inputs : ../../01_data/ATP W152.csv
Outputs: ../outputs/step02_domain_estimates.csv
         ../outputs/step02_domain_contrasts.csv
         ../outputs/step02_rank_test_sensitivity.csv
         ../outputs/step02_main_table.csv
"""

from pathlib import Path

import numpy as np
import pandas as pd
from scipy import stats

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DATA = ROOT / "01_data" / "ATP W152.csv"
OUT = HERE.parent / "outputs"
OUT.mkdir(parents=True, exist_ok=True)

B = 5000
SEED = 20261203

T = pd.read_csv(DATA, low_memory=False)
w = T["WEIGHT_W152"].to_numpy(float)
form = T["FORM_W152"].to_numpy(int)
N = len(T)

DOMAINS = ["Health/Medicine", "News/Journalism", "Arts/Creative"]
FAMILIES = {
    "Human-AI comparative performance": {
        "items": {"Health/Medicine": ("HUMANVAI_a_W152", "Medical diagnosis"),
                  "News/Journalism": ("HUMANVAI_b_W152", "News-story writing"),
                  "Arts/Creative": ("HUMANVAI_d_W152", "Song writing")},
        "indicators": {"AI better (%)": [1], "AI worse (%)": [2]},
    },
    "Anticipated future impact": {
        "items": {"Health/Medicine": ("AIFUTRIMPCT_a_W152", "Medical care"),
                  "News/Journalism": ("AIFUTRIMPCT_j_W152", "News people get"),
                  "Arts/Creative": ("AIFUTRIMPCT_f_W152", "Arts and entertainment")},
        "indicators": {"Positive impact (%)": [1, 2], "Negative impact (%)": [4, 5]},
    },
    "Anticipated employment impact": {
        "items": {"Health/Medicine": ("AIJOBIMPCT_e_W152", "Medical doctors"),
                  "News/Journalism": ("AIJOBIMPCT_g_W152", "Journalists"),
                  "Arts/Creative": ("AIJOBIMPCT_i_W152", "Musicians")},
        "indicators": {"Fewer jobs (%)": [2], "More jobs (%)": [1]},
    },
}
PAIRS = [("Health/Medicine", "News/Journalism"),
         ("Health/Medicine", "Arts/Creative"),
         ("News/Journalism", "Arts/Creative")]

# ------------------------------------------------------------------
# Indicator matrices: for each (family, indicator, domain) -> asked mask and 0/1 outcome
# ------------------------------------------------------------------
cells = {}
for fam, spec in FAMILIES.items():
    for ind, codes in spec["indicators"].items():
        for dom, (var, lab) in spec["items"].items():
            x = T[var]
            asked = x.notna().to_numpy()
            y = x.isin(codes).to_numpy().astype(float)
            forms_asked = sorted(set(form[asked]))
            cells[(fam, ind, dom)] = dict(var=var, label=lab, asked=asked, y=y,
                                          forms="+".join(f"Form {f}" for f in forms_asked))

def wpct(idx_weights, asked, y):
    """Weighted percentage using per-respondent replicate counts (idx_weights) times survey weight."""
    ww = idx_weights * w * asked
    return 100.0 * np.sum(ww * y) / np.sum(ww)

# point estimates (count = 1 for every respondent)
ones = np.ones(N)
point = {k: wpct(ones, c["asked"], c["y"]) for k, c in cells.items()}

# ------------------------------------------------------------------
# Bootstrap: resample respondents within form; represent a replicate as resampling counts
# ------------------------------------------------------------------
rng = np.random.default_rng(SEED)
form_idx = {f: np.flatnonzero(form == f) for f in np.unique(form)}
keys = list(cells)
boot = np.empty((B, len(keys)))
for b in range(B):
    counts = np.zeros(N)
    for f, idx in form_idx.items():
        draw = rng.choice(idx, size=idx.size, replace=True)
        counts += np.bincount(draw, minlength=N)
    for j, k in enumerate(keys):
        c = cells[k]
        boot[b, j] = wpct(counts, c["asked"], c["y"])
col = {k: j for j, k in enumerate(keys)}

def pct_ci(v):
    return np.percentile(v, 2.5), np.percentile(v, 97.5)

# ------------------------------------------------------------------
# Domain estimates
# ------------------------------------------------------------------
est_rows = []
for (fam, ind, dom), c in cells.items():
    lo, hi = pct_ci(boot[:, col[(fam, ind, dom)]])
    est_rows.append({
        "Outcome_family": fam, "Indicator": ind, "Domain": dom, "Item": c["label"],
        "Variable": c["var"], "Asked_of": c["forms"],
        "N_asked_unweighted": int(c["asked"].sum()),
        "n_indicator_unweighted": int((c["y"] * c["asked"]).sum()),
        "Weighted_pct": round(point[(fam, ind, dom)], 2),
        "CI95_lower": round(lo, 2), "CI95_upper": round(hi, 2),
    })
estimates = pd.DataFrame(est_rows)

# ------------------------------------------------------------------
# Pairwise contrasts: pp difference and risk ratio
# ------------------------------------------------------------------
con_rows = []
for fam, spec in FAMILIES.items():
    for ind in spec["indicators"]:
        fam_rows = []
        for a, b_ in PAIRS:
            ka, kb = (fam, ind, a), (fam, ind, b_)
            paired = bool(np.any(cells[ka]["asked"] & cells[kb]["asked"]))
            if paired:
                # Paired items must be asked of exactly the same respondents; then the difference of
                # weighted percentages equals the weighted mean of within-respondent differences.
                assert np.array_equal(cells[ka]["asked"], cells[kb]["asked"]), (ka, kb)
                wd = 100 * np.sum(w * cells[ka]["asked"] * (cells[ka]["y"] - cells[kb]["y"])) / np.sum(w * cells[ka]["asked"])
                assert abs(wd - (point[ka] - point[kb])) < 1e-9
            else:
                assert not np.any(cells[ka]["asked"] & cells[kb]["asked"]), (ka, kb)
            d_pt = point[ka] - point[kb]
            d_bt = boot[:, col[ka]] - boot[:, col[kb]]
            rr_pt = point[ka] / point[kb]
            rr_bt = boot[:, col[ka]] / boot[:, col[kb]]
            se = d_bt.std(ddof=1)
            z = d_pt / se
            p = 2 * stats.norm.sf(abs(z))
            dlo, dhi = pct_ci(d_bt)
            rlo, rhi = pct_ci(rr_bt)
            fam_rows.append({
                "Outcome_family": fam, "Indicator": ind,
                "Contrast": f"{a} minus {b_}",
                "Items": f"{cells[ka]['label']} vs {cells[kb]['label']}",
                "Design": "paired (same respondents)" if paired else "independent (different forms)",
                "Pct_A": round(point[ka], 2), "Pct_B": round(point[kb], 2),
                "Diff_pp": round(d_pt, 2), "Diff_CI95_lower": round(dlo, 2), "Diff_CI95_upper": round(dhi, 2),
                "Risk_ratio": round(rr_pt, 3), "RR_CI95_lower": round(rlo, 3), "RR_CI95_upper": round(rhi, 3),
                "Boot_SE_pp": round(se, 3), "z": round(z, 2), "p_approx": p,
            })
        # Holm within the three contrasts of this indicator
        ps = np.array([r["p_approx"] for r in fam_rows])
        order = np.argsort(ps)
        adj = np.empty(3)
        running = 0.0
        for rank, i in enumerate(order):
            running = max(running, min(1.0, (3 - rank) * ps[i]))
            adj[i] = running
        for r, a_ in zip(fam_rows, adj):
            r["p_Holm"] = a_
            r["CI_excludes_zero"] = (r["Diff_CI95_lower"] > 0) or (r["Diff_CI95_upper"] < 0)
        con_rows += fam_rows
contrasts = pd.DataFrame(con_rows)
for c_ in ["p_approx", "p_Holm"]:
    contrasts[c_] = contrasts[c_].map(lambda v: f"{v:.3g}")

# ------------------------------------------------------------------
# Sensitivity: unweighted rank-based tests (original approach)
# ------------------------------------------------------------------
def holm(p):
    p = np.asarray(p); o = np.argsort(p); out = np.empty_like(p); run = 0.0
    for r, i in enumerate(o):
        run = max(run, min(1.0, (len(p) - r) * p[i])); out[i] = run
    return out

def rec3(x):  # least -> most favourable: worse/fewer=1, same/little=2, better/more=3
    return np.select([x == 2, x == 3, x == 1], [1, 2, 3])

sens = []
M, Nw, A = (T[v] for v in ("HUMANVAI_a_W152", "HUMANVAI_b_W152", "HUMANVAI_d_W152"))
k = M.isin([1, 2, 3]) & Nw.isin([1, 2, 3]) & A.isin([1, 2, 3])
Mo, No, Ao = rec3(M[k].to_numpy()), rec3(Nw[k].to_numpy()), rec3(A[k].to_numpy())
fr = stats.friedmanchisquare(Mo, No, Ao)
sens.append({"Outcome_family": "Human-AI comparative performance", "Test": "Friedman (unweighted)",
             "Contrast": "all three domains", "N1": int(k.sum()), "N2": int(k.sum()),
             "Statistic": round(fr.statistic, 2), "Raw_p": fr.pvalue, "Holm_p": np.nan})
raws = [stats.wilcoxon(x, y, zero_method="wilcox", correction=True, method="approx")
        for x, y in [(Mo, No), (Mo, Ao), (No, Ao)]]
for (a, b_), r, h in zip(PAIRS, raws, holm([r.pvalue for r in raws])):
    sens.append({"Outcome_family": "Human-AI comparative performance", "Test": "Wilcoxon signed-rank (unweighted)",
                 "Contrast": f"{a} vs {b_}", "N1": int(k.sum()), "N2": int(k.sum()),
                 "Statistic": round(r.statistic, 1), "Raw_p": r.pvalue, "Holm_p": h})
for fam, vars_, valid, rc in [
        ("Anticipated future impact", ("AIFUTRIMPCT_a_W152", "AIFUTRIMPCT_j_W152", "AIFUTRIMPCT_f_W152"), [1, 2, 3, 4, 5], lambda x: 6 - x),
        ("Anticipated employment impact", ("AIJOBIMPCT_e_W152", "AIJOBIMPCT_g_W152", "AIJOBIMPCT_i_W152"), [1, 2, 3], rec3)]:
    X1, X2, X3 = (T[v] for v in vars_)
    v1, v2, v3 = (x.isin(valid) for x in (X1, X2, X3))
    a1, a2, a3 = rc(X1[v1].to_numpy()), rc(X2[v2].to_numpy()), rc(X3[v3].to_numpy())
    pr = v2 & v3
    res = [("Wilcoxon rank-sum (unweighted)", stats.mannwhitneyu(a1, a2, use_continuity=True, alternative="two-sided", method="asymptotic"), len(a1), len(a2)),
           ("Wilcoxon rank-sum (unweighted)", stats.mannwhitneyu(a1, a3, use_continuity=True, alternative="two-sided", method="asymptotic"), len(a1), len(a3)),
           ("Wilcoxon signed-rank (unweighted)", stats.wilcoxon(rc(X2[pr].to_numpy()), rc(X3[pr].to_numpy()), zero_method="wilcox", correction=True, method="approx"), int(pr.sum()), int(pr.sum()))]
    hs = holm([r[1].pvalue for r in res])
    for (a, b_), (tn, r, n1, n2), h in zip(PAIRS, res, hs):
        sens.append({"Outcome_family": fam, "Test": tn, "Contrast": f"{a} vs {b_}", "N1": n1, "N2": n2,
                     "Statistic": round(float(r.statistic), 1), "Raw_p": r.pvalue, "Holm_p": h})
sensitivity = pd.DataFrame(sens)
for c_ in ["Raw_p", "Holm_p"]:
    sensitivity[c_] = sensitivity[c_].map(lambda v: "" if pd.isna(v) else f"{v:.3g}")

# ------------------------------------------------------------------
# Compact main-text table: one row per indicator
# ------------------------------------------------------------------
main = []
for fam, spec in FAMILIES.items():
    for ind in spec["indicators"]:
        row = {"Outcome_family": fam, "Indicator": ind}
        for dom in DOMAINS:
            e = estimates[(estimates.Indicator == ind) & (estimates.Domain == dom)].iloc[0]
            row[dom] = f"{e.Weighted_pct:.1f} ({e.CI95_lower:.1f}-{e.CI95_upper:.1f})"
        for _, c_ in contrasts[contrasts.Indicator == ind].iterrows():
            short = {"Health/Medicine minus News/Journalism": "Med-News",
                     "Health/Medicine minus Arts/Creative": "Med-Arts",
                     "News/Journalism minus Arts/Creative": "News-Arts"}[c_.Contrast]
            row[f"{short} pp (95% CI)"] = f"{c_.Diff_pp:+.1f} ({c_.Diff_CI95_lower:+.1f} to {c_.Diff_CI95_upper:+.1f})"
        main.append(row)
main = pd.DataFrame(main)

estimates.to_csv(OUT / "step02_domain_estimates.csv", index=False)
contrasts.to_csv(OUT / "step02_domain_contrasts.csv", index=False)
sensitivity.to_csv(OUT / "step02_rank_test_sensitivity.csv", index=False)
main.to_csv(OUT / "step02_main_table.csv", index=False)

pd.set_option("display.width", 250)
print(f"B = {B}, seed = {SEED}\n")
print(main.to_string(index=False))
print()
print(contrasts[["Indicator", "Contrast", "Design", "Diff_pp", "Diff_CI95_lower", "Diff_CI95_upper",
                 "Risk_ratio", "RR_CI95_lower", "RR_CI95_upper", "p_Holm"]].to_string(index=False))
print()
print(sensitivity.to_string(index=False))
