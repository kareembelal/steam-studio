# Layer 1 Technical Architecture, Art Pipeline & QA Specification: Top 3 Phase 3 Micro-Prototypes

**Document Owner:** Lead Godot 4 Engineer, Art Pipeline & QA Architect (`@architect`)  
**Version:** Iteration 2 (Reconciled against `@critic` Pre-Mortem Mitigations `M-04`, `M-05`, `M-06`, `M-07`)  
**Date:** December 25, 2026  
**Target Calendar:** Phase 3 Micro-Prototypes (`Jan 4 – Feb 14, 2027`) → Winning Vertical Slice & Steam Page (`Mar 26 – Apr 4, 2027`, post-Spring-Sale, pre-Apr-25 SNF cutoff) → Steam Next Fest Demo (`May 18` live → **`Jun 14–21, 2027`**) → **Baseline Complete 1.0 Launch (`Tue, Oct 12, 2027`)** *(Green Fast-Track Option: `Tue, Aug 24, 2027` ONLY if `>= 18k` post-SNF WLs & 1.0 RC locked)*  
**Engine & Stack:** **Godot 4.4-stable** (`gl_compatibility` renderer, 2D / Stylized Isometric `TileMapLayer` + `Control` UI) · Statically typed **GDScript** (`gdtoolkit==4.3.1`) · **Nano Banana 3** (palette-locked, angle-audited pipeline + **Zero-AI-Art Escape Hatch**) · Headless CLI & GitHub Actions CI (`.github/workflows/ci.yml`)  
**Upstream Dependencies:** [`docs/01_concept_funnel_10.md`](01_concept_funnel_10.md), [`docs/03_gtm_and_budget.md`](03_gtm_and_budget.md), [`docs/04_iteration_scoring_log.md`](04_iteration_scoring_log.md), [`AGENTS.md`](../AGENTS.md), [`PLAN.md`](../PLAN.md), [`reports/steam_market_report.md`](../reports/steam_market_report.md), [`data/exports/pain_point_frequency_by_niche.csv`](../data/exports/pain_point_frequency_by_niche.csv), [`data/exports/top_winners_negative_reviews.csv`](../data/exports/top_winners_negative_reviews.csv), [`data/exports/sweet_spot_profile.csv`](../data/exports/sweet_spot_profile.csv)

> **Evidence & Metric Labeling Rule:** All Steam counts, prices, positive percentages, review `votes_up`, and `recommendation_id` values below are **EXACT Steam API / Phase 1 CSV metrics** verified directly from `data/exports/`. All unit sales, gross revenues, and `>= 10k` hit rates are explicitly marked **`EST.` (Boxleiter estimates)**, distinguishing **unbiased 6,163-title census rates (`7.3%–8.0%`)** from **enriched paid-sample tag-combo rates (`n=13–30`)**.

---

## 0. Shared Cross-Prototype Studio Foundation (`prototypes/shared/`)

Before building `p1_brineworks`, `p2_redline_docket`, and `p3_lantern_charter` in parallel during Phase 3 Week 2 (`PLAN.md`), all three projects inherit one shared technical harness under `prototypes/shared/`. This guarantees identical determinism, save safety, localization hygiene, Steam Deck performance, Demo-to-1.0 regression safety, and blind playtest comparability—eliminating any rewrite when the winning prototype promotes into `game/` in Phase 4.

### 0.1 Pinned Engine, Renderer, CI & Coordinate Laws
| Technical Parameter | Binding Studio Standard | Phase 1 Failure Prevented (Exact Mined Evidence) |
| :--- | :--- | :--- |
| **Godot Engine & Lint Pin** | **Godot 4.4-stable** (`gl_compatibility` renderer; Linux + Windows native exports — no Proton layer needed on Steam Deck) + **`gdtoolkit==4.3.1`** enforced in **`.github/workflows/ci.yml`** (downloads pinned Godot 4.4 Linux headless binary, runs lint/parse/unit/soak/i18n/copy/sprite checks on every PR) | Prevents *Town to City*'s 3D GPU/thermal backlash (`id=228137799` **25 votes**, `id=232074315` **25 votes**: *"100% GPU usage... hottest my PC has ever been"*) and *Magicraft*'s Linux/Proton mouse-release bug (`id=222475976` **3 votes**). |
| **Viewport & Scaling** | Base `1280×720`, `stretch/mode = canvas_items`, `stretch/aspect = expand`, 16:10 safe HUD margins for Steam Deck `1280×800`, user-adjustable **UI Scale (`85%–140%`)**, minimum logical font size `>= 14px` | Prevents *Keep Driving*'s unreadable pixel UI on large screens (`id=226729923` **14 votes**: *"some of the UI is WAY to pixelated... squint at my 49inch monitor"*; `id=217417391` **1 vote** 4K refund) and *Rise of the Golden Idol*'s Steam Deck modal-resizing refund (`id=222737188` **2 votes**, `deck=1`). |
| **Simulation Coordinates** | **Strict integer coordinates (`Vector2i`)** and integer resource quantities / integer tick periods (`int`) inside `src/sim/`; world-space floats exist ONLY inside `src/view/` projection helpers | Eliminates *shapez 2*'s late-map floating-point visual/cursor corruption (`id=224096746` **19 votes**: *"floating-point precision errors will make your screen flash and cursor misaligned"*). |
| **UI Layout Stability** | Anchored Godot `Control` containers with explicit `custom_minimum_size` and fixed slot reservations; `ESC` universally closes the topmost modal or opens Pause/Save; non-destructive box-select confirmation prevents accidental unit mis-pulls | Eliminates *Eslabong*'s jumping UI (`id=243888302` **11 votes**: *"UI/UX moves around all the time... battle log window would not close by pressing X or ESC"*) and *Defilade*'s accidental zoom-out squad mis-selection (`id=243912526` **738 votes**). |
| **Tutorial Policy** | Zero unskippable intro cutscenes or modal walls; diegetic first-action highlights + explicit **"Skip Tutorial / Hints Off"** toggle on title & pause screens | Eliminates *Star Trek: Voyager - Across the Unknown*'s forced tutorial rage (`id=228632589` **319 votes**: *"not allow you to skip the 30+ minute forced tutorial whenever you start a new save file"*). |

### 0.2 Strict Model-View Separation & Atomic Save-Anywhere Contract
Per `AGENTS.md` §4, `src/sim/` contains **ZERO** references to `Node`, `Node2D`, `Control`, `TileMapLayer`, `Input`, `Time`, or `SceneTree`. Every prototype implements `prototypes/shared/sim_interface.gd`:

```gdscript
# prototypes/shared/sim_interface.gd (RefCounted base contract — 0 SceneTree deps)
class_name BaseSim
extends RefCounted

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var rng_seed: int = 0
var step_index: int = 0
var command_log: Array[Dictionary] = []
var undo_stack: Array[Dictionary] = [] # Bounded ring buffer (max 100 snapshots / inverse cmds)

func apply_command(cmd: Dictionary) -> Dictionary: # -> { "ok": bool, "error_key": String, "events": Array[Dictionary] }
	return { "ok": false, "error_key": "ERR_NOT_IMPLEMENTED", "events": [] }

func undo_last() -> bool:
	return false

func serialize_to_dict() -> Dictionary:
	return {} # Must include schema_version, proto_id, rng_seed, rng_state, step_index, state, command_log

func compute_state_hash() -> String:
	# Canonical key-sorted JSON -> SHA-256 hex digest for cross-platform deterministic replay verification
	return ""
```

- **Atomic Save & Exit Anywhere (`prototypes/shared/save_manager.gd`):**
  1. Triggered automatically on `NOTIFICATION_WM_CLOSE_REQUEST`, Pause → Save & Quit, and every Cycle / Case Action / Season transition.
  2. Writes `user://saves/<proto_id>_slot0.json.tmp` → flushes & validates JSON round-trip → renames atomically via `DirAccess.rename_absolute()` to `user://saves/<proto_id>_slot0.json` (preserving previous `.bak`).
  3. Directly eliminates *Defilade* (`id=243865972`, **986 votes**, `1.3h` playtime: *"There is no option to save mid-match and come back later... huge disrespect of their time"*) and *Star Trek: Voyager* (`id=218732350` **545 votes**; `id=218787280` **275 votes**: *"Losing hours of progress due to real-life interruptions is not a 'design decision'; it is a technical failure"*).

### 0.3 Staged 6→12 Language Localization & CJK Font Architecture (Synced with `M-03` & `M-10`)
Phase 1 (`data/exports/sweet_spot_profile.csv`) proves **6–10 global+CJK languages** lift `EST.` median gross **2.5×** (`$59.1K` vs. `$23.8K`) and **11+ languages incl. CJK** lift it **3.7×** (`$87.1K`, `43.9%` est. ≥10k). To avoid both broken volunteer translations (`M-10`) and *Magicraft*'s missing-glyph bug (`id=225595910`, **1 vote**), we separate **Day-1 Engine Readiness** from **Verified Staged Shipping**:
- **Engine & Font Chain (12-Locale Ready from Phase 3 Day 1):**
  - Single string table `assets/i18n/strings.csv` imported natively by Godot 4; every player-facing string uses `tr("PROTO_SECTION_KEY")` with positional format placeholders (`tr("BW_RATE_FMT") % [rate]`).
  - **OFL MSDF Font Fallback Chain (`assets/fonts/studio_font_chain.tres`):** Primary `Noto Sans` (Latin/Extended/Cyrillic) → Fallback 1 `Noto Sans CJK SC` → Fallback 2 `Noto Sans CJK TC` → Fallback 3 `Noto Sans CJK JP` → Fallback 4 `Noto Sans CJK KR`. Monospace logs (`REDLINE DOCKET`): `JetBrains Mono` + CJK Sans fallback. `multichannel_signed_distance_field = true` keeps text crisp from `1280×800` Steam Deck to 4K.
  - Phase 3 prototypes ship `en` + **`de_PSEUDO` (`+35%` expansion layout stress locale)** + `zh_CN`/`ja` CJK font-smoke strings checked automatically in CI.
- **Verified Two-Wave Shipping Rollout (Zero Unverified Strings Ever Shipped!):**
  - **Wave 1 (Next Fest Demo & 1.0 Launch — 6 Verified Core Languages):** `en`, `zh_CN`, `ja`, `de`, `fr`, `pt_BR` — paired with trimmed 1.0 word budgets (**`< 3,500`w** *Brineworks*, **`< 6,500`w** *Redline Docket*, **`< 6,000`w** *Lantern Charter*) so `$55` native QA + strict glossary verification covers high-impact store/HUD/clue text with zero logic-breaking errors.
  - **Wave 2 (Day-30 Update 1.1 — Expand to Full 12 Languages):** `+es_ES, ru, ko, it, zh_TW, pl` funded directly out of first-month launch revenue (`$300–$600` from the first ~100–200 sales), capturing the full `11+` language global/CJK revenue lift inside our D0–D90 launch window without relying on flaky unpaid volunteers!
- **Automated CI Gate (`prototypes/shared/check_i18n.py`):** Fails CI if (a) any `.gd`/`.tscn` under `src/` contains hardcoded UI literals outside `tr()`, (b) any locale column has missing keys or mismatched placeholders, (c) any Unicode codepoint in `strings.csv` lacks a glyph in the bundled fonts, or (d) any `Control` label overflows under `de_PSEUDO` (`+35%` width).

### 0.4 Shared Nano Banana 3 Visual Pipeline, Anti-AI-Slop Guardrails, Zero-AI-Art Escape Hatch & Valve Jan 2026 Disclosure (`M-07`)
Mining all 572 rows of `data/exports/top_winners_negative_reviews.csv` revealed **TWO** fatal AI-slop backlash vectors:
1. **Visual AI-Slop Backlash:** *The Roottrees are Dead* (`id=233570843`, **153 votes**: *"Noticed someone's hand was wrong... built upon the labors of stolen art"*; `id=234491321`, **29 votes**; `id=214654548`, **25 votes**) and *Dale & Dawson Stationery Supplies* (`id=234603807`, **11 votes**: *"Used generative AI for their steam achievements"*).
2. **Copy / UI / "Vibe-Coded" AI-Slop Backlash:** *Defilade* (`id=244031786`, **526 votes**: *"more and more obvious Claude text everywhere... soul-draining sentence structures"*; `id=243868945`, **452 votes**: *"feels like it was made by an AI"*; `id=243963467`, **267 votes**: *"unfiltered AI content"*) and *Eslabong* (`id=239995330`, **29 votes**; `id=238273712`, **15 votes**: *"Ability descriptions are just blatent claudespeak, UI is barebones vibecoded garbage"*; `id=243888302`, **11 votes**: *"poor use of AI without any mention of it anywhere"*).

**Our 7-Step Anti-AI-Slop Enforcement Pipeline (Risk = `Low — Actively Mitigated`, NEVER Claimed "Zero"):**
1. **Hard Subject Ban:** Nano Banana 3 is **FORBIDDEN** from generating human hands, faces, character portraits, organic anatomical figures, or images containing baked-in text/numbers. All 3 finalists rely strictly on **architectural miniatures, industrial props, lathe-turned geometric pawns, enamel tokens, and crisp native Godot typography**.
2. **Automated Sprite Post-Processor & Geometry Auditor (`prototypes/shared/postprocess_sprite.py`):** Every raw Nano Banana 3 generation MUST pass five deterministic automated checks before entering `assets/sprites/`:
   - **Alpha-Matte Cleanup:** Hard-thresholds semi-transparent edge halos (`alpha < 24 -> 0`, `alpha > 235 -> 255`).
   - **Locked Studio Palette Quantization:** Remaps RGB against each prototype's fixed 18–20 color `.json` LUT (eliminates mismatched AI saturation).
   - **2:1 Dimetric Angle-Drift Audit:** Overlays a canonical `26.565°` (`128×64` px diamond) orthographic footprint template and measures base-edge pixel alignment; rejects any building/prop exhibiting perspective warping or angle drift (`> 2 px` deviation on base footprint).
   - **Tile-Seam Edge-Wrap Continuity Audit:** Compares opposing `128×64` diamond boundary pixels on repeatable terrain tiles (`Sea`, `Shoal`, `Cobble`, `Canal`); rejects seam RGB delta spikes (`mean_edge_delta > 12`) to prevent tiling grid lines.
   - **Texel Density & Lighting Lock:** Enforces uniform `64×64` / `128×96` / `128×128` canvas sizes (preventing *Super Fantasy Kingdom* `id=234335816` **23-vote** pixel-slewing) and top-left `45°` key-light luminance quadrant verification.
3. **100% Native Godot UI, Icons & Typography:** All text, labels, timestamps, stamps, punch-card holes, badges, panels, and borders render natively in Godot 4 (`Label`, `RichTextLabel`, `StyleBoxFlat`, `Line2D`, clean authored SVGs).
4. **Anti-Claude-Speak Copy Linter (`prototypes/shared/check_copy.py`) + Domain Allowlist (`assets/i18n/copy_allowlist.json`):** Flags LLM clichés (*"delve"*, *"tapestry"*, *"testament"*, *"as it really looks"*), enforces concise 2-line tooltips (`<= 18 words/button`), supports an explicit per-project **`copy_allowlist.json`** so domain/archival terms (*bittern*, *reclose*, *charter*, *telex*) never trigger false positives, and requires a Human Owner editorial pass on 100% of English copy.
5. **Canonical Provenance Ledger (`assets/ASSET_MANIFEST.csv`):** Every asset under `assets/` logs `asset_path, source_type, license_or_model, palette_lut, postprocess_sha256, human_reviewer, audit_status` (also preventing *Eslabong*'s `id=234904440` **13-vote** asset-licensing issue).
6. **Mandatory Zero-AI-Art Escape Hatch (Phase 3 → Phase 4 Kill-Switch):**
   - **Trigger:** If Nano Banana 3 isometric assets fail `postprocess_sprite.py` angle/seam audits after 2 regeneration attempts OR receive `> 1` *"looks AI-generated / cheap"* flag during the Phase 3 human playtest (`5–10` testers), we **immediately abandon Nano Banana 3 for the promoted Phase 4 winner** and switch to **100% deterministic Zero-AI art**:
     - *For `REDLINE DOCKET`:* Pure **vector SVG + Godot `StyleBoxFlat` / procedural shading** (Bauhaus/Swiss blueprints & geometric wooden pawns look *even sharper* in pure vector!).
     - *For `BRINEWORKS` / `LANTERN CHARTER`:* **Blender headless Python orthographic renders** of clean matte-shaded low-poly geometric primitives (`26.565°` dimetric camera locked mathematically to `0.000°` drift + exact studio LUT toon shader!).
   - **Strategic Payoff:** Triggering the Escape Hatch removes **100% of visual AI assets** from the shipped build, eliminating isometric drift AND shrinking/eliminating visual AI disclosure friction!
7. **Canonical Steam Store AI-Generated Content Disclosure (Valve Jan 2026 Rules — Synced Verbatim with `docs/03_gtm_and_budget.md` §5.3 & `AGENTS.md` §6.2):**
   - **Zero Live-Generated AI at Runtime:** 100% offline deterministic builds. Zero runtime LLM/image API calls.
   - **Valve Jan 2026 Scope:** Code-efficiency tools are distinct from player-consumed content; any shipped player-facing art, texture, or AI-assisted non-English localization MUST be disclosed truthfully under **"Pre-Generated"** (audited against `assets/ASSET_MANIFEST.csv`):
     > **AI Generated Content Disclosure**  
     > *This game was designed, directed, and playtested by a human indie developer using AI tools strictly as pre-production workflow accelerators:*  
     > - **Storefront & Capsule Art (`$200/$300` Tiers):** *Our Steam Store Main Capsule and title logo are 100% human-drawn graphic art (zero generative AI).*  
     > - **In-Game Visual Assets:** *[If Nano Banana 3 pipeline retained:] Selected static architectural/environmental base textures were initially drafted with AI image tools, then manually curated, palette-locked, edited, and inspected for visual coherence. Zero AI-generated human faces or portraits appear in the game. [If Zero-AI-Art Escape Hatch triggered in Phase 4: Remove this bullet completely—100% procedural vector/orthographic human-directed art!]*  
     > - **Text & Localization:** *All game design, English UI copy, and case/tutorial text were written and edited by the human director. Non-English localization drafts used AI-assisted translation verified against a strict term glossary and reviewed by native human proofreaders.*  
     > - **Audio & Runtime:** *All SFX and music are commercially licensed human/CC0 audio packs. The game contains **zero** live/runtime AI generation and runs 100% offline.*

### 0.5 Shared Performance, Demo-to-1.0 Parity Lock & Local Telemetry (`M-07`)
- **Frame & Thermal Budget:** Locked **120 FPS** desktop / **60 FPS (`< 8W` APU draw)** on Steam Deck (`1280×800`). Ceilings: `<= 40` draw calls, `<= 2.0 ms` sim tick/turn, `<= 256 MB` RSS memory, `<= 150 MB` zipped prototype package.
- **Demo-to-1.0 Regression & Parity Lock (Eliminating *Defilade* `id=243912526` 738-Vote & `id=244031786` 526-Vote *"Demo Better Than 1.0"* Failure):**
  - When the May 18, 2027 Next Fest Public Demo locks, its exact initial states + golden playthrough `command_log`s + SHA-256 final hashes + UI layout screenshots are frozen in `tests/golden_demo_parity/`.
  - Every Phase 6 1.0 RC commit MUST pass `godot --headless --path game -s res://tests/run_demo_parity.gd` proving: (1) zero mechanical regressions or stealth nerfs to the demo onboarding slice, (2) zero feature removals between Demo and 1.0 (preventing *Becastled* `id=221229792` **19-vote** *"removed features for 1.0"*), and (3) `p99` frame time and memory remain `<=` Demo baseline.
- **Privacy-Safe Local Playtest Telemetry (`prototypes/shared/telemetry_logger.gd`):**
  - Writes strictly local **`user://playtest_logs/playtest_<proto>_<tester_id>.json`** (zero network sockets; exact filename synced with `docs/03_gtm_and_budget.md` and `.github/ISSUE_TEMPLATE/playtest_report.md`!).
  - Captures: `tester_id`, `proto_id`, `play_order`, `session_mode` (`live | async`), `duration_sec`, `first_action_sec`, `stuck_intervals_gt30s`, `undo_count`, `blueprint_count`, `relocate_count`, `hint_clicks`, `outcome` (`WIN | LOSS | QUIT`), and `fps_p99`.

---

## 1. Finalist #1 Specification — *BRINEWORKS* (`prototypes/p1_brineworks/`)

- **Funnel Rank & Target:** `#1` (`92/100`, `C01`, Phase 3 slot `P1`) · `Automation` + `Colony Sim` + `Resource Management` + `Isometric` · Target 1.0 Price: **`$19.99`** (`$17.99` 10% launch)
- **Phase 1 Grounding:** Automation / Factory has lowest saturation (**`369` exact census releases**, `7.3%` est. ≥10k unbiased census); `Automation + Colony Sim` achieves **`53.8%` est. ≥10k (`n=13` enriched sample)** and **`$339.5K` est. median gross** (`data/exports/tag_combination_matrix.csv`). Automation negative reviews (`n=80`) show **71.2%** UI/UX readability, **46.2%** micromanagement/QoL, **31.2%** veteran churn (`>=20h`), and **53.8%** EA friction (`data/exports/pain_point_frequency_by_niche.csv`).

### 1.1 Five-Minute Playable Micro-Prototype Core Loop (*Island 00: "Tidegate Shoal"*) — `M-04` Verified Math
- **Map & Pure Integer Timing (`0` Float Drift):** `16×16` integer isometric tidal island (`Vector2i(0..15, 0..15)`) with 3 terrain elevations (`0 = Coastline/Sea`, `1 = Fertile Tidal Shoal`, `2 = High Ground`). Fixed simulation tick = `10 ticks/sec`; **1 Cycle = `180 ticks`** (`18.0s` at `1×`, `9.0s` at `2×`; `Space` pauses simulation while allowing full build, blueprint, and drag-relocate).
- **Exact Coupled Production Rules (Pure Integer Tick Periods — Zero Rounding Drift):**
  - **Base Machine Craft Period:** `180 ticks` (`1` craft/cycle). **Salt-Boosted Period (exact `3:2` integer ratio when Colony Dome receives `1 Culinary Salt / cycle`):** **`120 ticks`** (`3` crafts every `2` cycles — zero fractional units!).
  - `Brine Pump` *(Coastline `elev=0`, amphibious intake)* → emits `+1 Sea Brine` every `30 ticks` (`6/180t`, exact **`4/120t`** matching Salt-boosted `Still` 1:1!).
  - `Desalination Still` *(Land `elev=1/2`; floods on `elev=1` during Spring Tide)* → consumes `4 Sea Brine` → outputs `+2 Fresh Water` + `+2 Heavy Brine` per craft (`180t` base / `120t` boosted; output buffer cap `8` stalls cleanly with amber icon).
  - `Evaporator Pan` *(Land `elev=1/2`; floods on `elev=1`)* → consumes `2 Heavy Brine` → outputs `+1 Culinary Salt` + `+1 Caustic Bittern` per craft (`180t` base / `120t` boosted; unconsumed Bittern warns 2 cycles via amber halo before corroding 1 adjacent tile).
  - `Amphibious Silt Dredger` *(Floating Brass Pontoon on `elev=0/1` — **`amphibious = true`**, floats uninterrupted through Spring Tide Cycles 6–9 so Silt NEVER deadlocks!)* → emits `+1 Clay Silt` every `60 ticks` (`3/180t`, exact **`2/120t`** matching Salt-boosted `Kiln` 1:1!).
  - `Masonry Kiln` *(Land `elev=1/2`; floods on `elev=1`)* → consumes `1 Caustic Bittern` + `2 Clay Silt` → outputs **`+1 Sea-Glass Block`** per craft (`180t` base / `120t` boosted).
  - `Colony Dome` *(High Ground `elev=2`)*:
    - **Cycles 1–5 (Tier 1):** Requires `2 Fresh Water / cycle` (`100%` Integrity; `-25% HP / cycle` if under-supplied). Optional `1 Culinary Salt / cycle` activates global `120-tick` (`3:2`) Workforce Speed Boost!
    - **Cycles 6–14 (Tier 2 Expansion — coincident with Spring Tide!):** Expands to require **`4 Fresh Water / cycle`** (`-25% HP / cycle` if starved -> `4` flooded cycles = `0% HP` Loss!).
- **Starting Board at Tick 0 (Eliminates Relocate Bypass!):**
  - Pre-built active starter cluster **ALREADY placed on fertile Tidal Shoal (`elev=1`)**: `1 Brine Pump (elev=0)` → `1 Desalination Still (elev=1)` + `1 Evaporator Pan (elev=1)` piping `Fresh Water` up to `Colony Dome (elev=2)`, plus `1 Amphibious Silt Dredger` floating on `elev=1`.
  - **Mathematical Proof That BOTH `M` (Drag-Relocate) AND `B` (Blueprint Stamp) Are Strictly Required (Verified in Python):**
    - Target Win Condition: Deliver **`20 Sea-Glass Blocks`** to `Floodgate Beacon` by end of **Cycle 14 (`2,520 ticks`)** with `Dome Integrity > 0%`.
    - *1 Single Chain + Relocate + Salt Boost (NO Blueprint):* Max possible yield across Cycles 2–14 = **`19/20 Sea-Glass`** AND Dome starves (`2/4 Water`) at Cycle 6 → **`0%` Dome HP → LOSS!** (Blueprint `B` is strictly required!)
    - *2 Chains Blueprinted + NO Relocate of Starter Cluster:* Starter `Still` floods on `elev=1` during Cycles 6–9 (`2/4 Water` for 4 cycles × `-25%` = `0%` Dome HP) → **LOSS!** (Drag-Relocate `M` is strictly required!)
    - *2 Chains Blueprinted + Starter Cluster Relocated (`M`):*
      - Without Salt Boost (`180t`): **`21/20 Sea-Glass`**, `100%` Dome HP → **WIN (Bronze, Cycle 14)!**
      - With Salt Boost (`120t`): **`32/20` capacity** (hits `20/20` by **Cycle 10–11**!) → **WIN (Gold Par)!**
- **Minute-by-Minute Player Experience:**
  - **0:00–1:00 (Instant Living Loop & First Byproduct Close):** Island opens live with starter `Pump -> Still -> Pan` humming on `elev=1`, feeding `Dome` water. At `0:30`, `Caustic Bittern` pulses amber on the Flow Heatmap (`H`) → player places `Masonry Kiln` connecting `Pan + Amphibious Dredger` to send the first teal `Sea-Glass Block (1/20)` down the brass pipe to the `Floodgate Beacon`.
  - **1:00–2:30 (Tide Warning & Minute-1 Blueprints):** Persistent **Tide Forecast Bar** counts down `Cycle 6: Spring Tide (elev=1 floods) + Dome Tier-2 Expansion (Needs 4 Water!)`. Player sees `1` chain produces only `1–1.5 Sea-Glass/cycle` (projected `~15–19/20` by Cycle 14 — short of `20`!) and hits **`B` (Blueprint Stamp)** (unlocked Minute 1!) to stamp a 2nd `Still + Pan + Kiln` module onto `elev=2` + a 2nd `Pump` & `Amphibious Dredger`.
  - **2:30–3:30 (Signature "Aha!" — 1-Click District Drag-Relocate):** Spring Tide surges onto `elev=1`! The `Amphibious Silt Dredger` bobs safely on the rising waves while the starter `Still + Pan` flash teal flood alerts. Player hits **`M` (District Move)**, box-selects the entire starter cluster, and drags it intact onto High Ground (`elev=2`). Internal pipes/buffers move with **0 lost items**; direct 1-tile adjacent ports auto-snap, and the severed intake stub flashes amber for a 1-click straight pipe reconnect (`Ctrl+Z` reverses any slip).
  - **3:30–5:00 (Climax & Explicit Win/Loss Resolution):** Both Salt-boosted loops fire at `120 ticks/craft` (`4/4 Water`, `3 Sea-Glass / 2 cycles`), slotting the **`20th Sea-Glass Block`** into the `Floodgate Beacon` before Cycle 14's Great Surge. Brass floodgates slam shut, wave-break spray erupts, and the **Charter Cleared** card shows Cycle Par (`<= 11` Gold, `<= 13` Silver, `14` Bronze) + 1-click **"Replay for Par"**.
- **Explicit Win State:** `20 Sea-Glass Blocks` delivered by Cycle 14 (`tick <= 2,520`) AND `Colony Dome Integrity > 0%`.
- **Explicit Loss State:** `Colony Dome Integrity == 0%` OR Cycle 14 ends with `< 20/20` Sea-Glass. Offers 1-click **"Rewind 2 Cycles"** or **"Restart Island"**.

#### Phase 3 Scope Boundaries vs. Trimmed 1.0 MVP Scope (`M-03` & `M-04` Sync)
| Scope Bucket | **IN for Phase 3 (5-Min Micro-Prototype)** | **Trimmed Complete 1.0 MVP (Oct 12, 2027 Baseline)** | **Deferred to Post-Launch Update 1.1+** |
| :--- | :--- | :--- | :--- |
| **World & Campaign** | 1 handcrafted `16×16` tidal island (*Tidegate Shoal*), 14-cycle Surge, 1 Spring Tide (Cycles 6–9). | **4 tightly crafted escalating Islands** (`20×20` to `36×36`, `12–16h` complete campaign ending at Cycle-30 Sea-Citadel) + seeded Archipelago Par mode. | Islands 5–6, dynamic cyclone/storm weather events, custom map editor. |
| **Machines & Chemistry** | 5 machines (`Pump`, `Still`, `Evaporator`, `Amphibious Dredger`, `Kiln`), `Dome`, `Floodgate`, 6 resources. | 10 machines across **2 coupled chemistry triangles** (Brine/Bittern/Sea-Glass + Island 3–4 Geothermal Steam/Lime/Filter-Core) + Canal Lock Barge Routes. | Tier-3 Algae Bioreactors, inter-island freight logistics. |
| **Drag-Relocate & QoL** | **Minute-1 Blueprints (`B`), 1-Click District Drag-Relocate (`M`) preserving internal pipes/buffers + direct 1-tile port auto-snap (pulsing amber reconnect stubs), Infinite Undo (`Ctrl+Z`), Flow Heatmap (`H`), Tide Overlay (`T`), Atomic Save & Quit.** | Adds fluid-safe multi-tile A* exterior reconnect (Phase 4), District Blueprint Library persisting across all 4 islands, and Cycle-Par ghost replay. | Blueprint clipboard string sharing across Steam Workshop. |
| **Localization & Text** | `en` + `de_PSEUDO` (`+35%`) + CJK font smoke (`~350` words). | **Hard 1.0 cap `< 3,500` words**; **Wave 1: 6 verified languages** (`EN, ZH-CN, JA, DE, FR, PT-BR`). | **Wave 2 (Day-30 Update 1.1):** Full 12 languages funded by launch revenue. |

- **Late-Campaign Anti-Burnout Architecture (Addressing Automation's `31.2%` `>= 20h` Veteran Churn):** Islands 3–4 introduce **Geothermal Steam Pressure** (recycling Kiln waste heat to power high-ground pumps) and **Dual-Tide Canal Locks** (timed lock-gates switching between East/West basins) so late gameplay shifts from tedious tile-placing into high-leverage **blueprint macro orchestration** — zero *shapez 2* throwaway-factory busywork!

### 1.2 Phase 1 Pain-Point Elimination Traceability Matrix (*BRINEWORKS*)
*Sources: `data/exports/top_winners_negative_reviews.csv` & `data/exports/pain_point_frequency_by_niche.csv` (Automation `n=80`: `71.2%` UI/UX, `46.2%` QoL, `31.2%` veteran churn).*

| Comparator Game & Exact Review Citation | Exact `votes_up` & Metadata | Verbatim Mined Player Complaint (`top_winners_negative_reviews.csv`) | Engineered Solution in Phase 3 Micro-Prototype | 1.0 Expansion & Headless QA Proof |
| :--- | :--- | :--- | :--- | :--- |
| **Plan B: Terraform** (`id=214272452`) | **52 votes** (`15.9h`, EA=0) | *"Once water starts flooding your production areas, relocating becomes extremely tedious. You can't move train stations, so you're often forced to rebuild entire logistics chains"* | **Forced Cycle-6 Tide + 1-Click District Drag-Relocate (`M`)**: starter `Still+Pan` sits on `elev=1` so players experience relocating intact clusters in 1 click (0 lost items, 1-tile auto-snap, amber stub markers); `Amphibious Dredger` floats safely. | Works on Canal Locks & Barge Docks in 1.0; `test_relocate_conservation` asserts 0 lost/duplicated items across 100 relocations. |
| **Plan B: Terraform** (`id=221748487`) | **31 votes** (`4.6h`, EA=0) | *"no simple or intuitive way to know which areas will be underwater and when"* | **Persistent Tide Forecast Bar + tile-level Cycle countdown badges** on every floodable `elev=1` tile from tick 0. | Multi-stage Surge contour overlay (`Cycle 10/20/30`) toggleable via `T`. |
| **Sandustry** (`id=233610154`) | **45 votes** (`25.4h`, EA=1) | *"Sandustry's industrial processes are a straight line. There are no secondary products to manage, just a tech tree shaped like a post."* | **Mandatory Coupled Outputs on Tier-1 Machines**: `Still -> Water + Heavy Brine`; `Evaporator -> Salt + Bittern`; `Kiln` closes Bittern into `Sea-Glass` while `Salt` triggers `3:2` integer workforce boost. | 2 coupled chemistry triangles across 4 islands; zero linear "stick" recipes. |
| **Sandustry** (`id=236677958`) | **15 votes** (`24.9h`, EA=1) | *"You get an objective to make X, but you've never heard of X, and the game doesn't tell you where you find X or how to make it"* | **Inline Click-to-Trace Recipe Graph**: clicking any item icon opens a 1-screen visual chain card with exact integer tick/unit ratios. | Interactive dependency inspector verified across all 1.0 recipes via `check_i18n.py`. |
| **shapez 2 - Factory** (`id=233337631` / `id=223676004` / `id=231316836`) | **42 / 15 / 13 votes** (`10–20h`) | *"there is simply no friction. Everything is infinite, and nothing has consequence... little compounding of resources"* | **Living Colony Dome + Surge Clock**: Dome expands to `4 Water/cycle` at Cycle 6 (`-25% HP` starvation); Salt boosts workforce `180t->120t`; Sea-Glass seals physical Floodgate. | Every early line compounds into the 4-island Sea-Citadel (zero throwaway quota factories). |
| **shapez 2 - Factory** (`id=224139400`) | **19 votes** (`35.9h`, EA=0) | *"really tedious to start over the game without the level 3 upgrade... need to REPLACE all your blueprints"* | **Minute-1 Free Blueprints (`B`)** unlocked from tick 0 and **mathematically required** to reach `20 Sea-Glass` before Cycle 14. | Persistent Blueprint Library carries across all 4 campaign islands. |
| **shapez 2 - Factory** (`id=224096746`) | **19 votes** (`81.8h`, EA=0) | *"floating-point precision errors will make your screen flash and cursor misaligned"* | **Strict `Vector2i` integer tile grid & integer tick periods (`180/120`)** inside `src/sim/`. | Even `36×36` 1.0 islands stay `< 3072 px` view coords (zero float drift). |
| **MineMogul** (`id=232341129` / `id=215642390`) | **69 / 9 votes** (`11–14h`, EA=1) | *"cave isn't big enough... every single item is physics based... pile up, and slaughter performance"* | **Zero 3D physics item spills**: discrete back-pressure slot/pipe graph (0 lag) + open `16×16` coastal workspace (`>= 60%` buildable). | Spatial-density solver proves all 4 islands win Par using `<= 45%` buildable tiles. |
| **Town to City** (`id=228137799` / `id=232074315`) | **25 / 25 votes** (`3–10h`, EA=0) | *"FPS drops down to hell... taps into the GPU and literally puts it at 100% usage"* | **Lightweight 2D Isometric `TileMapLayer` (`gl_compatibility`)**: locked 120fps desktop / 60fps Steam Deck (`< 2 ms` tick, `<= 32` draw calls). | Verified via `run_perf_bench.gd` on max-density `36×36` island (`< 2.5 ms` tick). |
| **Defilade** (`id=243912526` / `id=244031786`) | **738 / 526 votes** (`2.5–7.1h`, EA=1) | *"17 hours into the demo... Released in a worst state than the demo... inadvertently pulling several nearby squads"* | **Demo-to-1.0 Parity Lock** + explicit confirm ghost preview before `DRAG_RELOCATE_DISTRICT` commits + instant `Ctrl+Z` Undo. | Golden Next Fest demo replay runs in CI against 1.0 RC (`run_demo_parity.gd`). |

### 1.3 Godot 4 2D/Isometric Technical Architecture (*BRINEWORKS*)

#### Pure Deterministic Simulation Layer (`src/sim/` — Zero SceneTree Dependencies)
- `src/sim/brine_types.gd`: `enum TileElev { SEA, SHOAL, HIGH }`, `enum ResId { BRINE, WATER, HEAVY_BRINE, SALT, BITTERN, SILT, SEAGLASS }`, `enum MachineKind { PUMP, STILL, EVAPORATOR, DREDGER, KILN, DOME, FLOODGATE }`.
- `src/sim/brine_state.gd` (`extends RefCounted`):
  - `grid_size: Vector2i` (`16×16`), `elevation: PackedByteArray` (`256` bytes), `corroded: PackedByteArray`, `tide_level: int` (`0` normal, `1` spring tide Cycles 6–9), `cycle: int` (`1..14`), `tick_in_cycle: int` (`0..179`), `salt_boost_active: bool` (sets integer `craft_period_ticks = 120` vs `180`).
  - `machines: Dictionary` (`int machine_id -> MachineData`: `pos: Vector2i`, `kind`, `amphibious: bool`, `rot: int`, `in_buf: Dictionary[int, int]`, `out_buf: Dictionary[int, int]`, `craft_progress_ticks: int`, `stall_ticks: int`, `flooded: bool`).
  - `pipes: Dictionary` (`Vector2i -> PipeCell`: `dir_mask: int`, `cargo_res: int`, `cargo_qty: int`, `disconnected_stub: bool`, `flow_rate_ema: int`).
- `src/sim/brine_sim.gd` (`extends BaseSim`):
  - Deterministic `step_tick()` order (strictly sorted by `machine_id` ascending): (1) Update tide clock & `flooded = (tide_level == 1 and elev == SHOAL and not m.amphibious)` -> (2) Advance pipe transport graph (`1` unit per `20 ticks`) -> (3) Advance integer `craft_progress_ticks += 1` against `120` or `180` (atomic consume -> emit; back-pressure stalls cleanly at `out_buf >= 8`) -> (4) At `tick_in_cycle == 179`, evaluate Dome Water (`2` C1–5, `4` C6–14; `-25% HP` if starved), Salt boost flag, and 2-cycle Bittern corrosion -> (5) Check Win (`floodgate_glass >= 20 and dome_integrity > 0`) / Loss (`dome_integrity <= 0` or `cycle > 14`).
  - Supported `SimCommand`s: `PLACE_MACHINE`, `PLACE_PIPE_PATH`, `REMOVE_RECT`, `STAMP_BLUEPRINT`, `DRAG_RELOCATE_DISTRICT` (**Phase 3 scope:** validates target footprint/elevation, moves selected `machine_id`s + internal pipes + buffers atomically with 0 item loss, auto-snaps direct **1-tile adjacent ports only**, flags severed exterior stubs with `disconnected_stub = true` for 1-click reconnect!), `SET_SPEED`, `REWIND_SNAPSHOT`.

#### Scene Tree Layout (`src/view/main.tscn`)
```text
BrineworksMain (Node2D)
├── WorldView (Node2D)
│   ├── TerrainLayer (TileMapLayer — 2:1 dimetric isometric 128×64 diamond tiles)
│   ├── TideWaterLayer (TileMapLayer — frame-swapped teal wave animation, 0 heavy shaders)
│   ├── TideForecastOverlay (TileMapLayer — Cycle-6 flood preview + tile countdown badges)
│   ├── PipeCanalLayer (TileMapLayer — auto-tiled brass pipes + pulsing amber stub markers)
│   ├── EntitySortRoot (Node2D, y_sort_enabled = true)
│   │   ├── MachineSprites (pooled Sprite2D; Amphibious Dredger bobs smoothly on tide)
│   │   └── BargeTokens (interpolated visual transport barges driven purely from sim state)
│   ├── FlowHeatmapLayer (Node2D — custom _draw() green/amber/crimson bottleneck overlay)
│   └── BuildGhostPreview (Node2D — translucent drag-relocate & blueprint footprint preview)
├── IsoCamera (Camera2D — damped pan/zoom clamped to island bounds, zero float drift)
└── HudLayer (CanvasLayer)
    ├── TopBar (HBoxContainer — Cycle/14, Tide Countdown, Dome HP & Water 4/4, Floodgate 0/20, Speed 0×/1×/2×, Save & Quit)
    ├── BottomToolbar (HBoxContainer — 5 Machines, Pipe, Blueprint [B], District Move [M], Undo [Ctrl+Z], Heatmap [H])
    ├── RecipeTooltipCard (PanelContainer — fixed-anchor hover inspector showing exact integer tick ratios)
    └── PauseEndModal (Control — Pause/Settings/UI-Scale/Skip-Hints/Save-Anywhere + Win/Loss Charter Report)
```

- **Autoloads (Presentation Shell ONLY):** `AppSettings`, `I18nFontManager`, `SaveManager`, `TelemetryLogger`.
- **Save-Anywhere JSON Schema (Atomic Snapshot):**
```json
{
  "schema_version": 1,
  "proto_id": "p1_brineworks",
  "rng_seed": 42019,
  "rng_state": 987654321,
  "step_index": 900,
  "cycle": 6,
  "salt_boost_active": true,
  "dome_integrity": 100,
  "floodgate_delivered": 7,
  "machines": [{ "id": 1, "kind": "STILL", "x": 8, "y": 5, "prog": 60, "in": {"0": 4}, "out": {"1": 2, "2": 2} }],
  "pipes": [{ "x": 9, "y": 5, "mask": 5, "res": 2, "qty": 1, "stub": false }],
  "corroded_tiles": [],
  "state_hash": "8f3a...e91c"
}
```
- **Performance & Steam Deck Budget:** `16×16` (`256` tiles; 1.0 max `36×36` = `1,296` tiles). Budget: `<= 32` draw calls, `< 0.8 ms` tick (`< 2.5 ms` at 1.0 max), `<= 140 MB` RAM, locked **120 FPS desktop / 60 FPS Steam Deck** (`1280×800`). Deck controls: Left-stick pan, Trackpad/Right-stick cursor, `RT` place/drag-select (`A` click-start / `A` click-end alternative box-select so trackpad users never struggle with click-hold!), `LB/RB` tools, `Y` Heatmap, `B` Undo.

### 1.4 Nano Banana 3 Visual Style & Zero-AI-Slop Pipeline (*BRINEWORKS*)
- **Art Direction ("Sun-Bleached Mediterranean Saltworks"):** Warm architectural terracotta, oxidized brass, sun-bleached limestone, luminous sea-glass teal, and kinetic visual feedback (bobbing pontoon dredgers, rising steam plumes, pulsing brass pressure gauges, animated tidal crest waves). **Zero human characters, zero faces, zero hands.**
- **Locked 20-Color Studio LUT (`assets/palettes/brineworks_lut.json`):** Deep Sea `#153A4B`, Tidal Teal `#2A7B88`, Foam `#D7EFEA`, Shoal Sand `#D8C39E`, Limestone `#EAE2D0`, Terracotta `#C86443`, Kiln Rust `#8F3D29`, Brass Gold `#D4A143`, Bittern Amber `#E09F1F`, Alert Crimson `#C93B3B`, Charcoal Ink `#22252A` (+ 9 shaded ramps).
- **Phase 3 Asset Budget (18 Assets):** 12 Nano Banana 3 sprites processed through `postprocess_sprite.py` (alpha, 20-color LUT, `26.565°` dimetric angle-drift check, tile-seam continuity check) + 6 clean geometric SVG resource icons & native Godot pipes/heatmaps. **Escape Hatch:** Blender headless orthographic `26.565°` toon-shaded geometric renders if Nano Banana 3 tiles show angle drift or receive `> 1` tester AI-slop flag.
- **Steam AI Disclosure:** Exact Valve Jan 2026 canonical text (`§0.4` Step 7) + 100% human-drawn graphic Main Capsule (`$80/$110` tiers).

### 1.5 Automated Headless QA, Balance & Solvability Suite (*BRINEWORKS*)
```bash
godot --headless --path prototypes/p1_brineworks -s res://tests/run_tests.gd
godot --headless --path prototypes/p1_brineworks -s res://tests/run_soak.gd -- --seeds=100 --cycles=14
godot --headless --path prototypes/p1_brineworks -s res://tests/run_perf_bench.gd -- --grid=36 --ticks=5000
```
- **Automated Assertions:**
  1. **Forced-Mechanic Proof (`test_blueprint_and_relocate_required`):** Headless bots prove (a) 1-chain without Blueprint stalls at `<= 19/20` Sea-Glass & `0%` Dome HP (`LOSS`), (b) 2-chains without Relocating starter `elev=1` Still drains Dome to `0%` HP during Cycles 6–9 (`LOSS`), and (c) Relocate + Blueprint wins cleanly (`21/20` unboosted; `20/20` by Cycle 11 with `120t` Salt boost)!
  2. **Mass-Conservation & Relocate Integrity (`test_relocate_conservation`):** 50 random `DRAG_RELOCATE_DISTRICT` + `UNDO` sequences verify `0` lost/duplicated items and identical `compute_state_hash()` after `UNDO`.
  3. **Amphibious Dredger Continuity (`test_dredger_floats_in_tide`):** Asserts `Amphibious Silt Dredger` maintains exact `1 Silt / 60 ticks` output across Cycle 6–9 Spring Tide while non-amphibious `Still/Pan` set `flooded = true`.
  4. **Save-Anywhere Determinism & Perf Gate (`run_soak.gd`, `run_perf_bench.gd`):** Mid-tide save/reload produces bit-identical SHA-256 hash; `36×36` saturated 1.0 island stays `< 2.5 ms` mean tick (`< 4.0 ms` p99) and `< 180 MB` RSS.

---

## 2. Finalist #2 Specification — *REDLINE DOCKET* (`prototypes/p2_redline_docket/`)

- **Funnel Rank & Target:** `#3` (`86/100`, `C03`, Phase 3 slot `P2`) · `Detective` + `Mystery` + `Investigation` + `Puzzle` · Target 1.0 Price: **`$16.99`** (`$15.29` 10% launch)
- **Phase 1 Grounding:** Deduction / Mystery ties for **`#1` unbiased census ≥10k hit rate (`8.0%`, `54/674` releases)** with **`0.0%` Early Access negativity** (`data/exports/pain_point_frequency_by_niche.csv`); `Detective + Mystery/Investigation` hits **`56.7%` (`n=30` enriched sample)** and `$142.2K` est. med gross (`data/exports/tag_combination_matrix.csv`). Deduction negative reviews (`n=100`) expose **42.0%** UI/UX, **26.0%** QoL, **20.0%** `<=2h` churn, plus intense backlash against AI hands (*Roottrees* **153v**), fake-agency VNs (*Blake Manor* **107v**), moon-logic Mad-Libs (*Golden Idol* **17v**, *Duck Detective* **10v**), and LLM-speak (*Defilade* **526v**).

### 2.1 Five-Minute Playable Micro-Prototype Core Loop (*Case 00: "The 11:15 Vault Blackout"*) — `M-05` Formally Watertight Proof
- **Setting & Atmospheric Noir Workbench (Zero Spreadsheet Dryness, Zero Walking Load Screens!):**
  - Warm amber banker's lamp illuminating a 1978 **Meridian Foundry** industrial sabotage docket—complete with heavy mechanical punch-card clacks, crimson thread snap tension, flickering vault outage lights on the cutaway blueprint, and a dramatic 10-second animated crime reconstruction upon solving!
  - **4 Synchronized Desk Instruments:**
    1. **Isometric Architectural Cutaway Blueprint (`5 Rooms`):** `R1 Security Lobby` *(Punch-Tape Recorder + Main Street Exit Gate)*, `R2 East Corridor` *(Corridor Wall Phone)*, `R3 Archive Office` *(Internal Vent Hatch to `R4`)*, `R4 Vault B` *(Fail-Secure Mag-Lock + Door Reed Sensor + Safe Weight-Plate Sensor)*, `R5 Switchgear Sub-Basement` *(Main Breaker `B-4`)*. Displays 4 geometric **Wooden Suspect Pawns** (`V. KRAMER` Brass Cylinder `#01`, `M. SATO` Cobalt Prism `#02`, `E. VANCE` Crimson Octagon `#03`, `H. BRENNER` Slate Rook `#04`) + static **`11:30` Post-Incident Crime Scene Inspection Markers** (`BP-R3/R4`: vent cover unbolted with `#W3` 6-point hex driver + fresh brass floor shavings in `R4`; `BP-R1`: fresh splice mark on `R1` punch-tape reel).
    2. **15-Minute Timeline Scrubber (`11:00–11:30`):** Animates **ONLY grounded, physically logged 1978 telemetry** (keycard door transitions, `11:10–11:25` `R4` blackout darkness, `11:14–11:17` `R2` wall-phone call ring, `11:05`/`11:25` safe weight pings) + optional player-placed dotted hypothetical pawn pins! *(ZERO impossible omniscient vent-screw animations!)*
    3. **Timestamped Punch-Card & Electrical Logs (`8 Keycard Rows` + `1 Power/Sensor Log`):** Click any row to snap the timeline scrubber to that minute.
    4. **3 Short Grounded Telex & Dispatch Slips (`<= 32 words` each, 100% human-edited terse industrial shorthand):**
       - **`T-01` (10:45 Electrical & Tool Crib Slip):** `M. SATO checked out 6-pt Hex Vent Driver #W3 (R3 duct work). SPEC: Breaker B-4 feeds R4 fail-secure Mag-Lock (no mech key); Manual Test Throw holds B-4 open exact 15m thermal auto-reclose.`
       - **`T-02` (10:50–11:16 Gatehouse & Audit Memo):** `10:50 — E. VANCE requested R4 Vault B microfilm shelf index. 11:04 — V. KRAMER signed out Street Gate; confirmed off-site courier wire from Downtown Post Office at 11:16.`
       - **`T-03` (11:14–11:17 Switchboard Call Log):** `Continuous 3m call from R2 Corridor Wall Phone by H. BRENNER (11:14–11:17): "Corridor dim. Tested R4 Vault handle — mag-lock deadbolted shut."`
- **Complete Watertight Case 00 Telemetry Log (Zero Co-Occupancy, Zero Phantom Restore, Zero Pre-11:05 Theft):**
  - **`L-PWR` (Automated Facility Power & Vault Sensor Strip):**
    - `11:05` — `R4 Safe Weight-Plate Ping: PRESENT (420g)` *(proves theft occurred strictly AFTER `11:05` — eliminating Kramer's `11:02` `R3` exit!)*
    - `11:10` — `Breaker B-4 (R4 Power & Card Reader): MANUAL TEST THROW OFF`
    - `11:25` — `Breaker B-4: 15m THERMAL AUTO-RECLOSE RESTORED` *(physically grounded via `T-01` — zero phantom person needed in `R5`!)* | `R4 Door Reed Sensor: SEALED (continuous 11:00–11:30)` | `R4 Safe Weight-Plate: EMPTY (0g)`!
  - **`L-KEY` (Keycard Access Punch-Tape):**
    - `L-KEY-1` (`11:02`): `#01 KRAMER` exits `R3 Archive` → `R2 Corridor`.
    - `L-KEY-2` (`11:04`): `#01 KRAMER` exits `R1 Lobby` → **`STREET` (Off-Site!)** *(Zero `R1` co-occupancy with Sato!)*
    - `L-KEY-3` (`11:06`): `#03 VANCE` enters `R3 Archive` (remains until `11:26`, `L-KEY-7`).
    - `L-KEY-4` (`11:08`): `#04 BRENNER` enters `R2 Corridor` patrol.
    - `L-KEY-5` (`11:09`): `#02 SATO` enters `R5 Switchgear Sub-Basement` *(uniquely alone in `R5` at `11:10` throw!)*.
    - `L-KEY-6` (`11:13`): `#02 SATO` exits `R5` → **`R1 Security Lobby`** *(uniquely ALONE in `R1` from `11:13` to `11:19`, `L-KEY-7b`!)*.
    - `L-KEY-8` (`11:15` — **The Smoking Gun!**): `#04 BRENNER` — `R4 Vault B` — **GRANTED** *(physically impossible while `R4` reader is powered off `11:10–11:25` AND Brenner is continuously on the `R2` wall phone `11:14–11:17`!)*.
- **Minute-by-Minute Player Experience:**
  - **0:00–1:00 (Tactile Noir Entry & Scrub):** Opens straight onto the glowing desk blueprint. Player scrubs `11:00 → 11:30`, watching `Kramer` exit to the street (`11:04`), `R4 Safe` ping `PRESENT` (`11:05`), `R4` snap pitch-black (`11:10`), and `R4 Safe` ping `EMPTY` (`11:25`).
  - **1:00–2:30 (The "I Caught the Lie!" Red-Thread Snap):** Clicking `L-KEY-8 (11:15 Brenner -> Vault B GRANTED)` snaps the timeline to `11:15`—showing `R4` dark & unpowered AND Brenner's phone icon ringing in `R2`! Player clicks **Pin Red-Thread (`R`)** linking `L-KEY-8` ↔ `L-PWR@11:10–11:25` -> heavy mechanical clack stamps **`FACT_01: 11:15 Badge #04 Log Forged on R1 Punch-Tape`**!
  - **2:30–4:00 (Cross-Referencing Accomplice & Entry):** Inspecting the `11:30` Crime Scene Blueprint reveals the `#W3`-unbolted `R3↔R4` vent + `R1` tape splice while `R4` Reed Sensor stayed `SEALED`. Cross-referencing `T-01` (`Sato` checked out `#W3`) + `L-KEY-5/6` (`Sato` uniquely alone in `R5` at `11:10` AND uniquely alone in `R1` at `11:15`!) + `L-KEY-3` + `T-02` (`Vance` alone in `R3` `11:06–11:26` with the `R4` shelf index!) locks all 4 Verdict slots with **≥2 independent clues each**.
  - **4:00–5:00 (Brass Stamp Climax & Anti-Brute-Force Check):** Player clicks-to-assign the 4 Verdict slots (`Thief: E. VANCE`, `Accomplice: M. SATO`, `Entry: R3–R4 Ventilation Shaft`, `Cover-Up: Forged 11:15 Badge #04 Log`) + attaches 1 pinned evidence chip per slot → slams the brass **`STAMP VERDICT`** lever!
    - **Win State (100% Exact):** Heavy red **`CASE CLOSED — INDICTMENT ISSUED`** stamp slams down + 10-second animated noir crime reconstruction replays on the blueprint (`Sato` throws `B-4` → `Vance` unscrews vent & grabs microfilm → `Sato` splices `R1` punch-tape → `B-4` auto-recloses at `11:25`).
    - **Wrong Verdict / Loss State:** Never allows Mad-Libs guessing; surfaces ONE concrete **Contradiction Notice** citing the exact disproving evidence ID (e.g., *"Contradiction: V. KRAMER exited Street Gate at 11:04 (`L-KEY-2`/`T-02`) before Safe Weight Ping PRESENT at 11:05 (`L-PWR`)"*) and consumes 1 of **3 Indictment Stamps** (`0` stamps = **Case Dismissed**, 1-click **"Review Evidence & Retry"**).

#### Phase 3 Scope Boundaries vs. Trimmed 1.0 MVP Scope (`M-03` & `M-05` Sync)
| Scope Bucket | **IN for Phase 3 (5-Min Micro-Prototype)** | **Trimmed Complete 1.0 MVP (Oct 12, 2027 Baseline)** | **Deferred to Post-Launch Update 1.1+** |
| :--- | :--- | :--- | :--- |
| **Cases & Campaign** | 1 complete SAT-verified case (**Case 00: *"The 11:15 Vault Blackout"***, 4 pawns, 5 rooms, 8 logs, 3 telexes, 4 Verdict slots). | **8 tightly crafted interconnected Conspiracy Cases** (`40–60 min` each, `8–11h` complete campaign culminating in **Case 08: The Syndicate Board** tying cross-case evidence from Cases 01–07). | **SAT-Verified Procedural Cold Case Desk** (Update 1.1 free replayability drop so 100% of pre-1.0 human editorial taste goes into unforgettable handcrafted cases!). |
| **Forensic Instruments** | Cutaway Blueprint + `11:30` Inspection Markers, Timeline Scrubber, Punch-Logs, Terse Telexes, Red-Thread Pinning, 4-Slot Verdict Card + Contradiction Validator. | Adds 2-floor blueprint toggle (Cases 4–8) and **Cross-Case Syndicate Pinboard** (linking recurring suspects & forged serial numbers across Cases 01–07). | Wiretap Audio Waveform Scrubber (cut from 1.0 to protect audio/loc scope). |
| **Localization & Text** | `en` + `de_PSEUDO` (`+35%`) + CJK font smoke (`~480` words). | **Hard 1.0 cap `< 6,500` words** (terse logs/telexes; 100% human-edited English); **Wave 1: 6 verified languages** (`EN, ZH-CN, JA, DE, FR, PT-BR` — zero unverified clue translations ever shipped!). | **Wave 2 (Day-30 Update 1.1):** Full 12 verified languages funded by launch revenue. |

- **Late-Campaign Anti-Burnout Architecture (Cases 5–8 Escalation):** Cases 5–8 elevate stakes from single-room thefts into **cross-case Syndicate cover-ups**, letting players open closed dockets from Cases 01–04 to catch recurring fake signatures and expose the Directorate mastermind in Case 08—preventing repetitive isolated-puzzle fatigue (`19.0%` Deduction endgame churn).

### 2.2 Phase 1 Pain-Point Elimination Traceability Matrix (*REDLINE DOCKET*)
*Sources: `data/exports/top_winners_negative_reviews.csv` & `data/exports/pain_point_frequency_by_niche.csv` (Deduction `n=100`: `42.0%` UI/UX, `26.0%` QoL, `20.0%` `<=2h` churn, `0.0%` EA friction).*

| Comparator Game & Exact Review Citation | Exact `votes_up` & Metadata | Verbatim Mined Player Complaint (`top_winners_negative_reviews.csv`) | Engineered Solution in Phase 3 Micro-Prototype | 1.0 Expansion & Headless QA Proof |
| :--- | :--- | :--- | :--- | :--- |
| **The Roottrees are Dead** (`id=233570843` / `id=234491321` / `id=214654548`) | **153 / 29 / 25 votes** (`1.3–15.4h`) | *"Noticed someone's hand was wrong... became clear that some of the artwork in the game is AI-generated. Very disappointing."* | **Zero-Human-Anatomy 1978 Swiss-Print Visuals**: suspects are lathe-turned geometric wooden pawns; zero portraits/hands; **pure-vector SVG Zero-AI-Art Escape Hatch** ready in Phase 4. | All 8 cases + `ASSET_MANIFEST.csv` + 100% human-drawn graphic Main Capsule (`$80/$110` tier). |
| **The Séance of Blake Manor** (`id=234028040` / `id=234112544` / `id=242474454`) | **107 / 73 / 34 votes** (`2–32h`, `deck=1`) | *"a visual novel masquerading as a detective game... no brain power needed... automatically add that to your in-game notebook"* | **Zero Passive VN Trees & Zero Auto-Deduction**: player actively scrubs telemetry and pins Red-Thread contradictions; zero gated dialogue triggers (`id=217097182` 19v). | Players can stamp a Verdict the instant they deduce it across all 8 cases. |
| **The Séance of Blake Manor** (`id=216141774` / `id=214156877`) | **25 / 20 votes** (`14–20h`) | *"waste time with a million loading screens... time mechanic makes players... save scum the crap out of this game"* | **Single-Screen Analog Desk + Free Timeline Scrubbing**: 0 load screens, 0 save-scum action timers; Save-Anywhere preserves pins automatically. | Instant 0ms floor toggle on Cases 4–8; `< 8 KB` atomic saves. |
| **The Rise of the Golden Idol** (`id=228971474` / `id=220918145`) | **17 / 9 votes** (`0.4–10h`) | *"convoluted and poorly written game of Mad Libs, requiring conjecture and word swapping to 'solve'"* | **4-Slot Causal Card + Grounded Contradiction Notices + 3-Stamp Limit**: wrong guesses cite the exact disproving evidence ID (zero blind word-swapping). | Formal CSP solver (`verify_case_solvability.gd`) mathematically proves exact unique solvability for every case. |
| **Duck Detective: The Secret Salami** (`id=227114341` / `id=243249995` / `id=226296015`) | **10 / 9 / 7 votes** (`1.4–1.9h`, `deck=1`) | *"gives you 2+ clues for every piece of info... Here you get more like two thirds of a clue... completed the game in 90 minutes"* | **Hard `>= 2` Independent Corroborating Clues per Verdict Slot** mathematically proven on Case 00 (no single-clue leaps, no disconnected keyword clicking). | 8 full interconnected cases (`8–11h`, 5×–6× *Duck Detective*'s runtime, complete 1.0 launch). |
| **The Rise of the Golden Idol** (`id=222737188`) | **2 votes** (`0.45h`, `deck=1`) | *"pop-up window interface was fiddly... Steam Deck undocked, you spend more time resizing the modals... Having to DRAG the answers"* | **Locked Split-Pane Workbench (Zero Floating Modals) + 1-Click/Tap Assignment**: seamless on Mouse, Steam Deck trackpad, and touchscreen. | Verified at `1280×800` with `>= 14px` MSDF fonts and `+35%` `de_PSEUDO` layout check. |
| **Defilade / Eslabong** (`id=244031786` / `id=238273712`) | **526 / 15 votes** (`2.5–9h`) | *"obvious Claude text everywhere... Ability descriptions are just blatent claudespeak"* | **Terse 1978 Telegraphic Copy (`<= 32` words/telex)** + `check_copy.py` + 100% Human Owner editorial rewrite of all English text. | `< 6,500` words total at 1.0 guarantees 100% human editorial control and clean Wave-1 6-language verified QA. |

### 2.3 Godot 4 2D/Isometric Technical Architecture (*REDLINE DOCKET*)

#### Pure Deterministic Simulation & Formal Constraint Solver (`src/sim/` — Zero SceneTree Dependencies)
- `src/sim/docket_case.gd` (`extends Resource`): Immutable declarative case definition loaded from `data/case_00_blackout.json`:
  - `rooms`, `suspects`, `evidence_items` (typed grounded predicates: `KEYCARD_TRANSIT`, `STREET_EXIT`, `SAFE_WEIGHT_PING`, `POWER_OUTAGE_AUTORECLOSE`, `PHONE_CALL`, `TOOL_CHECKOUT`, `SCENE_INSPECTION_1130`), `contradiction_rules`, `solution_constraints`.
- `src/sim/docket_solver.gd` (`extends RefCounted` — **Formal CSP Solvability Verifier**):
  - Exhaustively evaluates all `4 × 3 × 4 × 4 = 192` candidate assignments `(thief, accomplice, method, coverup)` to prove:
    1. **Strict Uniqueness:** `valid_assignments.size() == 1` (`VANCE`, `SATO`, `R3_VENT`, `FORGED_BADGE04_R1`).
    2. **Zero Co-Occupancy & Physical Grounding:** Verifies `room_occupants(room, t)` returns exact singleton `{SATO}` in `R5` at `11:10` and exact singleton `{SATO}` in `R1` at `11:15`, and `{VANCE}` in `R3` across `11:06–11:26`, while `KRAMER` is `STREET` from `11:04+` and `BRENNER` is `R2` on phone `11:14–11:17`.
    3. **`>= 2` Independent Corroboration:** Every individual Verdict slot is proven by `>= 2` independent evidence IDs (no single-clue leap!).
- `src/sim/docket_sim.gd` (`extends BaseSim`):
  - Mutable state: `current_minute: int` (`0..30`), `pinned_threads: Array[Vector2i]`, `player_hypothetical_pins: Dictionary`, `unlocked_facts: Array[String]`, `verdict_draft: Dictionary`, `verdict_citations: Dictionary`, `stamps_remaining: int` (`3`), `hints_used: int`, `status: String`.
  - `apply_command(cmd)`: `SCRUB_TIME`, `PLACE_HYPO_PAWN`, `PIN_THREAD`, `UNPIN_THREAD`, `SET_VERDICT_SLOT`, `SET_CITATION`, `STAMP_VERDICT`, `REQUEST_HINT`, `UNDO`.

#### Scene Tree Layout (`src/view/main.tscn`)
```text
RedlineDocketMain (Control — anchored 1280×720 / 1280×800 zero-overlap split desk)
├── DeskBackdrop (ColorRect — warm banker's-lamp lit 1978 blueprint drafting table)
├── TopHeaderBar (HBoxContainer — Case #00 Title, Stamps [3/3], Hint Ledger, Save & Quit)
├── MainSplitContainer (HBoxContainer — locked proportions, zero draggable floating modals!)
│   ├── LeftBlueprintPane (Control — 58% width)
│   │   ├── CutawayViewport (SubViewportContainer / Node2D)
│   │   │   ├── BlueprintFloorLayer (TileMapLayer — 2:1 isometric 5-room cutaway)
│   │   │   ├── PowerDarknessLayer (CanvasModulate — R4 blacks out strictly 11:10–11:25)
│   │   │   ├── InspectionMarkers1130 (Node2D — grounded 11:30 crime scene tags: #W3 vent, R1 splice)
│   │   │   └── SuspectPawns (Node2D — confirmed telemetry pawns + dotted player hypothesis pins)
│   │   └── TimelineScrubberBar (HBoxContainer — 11:00..11:30 brass ticks, -1m/+1m step buttons)
│   └── RightInstrumentPane (VBoxContainer — 42% width)
│       ├── InstrumentTabs (TabBar — [1] Punch-Logs | [2] Telexes | [3] Verdict Card)
│       ├── PunchLogList (ScrollContainer — clickable tabular rows + Red-Thread pin toggle)
│       ├── TelexBinder (ScrollContainer — terse <=32w Swiss-print dispatch slips)
│       └── VerdictCardPanel (VBoxContainer — 4 Click-to-Assign slots + Citation chips + Brass Stamp Lever)
├── RedThreadOverlay (Control — _draw() curved crimson Bézier pins with snap tween)
└── ResolutionOverlay (Control — 10s Animated Crime Reconstruction + Case Closed / Dismissed Modal)
```

- **Save-Anywhere JSON Schema:** Atomic save (`< 8 KB`) on every thread pin, verdict edit, or exit preserving `case_id`, `current_minute`, `pinned_threads`, `player_hypothetical_pins`, `unlocked_facts`, `verdict_draft`, `stamps_remaining`, `undo_stack`, and `state_hash`.
- **Performance & Steam Deck Budget:** `<= 22` draw calls, `< 0.2 ms` per command, `<= 110 MB` RAM, locked **120 FPS desktop / 60 FPS Steam Deck** (`< 5W` APU draw). Full D-pad/trackpad/touchscreen tap parity.

### 2.4 Nano Banana 3 Visual Style & Zero-AI-Slop Pipeline (*REDLINE DOCKET*)
- **Art Direction ("1978 Swiss-Print Industrial Forensics Desk"):** Warm desk-lamp chiaroscuro over Massimo Vignelli transit-style Prussian-blue blueprints, aged manila punch-cards, crimson red-thread tension lines, and lathe-turned geometric wooden pawns (Cylinder/Prism/Octagon/Rook — dual-coded color + shape for 100% colorblind safety). **Zero human faces, zero hands.**
- **Locked 18-Color Studio LUT (`assets/palettes/redline_lut.json`):** Blueprint Navy `#1B365D`, Drafting Paper `#F2ECE1`, Aged Manila `#E4D8C1`, Ink Charcoal `#1D1F21`, Redline Vermilion `#C9302C`, Brass Highlight `#C59B38`, Breaker Green `#2E7D5B`, Outage Slate `#4A5568`, Pawn Brass `#B8860B`, Pawn Cobalt `#2B6CB0`, Pawn Crimson `#B83232`, Pawn Slate `#5A6772` (+ 6 neutral shading tones).
- **Phase 3 Asset Budget (14 Assets):** 8 Nano Banana 3 wooden pawn & room-prop sprites processed via `postprocess_sprite.py` (`26.565°` dimetric + LUT + alpha checks) + 6 pure-vector/native Godot desk instruments. **Zero-AI-Art Escape Hatch:** Because Swiss/Bauhaus blueprints and geometric wooden pawns shine in crisp vector art, Phase 4 can seamlessly swap all 8 props to 100% authored vector SVG + procedural shading if playtesters flag any AI texture—eliminating visual AI disclosure completely!
- **Steam AI Disclosure:** Exact Valve Jan 2026 canonical text (`§0.4` Step 7) + 100% human-drawn graphic Swiss-print Main Capsule (`$80/$110` tiers).

### 2.5 Automated Headless QA, Formal Solvability & Balance Suite (*REDLINE DOCKET*)
```bash
godot --headless --path prototypes/p2_redline_docket -s res://tests/run_tests.gd
godot --headless --path prototypes/p2_redline_docket -s res://tests/verify_case_solvability.gd -- --case=case_00_blackout
godot --headless --path prototypes/p2_redline_docket -s res://tests/run_soak.gd -- --fuzz_cmds=2000
```
- **Automated Assertions:**
  1. **Formal Uniqueness & Co-Occupancy Proof (`verify_case_solvability.gd`):** Exhaustively tests all `192` candidate verdicts -> asserts **EXACTLY 1** valid solution (`VANCE`, `SATO`, `R3_VENT`, `FORGED_BADGE04_R1`), verifies singleton occupancy (`SATO` alone in `R5@11:10` and `R1@11:15`; `KRAMER` off-site `11:04+`), and proves `>= 2` independent clues per Verdict slot.
  2. **Anti-Brute-Force Contradiction Proof (`test_wrong_verdicts_cite_evidence`):** Submits all `191` wrong verdicts -> asserts every single wrong verdict returns a concrete disproving `evidence_id` and decrements `stamps_remaining` cleanly to `0` (`LOST`).
  3. **Save/Replay & Fuzz Safety (`run_soak.gd`):** 2,000 fuzzed scrub/pin/unpin/undo/save-reload cycles verify `0` crashes, `0` orphaned threads, and identical SHA-256 replay hashes.

---

## 3. Finalist #3 Specification — *LANTERN CHARTER* (`prototypes/p3_lantern_charter/`)

- **Funnel Rank & Target:** `#2` (`87/100`, `C05`, Phase 3 slot `P3`) · `Turn-Based Strategy` + `Management` + `City Builder` + `Isometric` · Target 1.0 Price: **`$17.99`** (`$16.19` 10% launch)
- **Phase 1 Grounding:** **Turn-Based Strategy + Management** is the **`#1` enriched-sample tag combo (`61.5%` est. ≥10k, `n=13`, `$166.7K` est. med gross)**, paired with **Colony Sim / City Builder** (**`460` exact census releases**, **`8.0%`** tied `#1` unbiased census hit rate, **`$17.49`** highest exact median price, `data/exports/niche_saturation_demand_matrix.csv`). Eliminates Colony Sim's `52.6%` UI/UX, `39.7%` EA friction, and `24.4%` bug/save pain plus Tactics' `37.5%` RNG spikes and `33.8%` endgame repetitiveness (`data/exports/pain_point_frequency_by_niche.csv`).

### 3.1 Five-Minute Playable Micro-Prototype Core Loop (*Ironmarsh Charter: Seasons 1–3*) — `M-06` Multi-Archetype Verified Math
- **Pure Turn-Based Dual-Phase Loop (Zero Real-Time AI Freezes, Zero Idle Waiting, Zero Single-Path Rails):**
  - **Phase A — Fortified Ward Construction (`8×8` Isometric Grid, `Vector2i(0..7, 0..7)`):**
    - Starting State: `40 Crowns`, `6 Timber`, `4 Lantern Oil`, `6 Provisions`, `5 Ward Morale (max 8)`; pre-placed `Charter Keep (3,3)` *(baseline upkeep **`+1 Lantern Oil, +10 Crowns / season`**)* and `South Canal` (3 water tiles buffering Forge Soot).
    - **Charter Supply Exchange (1×/season optional Ward Action):** Spend `10 Crowns` to procure `+2 Timber` OR `+2 Lantern Oil` from Royal River Barges (gives Crown-heavy economies meaningful flexibility while staying tightly bounded!).
    - **5 Tightly Interlocking Buildings (Live Adjacency Halos + Free Undo Before Dispatch):**
      1. `Forge` (`15 Cr, 2 Tim`) → `+2 Gear/season`; `+1 Gear` adj `Barracks`; **`-2 Morale` Soot** if orthog-adj `Apothecary` or `Granary` UNLESS buffered by `Courtyard` or `Canal`.
      2. `Barracks` (`15 Cr, 2 Tim`) → **`+2 Max Squad Grit` (`4 -> 6` Fatigue cap)** + unlocks 2nd Squad; `+1 Gear` adj `Forge`.
      3. `Apothecary` (`12 Cr, 1 Tim`) → `-2 Squad Fatigue/season` + `1 Antidote` (zeroes Marsh Miasma); `+1 Morale` adj `Courtyard`.
      4. `Granary` (`10 Cr, 2 Tim`) → `+4 Provisions/season`; `+2 Provisions` adj `Canal`.
      5. `Courtyard` (`8 Cr, 1 Tim`) → `+1 Morale`, **blocks Forge Soot** on all adjacent tiles, `+1 Morale` adj `Apothecary` or `Keep`.
  - **Phase B — Deterministic Frontier Expedition (Explicit 6-Node Branching Hex Graph):**
    - **Explicit Graph Edges:** `N0 ↔ N1`, `N0 ↔ N2`, `N1 ↔ N3`, `N2 ↔ N4`, `N3 ↔ N5`, `N4 ↔ N5`.
    - **Explicit Hop Cost Rule:** Every edge traversal costs **`1 Oil, 1 Provision`** (`+1 Oil` extra during **Season 2 Marsh Fog** UNLESS `N4: Fog Lantern Shrine` is lit!).
    - **100% Telegraphed Deterministic Nodes:**
      - `N0: Ward Gate` (Start)
      - **Upper Marsh Branch:**
        - `N1: Sunken Causeway` *(Hop `1 Oil, 1 Prov`; Hazard `Miasma = +2 Fatigue` unless `1 Antidote` spent → `0 Fatigue`; Yield **`+3 Timber`**)*
        - `N3: Stranded Timber Barge` *(Hop `1 Oil, 1 Prov`; Req `>= 2 Gear` or `2 Squads`; Hazard `Deep Miasma = +2 Fatigue` unless `1 Antidote` spent; Yield **`+6 Timber, +20 Crowns`**)*
      - **Lower Crag Branch:**
        - `N2: Broken Toll Bridge` *(Hop `1 Oil, 1 Prov` + Choice: pay `12 Crowns` toll OR spend `2 Gear` to reinforce permanently; Yield **`+3 Oil, +2 Prov, +4 Salvaged Bridge Timber`**!)*
        - `N4: Fog Lantern Shrine` *(Hop `1 Oil, 1 Prov`; Yield **`+3 Oil, +1 Morale`**, permanently lifts Season-2 Marsh Fog penalty!)*
      - **Convergence Win Node (`Season 3`):**
        - `N5: Ironmarsh Signal Beacon` *(Hop from `N3` or `N4`: **`1 Oil, 1 Prov`** + Ignition Delivery: **`8 Timber + 3 Oil + 2 Gear`** [total Season-3 Oil = `4 Oil`], Squad `Fatigue < Max Grit` [`4` base / `6` with `Barracks`], `Ward Morale >= 3`!)*
- **Python-Verified Multi-Archetype Balance Proof Table (`M-06`):**

| Strategy Archetype | Season 1 Build & Move | Season 2 Build & Move | Season 3 Pre-N5 State | Outcome vs `N5` (`8 Tim, 4 Oil tot, 2 Gear, 1 Prov, Mor>=3, Fat<Grit`) |
| :--- | :--- | :--- | :--- | :--- |
| **1. Pure `Crag-Forge` (Zero Marsh Visits)** | Build `Forge+Barracks` adj (`+3 Gear`); `N0->N2` reinforce (`2 Gear`) → `+3 Oil, +2 Prov, +4 Tim` | Build `Courtyard` (`+1 Mor`) + Exchange (`10 Cr -> +2 Tim`); `N2->N4` Shrine (`-2 Oil` Fog -> `+3 Oil, +1 Mor`) | `12 Cr`, **`9/8 Tim`**, **`10/4 Oil`**, `6/1 Prov`, `7/2 Gear`, `7/3 Mor`, `Fat 0/6` *(with S3 Exchange `10 Cr->+2 Tim`)* | **WIN (100% deterministic!)** |
| **2. Pure `Marsh-Apothecary` (Zero Crag Visits)** | Build `Apothecary+Forge` across Canal (`0` Soot); `N0->N1` (`-1 Ant -> 0 Fat`) → `+3 Tim` | Build `Courtyard` adj `Apoth` (`+2 Mor`); `N1->N3` (`-2 Oil` Fog, `-1 Ant -> 0 Fat`) → `+6 Tim, +20 Cr` | `55 Cr`, **`11/8 Tim`**, **`4/4 Oil`**, `4/1 Prov`, `6/2 Gear`, `7/3 Mor`, `Fat 0/4` | **WIN (100% deterministic!)** |
| **3. `Barracks-Grit` Marsh Hybrid** | Build `Forge+Barracks` (`Max Grit = 6`, tanks Miasma without Apothecary); `N0->N1` (`Fat 2/6`) | `N1->N3` (`Fat 4/6 < 6`!) + Squad 2 → `N2` Toll Bridge | `30+ Cr`, **`11+/8 Tim`**, **`6+/4 Oil`**, `5+/1 Prov`, `6+/2 Gear`, `5/3 Mor`, `Fat 4/6` | **WIN (100% deterministic!)** |
| **4. Unthinking Random-Action Bot** | Random unbuffered placements (`Forge` next to `Apoth` = `-2 Mor` soot), ignores Miasma/Exchange | Runs out of Oil/Morale or hits `Fatigue 4/4` Exhaustion on `N3` | Tested across **2,000** headless random runs | **WIN RATE = `8.9%` (`< 10%` — Proves Zero Brain-Rot!)** |

- **Tactile Tabletop Diorama Juice & Visual Hook (`M-06` — Elevating Streamer/Capsule Appeal):**
  - **Dynamic Radial Lantern Fog-Carving:** Every squad token and ward building emits warm flickering amber light pools (`CanvasModulate` + additive 2D `PointLight2D` / radial glow mask—zero heavy 3D shaders!) that dramatically carve rolling charcoal-slate marsh fog away as squads advance across the hex frontier.
  - **Combo-Pop & Calamity Audio-Visual Feedback:** Discovering an adjacency synergy (`Forge+Barracks` or `Canal` soot-block) fires crisp spark/ripple particle bursts + ascending hammered-brass chime; lighting `N4 Shrine` or `N5 Signal Beacon` sweeps a warm golden flare ring across the entire screen!
- **Minute-by-Minute Player Experience:**
  - **0:00–1:30 (Season 1 — Spatial Adjacency & Dynamic Light):** Player hovers `Forge` near `Apothecary` (crimson `-2 Morale Soot` smoke preview), shifts it across the `South Canal` beside `Barracks` (emerald `+1 Gear` brass spark chime!), and dispatches Squad 1 into the fog—watching golden lantern light push back the marsh.
  - **1:30–3:00 (Season 2 — Fog Calamity & Strategic Fork):** Storm fog visibly rolls across unlit hexes (`+1 Oil` hop cost previewed since Season 1!). Player commits either to the Oil-rich Lower Crag Shrine + Timber Exchange OR the Timber-rich Upper Marsh Antidote/Grit push (`Ctrl+Z` free placement undo lets them experiment fearlessly).
  - **3:00–5:00 (Season 3 — Royal Beacon Climax):** Squad advances along `N3->N5` or `N4->N5` and clicks **`LIGHT CHARTER BEACON`** → golden beacon flare banishes all fog across Ironmarsh, sealing the Royal Charter with Strategy Archetype Badge, Surplus Score, and 1-click **"Try Alternate Strategy"**.
- **Explicit Win State:** Light `N5: Ironmarsh Signal Beacon` by end of Season 3 with `Ward Morale >= 3`.
- **Explicit Loss State:** `Ward Morale == 0` OR end of Season 3 without Beacon supply/unexhausted squad (transparent shortfall breakdown + 1-click **"Retry Season 3"**).

#### Phase 3 Scope Boundaries vs. Trimmed 1.0 MVP Scope (`M-03` & `M-06` Sync)
| Scope Bucket | **IN for Phase 3 (5-Min Micro-Prototype)** | **Trimmed Complete 1.0 MVP (Oct 12, 2027 Baseline)** | **Deferred to Post-Launch Update 1.1+** |
| :--- | :--- | :--- | :--- |
| **Campaign & Biomes** | Seasons 1–3 of **Ironmarsh** (`8×8` ward grid, 6-node frontier hex graph, 1 seasonal fog shift). | **3 distinct Frontier Biomes** (*Ironmarsh*, *Saltcrag*, *Frostspire*) × **9 ward buildings** × **3 Charter Difficulty Seals** (`12-Season` `60–90 min` runs = **`15–22h`** complete 1.0 replayability). | 4th Biome (*Ashenwood*), endless Charter Leaderboard mode. |
| **Buildings & Expeditions** | 5 ward buildings, `Charter Supply Exchange`, 2 Heraldic Squad tokens, deterministic node costs/hazards. | 9 interlocking ward buildings (`+Watchtower, Cartographer, Timber Mill, Bellfoundry`), 3 Squad Archetypes, Run Charter Decrees, **100% deterministic frontier expedition events** *(separate tactical convoy skirmish minigame CUT from 1.0 to eliminate scope bloat!)*. | Optional tactical event packs (Update 1.1). |
| **Localization & Text** | `en` + `de_PSEUDO` (`+35%`) + CJK font smoke (`~420` words). | **Hard 1.0 cap `< 6,000` words** (parameterized rules + icons); **Wave 1: 6 verified languages** (`EN, ZH-CN, JA, DE, FR, PT-BR`). | **Wave 2 (Day-30 Update 1.1):** Full 12 languages funded by launch revenue. |

- **Late-Campaign Anti-Burnout Architecture (Addressing Tactics' `33.8%` Endgame Repetitiveness):** Each of the 3 Biomes rewrites core spatial rules (*Ironmarsh*: Miasma + Fog Oil pressure; *Saltcrag*: Tidal Bridge tolls + Quarry rockslides; *Frostspire*: Thermal Hearth radius required for every ward tile!) while Charter Seals 2–3 introduce rotating Royal Decrees, guaranteeing fresh spatial puzzles rather than stat-inflated re-runs.

### 3.2 Phase 1 Pain-Point Elimination Traceability Matrix (*LANTERN CHARTER*)
*Sources: `data/exports/top_winners_negative_reviews.csv` & `data/exports/pain_point_frequency_by_niche.csv` (Colony `n=78`: `52.6%` UI/UX, `39.7%` EA, `24.4%` bugs/saves; Tactics `n=80`: `37.5%` RNG/balance, `33.8%` endgame rep).*

| Comparator Game & Exact Review Citation | Exact `votes_up` & Metadata | Verbatim Mined Player Complaint (`top_winners_negative_reviews.csv`) | Engineered Solution in Phase 3 Micro-Prototype | 1.0 Expansion & Headless QA Proof |
| :--- | :--- | :--- | :--- | :--- |
| **Defilade** (`id=243865972`) & **Star Trek: Voyager** (`id=218732350` / `id=218787280`) | **986 / 545 / 275 votes** (`1.3–15h`) | *"no option to save mid-match... Losing hours of progress due to real-life interruptions is not a 'design decision'; it is a technical failure."* | **Instant Mid-Phase Atomic Save & Quit** persisting exact ward grid, undo stack, and frontier dispatch state. | Verified across mid-turn reloads via `test_mid_turn_save_reload`. |
| **Super Fantasy Kingdom** (`id=221359302` / `id=220058295` / `id=223122967`) | **333 / 90 / 18 votes** (`11–15h`, `deck=1`) | *"actually an incremental game at its core... precisely one correct build path"* | **Zero Idle Waiting + 3 Verified Winning Archetypes** (`Crag-Forge`, `Marsh-Apothecary`, `Barracks-Grit`) proven mathematically while Random Bot wins `< 10%` (`8.9%`). | `run_soak.gd` verifies `>= 3` winning archetypes across all 3 biomes & 3 Seals with zero meta-grind walls. |
| **Minami Lane** (`id=222366947` / `id=218146536` / `id=242323772`) | **6 / 6 / 3 votes** (`0.5–6.5h`) | *"too 'light' for a PC game (feels more like a mobile title)... too much waiting around... only 5 missions"* | **Real Adjacency Trade-Offs + Explicit Loss State**: cozy amber lantern visuals hiding razor-sharp Oil/Timber/Morale tension. | 3 Biomes × 3 Seals (`15–22h` complete 1.0 replayability at `$17.99`). |
| **Gladiator Guild Manager** (`id=236639539` / `id=238589621` / `id=227817969`) | **50 / 9 / 13 votes** (`0.3–26.7h`) | *"random units will perpetually stand still... expands wide instead of deep... quietly punishes you for experimenting"* | **100% Pure Turn-Based State Machine (Zero Real-Time Freeze Possible) + Free Build-Phase Undo (`Ctrl+Z`)** rewarding spatial experimentation. | 10,000-command fuzz soak proves 0 frozen states; tight 9-building set goes deep, never wide-bloated. |
| **Keep Driving** (`id=214539172` / `id=237497462` / `id=243036568`) | **59 / 50 / 29 votes** (`3.8–8.5h`) | *"repetitive candy crush tile matching... constantly hitting you with debuffs just to ramp up the difficulty"* | **100% Telegraphed Deterministic Frontier Nodes**: exact hop costs, Miasma counters, and yields previewed upfront (zero RNG debuff ambushes). | Biome spatial rule shifts replace cheap debuff spam across all 12 seasons. |
| **Our Adventurer Guild** (`id=234811386` / `id=215485742` / `id=225961181`) | **15 / 14 / 11 votes** (`15.5–51.4h`) | *"rewarded if you skip combat... grinding out vast mobs... meaningless braindead conversation"* | **Objective-Bound Nodes & Terse Tooltips**: every hop fuels the `N5` Beacon; `< 15 words` per tooltip, zero filler character banter. | `< 6,000` words total at 1.0; zero filler grind fights. |
| **Becastled** (`id=232342440` / `id=233356845`) & **Space Haven** (`id=228160928`) | **45 / 18 / 145 votes** (`2.7–14.6h`) | *"Pathing = bugged Collision = bugged. Building placement = bugged... fights you at every stage with a poor UI"* | **Discrete `Vector2i` Isometric Placement + Exact Live Hover Preview + 1-Click Squad Routing**: zero pathing/collision bugs. | Complete 1.0 launch (NO Early Access trap—eliminating Colony Sim's `39.7%` EA drag). |

### 3.3 Godot 4 2D/Isometric Technical Architecture (*LANTERN CHARTER*)

#### Pure Deterministic Simulation Layer (`src/sim/` — Zero SceneTree Dependencies)
- `src/sim/charter_types.gd`: `enum Phase { WARD_BUILD, EXPEDITION_DISPATCH, SEASON_RESOLVE, WON, LOST }`, `enum BuildingKind { KEEP, CANAL, RUIN, FORGE, BARRACKS, APOTHECARY, GRANARY, COURTYARD }`.
- `src/sim/charter_adjacency.gd` (`extends RefCounted` — Shared Preview & Resolution Engine):
  - `evaluate_ward(grid: Dictionary) -> Dictionary` runs identically for hover ghost previews (`preview_placement(pos, kind)`) AND `COMMIT_WARD_PHASE` — guaranteeing zero tooltip-to-sim desync (eliminating *Terminus: Zombie Survivors* `id=223760686` **33-vote** inconsistent-rules pain!).
- `src/sim/charter_sim.gd` (`extends BaseSim`):
  - State: `season: int` (`1..3`), `phase: Phase`, `resources: Dictionary` (`crowns`, `timber`, `oil`, `provisions`, `gear`, `antidotes`, `morale`), `exchange_used_this_season: bool`, `ward_grid: Dictionary` (`Vector2i -> BuildingKind`), `squads: Array[Dictionary]` (`id`, `node_id`, `fatigue`, `max_grit`, `dispatched_this_season`), `frontier_edges: Dictionary` (`N0:[N1,N2], N1:[N3], N2:[N4], N3:[N5], N4:[N5]`), `shrine_lit: bool`, `beacon_lit: bool`.
  - Supported `SimCommand`s: `PLACE_BUILDING`, `UNDO_BUILD`, `USE_SUPPLY_EXCHANGE` (`10 Cr -> +2 Timber | +2 Oil`, 1×/season), `COMMIT_WARD_PHASE`, `PREVIEW_ROUTE`, `DISPATCH_SQUAD`, `LIGHT_BEACON`, `END_SEASON`.

#### Scene Tree Layout (`src/view/main.tscn`)
```text
LanternCharterMain (Node2D)
├── StageSwitcher (Node2D — seamless 150ms crossfade between Ward Isometric & Frontier Hex Map)
│   ├── WardIsometricView (Node2D)
│   │   ├── WardGroundLayer (TileMapLayer — 8×8 2:1 isometric cobblestone & South Canal)
│   │   ├── WardBuildingSort (Node2D, y_sort_enabled = true — architectural miniature sprites + lantern glow)
│   │   └── AdjacencyHaloLayer (Node2D — _draw() live emerald '+' / crimson '-' / teal 'Buffered' arcs + spark VFX)
│   └── FrontierHexView (Node2D)
│       ├── FogMapLayer (TileMapLayer — storm-slate hexes + additive radial lantern fog-carving mask)
│       ├── FrontierNodePins (Node2D — 6 diegetic brass pins with explicit edge lines & cost/yield badges)
│       └── SquadTokenLayer (Node2D — 2 enamel heraldic tokens with warm lantern light pools)
└── HudLayer (CanvasLayer)
    ├── TopResourceLedger (HBoxContainer — Season 1/3, Crowns, Timber, Oil, Prov, Gear, Antidote, Morale, Forecast)
    ├── PhaseActionTray (HBoxContainer — 5 Build Cards + Supply Exchange + Undo [Ctrl+Z] in Phase A; Squad Dispatch in Phase B)
    ├── DeterministicPreviewCard (PanelContainer — exact before/after resource delta table on hover)
    └── PauseEndModal (Control — Pause/Settings/UI-Scale/Save-Anywhere + Royal Charter Chronicle)
```

- **Save-Anywhere JSON Schema:** Atomic save (`< 10 KB`) on every build, exchange, dispatch, or exit preserving `season`, `phase`, `resources`, `exchange_used_this_season`, `ward_grid`, `squads`, `shrine_lit`, `undo_stack`, `rng_seed`, and `state_hash`.
- **Performance & Steam Deck Budget:** `<= 28` draw calls, `< 0.3 ms` per turn/preview, `<= 125 MB` RAM, locked **120 FPS desktop / 60 FPS Steam Deck** (`1280×800`). Full D-pad/click grid & hex controls.

### 3.4 Nano Banana 3 Visual Style & Zero-AI-Slop Pipeline (*LANTERN CHARTER*)
- **Art Direction ("Warm Lantern-Lit Tabletop Diorama"):** Hand-carved architectural miniatures glowing warm hearth-amber against dramatic dark storm-slate marsh fog, paired with crisp **enamel & brass heraldic squad tokens** (Stag Crest, Lantern Crest). **Zero human faces, zero hands, zero anime portraits** (avoiding both *Roottrees* `153v` AI-anatomy risk and *Our Adventurer Guild* `id=217761859` anime backlash!).
- **Locked 20-Color Studio LUT (`assets/palettes/lantern_lut.json`):** Storm Slate `#1E2630`, Deep Fog `#2D3947`, Cobble Stone `#7B848C`, Canal Teal `#386B78`, Parchment `#EFE5D1`, Lantern Amber `#F2A93B`, Hearth Glow `#FFD37D`, Roof Terracotta `#A64B3A`, Timber Brown `#6E4B32`, Enamel Cobalt `#2E5B88`, Enamel Crimson `#B83B3B`, Moss Emerald `#4D7C55` (+ 8 shadow/highlight steps).
- **Phase 3 Asset Budget (16 Assets):** 10 Nano Banana 3 miniature sprites processed via `postprocess_sprite.py` (`26.565°` dimetric angle-drift + tile-seam + LUT + alpha audits) + 6 pure-vector SVG tokens/icons & additive 2D lantern light pools. **Zero-AI-Art Escape Hatch:** Blender headless orthographic `26.565°` matte wood/clay architectural renders with warm point-light bake if Nano Banana 3 roofs/scales drift or receive `> 1` tester AI flag!
- **Steam AI Disclosure:** Exact Valve Jan 2026 canonical text (`§0.4` Step 7) + 100% human-drawn graphic Main Capsule (`$80/$110` tiers).

### 3.5 Automated Headless QA, Balance & Solvability Suite (*LANTERN CHARTER*)
```bash
godot --headless --path prototypes/p3_lantern_charter -s res://tests/run_tests.gd
godot --headless --path prototypes/p3_lantern_charter -s res://tests/run_soak.gd -- --seeds=100 --bots=crag,marsh,grit,random
godot --headless --path prototypes/p3_lantern_charter -s res://tests/run_fuzz.gd -- --cmds=10000
```
- **Automated Assertions:**
  1. **Adjacency Preview Parity (`test_preview_matches_resolution`):** Asserts `preview_placement()` returns identical integer deltas to `COMMIT_WARD_PHASE` across all `64 tiles × 5 buildings`.
  2. **Multi-Archetype Strategy Diversity & Anti-Brain-Rot Proof (`run_soak.gd`):** Runs 4 deterministic bots across 100 perturbed seeds: asserts **`Crag-Forge` >= 85% win**, **`Marsh-Apothecary` >= 85% win**, **`Barracks-Grit` >= 85% win**, AND **forward-marching `Random Bot` < 10% win** (verified at `8.9%` in pre-spec Python check!).
  3. **Zero-Softlock & Free-Undo Conservation (`run_fuzz.gd`):** 10,000 fuzzed build/exchange/undo/dispatch/save-reload cycles verify `0` negative resources, `0` frozen turns (eliminating *Gladiator Guild Manager* `id=236639539`), and exact SHA-256 hash match across mid-phase save/reload.

---

## 4. Side-by-Side Technical Risk & Scope Comparison Matrix (Phase 3 → Oct 12, 2027 Baseline)

| Engineering Axis | P1: **BRINEWORKS** | P2: **REDLINE DOCKET** | P3: **LANTERN CHARTER** |
| :--- | :--- | :--- | :--- |
| **Phase 3 Core Build Effort** | ~9–11 agent-days *(1-tile snap relocate keeps Phase 3 tight; multi-tile A* deferred to Phase 4)* | **~6–8 agent-days *(lowest technical risk; pure 2D UI + CSP solver)*** | ~8–9 agent-days *(clean discrete grid + 6-node hex graph)* |
| **Phase 3 Visual Asset Count** | 12 Nano Banana 3 tiles/machines + 6 SVGs | **8 Nano Banana 3 pawns/props + 6 SVGs *(lowest art load)*** | 10 Nano Banana 3 miniatures + 6 SVGs |
| **Trimmed 1.0 MVP Scope (Oct 12, 2027)** | **4 Islands** (`12–16h`) + Seeded Par Mode | **8 Interconnected Cases** (`8–11h`, Cold Cases → Update 1.1) | **3 Biomes × 9 Bldgs × 3 Seals** (`15–22h`, no convoy skirmish) |
| **1.0 Word Cap (Wave 1 = 6 Verified Langs)** | **`< 3,500` words *(lowest loc risk)*** | `< 6,500` words *(terse logs/telexes; strict clue-logic native QA)* | `< 6,000` words *(parameterized rules + icons)* |
| **Steam Deck (`1280×800`) Ergonomics** | Good *(click-start / click-end box-select option for trackpad)* | **Excellent** *(split desk + 1-tap click-to-assign)* | **Excellent** *(turn-based D-pad/click grid & hexes)* |
| **AI-Slop Risk Score (`M-07` Honest Rating)** | **Low (Actively Mitigated)** *(dimetric/seam audit + Blender Escape Hatch)* | **Low (Actively Mitigated)** *(copy linter + pure-SVG Escape Hatch)* | **Low (Actively Mitigated)** *(dimetric/seam audit + Blender Escape Hatch)* |

---

## 5. Standardized Human Playtest Evaluation Protocol (Phase 3 Bake-Off — `M-07` Synced)

To eliminate paper-game optimism bias and let real human PC gamers crown our single Phase 4–6 winner cleanly inside the Human Owner's `5–10 hrs/week` time budget (synced 1:1 with `PLAN.md`, `docs/03_gtm_and_budget.md`, and `.github/ISSUE_TEMPLATE/playtest_report.md`):

### 5.1 Recruitment, Dual Execution Mode & Counterbalanced Execution (`n = 5–10` Humans, Weeks 6–7: Feb 1–14, 2027)
- **Target Sample:** Recruit `12–15` leads so **8–10** (hard exit gate `n >= 5`) PC gamers complete all 3 builds (`MY_TASKS.md` Task #2): **50% Core Niche Buyers** (`$15–$25` strategy/automation/deduction regulars) + **50% General PC Indie Gamers** (stress-tests first-3-minute UI opacity; plus `1–2` Steam Deck / `1280×800` runs where available).
- **Dual Execution Mode (Protects Owner's `5–10 hrs/wk` Budget!):**
  - **Mode A — Live 25-Min Discord Screen-Share** *(target `3–5` testers for richest think-aloud nuance)*;
  - **Mode B — Async Self-Recorded Playtest** *(target `3–5` testers using OBS / Steam Game Recording + auto-exported telemetry ZIP — lets Owner review at `1.5×` speed in ~15 min each without calendar scheduling overhead!)*.
- **6-Order Latin-Square Counterbalancing:** Assign testers sequentially across `ABC, ACB, BAC, BCA, CAB, CBA` (`T-01..T-10`) so fatigue never biases Prototype #1 vs. #3.
- **Standardized Session Script (Identical Across Live & Async Modes):**
  1. **Unified 3-Minute Zero-Coaching Silence Rule (`docs/02`, `docs/03`, `playtest_report.md`):** Tester launches cold with ZERO verbal/written hints for the first **3 minutes** per prototype. Any hint requested or `> 90s` stall inside Minutes 0:00–3:00 is logged as a **First-3-Min Stuck Event**.
  2. **Completion Window (`5–8 min` per build):** Tester plays to Win/Loss or 8-min cap. Build automatically writes **`playtest_<proto>_<tester_id>.json`** to the local playtest folder.
  3. **Immediate Post-Build Micro-Survey (`2 min` each):** Tester fills the 5 ratings (`1–5`) in `.github/ISSUE_TEMPLATE/playtest_report.md` BEFORE opening the next build.
  4. **Final Forced-Choice Ranking (`3 min`):** Rank `#1 Winner`, `#2 Runner-Up`, `#3 Cut` and name which ONE they would wishlist today at `$16.99–$19.99`.

### 5.2 Quantitative Scoring Matrix, Go/Kill Gates & Visual Escape Hatch Trigger
| Evaluation Metric | Measurement Source | Hard Phase 3 Winner Gate (`PLAN.md`) | Immediate Kill / Pivot Trigger (`docs/01` & `M-07`) |
| :--- | :--- | :--- | :--- |
| **1. Steam Wishlist Intent (`$16.99–$19.99`)** | Survey Commercial Signal (`"Yes — Definitely"` %) | **>= 70%** positive intent | `< 50%` across all testers -> trigger 10-day pivot/re-test |
| **2. Strategic / Logical Agency (Zero Brain-Rot)** | Survey Q3 (`1–5` scale) | **>= 4.0 / 5.0** mean | `< 3.5 / 5.0` or `> 40%` report shallow/brute-force loop |
| **3. First-3-Min Clarity & UI Readability** | Survey Q1 & Q2 (`1–5`) + Telemetry Stuck Rate | **>= 3.8 / 5.0** mean AND **<= 20%** stuck in first 3 min | `> 40%` stall/confused in first 3 min despite heatmap/scrubber/preview |
| **4. Visual Cohesion & Zero-AI-Art Escape Check** | Survey Q4 (`1–5`) + Open AI-artifact prompt | **>= 3.8 / 5.0** mean AND `<= 1` flagged artifact | **`> 1` tester flags "looks AI-generated / cheap"** -> **AUTOMATICALLY TRIGGERS Zero-AI-Art Escape Hatch in Phase 4 (`§0.4` Step 6)!** |
| **5. Organic Completion & "One More" Hook** | Telemetry Win/Loss % + Survey Q5 (`1–5`) | **>= 60%** finish cleanly inside 8 min; Q5 **>= 3.8 / 5.0** | `> 40%` quit early from boredom or reading fatigue |
| **6. Forced-Choice First-Place Share** | Post-Bake-Off Ranking (`#1=3, #2=1, #3=0`) | Highest weighted rank score | Lowest rank with `0` first-place votes |
| **7. Technical Stability** | Telemetry `playtest_<proto>_<tester_id>.json` | **0 crashes**, **0 softlocks**, `p99 FPS >= 60` | Any reproducible save corruption or softlock |

- **Tie-Breaker & No-Winner Contingency:** Ties within `<= 10%` break on (1) higher unprompted `"Would pay $16.99–$19.99"` Yes %, then (2) lower Oct 12, 2027 scope risk (`§4`). If NO prototype hits `>= 50%` wishlist intent, pause Phase 4 for a single 10-day iteration on the highest-scoring build + 5 fresh testers before Go/Kill.

---

## 6. Iteration 2 Architectural Sync Summary for `@producer` (`M-11`)

All Iteration 2 technical updates ready for `@producer` to sync into `AGENTS.md`, `PLAN.md`, `DECISIONS.md`, and `.github/ISSUE_TEMPLATE/playtest_report.md`:
1. **`AGENTS.md` §5/§6:** Pin `gdtoolkit==4.3.1`, require `.github/workflows/ci.yml` headless CI, add `assets/i18n/copy_allowlist.json` for `check_copy.py`, add `26.565°` dimetric angle-drift + tile-seam continuity checks to `postprocess_sprite.py`, codify the **Zero-AI-Art Escape Hatch** (SVG / Blender orthographic fallback), and codify the **Demo-to-1.0 Regression & Parity Lock** (`tests/run_demo_parity.gd`).
2. **`PLAN.md` & `DECISIONS.md`:** Sync trimmed 1.0 MVP scopes & word caps (`BRINEWORKS`: 4 islands `< 3.5k`w; `REDLINE DOCKET`: 8 cases `< 6.5k`w, Cold Cases → 1.1; `LANTERN CHARTER`: 3 biomes × 9 buildings `< 6k`w), Wave-1 (`6` verified langs) → Wave-2 (`12` langs in D30 Update 1.1), and `Oct 12, 2027` Baseline / `Aug 24` Green Fast-Track launch alignment.
3. **`.github/ISSUE_TEMPLATE/playtest_report.md`:** Sync exact telemetry filename **`playtest_<proto>_<tester_id>.json`**, **3-minute Zero-Coaching Silence Rule**, and `Session Mode: Live Screen-Share | Async Video Recording`.
