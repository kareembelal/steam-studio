# Phase 3 Independent Adversarial Prototype Audit & Scoring Log

**Document Owner:** Independent Adversarial Critic & QA Gatekeeper (`@critic`)  
**Date:** December 26, 2026  
**Branch:** `phase-3-micro-prototypes`  
**Governing Rubric:** `DECISIONS.md` **ADR-009** (Phase 3 Throwaway Micro-Prototype Scope Cut — **`>= 88 / 100` PASS mark** per prototype; soak/CSP/perf harnesses, Windows `.exe`, and audio/visual polish explicitly deferred & exempt from deductions).

---

## Executive Score Summary (Iteration 1 — ALL 3 PASSED)

| Prototype | Path | Core Loop & Clarity (30) | Smoke Tests & Zero Bugs (25) | Core Hook Feel 5m (20) | Web HTML5 Export (15) | Spec & Basic Hygiene (10) | **TOTAL (100)** | Gate (`>= 88`) |
| :--- | :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| **1. BRINEWORKS** | `prototypes/brineworks/` | **27.0** | **25.0** | **18.5** | **14.5** | **9.0** | **94.0 / 100** | **PASS ✅** |
| **2. REDLINE DOCKET** | `prototypes/redline_docket/` | **28.5** | **25.0** | **19.0** | **15.0** | **9.5** | **97.0 / 100** | **PASS ✅** |
| **3. LANTERN CHARTER** | `prototypes/lantern_charter/` | **28.0** | **25.0** | **18.5** | **14.5** | **9.0** | **95.0 / 100** | **PASS ✅** |

**PHASE 3 GATE VERDICT:** **✅ ALL 3 PROTOTYPES PASSED (`94.0`, `97.0`, `95.0` — all `>= 88 / 100`).** Ready for GitHub Pre-Release packaging, PR #2, and 5–10 human blind playtesting!

---

## 1. Independent Automated Verification Matrix (Executed Directly on Disk by `@critic`)

**Toolchain Verified:** `godot` `4.4.stable.official.4c311cbee` · `gdlint 4.3.1` · `gdformat 4.3.1` · `scripts/sync_shared.py --check` (`EXIT=0`: all 3 prototypes synced cleanly against `prototypes/shared/`).

| Check (Independently Executed) | `prototypes/brineworks` | `prototypes/redline_docket` | `prototypes/lantern_charter` |
| :--- | :--- | :--- | :--- |
| **`godot --headless --quit-after 1`** | **PASS** (`EXIT=0`, 0 parse/leak errors) | **PASS** (`EXIT=0`, 0 parse/leak errors) | **PASS** (`EXIT=0`, 0 parse/leak errors) |
| **`godot --headless -s res://tests/run_tests.gd`** | **PASS** (`248/248`, `0` fail; `C-01` & Gold `@C10` verified) | **PASS** (`646/646`, `0` fail; all `191` wrong tuples disproved) | **PASS** (`5280/5280`, `0` fail; all 3 archetypes verified) |
| **`gdformat --check`** | **PASS** (`23 files unchanged`, `EXIT=0`) | **PASS** (`22 files unchanged`, `EXIT=0`) | **PASS** (`21 files unchanged`, `EXIT=0`) |
| **`gdlint`** | **PASS** (`no problems found`, `EXIT=0`) | **PASS** (`no problems found`, `EXIT=0`) | **PASS** (`no problems found`, `EXIT=0`) |
| **`check_i18n.py`** | **PASS** (`keys, placeholders, tr(), CJK OK`) | **PASS** (`keys, placeholders, tr(), CJK OK`) | **PASS** (`keys, placeholders, tr(), CJK OK`) |
| **`check_copy.py --allowlist`** | **PASS** (`zero Claudespeak, concise tooltips`) | **PASS** (`zero Claudespeak, concise tooltips`) | **PASS** (`zero Claudespeak, concise tooltips`) |
| **`postprocess_sprite.py --verify`** | **PASS** (`manifest, SHA-256, alpha & LUTs OK`) | **PASS** (`manifest, SHA-256, alpha & LUTs OK`) | **PASS** (`manifest, SHA-256, alpha & LUTs OK`) |
| **Pure `src/sim/` Audit (non-comment)** | **PASS** (`0` Node/SceneTree/Input/Time/global-RNG violations) | **PASS** (`0` Node/SceneTree/Input/Time/global-RNG violations) | **PASS** (`0` Node/SceneTree/Input/Time/global-RNG violations) |
| **UI/View TODO/Stub Scan** | **PASS** (`0` TODO/FIXME/NotImplemented stubs) | **PASS** (`0` TODO/FIXME/NotImplemented stubs) | **PASS** (`0` TODO/FIXME/NotImplemented stubs) |
| **Web Export (`exports/<p>-web.zip`)** | **PASS** (`12M`, 9 files, `GDPC` `3.01MB`, `\x00asm` `43.68MB`, `threads=false`, `strings.csv`+`.translation` bundled) | **PASS** (`12M`, 9 files, `GDPC` `3.02MB`, `\x00asm` `43.68MB`, `threads=false`, `strings.csv`+`.translation` bundled) | **PASS** (`12M`, 7 files, `GDPC` `3.02MB`, `\x00asm` `43.68MB`, `threads=false`, `strings.csv`+`.translation` bundled) |

---

## 2. Prototype-by-Prototype Deep Audit & Honest Deductions

### Prototype 1 — `BRINEWORKS` (`prototypes/brineworks/`) — **94.0 / 100 (PASS ✅)**

- **Playable Core Loop & Clarity (`27.0 / 30`):** Complete end-to-end 16×16 isometric tidal island (*Tidegate Shoal*), anchored HUD with 10 tools (`INSPECT`, 5 machines, `PIPE`, `ERASE`, `BLUEPRINT [B]`, `RELOCATE [M]`), click-to-trace `RecipeTooltipCard`, Flow Heatmap (`H`), Tide Forecast (`T`), Pause/Settings/Atomic Save-Anywhere (`ESC`), Undo (`Z`), Speed (`0×/1×/2×`), explicit Win/Loss Charter modal with Cycle Par & 2-Cycle Rewind, and both click-drag AND click-start/click-end box-select for trackpad/Web ergonomics.
  - *Deductions (-3.0):* (-1.5) Hardcodes `telemetry.start_session("brineworks", "T-01", 1, "live")` in `brineworks_main.gd:41` with no in-game `Tester ID` `LineEdit` (testers must rename or note ID when pasting telemetry JSON); (-1.5) Immediate cold-start with no welcome overlay means first-time players may take a few seconds to orient on the `16×16` pipes/machines before Cycle-6 Spring Tide.
- **Smoke Tests & Zero Bugs/Softlocks (`25.0 / 25`):** Zero headless boot errors, **248/248** unit assertions green, `0` sim purity violations, `0` UI/View stubs, full Undo & Save/Reload parity, and explicit automated proof of `C-01` (`ScenA=LOSS(HP=0)`, `ScenB1=LOSS(HP=0)`, `ScenB2_C01=LOSS(HP=0)`, `ScenC1=WIN@C13`, `ScenC2_Gold=WIN@C10`).
- **Core Hook Feel in First 5 Minutes (`18.5 / 20`):** Starter `Still + Pan` sits live on `elev=1` (`SHOAL`) at tick 0 with pre-flowing pipes into the `Colony Dome`, mathematically guaranteeing players experience coupled byproducts, Minute-1 Blueprints (`B`), amphibious floating `Silt Dredger` continuity, and Cycle-6 1-click District Drag-Relocate (`M`).
  - *Deduction (-1.5):* Real human comprehension speed on `Still -> Pan + Dredger -> Kiln` byproduct coupling inside 3 minutes remains an inherent Phase 3 playtest hypothesis (unproven until Wave 1 human sessions).
- **Web (HTML5) Export Readiness (`14.5 / 15`):** Valid `exports/brineworks-web.zip` (`12M`, single-threaded `variant/thread_support=false`, valid `GDPC` `.pck` + `\x00asm` `.wasm`, `strings.en.translation` bundled, 1-click clipboard telemetry copy wired).
  - *Deduction (-0.5):* `export_presets.cfg` includes `assets/ASSET_MANIFEST.csv` inside `include_filter` (harmless metadata bloat, `importer="keep"` prevents `.translation` pollution).
- **Spec Alignment & Basic Hygiene (`9.0 / 10`):** Strictly implements `docs/02` §1 + `C-01`, `gdformat`/`gdlint`/`check_i18n`/`check_copy`/`postprocess_sprite`/`sync_shared` all exit `0`.
  - *Deduction (-1.0):* Minor UX delta vs. `PT-01` spec (missing Tester ID input field).

---

### Prototype 2 — `REDLINE DOCKET` (`prototypes/redline_docket/`) — **97.0 / 100 (PASS ✅)**

- **Playable Core Loop & Clarity (`28.5 / 30`):** Complete 1978 Swiss-print locked 58%/42% split-pane workbench (zero overlapping floating modals!), 5-room cutaway blueprint + `STREET` off-site zone, 4 color+shape dual-coded wooden suspect pawns, `11:00–11:30` `TimelineScrubber` with click-to-jump Punch-Logs, `RedThreadOverlay` Bézier contradiction pins, 4-tab `InstrumentPane` with 1-click Verdict Card + evidence citation chips (zero mandatory drag-and-drop), 3-stamp anti-brute-force limit citing exact disproving evidence IDs, `PauseSettingsModal` with editable `Tester ID`, UI scale, Skip Hints, atomic Save & Quit, and Web clipboard telemetry export.
  - *Deduction (-1.5):* Dense information workbench on a single `1280×720` viewport (blueprint + 4 tabs + red-thread pinning + 4 Verdict slots) carries slight first-minute visual density risk for general non-mystery testers (mitigated by orientation strip + 2-tier optional hints).
- **Smoke Tests & Zero Bugs/Softlocks (`25.0 / 25`):** Zero headless boot errors, **646/646** unit tests passing (`0` fail) covering exhaustive `1/192` uniqueness, all `191` wrong verdict tuples returning a grounded disproving `evidence_id`, singleton occupancy, Undo & Save/Reload hash parity, and telemetry schema; `0` sim purity violations and `0` stubs.
- **Core Hook Feel in First 5 Minutes (`19.0 / 20`):** Watertight Case 00 (*"The 11:15 Vault Blackout"*) delivers an immediate smoking-gun contradiction (`L-KEY-8` Brenner `11:15` Vault GRANTED vs `L-PWR-2` `11:10–11:25` blackout + `T-03` R2 phone call), grounded static `11:30` Crime Scene markers (zero impossible `11:15` vent-screw sensor), `11:05` `420g` Safe Weight-Plate ping, and a crisp **10-second animated noir crime-reconstruction climax** (`RD_RECON_BEAT1..4`) on solve!
  - *Deduction (-1.0):* Tone/engagement ("thriller epiphany vs. logic-grid homework") still requires human Wave 1 validation.
- **Web (HTML5) Export Readiness (`15.0 / 15`):** Valid `exports/redline_docket-web.zip` (`12M`, 9 files, single-threaded `variant/thread_support=false`, `GDPC` `.pck` + `\x00asm` `.wasm`, `ASSET_MANIFEST` cleanly excluded, both `.translation` and `strings.csv` bundled, clipboard telemetry export + Tester ID modal wired).
- **Spec Alignment & Basic Hygiene (`9.5 / 10`):** Faithful 1:1 implementation of `docs/02` §2 + Critic Carryover **`C-02`** verified verbatim in `strings.csv` (`RD_TELEX_01`: *"Breaker B-4 feeds R4 Power, Card Reader, and Safe Weight-Plate Live Alarm; manual throw holds exact 15m thermal auto-reclose"*) and `case_00_blackout.json` (`feeds_safe_live_alarm: true`), with all 6 tooling/lint/copy/sprite/sync checks exiting `0`.
  - *Deduction (-0.5):* Minor nit — `case_00_blackout.json` initializes `KRAMER` in `R3` and `SATO` in `R2`, cleanly consistent with `L-KEY-1`..`L-KEY-6` and `11:04` `STREET` exit.

---

### Prototype 3 — `LANTERN CHARTER` (`prototypes/lantern_charter/`) — **95.0 / 100 (PASS ✅)**

- **Playable Core Loop & Clarity (`28.0 / 30`):** Complete dual-stage turn-based experience with a crisp Welcome modal (Tester ID input + Skip Hints + Continue Save), seamless crossfade between `WardIsoView` (building cards, `Charter Supply Exchange`, Undo, live hover `DeterministicPreviewCard` calling the exact same `CharterAdjacency` logic as commit!) and `FrontierHexView` (6-node graph `N0–N5` with telegraphed hop costs, Miasma counters, `N2` toll/gear choice popover, and Season-3 `N5` Signal Beacon ignition), plus atomic Save-Anywhere and both clipboard copy + browser download telemetry export.
  - *Deduction (-2.0):* Switching mentally between Ward Build (`Phase A`) and Frontier Expedition (`Phase B`) plus managing 7 resource counters (`Crowns, Timber, Oil, Prov, Gear, Antidotes, Morale`) inside a 5-minute cold test creates moderate cognitive load in Season 1 before the loop clicks.
- **Smoke Tests & Zero Bugs/Softlocks (`25.0 / 25`):** Zero headless boot errors, **5,280/5,280** unit assertions passing (`0` fail) verifying adjacency preview-commit parity, Supply Exchange caps, Undo & Save/Reload hash determinism, and all 3 distinct winning archetypes (`Crag-Forge`, `Marsh-Apothecary`, `Barracks-Grit`) matching Phase 2's audited integer balances; `0` sim purity violations and `0` stubs.
- **Core Hook Feel in First 5 Minutes (`18.5 / 20`):** Strong spatial adjacency risk/reward (`Forge` soot buffered by `South Canal`/`Courtyard` + brass combo sparks) paired with dynamic 2D radial amber lantern fog-carving across the frontier hex map, Season-2 Marsh Fog shift, and screen-wide Beacon ignition climax.
  - *Deduction (-1.5):* Whether players perceive genuine strategic depth vs. arithmetic optimization across Seasons 1–3 remains to be empirically validated by Wave 1 testers.
- **Web (HTML5) Export Readiness (`14.5 / 15`):** Valid `exports/lantern_charter-web.zip` (`12M`, 7 files, single-threaded `variant/thread_support=false`, `GDPC` `.pck` + `\x00asm` `.wasm`, `strings.csv` bundled for `_load_csv_translations()`, clipboard + download telemetry wired).
  - *Deduction (-0.5):* `export_presets.cfg` has `html/export_icon=false` (omits favicon/apple-touch-icon vs. P1/P2) and relies on runtime CSV loading instead of registering `.translation` resources in `project.godot` (works cleanly since `strings.csv` is verified inside `index.pck`, just slightly less idiomatic).
- **Spec Alignment & Basic Hygiene (`9.0 / 10`):** Faithful implementation of `docs/02` §3 + Phase 3 brief, with all 6 lint/i18n/copy/sprite/sync checks exiting `0`.
  - *Deduction (-1.0):* `ironmarsh_charter.json` uses `grid_size: [10, 10]` (matching the Phase 3 brief #23 and 1.0 ward size) rather than `8×8` in `docs/02` §3.1 — harmless and intentionally aligned to brief #23, noted transparently.

---

## 3. Non-Blocking Notes for Phase 3 Playtest & Phase 4 Promotion

1. **`BRINEWORKS` Tester ID:** Because `brineworks_main.gd` defaults `tester_id` to `"T-01"`, remind testers in `PLAYTEST_GUIDE.md` (or add a tiny Tester ID input if promoted to Phase 4) to note their assigned Tester ID alongside pasted telemetry JSON.
2. **Deferred ADR-009 Gates (Re-Enable in Phase 4 for Winning Title ONLY):** Windows x86_64 `.exe` export, full `100`-seed soak/perf CI benchmarks, and full audio/visual polish resume strictly for the single human-chosen Phase 4 winner.

**FINAL SIGN-OFF:** All 3 Phase 3 micro-prototypes (**BRINEWORKS `94.0`**, **REDLINE DOCKET `97.0`**, **LANTERN CHARTER `95.0`**) **PASS** the ADR-009 `>= 88 / 100` gate with zero failing automated gates and verified itch.io-ready HTML5 Web builds.
