from pathlib import Path
import hashlib
import sqlite3
from urllib.request import urlopen
from zipfile import ZipFile
import pandas as pd

ROOT = Path(__file__).resolve().parent
SOURCES = {
    "exposure.csv": "https://raw.githubusercontent.com/openai/GPTs-are-GPTs/main/data/occ_level.csv",
    "wages.zip": "https://www.bls.gov/oes/special-requests/oesm25nat.zip",
    "jobzones.zip": "https://www.onetcenter.org/dl_files/database/db_30_0_text.zip",
}
def fetch(name):
    path = ROOT / "sources" / name
    path.parent.mkdir(exist_ok=True)
    if not path.exists():
        with urlopen(SOURCES[name], timeout=90) as response:
            content = response.read()
        path.write_bytes(content)
    return path

def unique_codes(df, col, pattern):
    assert df[col].notna().all() and df[col].is_unique, f"{col}: missing or duplicated"
    assert df[col].str.fullmatch(pattern).all(), f"{col}: invalid code"

def numeric_wage(x):
    return pd.to_numeric(x.astype(str).str.replace(",", "", regex=False), errors="coerce")

ex_path, wage_path, zone_path = map(fetch, SOURCES)
with ZipFile(wage_path) as z:
    filename, = [n for n in z.namelist() if n.endswith(".xlsx")]
    with z.open(filename) as f:
        wages = pd.read_excel(f, dtype={"OCC_CODE": str})
w = wages.loc[wages["O_GROUP"].eq("detailed"), ["OCC_CODE", "OCC_TITLE", "TOT_EMP", "A_MEDIAN"]].copy()
w.columns = ["soc_code", "occupation", "employment", "median_annual_wage"]
for label in ["employment", "median_annual_wage"]:
    w[label] = numeric_wage(w[label])
assert w.median_annual_wage.dropna().gt(0).all()
unique_codes(w, "soc_code", r"[0-9]{2}-[0-9]{4}")

e = pd.read_csv(ex_path, usecols=["O*NET-SOC Code", "human_rating_beta"]).set_axis(["onet_soc", "exposure_beta"], axis=1)
unique_codes(e, "onet_soc", r"[0-9]{2}-[0-9]{4}\.[0-9]{2}")
assert e.exposure_beta.dropna().between(0, 1).all()
with ZipFile(zone_path) as z:
    filename, = [n for n in z.namelist() if n.endswith("/Job Zones.txt")]
    with z.open(filename) as f:
        j = pd.read_csv(f, sep="\t", usecols=["O*NET-SOC Code", "Job Zone"]).set_axis(["onet_soc", "job_zone"], axis=1)
unique_codes(j, "onet_soc", r"[0-9]{2}-[0-9]{4}\.[0-9]{2}")
assert j.job_zone.dropna().isin(range(1, 6)).all()

out = ROOT / "results"
out.mkdir(exist_ok=True)
with sqlite3.connect(":memory:") as db:
    for name, frame in [("wages", w), ("exposure", e), ("job_zones", j)]:
        frame.to_sql(name, db, index=False)
        key = "soc_code" if name == "wages" else "onet_soc"
        db.execute(f"CREATE UNIQUE INDEX {name}_key ON {name} ({key})")
    panel = pd.read_sql_query((ROOT / "sql" / "occupation_panel.sql").read_text(), db)
assert len(panel) == len(w)
unique_codes(panel, "soc_code", r"[0-9]{2}-[0-9]{4}")
panel.to_csv(out / "occupation_panel.csv", index=False)
panel.analysis_status.value_counts().rename_axis("status").reset_index(name="occupations").to_csv(out / "join_audit.csv", index=False)
pd.DataFrame([
    {"file": p.name, "url": SOURCES[p.name], "sha256": hashlib.sha256(p.read_bytes()).hexdigest()}
    for p in (ex_path, wage_path, zone_path)
]).to_csv(out / "source_manifest.csv", index=False)
print(panel.analysis_status.value_counts().to_string())
