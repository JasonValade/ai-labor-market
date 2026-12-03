"""Run the same OLS + HC3 specification as models.R for independent verification."""
from pathlib import Path
import numpy as np
import pandas as pd
from scipy.stats import t

root = Path(__file__).resolve().parent
d = pd.read_csv(root / "results/occupation_panel.csv", dtype={"family_code": str})
d = d.loc[d.analysis_status.eq("eligible")].copy()
d["exposure_10pp"] = d.exposure_beta * 10
y = np.log(d.median_annual_wage.to_numpy())
base = np.c_[np.ones(len(d)), d.exposure_10pp]
zone = pd.get_dummies(d.job_zone, drop_first=True, dtype=float)
family = pd.get_dummies(d.family_code, drop_first=True, dtype=float)
rows = []
for name, x in [
    ("Unadjusted", base), ("Job Zone", np.c_[base, zone]),
    ("Job Zone + occupation family", np.c_[base, zone, family]),
]:
    q, r = np.linalg.qr(x)
    assert np.linalg.matrix_rank(r) == x.shape[1]
    b = np.linalg.solve(r, q.T @ y)
    e = y - x @ b
    h = np.square(q).sum(axis=1)
    assert (h < 1 - 1e-10).all()
    s = np.sqrt(np.square(np.linalg.solve(r, q.T)[1] * e / (1 - h)).sum())
    lo, hi = b[1] + np.array([-1, 1]) * t.ppf(.975, len(y) - x.shape[1]) * s
    rows.append(dict(model=name, n=len(y), log_coef=b[1], hc3_se=s,
                     wage_pct=100*np.expm1(b[1]), ci_low_pct=100*np.expm1(lo),
                     ci_high_pct=100*np.expm1(hi)))
r = pd.DataFrame(rows)
r.to_csv(root / "results/model_comparison.csv", index=False)
print(r.to_string(index=False, float_format=lambda x: f"{x:.4f}"))
