# Helios-4 AI Compute Hall — Electrical Distribution & N+1 Redundancy Audit

You are the lead electrical engineer conducting a pre-commissioning electrical distribution, feeder sizing, and backup-power redundancy audit for the **Helios-4 AI Compute Hall** (48 liquid-cooled GPU racks arranged in 4 rows: `Row-A` through `Row-D`).

All project data is located in `/workspace/project/`:
- `rack_load_schedule.csv`: Per-rack IT load (kW), power factor, dual-bus A/B split, and zone ambient temperature.
- `feeder_cable_table.csv`: Copper conductor ampacities (75°C terminal limit and 90°C insulation rating) and 3-phase PVC conduit impedances (`R`, `X` in Ω/1000 ft).
- `ups_generator_specs.json`: System voltage (480 V L-L, 3-phase), parallel feeder sets per bus (3), feeder one-way lengths, conduit fill counts, NEC correction/adjustment factors, UPS module ratings, cooling overhead, and standard generator ratings.

## Engineering Requirements
1. **Total IT Load:** Compute `total_it_load_kw` and `total_it_load_kva` (summing per-row `kW / PF`) across all 48 racks.
2. **Single-Bus Failover Current & NEC 215.2 Continuous Design Current (per row):**
   - Under A/B bus failover, 100% of a row's load transfers onto the surviving bus (`I_failover = (row_kVA * 1000) / (sqrt(3) * 480)`).
   - Apply the `1.25` continuous-load factor (`I_design = 1.25 * I_failover`) and divide across the `3` parallel feeder sets per bus (`design_current_per_set_a`).
3. **Conductor Sizing (NEC 310.15 & 110.14(C)) & Voltage Drop (per row):**
   - Derate each candidate conductor's `90°C` ampacity by both the zone `ambient_correction_factors_90c` and `conduit_adjustment_factors`, then cap at the `75°C` terminal rating: `effective_ampacity = min(ampacity_90c * CF * AF, ampacity_75c)`.
   - Compute 3-phase failover voltage drop per parallel set:
     `Vd_pct = 100 * (sqrt(3) * (I_failover / 3) * (L_ft / 1000) * (R * PF + X * sin(arccos(PF)))) / 480`.
   - Select the **smallest** conductor (`min_compliant_conductor_kcmil`) satisfying BOTH `effective_ampacity >= design_current_per_set_a` AND `Vd_pct <= 3.0%`.
4. **N+1 Modular UPS Sizing:** Compute `ups_modules_n_plus_1` using `500 kVA` modules (`PF = 0.95`) such that `N` modules cover both `total_it_load_kva` and `total_it_load_kw`, then add 1 redundant module (`N + 1`).
5. **Backup Generator Sizing:** Combine UPS input load (`total_it_load_kw / 0.96` at `PF = 0.95`) with cooling/auxiliary overhead (`420 kW` at `PF = 0.90`) via vector `kVA = sqrt(kW_total^2 + kVAR_total^2)`, apply the `1.15` step-load margin (`generator_required_kva`), and select the smallest compliant standard size (`generator_selected_standard_kva`).

## Deliverables
Write both files to `/workspace/output/`:
1. `/workspace/output/electrical_audit_results.json` matching this exact schema:
```json
{
  "facility_name": "Helios-4 AI Compute Hall",
  "total_it_load_kw": 0.0,
  "total_it_load_kva": 0.0,
  "rows": {
    "Row-A": {
      "row_it_kw": 0.0,
      "row_it_kva": 0.0,
      "failover_current_a": 0.0,
      "design_current_per_set_a": 0.0,
      "min_compliant_conductor_kcmil": "500",
      "effective_ampacity_per_set_a": 0.0,
      "failover_voltage_drop_pct": 0.0
    }
  },
  "ups_modules_n_plus_1": 0,
  "generator_required_kva": 0.0,
  "generator_selected_standard_kva": 0
}
```
2. `/workspace/output/commissioning_review_memo.md`: A concise engineering sign-off memo summarizing the failover ampacity derating, NEC 215.2 / 310.15 / 110.14(C) compliance, voltage-drop verification, and N+1 UPS/generator sizing decisions.
