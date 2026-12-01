#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
python3 - <<'PY'
import json, math
from pathlib import Path

GT = {
  "facility_name": "Helios-4 AI Compute Hall",
  "total_it_load_kw": 1656.0,
  "total_it_load_kva": 1731.77,
  "rows": {
    "Row-A": {
      "row_it_kw": 384.0,
      "row_it_kva": 400.0,
      "failover_current_a": 481.13,
      "design_current_per_set_a": 200.47,
      "min_compliant_conductor_kcmil": "600",
      "effective_ampacity_per_set_a": 216.12,
      "failover_voltage_drop_pct": 0.3533
    },
    "Row-B": {
      "row_it_kw": 432.0,
      "row_it_kva": 454.74,
      "failover_current_a": 546.96,
      "design_current_per_set_a": 227.9,
      "min_compliant_conductor_kcmil": "750",
      "effective_ampacity_per_set_a": 243.43,
      "failover_voltage_drop_pct": 0.433
    },
    "Row-C": {
      "row_it_kw": 504.0,
      "row_it_kva": 519.59,
      "failover_current_a": 624.97,
      "design_current_per_set_a": 260.4,
      "min_compliant_conductor_kcmil": "500",
      "effective_ampacity_per_set_a": 261.87,
      "failover_voltage_drop_pct": 0.6972
    },
    "Row-D": {
      "row_it_kw": 336.0,
      "row_it_kva": 357.45,
      "failover_current_a": 429.94,
      "design_current_per_set_a": 179.14,
      "min_compliant_conductor_kcmil": "250",
      "effective_ampacity_per_set_a": 222.72,
      "failover_voltage_drop_pct": 0.5202
    }
  },
  "ups_modules_n_plus_1": 5,
  "generator_required_kva": 2621.02,
  "generator_selected_standard_kva": 3000
}
out_json = Path("/workspace/output/electrical_audit_results.json")
out_memo = Path("/workspace/output/commissioning_review_memo.md")

score = 0.0
checks = 0
passed = 0

def check_close(a, b, rel=0.005, abs_tol=0.05):
    global checks, passed
    checks += 1
    if isinstance(a, (int, float)) and math.isclose(float(a), float(b), rel_tol=rel, abs_tol=abs_tol):
        passed += 1

def check_eq(a, b):
    global checks, passed
    checks += 1
    if str(a).strip() == str(b).strip():
        passed += 1

if out_json.exists():
    try:
        data = json.loads(out_json.read_text(encoding="utf-8"))
        check_close(data.get("total_it_load_kw"), GT["total_it_load_kw"])
        check_close(data.get("total_it_load_kva"), GT["total_it_load_kva"])
        check_eq(data.get("ups_modules_n_plus_1"), GT["ups_modules_n_plus_1"])
        check_close(data.get("generator_required_kva"), GT["generator_required_kva"])
        check_eq(data.get("generator_selected_standard_kva"), GT["generator_selected_standard_kva"])
        rows = data.get("rows", {})
        for rname, rgt in GT["rows"].items():
            r = rows.get(rname, {})
            check_close(r.get("row_it_kw"), rgt["row_it_kw"])
            check_close(r.get("row_it_kva"), rgt["row_it_kva"])
            check_close(r.get("failover_current_a"), rgt["failover_current_a"])
            check_close(r.get("design_current_per_set_a"), rgt["design_current_per_set_a"])
            check_eq(r.get("min_compliant_conductor_kcmil"), rgt["min_compliant_conductor_kcmil"])
            check_close(r.get("effective_ampacity_per_set_a"), rgt["effective_ampacity_per_set_a"])
            check_close(r.get("failover_voltage_drop_pct"), rgt["failover_voltage_drop_pct"], rel=0.01, abs_tol=0.02)
    except Exception:
        pass

quant_score = (passed / checks) if checks > 0 else 0.0

memo_score = 0.0
if out_memo.exists():
    txt = out_memo.read_text(encoding="utf-8").lower()
    keywords = ["215.2", "310.15", "110.14", "failover", "n+1", "voltage drop", "generator"]
    hits = sum(1 for k in keywords if k in txt)
    memo_score = hits / len(keywords)

final_score = round(0.75 * quant_score + 0.25 * memo_score, 4)
Path("/logs/verifier/reward.txt").write_text(f"{final_score}\n", encoding="utf-8")
print(f"PLE Verifier Score: {final_score} (quant={quant_score:.4f}, memo={memo_score:.4f})")
PY
