"""
Step 03 - Model sample flow and balance checks (revision analysis)

1. Sample flow for each of the nine final multinomial models (Step06B specification):
     all respondents -> not asked (item on the other questionnaire form)
                     -> asked, outcome not substantive ("Not sure", "Refused/Web blank")
                     -> substantive outcome, at least one covariate not usable
                        (refused / don't know / no party lean, or gender "In some other way")
                     -> analytic sample (complete cases)
   Exclusions are applied in that order, so each respondent is counted once.
   The analytic N is checked against the Step06B model summary.

2. Covariate exclusions: among respondents with a substantive outcome, the number with an unusable
   value on each covariate (a respondent can be counted under more than one covariate).

3. Balance table A - Form 1 vs Form 2 (full sample) on every category of the 11 covariates,
   including non-substantive categories: unweighted and weighted percentages and standardised
   differences (SMD).

4. Balance table B - for each model, included respondents compared separately with
     B1: respondents excluded because the outcome was "Not sure" / refused, and
     B2: respondents with a substantive outcome excluded because of an unusable covariate.
   Category percentages are computed among respondents with a valid (model-usable) value on that
   covariate, so that refusals do not mechanically lower the substantive categories; the share with
   an unusable value is reported separately for each covariate.

SMD for a category indicator: (p1 - p2) / sqrt((p1(1-p1) + p2(1-p2)) / 2).  |SMD| >= 0.10 is flagged
as a conventional threshold for meaningful imbalance. Weighted SMDs use WEIGHT_W152.
Random form assignment balances covariates in expectation; these tables describe the realised
samples and do not by themselves show that complete-case estimates are unbiased.

Inputs : ../../01_data/ATP W152.csv
         ../../03_outputs/Step06B_Multinomial_Model_Summary_Corrected.csv   (cross-check only)
Outputs: ../outputs/step03_sample_flow.csv
         ../outputs/step03_covariate_exclusions.csv
         ../outputs/step03_balance_forms.csv
         ../outputs/step03_balance_included_excluded.csv
         ../outputs/step03_balance_summary.csv
"""

from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DATA = ROOT / "01_data" / "ATP W152.csv"
STEP06B = ROOT / "03_outputs" / "Step06B_Multinomial_Model_Summary_Corrected.csv"
OUT = HERE.parent / "outputs"
OUT.mkdir(parents=True, exist_ok=True)

T = pd.read_csv(DATA, low_memory=False)
w = T["WEIGHT_W152"].to_numpy(float)
N = len(T)

MODELS = [
    ("Model 01", "Human-AI comparative performance", "Health/Medicine", "Medical diagnosis", "HUMANVAI_a_W152"),
    ("Model 02", "Human-AI comparative performance", "News/Journalism", "News-story writing", "HUMANVAI_b_W152"),
    ("Model 03", "Human-AI comparative performance", "Arts/Creative", "Song writing", "HUMANVAI_d_W152"),
    ("Model 04", "Anticipated future impact", "Health/Medicine", "Medical care", "AIFUTRIMPCT_a_W152"),
    ("Model 05", "Anticipated future impact", "News/Journalism", "News people get", "AIFUTRIMPCT_j_W152"),
    ("Model 06", "Anticipated future impact", "Arts/Creative", "Arts and entertainment", "AIFUTRIMPCT_f_W152"),
    ("Model 07", "Anticipated employment impact", "Health/Medicine", "Medical doctors", "AIJOBIMPCT_e_W152"),
    ("Model 08", "Anticipated employment impact", "News/Journalism", "Journalists", "AIJOBIMPCT_g_W152"),
    ("Model 09", "Anticipated employment impact", "Arts/Creative", "Musicians", "AIJOBIMPCT_i_W152"),
]
SUBSTANTIVE = {"HUMANVAI": [1, 2, 3], "AIFUTRIMPCT": [1, 2, 3, 4, 5], "AIJOBIMPCT": [1, 2, 3]}

# Covariates: valid codes used in the final models, and labels for every observed code
COVARIATES = {
    "Age":                 ("F_AGECAT",        [1, 2, 3, 4],    {1: "18-29", 2: "30-49", 3: "50-64", 4: "65+", 99: "Refused"}),
    "Gender":              ("F_GENDER",        [1, 2],          {1: "Man", 2: "Woman", 3: "In some other way", 99: "Refused"}),
    "Education":           ("F_EDUCCAT",       [1, 2, 3],       {1: "College graduate+", 2: "Some college", 3: "High school or less", 99: "Refused"}),
    "Income":              ("F_INC_TIER2",     [1, 2, 3],       {1: "Lower", 2: "Middle", 3: "Upper", 99: "Refused"}),
    "Race/ethnicity":      ("F_RACETHNMOD",    [1, 2, 3, 4, 5], {1: "White non-Hispanic", 2: "Black non-Hispanic", 3: "Hispanic", 4: "Other", 5: "Asian non-Hispanic", 99: "Refused"}),
    "Ideology":            ("F_IDEO",          [1, 2, 3, 4, 5], {1: "Very conservative", 2: "Conservative", 3: "Moderate", 4: "Liberal", 5: "Very liberal", 99: "Refused"}),
    "Party":               ("F_PARTYSUM_FINAL", [1, 2],         {1: "Rep/Lean Rep", 2: "Dem/Lean Dem", 9: "DK/Refused/No lean"}),
    "AI awareness":        ("AI_HEARD_W152",   [1, 2, 3],       {1: "A lot", 2: "A little", 3: "Nothing at all", 99: "Refused/Web blank"}),
    "Concern vs excitement": ("CNCEXC_W152",   [1, 2, 3],       {1: "More excited", 2: "More concerned", 3: "Equally", 99: "Refused/Web blank"}),
    "AI interaction":      ("USEAI_W152",      [1, 2, 3, 4, 5], {1: "Almost constantly", 2: "Several times a day", 3: "About once a day", 4: "Several times a week", 5: "Less often", 99: "Refused/Web blank"}),
    "AI control":          ("AICONTROL1_W152", [1, 2, 3, 4, 5], {1: "A great deal", 2: "Quite a bit", 3: "Some", 4: "Not too much", 5: "None (no control)", 99: "Refused/Web blank"}),
}

valid_cov = np.ones(N, bool)
for name, (var, valid, _) in COVARIATES.items():
    valid_cov &= T[var].isin(valid).to_numpy()
valid_cov &= T["WEIGHT_W152"].notna().to_numpy()

# ------------------------------------------------------------------
# 1. Sample flow
# ------------------------------------------------------------------
step06b = pd.read_csv(STEP06B).set_index("Model")["Model_N"]
flow, cov_excl, model_masks = [], [], {}
for mid, fam, dom, item, var in MODELS:
    y = T[var]
    asked = y.notna().to_numpy()
    subst = y.isin(SUBSTANTIVE[var.split("_")[0]]).to_numpy()
    final = asked & subst & valid_cov
    model_masks[mid] = (asked, final)
    gender_other = asked & subst & (T["F_GENDER"] == 3).to_numpy()
    forms = sorted(set(T.loc[asked, "FORM_W152"]))
    n_final = int(final.sum())
    assert n_final == int(step06b[mid]), (mid, n_final, step06b[mid])
    flow.append({
        "Model": mid, "Outcome_family": fam, "Domain": dom, "Item": item, "Variable": var,
        "Asked_of": "+".join(f"Form {int(f)}" for f in forms),
        "N_total": N,
        "Excl_not_asked_other_form": int((~asked).sum()),
        "N_asked": int(asked.sum()),
        "Excl_not_sure_or_refused_outcome": int((asked & ~subst).sum()),
        "N_substantive_outcome": int((asked & subst).sum()),
        "Excl_covariates_any": int((asked & subst & ~valid_cov).sum()),
        "  of_which_gender_other": int(gender_other.sum()),
        "N_analytic": n_final,
        "Pct_of_asked_retained": round(100 * n_final / asked.sum(), 1),
        "Weighted_N_analytic": round(w[final].sum(), 1),
        "Matches_Step06B_N": True,
    })
    base = asked & subst
    row = {"Model": mid, "Item": item, "N_substantive_outcome": int(base.sum())}
    for name, (cv, valid, _) in COVARIATES.items():
        row[name] = int((base & ~T[cv].isin(valid).to_numpy()).sum())
    cov_excl.append(row)
flow = pd.DataFrame(flow)
cov_excl = pd.DataFrame(cov_excl)

# ------------------------------------------------------------------
# Helpers: category indicators and SMD
# ------------------------------------------------------------------
def categories():
    for name, (var, _, labs) in COVARIATES.items():
        x = T[var]
        codes = sorted(set(x.dropna().astype(int)) | set(labs))
        for c in codes:
            if c in labs and (x == c).any():
                yield name, var, c, labs[c], (x == c).to_numpy()
        if x.isna().any():
            yield name, var, "NA", "Missing", x.isna().to_numpy()

CATS = list(categories())

def pct(ind, mask, weighted):
    if weighted:
        return 100 * np.sum(w[mask] * ind[mask]) / np.sum(w[mask])
    return 100 * ind[mask].mean()

def smd(p1, p2):
    p1, p2 = p1 / 100, p2 / 100
    s = np.sqrt((p1 * (1 - p1) + p2 * (1 - p2)) / 2)
    return 0.0 if s == 0 else (p1 - p2) / s

def balance(mask1, mask2, label1, label2):
    rows = []
    for name, var, code, lab, ind in CATS:
        u1, u2 = pct(ind, mask1, False), pct(ind, mask2, False)
        w1, w2 = pct(ind, mask1, True), pct(ind, mask2, True)
        rows.append({"Covariate": name, "Variable": var, "Code": code, "Category": lab,
                     f"n_{label1}": int(ind[mask1].sum()), f"n_{label2}": int(ind[mask2].sum()),
                     f"Unw_pct_{label1}": round(u1, 2), f"Unw_pct_{label2}": round(u2, 2),
                     "SMD_unweighted": round(smd(u1, u2), 3),
                     f"W_pct_{label1}": round(w1, 2), f"W_pct_{label2}": round(w2, 2),
                     "SMD_weighted": round(smd(w1, w2), 3)})
    df = pd.DataFrame(rows)
    df["Flag_absSMD_ge_0.10"] = (df.SMD_unweighted.abs() >= 0.10) | (df.SMD_weighted.abs() >= 0.10)
    return df

# ------------------------------------------------------------------
# 3. Balance A: Form 1 vs Form 2
# ------------------------------------------------------------------
f1 = (T["FORM_W152"] == 1).to_numpy()
f2 = (T["FORM_W152"] == 2).to_numpy()
bal_forms = balance(f1, f2, "Form1", "Form2")

# ------------------------------------------------------------------
# 4. Balance B: included vs excluded by reason, per model
#    Category % among respondents with a valid value on that covariate; unusable share reported separately.
# ------------------------------------------------------------------
def balance_valid(mask1, mask2, label1, label2):
    rows = []
    for name, (var, valid, labs) in COVARIATES.items():
        x = T[var]
        ok = x.isin(valid).to_numpy()
        miss1 = pct(~ok, mask1, True); miss2 = pct(~ok, mask2, True)
        rows.append({"Covariate": name, "Category": "Unusable value (refused/DK/other)", "Code": "excl",
                     f"n_{label1}": int((~ok & mask1).sum()), f"n_{label2}": int((~ok & mask2).sum()),
                     f"W_pct_{label1}": round(miss1, 2), f"W_pct_{label2}": round(miss2, 2),
                     "SMD_weighted": round(smd(miss1, miss2), 3), "Among_valid_only": False})
        m1, m2 = mask1 & ok, mask2 & ok
        for c in valid:
            ind = (x == c).to_numpy()
            if m2.sum() == 0:
                p1, p2 = pct(ind, m1, True), np.nan
                d = np.nan
            else:
                p1, p2 = pct(ind, m1, True), pct(ind, m2, True)
                d = round(smd(p1, p2), 3)
            rows.append({"Covariate": name, "Category": labs[c], "Code": c,
                         f"n_{label1}": int((ind & m1).sum()), f"n_{label2}": int((ind & m2).sum()),
                         f"W_pct_{label1}": round(p1, 2), f"W_pct_{label2}": round(p2, 2) if m2.sum() else np.nan,
                         "SMD_weighted": d, "Among_valid_only": True})
    return pd.DataFrame(rows)

bal_ie, summary = [], []
for mid, fam, dom, item, var in MODELS:
    asked, final = model_masks[mid]
    y = T[var]
    subst = y.isin(SUBSTANTIVE[var.split("_")[0]]).to_numpy()
    groups = {"B1_outcome_not_sure_or_refused": asked & ~subst,
              "B2_unusable_covariate": asked & subst & ~valid_cov}
    srow = {"Model": mid, "Item": item, "N_included": int(final.sum())}
    for gname, gmask in groups.items():
        b = balance_valid(final, gmask, "Included", "Excluded")
        b.insert(0, "Comparison", gname); b.insert(0, "Item", item); b.insert(0, "Model", mid)
        bal_ie.append(b)
        sub = b[b.Among_valid_only & b.SMD_weighted.notna()]
        top = sub.reindex(sub.SMD_weighted.abs().sort_values(ascending=False).index).head(3)
        tag = "B1" if gname.startswith("B1") else "B2"
        srow[f"{tag}_N_excluded"] = int(gmask.sum())
        srow[f"{tag}_max_abs_SMD"] = round(sub.SMD_weighted.abs().max(), 3)
        srow[f"{tag}_n_categories_ge_0.10"] = int((sub.SMD_weighted.abs() >= 0.10).sum())
        srow[f"{tag}_largest"] = "; ".join(
            f"{r.Covariate}: {r.Category} {r.W_pct_Included:.1f}% vs {r.W_pct_Excluded:.1f}% ({r.SMD_weighted:+.2f})"
            for r in top.itertuples())
    summary.append(srow)
bal_ie = pd.concat(bal_ie, ignore_index=True)
summary = pd.DataFrame(summary)

form_summary = {
    "Max_abs_SMD_unweighted": round(bal_forms.SMD_unweighted.abs().max(), 3),
    "Max_abs_SMD_weighted": round(bal_forms.SMD_weighted.abs().max(), 3),
    "N_categories_flagged": int(bal_forms["Flag_absSMD_ge_0.10"].sum()),
    "N_categories": len(bal_forms),
}

flow.to_csv(OUT / "step03_sample_flow.csv", index=False)
cov_excl.to_csv(OUT / "step03_covariate_exclusions.csv", index=False)
bal_forms.to_csv(OUT / "step03_balance_forms.csv", index=False)
bal_ie.to_csv(OUT / "step03_balance_included_excluded.csv", index=False)
summary.to_csv(OUT / "step03_balance_summary.csv", index=False)

pd.set_option("display.width", 250); pd.set_option("display.max_colwidth", 200)
print(flow.drop(columns=["Outcome_family", "Variable", "N_total", "Matches_Step06B_N"]).to_string(index=False))
print("\nCovariate exclusions (among substantive outcome):\n", cov_excl.to_string(index=False))
print("\nBalance A (forms):", form_summary)
print(bal_forms.reindex(bal_forms.SMD_unweighted.abs().sort_values(ascending=False).index).head(5)[
    ["Covariate", "Category", "Unw_pct_Form1", "Unw_pct_Form2", "SMD_unweighted", "W_pct_Form1", "W_pct_Form2", "SMD_weighted"]].to_string(index=False))
print("\nBalance B summary:\n", summary.to_string(index=False))
