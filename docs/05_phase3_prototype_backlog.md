# Phase 3 Playable Micro-Prototypes & Playtest Backlog (`docs/05_phase3_prototype_backlog.md`)

> **Generated:** December 25, 2026 (Layer 3 — Authorized by `@critic` **GATE PASSED `93.5 / 100`** in [`docs/04_iteration_scoring_log.md`](04_iteration_scoring_log.md))  
> **Machine-Readable Companion:** [`docs/05_phase3_prototype_backlog.json`](05_phase3_prototype_backlog.json) *(34 atomic tasks, validated acyclic dependency DAG)*  
> **Phase 3 Schedule Window:** **January 4 – February 14, 2027 (Weeks 2–7)** | **Cash Spend:** **`$0` additional** *(stays at `$100` Steam Direct fee until humans crown the Phase 3 winner!)*  
> **Pinned Stack:** **Godot 4.4-stable (`gl_compatibility`)** · **`gdtoolkit==4.3.1`** · **`.github/workflows/ci.yml`** · Canonical **`assets/ASSET_MANIFEST.csv`** · Telemetry **`playtest_<proto>_<tester_id>.json`**

---

## 1. Backlog Summary & Parallel `/swarm` Execution Architecture

| Stream | Tasks | `P0` (Blocker) | `P1` (Playtest Req.) | `P2` (Polish) | Target Directory | Primary Role(s) |
| :--- | :---: | :---: | :---: | :---: | :--- | :--- |
| **Stream 0: Shared Foundation & CI (`SH`)** | **7** | 6 | 1 | 0 | `prototypes/shared/`, `.github/workflows/` | `@architect`, `@art-pipeline` |
| **Stream 1: `P1` BRINEWORKS (`92/100`, `$19.99`)** | **8** | 5 | 2 | 1 | `prototypes/p1_brineworks/` | `@p1-dev`, `@art-pipeline`, `@qa-runner` |
| **Stream 2: `P2` REDLINE DOCKET (`86/100`, `$16.99`)** | **7** | 4 | 2 | 1 | `prototypes/p2_redline_docket/` | `@p2-dev`, `@art-pipeline`, `@qa-runner` |
| **Stream 3: `P3` LANTERN CHARTER (`87/100`, `$17.99`)** | **7** | 4 | 2 | 1 | `prototypes/p3_lantern_charter/` | `@p3-dev`, `@art-pipeline`, `@qa-runner` |
| **Stream 4: Packaging, Human Bake-Off & Gate (`PT`)** | **5** | 5 | 0 | 0 | `prototypes/shared/`, `docs/playtest_results/`, `game/` | `@qa-runner`, `Human Owner`, `@producer` |
| **TOTAL** | **34** | **24** | **7** | **3** | **Zero Concurrent File-Ownership Collisions** | **Parallel 3-Lane `/swarm`** |

### Critic Iteration 2 Carryover Hygiene Notes Integrated (`docs/04_iteration_scoring_log.md` §3)
- **`C-01` (*Brineworks* Salt-Boosted Scenario B Determinism):** Embedded directly into **`P1-02`** & **`P1-07`** — pause Salt Boost automatically whenever `dome_integrity < 100%` (or set Cycle 6–14 Tier-2 Dome demand to `5 Fresh Water/cycle`) so Scenario B (2 chains blueprinted, starter `elev=1` Still NOT relocated) deterministically hits `0%` Dome HP even when Salt Boost (`120t`) is active.
- **`C-02` (*Redline Docket* Breaker `B-4` Motive Grounding):** Embedded directly into **`P2-01`** & **`P2-06`** — `case_00_blackout.json` (`T-01`, `<=32` words) explicitly states Breaker `B-4` feeds `R4` Power, Card Reader, **AND the `R4` Safe Weight-Plate Live Alarm (`11:10–11:25`)** alongside exact `15m` thermal auto-reclose.
- **`C-03` (*Playtest Report* Runtime Sync):** Already resolved directly on disk in [`.github/ISSUE_TEMPLATE/playtest_report.md`](../.github/ISSUE_TEMPLATE/playtest_report.md) L43 (`10–35 hour` -> **`8–22 hour`** matching trimmed 1.0 MVPs) and referenced in **`PT-03`**.

### Parallel `/swarm` Weekly Wave Plan (Weeks 2–7: Jan 4 – Feb 14, 2027)
```text
Week 2 (Jan 4–10):  SH-01 -> [SH-02, SH-05, SH-06] -> [SH-03, SH-04, SH-07]
                    └── Unblocks parallel Day-3 start: [P1-01 -> P1-02], [P2-01 -> P2-02], [P3-01 -> P3-02]
Week 3 (Jan 11–17): Parallel Build: [P1-03 -> P1-04] | [P2-03] | [P3-03]
Week 4 (Jan 18–24): Parallel UI + Art: [P1-05, P1-06] | [P2-04, P2-05] | [P3-04, P3-05]
Week 5 (Jan 25–31): Parallel QA + Polish: [P1-07, P1-08] | [P2-06, P2-07] | [P3-06, P3-07] -> PT-01 -> PT-02
Weeks 6–7 (Feb 1–14): PT-03 (5–10 Human Blind Bake-Off, Live + Async Video) -> PT-04 (Scoreboard) -> PT-05 (ADR-008 Winner -> game/)
```

---

## 2. Stream 0 — Shared Godot 4.4 Foundation, CI & QA/Art Tooling (`SH-01` – `SH-07`)

### `SH-01` [`P0`] — Provision pinned Godot 4.4-stable headless toolchain, `gdtoolkit==4.3.1`, `.gitignore` & GitHub Actions CI
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@architect` | **Effort:** `0.5 agent-day` | **Deps:** `None`
- **File Ownership:** `.github/workflows/ci.yml`, `.gitignore`, `scripts/install_godot_ci.sh`
- **Spec / Pain Points:** `AGENTS.md §5`, `docs/02 §0.1, §6` — Prevents untested vibe-coded regressions (*Defilade* `452v`, *Eslabong* `11v`).
- **Acceptance Criteria:**
  - [ ] `godot --version` outputs `4.4.stable` in devbox and GitHub Actions runner.
  - [ ] `gdlint --version` and `gdformat --version` resolve `gdtoolkit==4.3.1`.
  - [ ] `.gitignore` excludes `.godot/` across `prototypes/` and `game/` without ignoring `*.import`.
  - [ ] `.github/workflows/ci.yml` runs cleanly on push/PR and fails fast on any non-zero exit code.
- **Verification:** `godot --version`, `gdlint --version`, `python3 -c "import yaml; yaml.safe_load(open('.github/workflows/ci.yml'))"`

### `SH-02` [`P0`] — Implement shared `BaseSim` `RefCounted` deterministic contract & canonical SHA-256 hashing
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@architect` | **Effort:** `0.5 agent-day` | **Deps:** `SH-01`
- **File Ownership:** `prototypes/shared/sim_interface.gd`, `prototypes/shared/test_runner_base.gd`, `prototypes/shared/tests/test_base_sim.gd`
- **Spec / Pain Points:** `AGENTS.md §4`, `docs/02 §0.2` — Enforces strict `Vector2i`/`int` deterministic logic with 0 SceneTree coupling (*shapez 2* `19v`, *Gladiator Guild* `50v`).
- **Acceptance Criteria:**
  - [ ] Zero references to `Node`, `Node2D`, `Control`, `Input`, `Time`, `SceneTree`, or global `rand*()` inside `sim_interface.gd`.
  - [ ] `compute_state_hash()` produces identical SHA-256 digest regardless of Dictionary insertion order.
  - [ ] `undo_stack` enforces 100-entry ring bound without memory leak.
  - [ ] Unit test suite passes headlessly with exit code `0`.
- **Verification:** `gdformat --check prototypes/shared/`, `gdlint prototypes/shared/`, `godot --headless --path prototypes/shared -s res://tests/test_base_sim.gd`

### `SH-03` [`P0`] — Implement atomic `SaveManager` (Save & Exit Anywhere) and `AppSettings` (UI Scale `85%–140%`, Skip Hints)
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@architect` | **Effort:** `0.5 agent-day` | **Deps:** `SH-02`
- **File Ownership:** `prototypes/shared/save_manager.gd`, `prototypes/shared/app_settings.gd`, `prototypes/shared/tests/test_save_manager.gd`
- **Spec / Pain Points:** `AGENTS.md §3.3, §4`, `docs/02 §0.1, §0.2` — Eliminates *Defilade* `id=243865972` (**986v**) & *Star Trek* (**545v**) missing mid-match save, *Keep Driving* (`14v`) UI scaling, and *Star Trek* (`319v`) forced tutorial.
- **Acceptance Criteria:**
  - [ ] Simulated crash mid-write leaves prior valid `.json`/`.bak` intact (`0` save corruption).
  - [ ] Round-trip save -> reload restores identical `BaseSim.compute_state_hash()` and `rng_state`.
  - [ ] `AppSettings` persists UI scale (`85%–140%`) and Skip Tutorial toggle cleanly in `user://settings.json`.
- **Verification:** `gdformat --check prototypes/shared/`, `gdlint prototypes/shared/`, `godot --headless --path prototypes/shared -s res://tests/test_save_manager.gd`

### `SH-04` [`P0`] — Implement privacy-safe local `TelemetryLogger` (`playtest_<proto>_<tester_id>.json`)
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@architect` | **Effort:** `0.5 agent-day` | **Deps:** `SH-02`
- **File Ownership:** `prototypes/shared/telemetry_logger.gd`, `prototypes/shared/tests/test_telemetry_logger.gd`
- **Spec / Pain Points:** `docs/02 §0.5, §5.1`, `.github/ISSUE_TEMPLATE/playtest_report.md` — Quantifies first-3-min stuck rate & `p99` FPS locally with zero network sockets.
- **Acceptance Criteria:**
  - [ ] Output filename matches `playtest_<proto>_<tester_id>.json` exactly.
  - [ ] Zero `HTTPRequest`, `StreamPeer`, or network imports anywhere in `telemetry_logger.gd`.
  - [ ] Validates JSON schema on flush and supports 1-click Copy Log Folder Path on Win/Loss screen.
- **Verification:** `gdformat --check prototypes/shared/`, `gdlint prototypes/shared/`, `godot --headless --path prototypes/shared -s res://tests/test_telemetry_logger.gd`

### `SH-05` [`P0`] — Bundle OFL MSDF Latin+CJK font fallback chain & build `check_i18n.py` (`+35%` `de_PSEUDO` & glyph verifier)
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@architect` | **Effort:** `0.75 agent-day` | **Deps:** `SH-01`
- **File Ownership:** `prototypes/shared/fonts/studio_font_chain.tres`, `prototypes/shared/fonts/mono_font_chain.tres`, `prototypes/shared/fonts/OFL_LICENSE.txt`, `prototypes/shared/i18n_font_manager.gd`, `prototypes/shared/check_i18n.py`
- **Spec / Pain Points:** `AGENTS.md §3.3, §5`, `docs/02 §0.3` — Enables 3.7× CJK/global revenue lift (`sweet_spot_profile.csv`); prevents *Magicraft* missing-glyph bugs & *Eslabong* jumping UI.
- **Acceptance Criteria:**
  - [ ] All OFL fonts (`Noto Sans`, `Noto Sans CJK SC/TC/JP/KR`, `JetBrains Mono`) carry verified licenses in `ASSET_MANIFEST.csv`.
  - [ ] `check_i18n.py` fails with non-zero exit on hardcoded UI literals, missing keys, or mismatched `%s`/`%d` placeholders.
  - [ ] Validates `de_PSEUDO` (`+35%` expansion) and `zh_CN`/`ja` glyph coverage against bundled font tables.
- **Verification:** `python3 -m py_compile prototypes/shared/check_i18n.py`, `python3 prototypes/shared/check_i18n.py --self-test`

### `SH-06` [`P0`] — Build `postprocess_sprite.py` (LUT quantization, alpha cleanup, `26.565°` dimetric drift, tile-seam & manifest audit)
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@art-pipeline` | **Effort:** `1.0 agent-day` | **Deps:** `SH-01`
- **File Ownership:** `prototypes/shared/postprocess_sprite.py`, `prototypes/shared/templates/iso_128x64_diamond_mask.png`
- **Spec / Pain Points:** `AGENTS.md §6.1`, `docs/02 §0.4` — Eliminates *Roottrees* (`153v`) AI artifacts, *Super Fantasy Kingdom* (`23v`) pixel-slewing, *Eslabong* (`13v`) licensing, and isometric angle drift.
- **Acceptance Criteria:**
  - [ ] Self-test rejects tilted-base sprite (`>2px` dimetric drift), high-delta seam tile (`mean_edge_delta > 12`), halo fringe PNG, and unmanifested asset.
  - [ ] Quantized outputs strictly use target Studio LUT JSON colors.
  - [ ] `--verify` exits `0` only when every file under `assets/` has a matching SHA-256 row in `assets/ASSET_MANIFEST.csv`.
- **Verification:** `python3 -m py_compile prototypes/shared/postprocess_sprite.py`, `python3 prototypes/shared/postprocess_sprite.py --self-test`

### `SH-07` [`P1`] — Build `check_copy.py` Anti-Claude-Speak copy & tooltip conciseness linter with domain allowlist
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@architect` | **Effort:** `0.5 agent-day` | **Deps:** `SH-05`
- **File Ownership:** `prototypes/shared/check_copy.py`
- **Spec / Pain Points:** `AGENTS.md §5, §6.1`, `docs/02 §0.4` — Eliminates *Defilade* (`526v`, `267v`) & *Eslabong* (`15v`) raw LLM prose backlash.
- **Acceptance Criteria:**
  - [ ] Fails with exact CSV line & key on banned LLM clichés or `>18`-word button tooltips (`<=32w` for P2 telexes).
  - [ ] Honors `--allowlist <project_dir>/assets/i18n/copy_allowlist.json` cleanly.
  - [ ] Self-test passes with exit code `0`.
- **Verification:** `python3 -m py_compile prototypes/shared/check_copy.py`, `python3 prototypes/shared/check_copy.py --self-test`

---

## 3. Stream 1 — Finalist #1: *BRINEWORKS* (`prototypes/p1_brineworks/`, `P1-01` – `P1-08`)

### `P1-01` [`P0`] — Scaffold `prototypes/p1_brineworks` Godot 4.4 project, Island 00 JSON, LUT & i18n tables
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@p1-dev` | **Effort:** `0.5 agent-day` | **Deps:** `SH-01`, `SH-05`
- **File Ownership:** `prototypes/p1_brineworks/project.godot`, `data/{recipes,island_00_tidegate}.json`, `assets/palettes/brineworks_lut.json`, `assets/i18n/{strings.csv,copy_allowlist.json}`
- **Acceptance Criteria:**
  - [ ] `godot --headless --path prototypes/p1_brineworks --quit-after 1` exits `0` with zero warnings.
  - [ ] `island_00_tidegate.json` places starter `Still+Pan` strictly on `elev=1` (`SHOAL`) and `Dome`/`Floodgate` on `elev=2` (`HIGH`).
  - [ ] `check_i18n.py` and `check_copy.py` exit `0` on initial tables.
- **Verification:** `godot --headless --path prototypes/p1_brineworks --quit-after 1`, `python3 prototypes/shared/check_i18n.py prototypes/p1_brineworks`, `python3 prototypes/shared/check_copy.py prototypes/p1_brineworks --allowlist prototypes/p1_brineworks/assets/i18n/copy_allowlist.json`

### `P1-02` [`P0`] — Implement pure `Vector2i` `BrineSim` core (coupled byproducts, `180t/120t` integer ticks, amphibious dredger, **`C-01` fix**)
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@p1-dev` | **Effort:** `2.0 agent-days` | **Deps:** `SH-02`, `P1-01`
- **File Ownership:** `prototypes/p1_brineworks/src/sim/{brine_types,brine_state,brine_sim}.gd`
- **Carryover Integrated (`C-01`):** Automatically pause Salt Boost while `dome_integrity < 100%` (or require `5 Fresh Water/cycle` at Tier-2) so Scenario B (2 chains blueprinted, starter `elev=1` Still NOT relocated) deterministically hits `0%` Dome HP even under active Salt Boost.
- **Acceptance Criteria:**
  - [ ] Zero `Node`/SceneTree/float coordinate imports in `src/sim/`; machine stepping strictly sorted by `machine_id` ascending.
  - [ ] `C-01` verified: Scenario A (1 chain, no Blueprint) AND Scenario B (2 chains, no Relocate, with OR without Salt Boost) BOTH fail deterministically.
  - [ ] Scenario C (2 chains + Relocate) wins cleanly (Cycle 14 unboosted; Cycle `<=11` Gold Par with `120t` Salt boost).
  - [ ] `Amphibious Silt Dredger` maintains exact `1 Silt / 60t` uninterrupted through Cycles 6–9 Spring Tide.
- **Verification:** `gdformat --check prototypes/p1_brineworks/src/sim/`, `gdlint prototypes/p1_brineworks/src/sim/`, `godot --headless --path prototypes/p1_brineworks --quit-after 1`

### `P1-03` [`P0`] — Implement Minute-1 Blueprints (`B`), 1-Click District Drag-Relocate (`M`, `1-tile` snap), Infinite Undo & Atomic Save
- **Week:** Week 3 (Jan 11–17) | **Owner:** `@p1-dev` | **Effort:** `1.5 agent-days` | **Deps:** `SH-03`, `P1-02`
- **File Ownership:** `prototypes/p1_brineworks/src/sim/{brine_commands,brine_blueprint}.gd`
- **Acceptance Criteria:**
  - [ ] Mass conservation holds strictly across `DRAG_RELOCATE_DISTRICT`: `sum(in_buf + out_buf + pipe_cargo)` before == after.
  - [ ] `UNDO` after `DRAG_RELOCATE_DISTRICT` restores bit-identical `compute_state_hash()`.
  - [ ] Direct `1-tile` adjacent exterior ports auto-snap; non-adjacent severed ports flag `disconnected_stub = true` cleanly (multi-tile A* explicitly OUT of Phase 3).
  - [ ] Mid-tide save/reload at arbitrary tick produces identical final SHA-256 hash.
- **Verification:** `gdformat --check prototypes/p1_brineworks/src/sim/`, `gdlint prototypes/p1_brineworks/src/sim/`, `godot --headless --path prototypes/p1_brineworks --quit-after 1`

### `P1-04` [`P0`] — Build Brineworks 2D Isometric `TileMapLayer` View, Tide Forecast, Heatmap `[H]` & Relocate Ghost Preview
- **Week:** Week 3 (Jan 11–17) | **Owner:** `@p1-dev` | **Effort:** `2.0 agent-days` | **Deps:** `P1-03`
- **File Ownership:** `prototypes/p1_brineworks/src/view/{main.tscn,world_view.gd,flow_heatmap_layer.gd,build_ghost_preview.gd,iso_camera.gd}`
- **Acceptance Criteria:**
  - [ ] Deleting `src/view/` leaves all `src/sim/` tests passing 100%.
  - [ ] Active draw calls `<= 32` on saturated `16×16` island; zero heavy custom 3D/fragment shaders.
  - [ ] `TideForecastOverlay` highlights all `elev=1` floodable tiles from Cycle 1 with countdown badges.
  - [ ] Box-select supports both click-drag AND click-start/click-end toggle for Steam Deck trackpad accessibility.
- **Verification:** `gdformat --check prototypes/p1_brineworks/src/view/`, `gdlint prototypes/p1_brineworks/src/view/`, `godot --headless --path prototypes/p1_brineworks --quit-after 1`

### `P1-05` [`P1`] — Build Brineworks Anchored HUD, Click-to-Trace Recipe Graph, Charter Modal & Telemetry Hooks
- **Week:** Week 4 (Jan 18–24) | **Owner:** `@p1-dev` | **Effort:** `1.5 agent-days` | **Deps:** `SH-03`, `SH-04`, `P1-04`
- **File Ownership:** `prototypes/p1_brineworks/src/ui/{hud_controller,recipe_tooltip_card,pause_end_modal}.gd`
- **Acceptance Criteria:**
  - [ ] Zero jumping UI panels; `ESC` cleanly closes topmost modal or toggles Pause.
  - [ ] Clicking any resource icon opens the 1-screen visual chain card (`Pump -> Still -> Pan + Dredger -> Kiln -> Floodgate`).
  - [ ] All visible text uses `tr()` keys with `>=14px` logical MSDF font at `1280×800` and honors `85%–140%` UI Scale.
  - [ ] `TelemetryLogger` writes `playtest_p1_brineworks_<tester_id>.json` on win/loss/exit.
- **Verification:** `gdformat --check prototypes/p1_brineworks/`, `gdlint prototypes/p1_brineworks/`, `python3 prototypes/shared/check_i18n.py prototypes/p1_brineworks`, `python3 prototypes/shared/check_copy.py prototypes/p1_brineworks --allowlist prototypes/p1_brineworks/assets/i18n/copy_allowlist.json`

### `P1-06` [`P1`] — Produce & audit 18 Brineworks Mediterranean Saltworks visual assets, 6 CC0 SFX & `ASSET_MANIFEST.csv`
- **Week:** Week 4 (Jan 18–24) | **Owner:** `@art-pipeline` | **Effort:** `1.5 agent-days` | **Deps:** `SH-06`, `P1-01`
- **File Ownership:** `prototypes/p1_brineworks/assets/{sprites/,ui/,audio/,ASSET_MANIFEST.csv}`
- **Acceptance Criteria:**
  - [ ] Zero human faces, hands, portraits, or baked-in rasterized text in any asset.
  - [ ] `postprocess_sprite.py --verify prototypes/p1_brineworks` exits `0` (`<=2px` dimetric drift, `<=12` tile-seam delta, 100% LUT match).
  - [ ] Every sprite, icon, and CC0 audio clip has a verified SHA-256 & license row in `assets/ASSET_MANIFEST.csv`.
- **Verification:** `python3 prototypes/shared/postprocess_sprite.py --verify prototypes/p1_brineworks`

### `P1-07` [`P0`] — Implement Brineworks headless QA suite (forced Blueprint/Relocate `C-01` proof, mass-conservation soak & `36×36` perf bench)
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@qa-runner` | **Effort:** `1.0 agent-day` | **Deps:** `P1-03`, `P1-05`
- **File Ownership:** `prototypes/p1_brineworks/tests/{run_tests,run_soak,run_perf_bench}.gd`
- **Carryover Integrated (`C-01`):** Explicitly asserts Salt-boosted Scenario B (2 chains blueprinted, starter `elev=1` Still NOT relocated) hits `0%` Dome HP deterministically.
- **Acceptance Criteria:**
  - [ ] `run_tests.gd` exits `0` with 100% assertions green including `C-01` Salt-boosted Scenario B fail check.
  - [ ] `run_soak.gd --seeds=100 --cycles=14` exits `0` with `0` crashes, `0` softlocks, `100%` bot winnability.
  - [ ] `run_perf_bench.gd --grid=36 --ticks=5000` reports `mean_tick_ms < 2.5`, `p99_tick_ms < 4.0`, `RSS < 180 MB`.
- **Verification:** `godot --headless --path prototypes/p1_brineworks -s res://tests/run_tests.gd`, `godot --headless --path prototypes/p1_brineworks -s res://tests/run_soak.gd -- --seeds=100 --cycles=14`, `godot --headless --path prototypes/p1_brineworks -s res://tests/run_perf_bench.gd -- --grid=36 --ticks=5000`

### `P1-08` [`P2`] — Brineworks `de_PSEUDO` (`+35%`) layout overflow pass, Owner human copy edit & Steam Deck `1280×800` ergonomics check
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@p1-dev` | **Effort:** `0.5 agent-day` | **Deps:** `P1-05`, `P1-06`, `P1-07`
- **File Ownership:** `prototypes/p1_brineworks/assets/i18n/strings.csv`, `prototypes/p1_brineworks/src/ui/deck_input_map.gd`
- **Acceptance Criteria:**
  - [ ] Zero overflowing labels at `1280×800` with `de_PSEUDO` and `120%` UI Scale.
  - [ ] All core actions completable using Steam Deck gamepad/trackpad controls without holding mouse drag.
  - [ ] Full CI suite exits `0`.
- **Verification:** `python3 prototypes/shared/check_i18n.py prototypes/p1_brineworks`, `python3 prototypes/shared/check_copy.py prototypes/p1_brineworks --allowlist prototypes/p1_brineworks/assets/i18n/copy_allowlist.json`

---

## 4. Stream 2 — Finalist #2: *REDLINE DOCKET* (`prototypes/p2_redline_docket/`, `P2-01` – `P2-07`)

### `P2-01` [`P0`] — Scaffold `prototypes/p2_redline_docket` Godot 4.4 project, watertight Case 00 JSON (incl. **`C-02`**), LUT & i18n tables
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@p2-dev` | **Effort:** `0.5 agent-day` | **Deps:** `SH-01`, `SH-05`
- **File Ownership:** `prototypes/p2_redline_docket/project.godot`, `data/case_00_blackout.json`, `assets/palettes/redline_lut.json`, `assets/i18n/{strings.csv,copy_allowlist.json}`
- **Carryover Integrated (`C-02`):** `T-01` (`<=32` words) explicitly states Breaker `B-4` feeds `R4` Power, Card Reader, **AND the `R4` Safe Weight-Plate Live Alarm (`11:10–11:25`)** alongside exact `15m` thermal auto-reclose.
- **Acceptance Criteria:**
  - [ ] `godot --headless --path prototypes/p2_redline_docket --quit-after 1` exits `0`.
  - [ ] `C-02` verified: `T-01` stays `<=32` words while grounding both `15m` auto-reclose and `R4` Safe Weight-Plate Live Alarm shutoff.
  - [ ] Zero impossible omniscient sensor events exist in timeline data; inspection markers are strictly static `11:30` post-incident facts.
- **Verification:** `godot --headless --path prototypes/p2_redline_docket --quit-after 1`, `python3 prototypes/shared/check_i18n.py prototypes/p2_redline_docket`, `python3 prototypes/shared/check_copy.py prototypes/p2_redline_docket --allowlist prototypes/p2_redline_docket/assets/i18n/copy_allowlist.json`

### `P2-02` [`P0`] — Implement `DocketCase`, exhaustive `192`-state CSP `DocketSolver` & deterministic `DocketSim`
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@p2-dev` | **Effort:** `1.5 agent-days` | **Deps:** `SH-02`, `SH-03`, `P2-01`
- **File Ownership:** `prototypes/p2_redline_docket/src/sim/{docket_case,docket_solver,docket_sim}.gd`
- **Acceptance Criteria:**
  - [ ] Zero `Node`/SceneTree dependencies inside `src/sim/`.
  - [ ] `DocketSolver` proves Case 00 has `valid_assignments.size() == 1` (`VANCE`, `SATO`, `R3_VENT`, `FORGED_BADGE04_R1`) and `>=2` independent clues per slot.
  - [ ] Every single one of the `191` wrong verdict tuples returns a specific disproving `evidence_id` and decrements `stamps_remaining` cleanly.
  - [ ] Atomic save/reload preserves `pinned_threads`, hypo pawns, `unlocked_facts`, `verdict_draft`, stamps, and SHA-256 hash.
- **Verification:** `gdformat --check prototypes/p2_redline_docket/src/sim/`, `gdlint prototypes/p2_redline_docket/src/sim/`, `godot --headless --path prototypes/p2_redline_docket --quit-after 1`

### `P2-03` [`P0`] — Build locked Split-Pane 1978 Blueprint Cutaway, Timeline Scrubber & Red-Thread Bézier Overlay
- **Week:** Week 3 (Jan 11–17) | **Owner:** `@p2-dev` | **Effort:** `1.5 agent-days` | **Deps:** `P2-02`
- **File Ownership:** `prototypes/p2_redline_docket/src/view/{main.tscn,blueprint_pane.gd,timeline_scrubber.gd,red_thread_overlay.gd}`
- **Acceptance Criteria:**
  - [ ] Timeline scrubber animates ONLY grounded logged 1978 telemetry + player hypothesis pins (zero impossible `11:15` vent animation).
  - [ ] Clicking any Punch-Log row snaps `TimelineScrubber` to that exact minute smoothly.
  - [ ] Active draw calls `<= 22`; locked `120fps` desktop / `60fps (<5W)` Steam Deck.
- **Verification:** `gdformat --check prototypes/p2_redline_docket/src/view/`, `gdlint prototypes/p2_redline_docket/src/view/`, `godot --headless --path prototypes/p2_redline_docket --quit-after 1`

### `P2-04` [`P1`] — Build Right Instrument Pane (Logs, Telexes, 1-Click Verdict Card), 10s Crime Reconstruction & Telemetry Hooks
- **Week:** Week 4 (Jan 18–24) | **Owner:** `@p2-dev` | **Effort:** `1.5 agent-days` | **Deps:** `SH-03`, `SH-04`, `P2-03`
- **File Ownership:** `prototypes/p2_redline_docket/src/ui/{instrument_pane,verdict_card_panel,resolution_overlay}.gd`
- **Acceptance Criteria:**
  - [ ] Every Verdict slot and evidence citation is assignable via 1 click/tap (zero mandatory drag-and-drop).
  - [ ] Correct submission triggers heavy `CASE CLOSED` stamp animation + 10-second blueprint crime reconstruction replay.
  - [ ] `TelemetryLogger` writes `playtest_p2_redline_docket_<tester_id>.json` with pinned-thread count, wrong-stamp count, and solve time.
- **Verification:** `gdformat --check prototypes/p2_redline_docket/`, `gdlint prototypes/p2_redline_docket/`, `python3 prototypes/shared/check_i18n.py prototypes/p2_redline_docket`, `python3 prototypes/shared/check_copy.py prototypes/p2_redline_docket --allowlist prototypes/p2_redline_docket/assets/i18n/copy_allowlist.json`

### `P2-05` [`P1`] — Produce & audit 14 Redline Docket 1978 Swiss-print visual assets, 6 mechanical CC0 SFX & `ASSET_MANIFEST.csv`
- **Week:** Week 4 (Jan 18–24) | **Owner:** `@art-pipeline` | **Effort:** `1.0 agent-day` | **Deps:** `SH-06`, `P2-01`
- **File Ownership:** `prototypes/p2_redline_docket/assets/{sprites/,ui/,audio/,ASSET_MANIFEST.csv}`
- **Acceptance Criteria:**
  - [ ] Zero human faces, hands, portraits, or baked-in rasterized text in any asset.
  - [ ] `postprocess_sprite.py --verify prototypes/p2_redline_docket` exits `0`.
  - [ ] Human Owner visual + zero-Claudespeak English telex edit sign-off recorded in `ASSET_MANIFEST.csv`.
- **Verification:** `python3 prototypes/shared/postprocess_sprite.py --verify prototypes/p2_redline_docket`

### `P2-06` [`P0`] — Implement Redline Docket formal CSP solvability verifier, `191`-wrong-verdict contradiction test & `2,000`-cmd fuzz soak
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@qa-runner` | **Effort:** `0.75 agent-day` | **Deps:** `P2-02`, `P2-04`
- **File Ownership:** `prototypes/p2_redline_docket/tests/{run_tests,verify_case_solvability,run_soak}.gd`
- **Carryover Integrated (`C-02`):** Explicitly asserts `T-01` declares Breaker `B-4` disables `R4` Safe Weight-Plate Live Alarm `11:10–11:25` in `verify_case_solvability.gd`.
- **Acceptance Criteria:**
  - [ ] `verify_case_solvability.gd --case=case_00_blackout` exits `0` proving `1/192` uniqueness, singleton occupancy, and `>=2` clues/slot.
  - [ ] All `191` wrong verdict submissions cite a real `evidence_id` and reach Case Dismissed cleanly at `0` stamps.
  - [ ] `run_soak.gd --fuzz_cmds=2000` exits `0` with identical save/reload SHA-256 hashes.
- **Verification:** `godot --headless --path prototypes/p2_redline_docket -s res://tests/run_tests.gd`, `godot --headless --path prototypes/p2_redline_docket -s res://tests/verify_case_solvability.gd -- --case=case_00_blackout`, `godot --headless --path prototypes/p2_redline_docket -s res://tests/run_soak.gd -- --fuzz_cmds=2000`

### `P2-07` [`P2`] — Redline Docket `de_PSEUDO` (`+35%`) / CJK monospace layout check & Steam Deck touchscreen/D-pad tap parity
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@p2-dev` | **Effort:** `0.5 agent-day` | **Deps:** `P2-04`, `P2-05`, `P2-06`
- **File Ownership:** `prototypes/p2_redline_docket/assets/i18n/strings.csv`, `prototypes/p2_redline_docket/src/ui/deck_input_map.gd`
- **Acceptance Criteria:**
  - [ ] Zero overflowing Punch-Log rows or clipped Telex slips at `1280×800` under `de_PSEUDO` and `120%` UI Scale.
  - [ ] Complete Case 00 playthrough verified using D-pad/tap inputs only (zero mouse drag).
  - [ ] Full CI verification passes with exit code `0`.
- **Verification:** `python3 prototypes/shared/check_i18n.py prototypes/p2_redline_docket`, `python3 prototypes/shared/check_copy.py prototypes/p2_redline_docket --allowlist prototypes/p2_redline_docket/assets/i18n/copy_allowlist.json`

---

## 5. Stream 3 — Finalist #3: *LANTERN CHARTER* (`prototypes/p3_lantern_charter/`, `P3-01` – `P3-07`)

### `P3-01` [`P0`] — Scaffold `prototypes/p3_lantern_charter` Godot 4.4 project, Ironmarsh Seasons 1–3 JSON, LUT & i18n tables
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@p3-dev` | **Effort:** `0.5 agent-day` | **Deps:** `SH-01`, `SH-05`
- **File Ownership:** `prototypes/p3_lantern_charter/project.godot`, `data/ironmarsh_s1_3.json`, `assets/palettes/lantern_lut.json`, `assets/i18n/{strings.csv,copy_allowlist.json}`
- **Acceptance Criteria:**
  - [ ] `godot --headless --path prototypes/p3_lantern_charter --quit-after 1` exits `0`.
  - [ ] `ironmarsh_s1_3.json` encodes exact Critic-audited Season 1–3 balances & explicit 6-node graph edges (`N0↔N1/N2`, `N1↔N3`, `N2↔N4`, `N3/N4↔N5`).
  - [ ] `check_i18n.py` and `check_copy.py` exit `0` on initial tables.
- **Verification:** `godot --headless --path prototypes/p3_lantern_charter --quit-after 1`, `python3 prototypes/shared/check_i18n.py prototypes/p3_lantern_charter`, `python3 prototypes/shared/check_copy.py prototypes/p3_lantern_charter --allowlist prototypes/p3_lantern_charter/assets/i18n/copy_allowlist.json`

### `P3-02` [`P0`] — Implement pure `Vector2i` `CharterSim` & shared `CharterAdjacency` engine (3 winning archetypes, Supply Exchange, Undo, Save)
- **Week:** Week 2 (Jan 4–10) | **Owner:** `@p3-dev` | **Effort:** `1.5 agent-days` | **Deps:** `SH-02`, `SH-03`, `P3-01`
- **File Ownership:** `prototypes/p3_lantern_charter/src/sim/{charter_types,charter_adjacency,charter_sim}.gd`
- **Acceptance Criteria:**
  - [ ] Zero `Node`/SceneTree dependencies inside `src/sim/`.
  - [ ] `preview_placement()` and `COMMIT_WARD_PHASE` call the exact same `CharterAdjacency.evaluate_ward()` function.
  - [ ] Exact Python-audited Season-3 balances match to the integer for `Crag-Forge` (`12 Cr, 9 Tim, 10 Oil, 6 Prov, 7 Gear, 7 Mor`), `Marsh-Apothecary` (`55 Cr, 11 Tim, 4 Oil, 4 Prov, 6 Gear, 7 Mor`), and `Barracks-Grit`.
  - [ ] Mid-turn save/reload restores identical SHA-256 hash.
- **Verification:** `gdformat --check prototypes/p3_lantern_charter/src/sim/`, `gdlint prototypes/p3_lantern_charter/src/sim/`, `godot --headless --path prototypes/p3_lantern_charter --quit-after 1`

### `P3-03` [`P0`] — Build Ward Isometric View, Adjacency Combo-Pop VFX & Frontier Hex View with Dynamic Radial Lantern Fog-Carving
- **Week:** Week 3 (Jan 11–17) | **Owner:** `@p3-dev` | **Effort:** `2.0 agent-days` | **Deps:** `P3-02`
- **File Ownership:** `prototypes/p3_lantern_charter/src/view/{main.tscn,ward_iso_view.gd,adjacency_halo_layer.gd,frontier_hex_view.gd}`
- **Acceptance Criteria:**
  - [ ] Hovering `Forge` adjacent to `Apothecary` previews crimson soot smoke; buffering via `Canal`/`Courtyard` triggers emerald/teal combo-pop spark feedback.
  - [ ] Advancing squads across `N0->N5` visibly carves warm amber radial light pools out of storm-slate fog using lightweight 2D additive masks (`<=28` draw calls, `>=60fps` Steam Deck).
  - [ ] Lighting `N4 Shrine` visibly clears Season-2 Marsh Fog overlay; lighting `N5 Beacon` triggers screen-wide golden flare.
- **Verification:** `gdformat --check prototypes/p3_lantern_charter/src/view/`, `gdlint prototypes/p3_lantern_charter/src/view/`, `godot --headless --path prototypes/p3_lantern_charter --quit-after 1`

### `P3-04` [`P1`] — Build Lantern Charter Anchored HUD, Deterministic Hover Delta Card, Chronicle Modal & Telemetry Hooks
- **Week:** Week 4 (Jan 18–24) | **Owner:** `@p3-dev` | **Effort:** `1.5 agent-days` | **Deps:** `SH-03`, `SH-04`, `P3-03`
- **File Ownership:** `prototypes/p3_lantern_charter/src/ui/{hud_controller,deterministic_preview_card,pause_end_modal}.gd`
- **Acceptance Criteria:**
  - [ ] `DeterministicPreviewCard` displays exact before/after deltas for every building placement and frontier hop with zero discrepancies vs sim resolution.
  - [ ] All visible text uses `tr()` keys (`<=15` words/tooltip) and honors `85%–140%` UI Scale.
  - [ ] `TelemetryLogger` writes `playtest_p3_lantern_charter_<tester_id>.json` capturing chosen archetype, undo count, and win/loss outcome.
- **Verification:** `gdformat --check prototypes/p3_lantern_charter/`, `gdlint prototypes/p3_lantern_charter/`, `python3 prototypes/shared/check_i18n.py prototypes/p3_lantern_charter`, `python3 prototypes/shared/check_copy.py prototypes/p3_lantern_charter --allowlist prototypes/p3_lantern_charter/assets/i18n/copy_allowlist.json`

### `P3-05` [`P1`] — Produce & audit 16 Lantern Charter Tabletop Diorama visual assets, 6 CC0 SFX & `ASSET_MANIFEST.csv`
- **Week:** Week 4 (Jan 18–24) | **Owner:** `@art-pipeline` | **Effort:** `1.25 agent-days` | **Deps:** `SH-06`, `P3-01`
- **File Ownership:** `prototypes/p3_lantern_charter/assets/{sprites/,ui/,audio/,ASSET_MANIFEST.csv}`
- **Acceptance Criteria:**
  - [ ] Zero human faces, hands, portraits, anime characters, or baked-in rasterized text in any asset.
  - [ ] `postprocess_sprite.py --verify prototypes/p3_lantern_charter` exits `0` (`<=2px` dimetric drift, `<=12` seam delta, 100% LUT match).
  - [ ] Human Owner visual + zero-Claudespeak copy sign-off logged in `ASSET_MANIFEST.csv`.
- **Verification:** `python3 prototypes/shared/postprocess_sprite.py --verify prototypes/p3_lantern_charter`

### `P3-06` [`P0`] — Implement Lantern Charter headless QA & Multi-Archetype Diversity Soak (`3× 100%` wins vs `<10%` random bot)
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@qa-runner` | **Effort:** `0.75 agent-day` | **Deps:** `P3-02`, `P3-04`
- **File Ownership:** `prototypes/p3_lantern_charter/tests/{run_tests,run_soak}.gd`
- **Acceptance Criteria:**
  - [ ] `run_tests.gd` exits `0` verifying preview-commit parity, Undo hash identity, and save/reload determinism.
  - [ ] `run_soak.gd` proves `Crag-Forge`, `Marsh-Apothecary`, and `Barracks-Grit` win `100%` while `2,000` random runs win `< 10%` (`~8.9%`).
  - [ ] `10,000` fuzzed commands complete with `0` crashes, `0` negative resource bugs, and `0` softlocks.
- **Verification:** `godot --headless --path prototypes/p3_lantern_charter -s res://tests/run_tests.gd`, `godot --headless --path prototypes/p3_lantern_charter -s res://tests/run_soak.gd -- --seeds=2000`

### `P3-07` [`P2`] — Lantern Charter `de_PSEUDO` (`+35%`) / CJK layout check & Steam Deck `1280×800` D-pad grid/hex ergonomics
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@p3-dev` | **Effort:** `0.5 agent-day` | **Deps:** `P3-04`, `P3-05`, `P3-06`
- **File Ownership:** `prototypes/p3_lantern_charter/assets/i18n/strings.csv`, `prototypes/p3_lantern_charter/src/ui/deck_input_map.gd`
- **Acceptance Criteria:**
  - [ ] Zero overflowing labels at `1280×800` with `de_PSEUDO` and `120%` UI Scale.
  - [ ] Complete Seasons 1–3 playthrough verified using Steam Deck gamepad controls.
  - [ ] Full CI suite exits `0`.
- **Verification:** `python3 prototypes/shared/check_i18n.py prototypes/p3_lantern_charter`, `python3 prototypes/shared/check_copy.py prototypes/p3_lantern_charter --allowlist prototypes/p3_lantern_charter/assets/i18n/copy_allowlist.json`

---

## 6. Stream 4 — Packaging, Human Playtest Bake-Off & Phase 3 Exit Gate (`PT-01` – `PT-05`)

### `PT-01` [`P0`] — Package native Windows & Linux/Steam Deck builds (`<=150MB` each) with unified Tester ID launcher & log export
- **Week:** Week 5 (Jan 25–31) | **Owner:** `@qa-runner` | **Effort:** `1.0 agent-day` | **Deps:** `P1-07`, `P2-06`, `P3-06`
- **File Ownership:** `prototypes/shared/{export_prototypes.sh,tester_welcome_modal.tscn,tester_welcome_modal.gd}`
- **Acceptance Criteria:**
  - [ ] All 6 native packages (`3` prototypes × Win/Linux) export cleanly via CLI with `<=150 MB` ZIP size each.
  - [ ] Each build boots cold with identical title-screen quality, prompts for `Tester ID`, and writes `playtest_<proto>_<tester_id>.json` on completion.
  - [ ] Smoke-tested verifying bundled OFL fonts render Latin & CJK cleanly with `p99 FPS >= 60`.
- **Verification:** `bash prototypes/shared/export_prototypes.sh --dry-run`, `bash prototypes/shared/export_prototypes.sh --verify-sizes`

### `PT-02` [`P0`] — Owner internal smoke test, final visual/copy AI-slop sign-off & Latin-square tester schedule lock
- **Week:** Week 5 (Jan 25–31) | **Owner:** `Human Owner` | **Effort:** `2.0 owner hours` | **Deps:** `PT-01`, `P1-06`, `P2-05`, `P3-05`
- **File Ownership:** `MY_TASKS.md`
- **Acceptance Criteria:**
  - [ ] All 3 packaged builds pass Owner cold boot, Save & Quit, and win-state check.
  - [ ] `100%` of `assets/ASSET_MANIFEST.csv` rows signed approved by Human Owner.
  - [ ] At least `10` confirmed testers (`50%` core niche / `50%` general PC) assigned across `ABC/ACB/BAC/BCA/CAB/CBA` orders split between Live Discord (`3–5`) and Async Video (`3–5`).
- **Verification:** `python3 prototypes/shared/postprocess_sprite.py --verify prototypes/p1_brineworks`, `... prototypes/p2_redline_docket`, `... prototypes/p3_lantern_charter`

### `PT-03` [`P0`] — Execute Wave 1 Blind Human Playtest Bake-Off (`n = 5–10` testers, 3-Min Silence Rule, Live + Async Video)
- **Week:** Weeks 6–7 (Feb 1–14) | **Owner:** `Human Owner` | **Effort:** `6.0–8.0 owner hours` | **Deps:** `PT-02`
- **File Ownership:** `docs/playtest_results/wave1/`
- **Carryover Integrated (`C-03`):** `.github/ISSUE_TEMPLATE/playtest_report.md` L43 updated to **`8–22 hour complete 1.0 version`**.
- **Acceptance Criteria:**
  - [ ] Minimum `5` (target `8–10`) qualified testers complete all 3 builds in assigned Latin-square order under the **3-Minute Zero-Coaching Silence Rule**.
  - [ ] Every session archives both a completed `playtest_report.md` record and 3 telemetry logs (`playtest_<proto>_<tester_id>.json`).
  - [ ] Total Owner time stays strictly inside `6–8 hrs/week` cap.
- **Verification:** `python3 -c "import glob, sys; files=glob.glob('docs/playtest_results/wave1/playtest_*.json'); sys.exit(0 if len(files)>=15 else 1)"`

### `PT-04` [`P0`] — Build & run `aggregate_playtests.py` scoring Wave 1 telemetry & surveys against Phase 3 Go/Kill & Escape Hatch gates
- **Week:** Week 7 (Feb 8–14) | **Owner:** `@producer` | **Effort:** `0.5 agent-day` | **Deps:** `SH-04`, `PT-03`
- **File Ownership:** `prototypes/shared/aggregate_playtests.py`, `docs/playtest_results/wave1/bakeoff_summary.md`
- **Acceptance Criteria:**
  - [ ] Validates schema on every JSON log and outputs clean Markdown scoreboard in `bakeoff_summary.md`.
  - [ ] Explicitly evaluates all 7 Phase 3 Winner Gates, concept-specific Kill Triggers, tie-breaker rule, and **`>1` AI-art flag Zero-AI-Art Escape Hatch status**.
  - [ ] Unit self-test on synthetic fixture logs passes with exit code `0`.
- **Verification:** `python3 -m py_compile prototypes/shared/aggregate_playtests.py`, `python3 prototypes/shared/aggregate_playtests.py --self-test`

### `PT-05` [`P0`] — Phase 3 Exit Gate, `ADR-008` Winner Promotion into `game/`, Steamworks Approval Check & Phase 4 Budget Unlock
- **Week:** Week 7 (Feb 14, 2027) | **Owner:** `Human Owner` (+ `@producer`) | **Effort:** `1.5 owner hrs + 0.5 agent-day` | **Deps:** `PT-04`
- **File Ownership:** `DECISIONS.md`, `PLAN.md`, `game/`
- **Acceptance Criteria:**
  - [ ] `ADR-008` recorded in `DECISIONS.md` with exact bake-off metrics, Valve Steamworks AppID approval confirmation, and Zero-AI-Art Escape Hatch decision.
  - [ ] Winning prototype promoted cleanly into `game/` with `100%` headless CI passing; zero losing prototype files copied into `game/`.
  - [ ] PR merged to `main` tagging `phase-3-winner` before Phase 4 vertical slice starts Feb 15, 2027 (unlocking `$0 / $100 / $145` Phase 4 budget tier).
- **Verification:** `gdformat --check game/`, `gdlint game/`, `godot --headless --path game -s res://tests/run_tests.gd`

---

## 7. Quick GitHub Issues Import Command (Ready for Phase 3 Kickoff)

Once the Phase 2 PR is merged to `main`, create all 34 tracked GitHub Issues directly from [`docs/05_phase3_prototype_backlog.json`](05_phase3_prototype_backlog.json) using `gh`:

```bash
python3 - <<'PY'
import json, subprocess
data = json.load(open("docs/05_phase3_prototype_backlog.json"))
for t in data["tasks"]:
    body = (
        f"**ID:** `{t['id']}` | **Priority:** `{t['priority']}` | **Week:** {t['week']} | **Owner:** `{t['owner_role']}`\n"
        f"**Deps:** {', '.join(t['dependencies']) or 'None'}\n\n"
        f"### Strict File Ownership\n" + "\n".join(f"- `{p}`" for p in t["file_ownership"]) + "\n\n"
        f"### Description\n{t['description']}\n\n"
        f"### Acceptance Criteria\n" + "\n".join(f"- [ ] {c}" for c in t["acceptance_criteria"]) + "\n\n"
        f"### Verification Commands\n```bash\n" + "\n".join(t["verification_commands"]) + "\n```"
    )
    print(f"Ready: [{t['id']}][{t['priority']}] {t['title']}")
    # Uncomment to push issues live once Phase 3 starts:
    # subprocess.run(["gh", "issue", "create", "--title", f"[{t['id']}][{t['priority']}] {t['title']}", "--body", body], check=True)
PY
```
