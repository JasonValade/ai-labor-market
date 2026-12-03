from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import PercentFormatter
import pandas as pd

root = Path(__file__).resolve().parent
d = pd.read_csv(root / "results/model_comparison.csv")
fig, ax = plt.subplots(figsize=(8.8, 4.0), facecolor="#f8fafc")
ax.set_facecolor("#f8fafc")
for i, row in d.iterrows():
    point = row.wage_pct
    color = "#186a7a" if i == 0 else "#334d6e"
    ax.errorbar(point, i, xerr=[[point-row.ci_low_pct], [row.ci_high_pct-point]],
                fmt="o", capsize=4, color=color, lw=2, ms=7)
ax.axvline(0, color="#6b7280", lw=1, ls="--")
ax.set_yticks(range(len(d)), ["Unadjusted", "Job preparation", "Preparation + job family"])
ax.invert_yaxis()
ax.set_xlim(-5, 12)
ax.grid(axis="x", color="#dbe3e9", lw=.8)
ax.set_axisbelow(True)
ax.xaxis.set_major_formatter(PercentFormatter(xmax=100, decimals=0))
ax.set_xlabel("Estimated wage difference per 10-point increase in exposure")
ax.spines[["left","right","top","bottom"]].set_visible(False)
ax.tick_params(axis="both", length=0, pad=8)
fig.text(.055, .91, "After adjustment, the wage estimate is near zero", fontsize=17,
         fontweight="bold", color="#142536")
fig.text(.055, .84, "744 U.S. occupations | May 2025 median annual wages | 95% HC3 confidence intervals",
         fontsize=10, color="#44586a")
fig.subplots_adjust(left=.30, bottom=.22, right=.96, top=.72)
fig.savefig(root / "results/model_comparison.png", dpi=180, facecolor=fig.get_facecolor())
