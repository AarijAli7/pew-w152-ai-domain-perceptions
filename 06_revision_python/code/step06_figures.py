"""
Step 06 - Figures 1-3 redrawn with robust (sandwich) 95% CIs (revision analysis)

Same layout and the same selected contrasts as the original MATLAB scripts
(02_codes/Figure01-03_*.m): forest plot on the left, "aROR (95% CI), p-value" column on the right,
log-scale x axis with a dashed null line at 1, panels a/b/c, Arial (falls back to the metrically
identical Liberation Sans where Arial is not installed), 8-9 pt, 6.85 in (174 mm) wide.
Only the source changes: estimates, robust CIs and robust p-values from step04. Row labels use the
questionnaire wording ("Will not make much difference"; stored as "Little/no difference" in step04).

Input : ../outputs/step04_coefficients_robust.csv
Output: ../outputs/Fig1.tif, Fig2.tif, Fig3.tif (600 dpi, RGB, LZW) and Fig1-3.png (for the manuscript)
"""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
from PIL import Image
from matplotlib import font_manager

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "outputs"
C = pd.read_csv(OUT / "step04_coefficients_robust.csv")

avail = {f.name for f in font_manager.fontManager.ttflist}
FONT = "Arial" if "Arial" in avail else "Liberation Sans"
plt.rcParams.update({"font.family": FONT, "font.size": 8})

EXC, CON = "Concern: More excited than concerned vs Equal", "Concern: More concerned than excited vs Equal"
USE = ["AI interaction: Several times/week vs Less often", "AI interaction: About once/day vs Less often",
       "AI interaction: Several times/day vs Less often", "AI interaction: Almost constantly vs Less often"]
USE_LAB = ["AI use: several times/week vs less often", "AI use: about once/day vs less often",
           "AI use: several times/day vs less often", "AI use: almost constantly vs less often"]

FIGS = {
    "Fig1": dict(height=8.5, xlim=(0.20, 4.0), ticks=[0.25, 0.5, 1, 2, 4], panels=[
        ("a  Medical diagnosis", "Model 01", [("AI better", p, l) for p, l in [
            ("Age: 50-64 vs 18-29", "Age 50–64 vs 18–29"), ("Age: 65+ vs 18-29", "Age ≥65 vs 18–29"),
            ("Gender: Woman vs Man", "Woman vs Man"), (EXC, "More excited vs equal"),
            (CON, "More concerned vs equal")] + list(zip(USE, USE_LAB))]),
        ("b  News-story writing", "Model 02", [("AI better", p, l) for p, l in [
            ("Education: College graduate+ vs High school or less", "College graduate+ vs HS or less"),
            ("Race: Black non-Hispanic vs White non-Hispanic", "Black vs White non-Hispanic"),
            ("Race: Hispanic vs White non-Hispanic", "Hispanic vs White non-Hispanic"),
            ("Race: Asian non-Hispanic vs White non-Hispanic", "Asian vs White non-Hispanic"),
            ("Ideology: Very liberal vs Moderate", "Very liberal vs moderate"),
            ("Party: Democrat/Lean Democrat vs Republican/Lean Republican", "Democrat/Lean Dem vs Republican/Lean Rep"),
            (EXC, "More excited vs equal"), (CON, "More concerned vs equal")]]),
        ("c  Song writing", "Model 03", [("AI better", p, l) for p, l in [
            ("Age: 30-49 vs 18-29", "Age 30–49 vs 18–29"), ("Age: 50-64 vs 18-29", "Age 50–64 vs 18–29"),
            ("Age: 65+ vs 18-29", "Age ≥65 vs 18–29"), ("Gender: Woman vs Man", "Woman vs Man"),
            ("Education: College graduate+ vs High school or less", "College graduate+ vs HS or less"),
            ("Race: Black non-Hispanic vs White non-Hispanic", "Black vs White non-Hispanic"),
            ("Race: Hispanic vs White non-Hispanic", "Hispanic vs White non-Hispanic"),
            ("Race: Asian non-Hispanic vs White non-Hispanic", "Asian vs White non-Hispanic"),
            (EXC, "More excited vs equal"), (CON, "More concerned vs equal")]]),
    ]),
    "Fig2": dict(height=7.8, xlim=(0.03, 40), ticks=[0.1, 0.5, 1, 2, 5, 10, 40], panels=[
        ("a  Medical care", "Model 04", [("Very positive", p, "Very positive: " + l) for p, l in [
            ("Age: 50-64 vs 18-29", "Age 50–64 vs 18–29"), ("Age: 65+ vs 18-29", "Age ≥65 vs 18–29"),
            ("Gender: Woman vs Man", "Woman vs Man"), (CON, "More concerned vs equal")]] +
         [("Very positive", p, "Very positive: " + l.replace("AI use: ", "AI use ")) for p, l in zip(USE, USE_LAB)]),
        ("b  News people get", "Model 05", [
            ("Very positive", EXC, "Very positive: More excited vs equal"),
            ("Somewhat positive", EXC, "Somewhat positive: More excited vs equal"),
            ("Very positive", CON, "Very positive: More concerned vs equal"),
            ("Somewhat positive", CON, "Somewhat positive: More concerned vs equal"),
            ("Very positive", "Race: Black non-Hispanic vs White non-Hispanic", "Very positive: Black vs White non-Hispanic"),
            ("Very positive", "Race: Hispanic vs White non-Hispanic", "Very positive: Hispanic vs White non-Hispanic"),
            ("Somewhat positive", "AI control: Quite a bit vs None", "Somewhat positive: Quite a bit control vs none")]),
        ("c  Arts and entertainment", "Model 06", [
            ("Very positive", "Age: 30-49 vs 18-29", "Very positive: Age 30–49 vs 18–29"),
            ("Very positive", "Age: 50-64 vs 18-29", "Very positive: Age 50–64 vs 18–29"),
            ("Very positive", "Age: 65+ vs 18-29", "Very positive: Age ≥65 vs 18–29"),
            ("Very positive", EXC, "Very positive: More excited vs equal"),
            ("Very positive", CON, "Very positive: More concerned vs equal"),
            ("Very positive", "Ideology: Very liberal vs Moderate", "Very positive: Very liberal vs moderate"),
            ("Somewhat positive", "Ideology: Very liberal vs Moderate", "Somewhat positive: Very liberal vs moderate")]),
    ]),
    "Fig3": dict(height=6.0, left=0.47, xlim=(0.12, 5.0), ticks=[0.25, 0.5, 1, 2, 4], panels=[
        (title, mid, [("More jobs", EXC, "More jobs: More excited vs equal"),
                      ("More jobs", CON, "More jobs: More concerned vs equal"),
                      ("Little/no difference", EXC, "Will not make much difference: More excited vs equal"),
                      ("Little/no difference", CON, "Will not make much difference: More concerned vs equal")])
        for title, mid in [("a  Medical doctors", "Model 07"), ("b  Journalists", "Model 08"), ("c  Musicians", "Model 09")]
    ]),
}


def ptext(p):
    return "p < .001" if p < .001 else ("p = " + f"{p:.3f}"[1:])


for fig_name, spec in FIGS.items():
    fig = plt.figure(figsize=(6.85, spec["height"]))
    nrows = [len(rows) for _, _, rows in spec["panels"]]
    gs = fig.add_gridspec(3, 2, height_ratios=[n + 1.5 for n in nrows], width_ratios=[1, 0.78],
                          left=spec.get("left", 0.415), right=0.995, top=0.955, bottom=0.07, hspace=0.45, wspace=0.04)
    for k, (title, mid, rows) in enumerate(spec["panels"]):
        sub = C[C.Model == mid]
        S = []
        for oc, pred, lab in rows:
            r = sub[(sub.Outcome_Category == oc) & (sub.Predictor == pred)]
            assert len(r) == 1, (mid, oc, pred)
            S.append((lab, r.iloc[0]))
        n = len(S)
        lo_all = min(r.CI95_Lower_robust for _, r in S); hi_all = max(r.CI95_Upper_robust for _, r in S)
        assert spec["xlim"][0] < lo_all and hi_all < spec["xlim"][1], (fig_name, mid, lo_all, hi_all)
        ax = fig.add_subplot(gs[k, 0])
        ax.axvline(1, ls="--", color="0.15", lw=1.0, zorder=1)
        for i, (lab, r) in enumerate(S):
            y = n - i
            ax.plot([r.CI95_Lower_robust, r.CI95_Upper_robust], [y, y], color="0.45", lw=1.4, zorder=2)
            for x in (r.CI95_Lower_robust, r.CI95_Upper_robust):
                ax.plot([x, x], [y - 0.1, y + 0.1], color="0.45", lw=0.9, zorder=2)
            ax.plot(r.Adjusted_Ratio, y, "o", ms=4.2, color="k", zorder=3)
        N = int(sub.Model_N.iloc[0])
        ax.set_xscale("log"); ax.set_xlim(*spec["xlim"]); ax.set_ylim(0, n + 1)
        ax.set_xticks(spec["ticks"]); ax.set_xticklabels([f"{t:g}" for t in spec["ticks"]])
        ax.minorticks_off()
        ax.set_yticks(range(n, 0, -1)); ax.set_yticklabels([lab for lab, _ in S])
        ax.grid(axis="x", color="0.82", alpha=0.5, lw=0.6)
        for s in ("top", "right"):
            ax.spines[s].set_visible(False)
        ax.set_title(f"{title} (N = {N:,})", fontsize=9, fontweight="bold", loc="left", x=-0.68 if spec.get("left", 0.415) < 0.45 else -0.95)
        tx = fig.add_subplot(gs[k, 1]); tx.set_axis_off(); tx.set_xlim(0, 1); tx.set_ylim(0, n + 1)
        tx.text(0.03, n + 0.72, "aROR (95% CI), p-value", fontsize=8, fontweight="bold", va="center")
        for i, (lab, r) in enumerate(S):
            tx.text(0.03, n - i, f"{r.Adjusted_Ratio:.2f} ({r.CI95_Lower_robust:.2f}–{r.CI95_Upper_robust:.2f}), "
                                 f"{ptext(r.p_robust)}", fontsize=8, va="center")
        if k == 2:
            ax.set_xlabel("Adjusted relative odds ratio (log scale)", fontsize=9)
    fig.savefig(OUT / f"{fig_name}.tif", dpi=600, facecolor="white", pil_kwargs={"compression": "tiff_lzw"})
    Image.open(OUT / f"{fig_name}.tif").convert("RGB").save(OUT / f"{fig_name}.tif", dpi=(600, 600), compression="tiff_lzw")
    fig.savefig(OUT / f"{fig_name}.png", dpi=300)
    plt.close(fig)
    print(fig_name, "saved with", FONT)
