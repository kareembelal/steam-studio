---
name: Prototype Task
about: Atomic Phase 3+ engineering, art-pipeline, or headless QA task for a Godot 4 micro-prototype or promoted game
title: "[P1|P2|P3|SHARED][P0|P1|P2] Short imperative task title"
labels: ["phase-3", "prototype"]
assignees: ""
---

## Task Metadata
- **Backlog ID:** *(e.g., `SH-01`, `P1-04`, `QA-02` from `docs/05_phase3_prototype_backlog.json`)*
- **Target Project:** `prototypes/shared/` | `prototypes/p1_brineworks/` | `prototypes/p2_redline_docket/` | `prototypes/p3_lantern_charter/` | `game/`
- **Priority:** `P0 (Blocker)` | `P1 (Core Loop / Playtest Required)` | `P2 (Polish / Stretch)`
- **Owner Role:** `@architect` | `@sim-dev` | `@ui-dev` | `@art-pipeline` | `@qa-runner` | `Human Owner`
- **Dependencies:** *(List blocking Backlog IDs or `None`)*

---

## Strict File Ownership (No Concurrent Edits)
List the exact files/directories this task is allowed to create or modify:
- `...`

---

## Objective & Spec Reference
- **Spec Citation:** *(Link exact section in `docs/02_top3_prototype_specs.md` or `AGENTS.md`)*
- **Phase 1 Pain-Point Linked (if applicable):** *(Cite exact metric/comparator/`recommendation_id` from `reports/steam_market_report.md` or `data/exports/top_winners_negative_reviews.csv`)*
- **Description:**
  *(Concrete, unambiguous description of what to implement and what is explicitly OUT of scope.)*

---

## Acceptance Criteria (Objective Pass/Fail)
- [ ] Criterion 1
- [ ] Criterion 2
- [ ] Strictly preserves Model-View separation (`src/sim/` uses `Vector2i`/`int` only, zero `Node`/`SceneTree` deps, zero global `rand*()` calls)
- [ ] All player-visible strings use `tr("KEY")` in `assets/i18n/strings.csv`, pass `de_PSEUDO` (`+35%`) overflow check, and pass Anti-Claude-Speak copy lint
- [ ] Any visual asset passes `postprocess_sprite.py`, is logged in `assets/ASSET_MANIFEST.csv`, and passes Human Owner visual audit

---

## Automated Verification Commands
Must exit `0` locally and in `.github/workflows/ci.yml` (`gdtoolkit==4.3.1`, Godot `4.4-stable`) before marking task complete:
```bash
gdformat --check <target_dir>
gdlint <target_dir>
godot --headless --path <target_dir> --quit-after 1
godot --headless --path <target_dir> -s res://tests/run_tests.gd
python3 prototypes/shared/check_i18n.py <target_dir>
python3 prototypes/shared/check_copy.py <target_dir> --allowlist <target_dir>/assets/i18n/copy_allowlist.json
python3 prototypes/shared/postprocess_sprite.py --verify <target_dir>
```
*(Add `run_soak.gd`, `run_perf_bench.gd`, or Phase 5–6 `run_demo_parity.gd` as applicable.)*

---

## Studio Policy Checklist
- [ ] **Zero Brain-Rot:** No dark patterns, timers, gacha, or mindless idle loops; supports real player thinking & reachable win state.
- [ ] **Zero-Gaps Fit:** Pure Godot 4.4-stable (`gl_compatibility`) 2D/isometric + GDScript; no 3D rigging, no real-time netcode, no runtime AI API calls.
