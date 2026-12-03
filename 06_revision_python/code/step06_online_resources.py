"""
Step 06 - Online Resources 2-4 for the revised manuscript (revision analysis)

Online Resource 1 (sample characteristics) is unchanged and is not rebuilt here.
    ESM_2: full weighted response distributions of the nine items; unweighted rank-based tests
    ESM_3: all multinomial estimates (aROR, robust 95% CI, p) for the nine models
    ESM_4: covariate balance (forms; included vs excluded) and the three sensitivity analyses
All numbers are read from ../../01_data/ATP W152.csv and the step02-step06 outputs.
Anonymised for double-anonymous review (no author information).

Output: ../manuscript/ESM_2.docx, ESM_3.docx, ESM_4.docx  (converted to PDF separately)
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import pandas as pd
from docx import Document
from docx.enum.section import WD_ORIENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt

from rev_common import COVARIATES, MODELS, OUT, load

MS = HERE.parent / "manuscript"
MS.mkdir(exist_ok=True)
TITLE = "Public Perceptions of AI Across Professional Domains Among U.S. Adults"
DASH = "–"


def new_doc(num, heading, landscape=False):
    d = Document()
    st = d.styles["Normal"]; st.font.name = "Times New Roman"; st.font.size = Pt(10)
    st.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    sec = d.sections[0]
    sec.page_width, sec.page_height = Cm(21.0), Cm(29.7)
    if landscape:
        sec.orientation = WD_ORIENT.LANDSCAPE
        sec.page_width, sec.page_height = Cm(29.7), Cm(21.0)
    for m in ("left_margin", "right_margin", "top_margin", "bottom_margin"):
        setattr(sec, m, Cm(2.0))
    p = d.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run(f"Online Resource {num} — AI & SOCIETY"); r.bold = True; r.font.size = Pt(12)
    p = d.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER; p.add_run(TITLE).italic = True
    p = d.add_paragraph(); r = p.add_run(heading); r.bold = True; r.font.size = Pt(11)
    return d


def border(cell, top=False, bottom=False):
    tcPr = cell._tc.get_or_add_tcPr()
    b = OxmlElement("w:tcBorders")
    for side, on in (("top", top), ("bottom", bottom)):
        e = OxmlElement(f"w:{side}")
        e.set(qn("w:val"), "single" if on else "nil"); e.set(qn("w:sz"), "4"); e.set(qn("w:color"), "000000")
        b.append(e)
    tcPr.append(b)


def add_table(d, header, rows, widths_cm, size=8, title=None, note=None):
    if title:
        p = d.add_paragraph(); p.paragraph_format.space_before = Pt(8); p.paragraph_format.keep_with_next = True
        r = p.add_run(title[0] + " "); r.bold = True
        p.add_run(title[1])
    t = d.add_table(rows=1, cols=len(header))
    t.autofit = False
    for i, h in enumerate(header):
        c = t.rows[0].cells[i]; c.text = ""; run = c.paragraphs[0].add_run(h); run.bold = True; run.font.size = Pt(size)
        border(c, top=True, bottom=True)
    for k, row in enumerate(rows):
        cells = t.add_row().cells
        if isinstance(row, str):                    # group heading row spanning all columns
            m = cells[0].merge(cells[-1]); m.text = ""
            run = m.paragraphs[0].add_run(row); run.bold = True; run.font.size = Pt(size)
            if k == len(rows) - 1:
                border(m, bottom=True)
            continue
        for i, v in enumerate(row):
            cells[i].text = ""; run = cells[i].paragraphs[0].add_run(str(v)); run.font.size = Pt(size)
            if k == len(rows) - 1:
                border(cells[i], bottom=True)
    grid = t._tbl.tblGrid
    for i, gc in enumerate(grid.findall(qn("w:gridCol"))):
        gc.set(qn("w:w"), str(int(Cm(widths_cm[i]).twips)))
    tblPr = t._tbl.tblPr
    lay = OxmlElement("w:tblLayout"); lay.set(qn("w:type"), "fixed"); tblPr.append(lay)
    for row in t.rows:
        for i, w in enumerate(widths_cm):
            tc = row._tr.tc_lst[i] if i < len(row._tr.tc_lst) else None
            if tc is not None:
                tc.get_or_add_tcPr()
        for i, c in enumerate(row._tr.tc_lst):
            span = c.grid_span
            start = sum(1 for _ in row._tr.tc_lst[:i])
            w = sum(widths_cm[start:start + span]) if span > 1 else widths_cm[min(start, len(widths_cm) - 1)]
            c.width = Cm(w)
        for c in row.cells:
            for p in c.paragraphs:
                p.paragraph_format.space_after = Pt(0); p.paragraph_format.space_before = Pt(0)
    if note:
        p = d.add_paragraph(); p.paragraph_format.space_before = Pt(3)
        r = p.add_run(note); r.font.size = Pt(8)


def fmt_p(p):
    return "<.001" if p < .001 else f"{p:.3f}"[1:]


def fmt_or(r, lo, hi):
    return f"{r:.2f} ({lo:.2f}{DASH}{hi:.2f})"


T = load()
w = T["WEIGHT_W152"]

# =====================================================================================
# ESM 2 - full distributions and rank tests
# =====================================================================================
d = new_doc(2, "Weighted response distributions of the nine outcome items, and unweighted rank-based tests")
DIMS = [
    ("Perceived AI performance relative to humans", ["HUMANVAI_a_W152", "HUMANVAI_b_W152", "HUMANVAI_d_W152"],
     {1: "AI would do this better", 2: "AI would do this worse", 3: "AI would do this about the same", 4: "Not sure",
      99: "Refused/Web blank"}),
    ("Anticipated impact (next 20 years)", ["AIFUTRIMPCT_a_W152", "AIFUTRIMPCT_j_W152", "AIFUTRIMPCT_f_W152"],
     {1: "Very positive", 2: "Somewhat positive", 3: "Equally positive and negative", 4: "Somewhat negative",
      5: "Very negative", 6: "Not sure", 99: "Refused/Web blank"}),
    ("Anticipated employment change (next 20 years)", ["AIJOBIMPCT_e_W152", "AIJOBIMPCT_g_W152", "AIJOBIMPCT_i_W152"],
     {1: "More jobs", 2: "Fewer jobs", 3: "Will not make much difference", 4: "Not sure", 99: "Refused/Web blank"}),
]
ITEM = {v: it for _, _, _, it, v, _ in MODELS}
rows = []
for dim, vars_, labs in DIMS:
    rows.append(dim)
    asked = [T[v].notna() for v in vars_]
    rows.append(["Item (questionnaire form)"] + [f"{ITEM[v]} ({'all' if v.startswith('HUMANVAI') else ('F1' if v.endswith(('a_W152', 'e_W152')) else 'F2')}; n = {int(a.sum()):,})"
                                                 for v, a in zip(vars_, asked)])
    for code, lab in labs.items():
        cells = []
        for v, a in zip(vars_, asked):
            ind = (T[v] == code) & a
            pct = 100 * w[ind].sum() / w[a].sum()
            cells.append(f"{int(ind.sum()):,} ({pct:.1f})")
        rows.append([lab] + cells)
add_table(d, ["Response", "Health/Medicine n (weighted %)", "News/Journalism n (weighted %)", "Arts/Creative n (weighted %)"],
          rows, [5.0, 4.0, 4.0, 4.0], size=8, title=("Table S2.1", "Response distributions"),
          note="n = unweighted count; % = weighted (WEIGHT_W152) percentage of all respondents asked the item. F1/F2 = questionnaire Form 1/Form 2. "
               "Weighted percentages and bootstrap 95% CIs for the six indicators compared across domains are given in Table 2 of the main text.")
rk = pd.read_csv(OUT / "step02_rank_test_sensitivity.csv")
fam = {"Human-AI comparative performance": "Performance", "Anticipated future impact": "Impact",
       "Anticipated employment impact": "Employment"}
rows = [[fam[r.Outcome_family], r.Test.replace(" (unweighted)", ""), r.Contrast, f"{int(r.N1):,} / {int(r.N2):,}",
         f"{r.Statistic:,.1f}", f"{r.Raw_p:.1e}", "" if pd.isna(r.Holm_p) else f"{r.Holm_p:.1e}"] for r in rk.itertuples()]
add_table(d, ["Dimension", "Test", "Contrast", "n", "Statistic", "p", "Holm p"], rows, [2.0, 3.6, 4.4, 2.0, 2.0, 1.6, 1.6],
          title=("Table S2.2", "Unweighted rank-based tests of between-domain differences (sensitivity analysis)"),
          note="Responses ordered from least to most favourable; “Not sure” and no answer excluded. Signed-rank tests for items answered by the same "
               "respondents (n = complete pairs), rank-sum tests for items on different forms. Holm adjustment within each family of three contrasts. "
               "These tests ignore the survey weights and are reported only as a check on the weighted bootstrap contrasts.")
d.save(MS / "ESM_2.docx")

# =====================================================================================
# ESM 3 - all multinomial estimates
# =====================================================================================
d = new_doc(3, "All estimates from the nine weighted multinomial logistic regression models (robust standard errors)", landscape=True)
p = d.add_paragraph("Each cell gives the adjusted relative odds ratio (aROR) with robust 95% confidence interval and two-sided p value for the "
                    "named response category versus the reference outcome. Covariate reference categories: age 18–29; man; high school "
                    "graduate or less; lower income; White non-Hispanic; moderate; Republican/lean Republican; heard nothing at all about AI; "
                    "equally concerned and excited; interact with AI less often than several times a week; no control over AI use.")
p.runs[0].font.size = Pt(9)
C = pd.read_csv(OUT / "step04_coefficients_robust.csv")
D3 = pd.read_csv(OUT / "step06_table3_samples_models.csv").set_index("Model")
for k, (mid, fam_, dom, item, var, spec) in enumerate(MODELS):
    sub = C[(C.Model == mid) & (C.Predictor != "Intercept")]
    cats = [lab for _, lab in spec["cats"]]
    preds = list(dict.fromkeys(sub.Predictor))
    rows = []
    for pr in preds:
        row = [pr]
        for oc in cats:
            r = sub[(sub.Predictor == pr) & (sub.Outcome_Category == oc)].iloc[0]
            row.append(f"{fmt_or(r.Adjusted_Ratio, r.CI95_Lower_robust, r.CI95_Upper_robust)}  {fmt_p(r.p_robust)}")
        rows.append(row)
    dm = D3.loc[mid]
    widths = [7.5] + [18.2 / len(cats)] * len(cats)
    disp = {"Little/no difference": "Will not make much difference", "Equal positive/negative": "Equally positive and negative",
            "AI better": "AI would do this better", "About the same": "AI would do this about the same",
            "AI worse": "AI would do this worse"}
    add_table(d, ["Predictor"] + [f"{disp.get(oc, oc)} vs {disp.get(spec['ref'][1], spec['ref'][1])}" for oc in cats], rows, widths, size=7.5,
              title=(f"Table S3.{k + 1}", f"{mid}: {item} ({fam_.lower()}; N = {int(dm.N_analytic):,}; effective N = "
                                          f"{dm.Kish_effective_N:,.0f}; robust Wald χ²({int(dm.Wald_df)}) = {dm.Wald_chi2_robust:.1f}, p < .001)"))
d.save(MS / "ESM_3.docx")

# =====================================================================================
# ESM 4 - balance and sensitivity analyses
# =====================================================================================
d = new_doc(4, "Covariate balance and sensitivity analyses", landscape=True)
# S4.1 forms balance
fb = pd.read_csv(OUT / "step03_balance_forms.csv")
fb = fb[fb.Category.notna()]
rows = [[r.Covariate, r.Category, f"{r.W_pct_Form1:.1f}", f"{r.W_pct_Form2:.1f}", f"{r.SMD_weighted:+.3f}", f"{r.SMD_unweighted:+.3f}"]
        for r in fb.itertuples()]
add_table(d, ["Covariate", "Category", "Form 1 weighted %", "Form 2 weighted %", "SMD weighted", "SMD unweighted"], rows,
          [5.0, 6.0, 3.0, 3.0, 2.8, 2.8], size=7.5,
          title=("Table S4.1", "Balance of covariates between the two randomly assigned questionnaire forms"),
          note="Each covariate category is coded as a 0/1 indicator; SMD = (p1 \u2212 p2)/\u221A[(p1(1\u2212p1) + p2(1\u2212p2))/2], where p1 and p2 are the "
               "proportions in the two groups (weighted with WEIGHT_W152, or unweighted). All categories, including refusals, are shown. "
               "|SMD| \u2265 0.10 is a conventional threshold for a noticeable difference, not a statistical test; no category reached it. The "
               "table describes balance between the realised forms and does not by itself test the randomization.")
# S4.2 included vs excluded summary
bs = pd.read_csv(OUT / "step03_balance_summary.csv")
rows = [[f"{r.Model.replace('Model ', '')}: {r.Item}", f"{int(r.N_included):,}", f"{int(r.B1_N_excluded):,}", f"{r.B1_max_abs_SMD:.2f}",
         str(int(r['B1_n_categories_ge_0.10'])), r.B1_largest.replace(';', ';\n'), f"{int(r.B2_N_excluded):,}", f"{r.B2_max_abs_SMD:.2f}",
         str(int(r['B2_n_categories_ge_0.10'])), r.B2_largest.replace(';', ';\n')] for _, r in bs.iterrows()]
add_table(d, ["Model", "Included", "Excl. (outcome)", "Max |SMD|", "n |SMD| ≥ .10", "Largest differences (included vs excluded, weighted %)",
              "Excl. (covariate)", "Max |SMD|", "n |SMD| ≥ .10", "Largest differences (included vs excluded, weighted %)"], rows,
          [3.0, 1.4, 1.4, 1.2, 1.3, 6.4, 1.4, 1.2, 1.3, 6.1], size=7,
          title=("Table S4.2", "Included respondents compared with respondents excluded because of a “Not sure” or missing outcome answer "
                               "(outcome) and because of a missing covariate (covariate)"),
          note="Category percentages are computed among respondents with a usable value on that covariate; the share with an unusable value is "
               "reported separately in the analysis output (step03_balance_included_excluded.csv). SMD computed for each category indicator as in Table S4.1 "
               "(weighted); positive = more common among included respondents. Max |SMD| = largest absolute SMD over all covariate categories.")
# S4.3 collapsed categories
a = pd.read_csv(OUT / "step05a_model_summary.csv")
rows = [[f"{r.Model.replace('Model ', '')}: {r.Item}", f"{int(r.Parameters_original)} / {int(r.Parameters_collapsed)}",
         f"{int(r.Cells_lt10_original)} / {int(r.Cells_lt10_collapsed)}", f"{int(r.Min_cell_original)} / {int(r.Min_cell_collapsed)}",
         f"{r.Max_abs_beta_change:.2f}", str(int(r.Sign_changes)), f"{int(r.Sig_lost)} / {int(r.Sig_gained)}",
         r.Concern_sig_same_direction, r.Excited_sig] for r in a.itertuples()]
add_table(d, ["Model", "Parameters (orig. / coll.)", "Cells < 10 (orig. / coll.)", "Smallest cell (orig. / coll.)",
              "Max |Δ log aROR|", "Sign changes", "p < .05 lost / gained", "More concerned: p < .05, less favourable",
              "More excited: p < .05"], rows, [4.0, 2.4, 2.4, 2.4, 2.2, 1.8, 2.4, 3.0, 2.4], size=7.5,
          title=("Table S4.3", "Sensitivity analysis 1: sparse covariate categories collapsed"),
          note="Collapsing rules (all models): ideology 5 → 3 groups; Asian + other non-Hispanic; almost constantly + several times a day; "
               "a great deal + quite a bit of control; a little + nothing at all awareness. Comparisons (Δ, sign, significance) use the "
               "aRORs defined identically in both codings. Sign changes occurred only for aRORs with p > .05 in both codings.")
# S4.4 PPO
b = pd.read_csv(OUT / "step05b_ppo_model_summary.csv")
bt = pd.read_csv(OUT / "step05b_brant_tests.csv")
rows = []
for _, r in b.iterrows():
    final = [x for x in str(r.Free_predictors).split("; ") if x and x != "nan"]
    g = bt[bt.Model == r.Model].set_index("Predictor")
    initial = list(g.index[g.Free_initially])
    pf = lambda pv: "<.001" if pv < .001 else "= " + f"{pv:.3f}"[1:]
    free_txt = ";\n".join(f"{x} (p {pf(g.loc[x, 'p'])})" for x in final)
    dropped = [x for x in initial if x not in final]
    if dropped:
        free_txt += ";\nmade parallel to avoid negative predicted probabilities: " + "; ".join(
            f"{x} (p {pf(g.loc[x, 'p'])})" for x in dropped)
    rows.append([f"{r.Model.replace('Model ', '')}: {r.Item}", "valid" if str(r.Status).startswith("ok") else r.Status,
                 f"{len(initial)} / {len(final)}", free_txt, f"{r.Pseudo_AIC_PO:.0f} / {r.Pseudo_AIC_PPO:.0f} / {r.Pseudo_AIC_MNL:.0f}",
                 f"{r.Concern_sig_negative} ({r.Concern_beta_range})", f"{r.Excited_sig_positive} ({r.Excited_beta_range})"])
add_table(d, ["Model", "Status", "Non-parallel: Brant p < .05 / final", "Predictors with threshold-specific coefficients (Brant-type test p)",
              "Pseudo-AIC PO / PPO / MNL", "More concerned: p < .05, negative (log-odds range)", "More excited: p < .05, positive (log-odds range)"],
          rows, [3.2, 2.4, 2.0, 8.6, 3.0, 3.2, 3.2], size=7,
          title=("Table S4.4", "Sensitivity analysis 2 (exploratory): partial proportional-odds models \u2013 final constraints for each outcome"),
          note="Exploratory: the threshold-specific predictors were selected from the data (Brant-type test p < .05), and one model required a "
               "further constraint, so these models check the direction of the main associations under an ordinal specification but do not "
               "independently confirm them. All predictors not listed are constrained to be parallel across thresholds. Outcomes ordered from "
               "least to most favourable; positive coefficients indicate higher odds of a more favourable answer. Brant-type tests are robust "
               "Wald tests of equal coefficients across thresholds, from separate weighted binary logits at each threshold (all tests in "
               "step05b_brant_tests.csv). Pseudo-AIC uses the weighted pseudo-log-likelihood and is descriptive only. PO = proportional odds; "
               "PPO = partial proportional odds; MNL = multinomial.")
# S4.5 MI
mi = pd.read_csv(OUT / "step05c_mi_model_summary.csv")
ms = pd.read_csv(OUT / "step05c_mi_missingness.csv")
mm = mi.merge(ms[["Model", "Missing_Income", "Missing_Party", "Missing_Ideology"]], on="Model")
rows = [[f"{r.Model.replace('Model ', '')}: {r.Item}", f"{int(r.N_complete_case):,} / {int(r.N_MI):,}",
         f"{int(r.Missing_Income)} / {int(r.Missing_Party)} / {int(r.Missing_Ideology)}",
         f"{r.Median_abs_beta_change:.2f} / {r.Max_abs_beta_change:.2f}", f"{int(r.Sig05_CC)} / {int(r.Sig05_MI)}",
         f"{int(r.Sig_lost)} / {int(r.Sig_gained)}", f"{r.Max_FMI:.2f}", r.Concern_sig_negative_MI, r.Excited_sig_MI] for _, r in mm.iterrows()]
add_table(d, ["Model", "N complete case / imputed", "Missing income / party / ideology", "|Δ log aROR| median / max",
              "aRORs p < .05 (CC / MI)", "p < .05 lost / gained", "Max FMI", "More concerned: p < .05, less favourable", "More excited: p < .05"],
          rows, [4.0, 2.6, 2.8, 2.6, 2.2, 2.0, 1.6, 3.0, 2.4], size=7.5,
          title=("Table S4.5", "Sensitivity analysis 3 (secondary): multiple imputation of missing covariates"),
          note="20 imputations by chained equations, 10 iterations, separately for each model; pooled with Rubin’s rules. Sample: respondents asked the "
               "item with a substantive outcome answer (gender “In some other way” excluded). The largest changes in log aROR occurred for aRORs "
               "in sparse cells with wide confidence intervals; no aROR with p < .05 in either analysis changed sign. CC = complete case; "
               "FMI = fraction of missing information.")
# S4.6 concern by analysis and model
cs = pd.read_csv(OUT / "step05d_concern_summary.csv")
rows = []
for an in cs.Analysis.unique():
    rows.append(an)
    for ct in cs.Contrast.unique():
        g = cs[(cs.Analysis == an) & (cs.Contrast == ct)]
        rows.append([ct] + [f"{int(r['Sig_p_lt_.05_less_favourable'])} / {int(r['Sig_p_lt_.05_more_favourable'])} / {int(r.N_estimates)}"
                            for _, r in g.iterrows()])
cs["Analysis"] = cs.Analysis.replace({"Partial proportional odds": "Partial proportional odds (exploratory)"})
add_table(d, ["Contrast"] + [m.replace("Model ", "") for m in cs.Model.unique()], rows, [5.4] + [2.48] * 9, size=7.5,
          title=("Table S4.6", "Concern versus excitement by model and analysis"),
          note="Cells: number of estimates with p < .05 indicating less favourable / more favourable responses / total estimates for that model. "
               "Models 01–09 as in Table 3 of the main text.")
d.save(MS / "ESM_4.docx")
print("ESM_2-4 written to", MS)
