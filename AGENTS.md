# AGENTS.md — Autonomous AI-Assisted Indie Game Studio Governance

> **Repository:** `kareembelal/steam-studio`  
> **Operating Date:** December 25, 2026  
> **Commercial Goal:** Ship a high-agency, zero-"brain-rot" indie PC game targeting **Steam Next Fest (June 2027)** -> **1.0 Launch (Aug–Oct 2027)** -> **10,000+ Steam users within 90 days of launch**, built on a **$50–$300 USD human-leverage budget** and **5–10 hours/week** of Human Owner time.

This document is the binding operating contract for every human contributor and `/swarm` AI agent working in this repository across Phases 2–6.

---

## 1. Non-Negotiable Studio Rules

Every concept, line of code, art asset, store page line, and backlog ticket MUST obey all four rules below. Any deliverable violating a rule is an automatic gate failure.

### Rule 1 — Zero "Brain Rot" Design Mandate
- **Strictly Prohibited:** Loot boxes, gacha mechanics, daily login streaks, FOMO countdown timers, artificial wait-gates, pay-to-skip monetization, manipulative dark-pattern retention loops, and mindless endless idle/clicker loops.
- **Strictly Required:** Every game — and every 5-minute Phase 3 micro-prototype — MUST reward active player thinking (strategy, systemic optimization, or logical deduction) and include an explicit, reachable **win state / real ending** (with optional replayable mastery loops, never infinite hollow grind).

### Rule 2 — Zero-Gaps AI-Studio Execution Fit
- **Approved Stack:** **Godot 4** (2D or Stylized Isometric via `TileMapLayer` + `Control` UI), **GDScript** (statically typed), **Nano Banana 3** (palette-locked, artifact-audited stylized visual pipeline), and **`/swarm`** multi-agent engineering.
- **Hard Technical Exclusions (Immediate Reject):**
  - NO 3D character rigging, skinning, or complex 3D animation pipelines.
  - NO real-time multiplayer netcode, dedicated servers, or frame-sync rollback.
  - NO frame-perfect action combat feel requiring months of bespoke hitbox/animation tuning.
  - NO massive human-authored branching literary novels (100k+ words of prose).

### Rule 3 — Evidence Discipline & Metric Labeling
- Ground all market, pricing, visual, and QoL decisions in Phase 1 ground truth:
  - [`reports/steam_market_report.md`](reports/steam_market_report.md)
  - [`data/exports/niche_saturation_demand_matrix.csv`](data/exports/niche_saturation_demand_matrix.csv)
  - [`data/exports/tag_combination_matrix.csv`](data/exports/tag_combination_matrix.csv)
  - [`data/exports/sweet_spot_profile.csv`](data/exports/sweet_spot_profile.csv)
  - [`data/exports/pain_point_frequency_by_niche.csv`](data/exports/pain_point_frequency_by_niche.csv)
  - [`data/exports/top_15_indie_hits.csv`](data/exports/top_15_indie_hits.csv)
  - [`data/exports/top_winners_negative_reviews.csv`](data/exports/top_winners_negative_reviews.csv)
- **Mandatory Labeling:** Always distinguish **EXACT Steam API metrics** (`total_reviews`, `positive_pct`, `price_usd`, `current_players`, `language_count`) from **ESTIMATED Boxleiter metrics** (`est_units_sold`, `est_gross_revenue_usd`, clearly marked `est.`) and **INDUSTRY BENCHMARKS / PROJECTIONS** (e.g., wishlist conversion curves). Never present an estimate as an exact fact.

### Rule 4 — Zero-AI-Slop & Mandatory Steam AI Disclosure
- Phase 1 negative-review forensics (`reports/steam_market_report.md`, Section 3B) proved that even a 96.7%-positive hit (*The Roottrees are Dead*) suffered a **153-upvote negative review** specifically over visible AI-art artifacts (broken hands).
- AI leverage MUST maximize invisible engineering/systemic rigor (deterministic simulation, automated soak/fuzz testing, formal solvability verification, localization QA) while player-facing art, UI, and typography remain cohesive, crisp, and 100% artifact-free.
- Valve's mandatory **Steam AI-Generated Content Disclosure** MUST be filled out truthfully and proactively (see Section 6).

---

## 2. Studio Roles & File Ownership Matrix

Two agents MUST NEVER edit the same file concurrently. Every `/swarm` run assigns strict file ownership before work begins.

| Role / Agent | Primary Responsibility | Strict File Ownership |
| :--- | :--- | :--- |
| **Human Owner** *(5–10 hrs/wk, $50–$300 budget)* | Final greenlight & taste calls; Steamworks account & `$100` Steam Direct payment; recruiting/running human playtests; public human-face devlogs/Discord; final visual/capsule/AI-artifact sign-off. | Executes `MY_TASKS.md`; merges PRs; approves Phase Gates. |
| **`@producer`** *(Studio Producer & Governance Lead)* | Roadmap, ADR decision log, owner checklists, repo scaffolding, GitHub Issues & Pre-Release management, playtest guides, and **exclusive Git commit/push/PR authority** during swarm sessions. | `AGENTS.md`, `PLAN.md`, `DECISIONS.md`, `MY_TASKS.md`, `README.md`, `PLAYTEST_GUIDE.md`, `docs/PLAYTEST_FEEDBACK_FORM.md`, `docs/phase3_github_issues.json`, `prototypes/.gitkeep`, `game/.gitkeep`, `.github/ISSUE_TEMPLATE/*`, `docs/05_phase3_prototype_backlog.{md,json}`. |
| **`@concept-lead`** *(Game Director)* | Market-grounded ideation, 10->3 concept funnel, core decision loops, progression/win states, narrative framing. | `docs/01_concept_funnel_10.md` (Phase 2); game design docs in `docs/` (Phase 3+). |
| **`@architect`** *(Lead Godot 4 & QA Architect)* | Godot 4 2D/isometric architecture, deterministic sim separation, Nano Banana 3 pipeline guardrails, automated headless QA plans, shared tooling, CI, and multi-platform exports. | `docs/02_top3_prototype_specs.md` (Phase 2); `prototypes/shared/**`, `scripts/{install_godot_ci.sh,sync_shared.py,export_prototypes.sh}`, `.github/workflows/ci.yml`, `.gitignore` (Phase 3+). |
| **`@gtm-lead`** *(Steam GTM & Budget Strategist)* | 10k-user wishlist math, pricing/discounting, Steam tags, $50–$300 tiered budget, playtest recruitment, creator outreach, localization strategy. | `docs/03_gtm_and_budget.md` (Phase 2); store copy & launch checklists (Phase 4–6). |
| **`@critic`** *(Independent Adversarial Auditor)* | Ruthless pre-mortems, Phase 1 fact verification, 100-point rubric scoring, hard Phase Gate enforcement. **NEVER edits authored deliverables.** | `docs/04_iteration_scoring_log.md` (Phase 2); `docs/06_phase3_prototype_scoring_log.md` (Phase 3). |
| **Phase 3+ Build Workers** *(`@brineworks-dev`, `@redline-dev`, `@lantern-dev`)* | Parallel implementation of playable micro-prototypes, procedural/LUT-locked visuals & SFX, automated tests, and export presets. | Strictly isolated to assigned directory (`prototypes/brineworks/**`, `prototypes/redline_docket/**`, `prototypes/lantern_charter/**`, or feature-specific paths in `game/`). |

---

## 3. Repository Structure & Godot 4 Coding Conventions

### 3.1 Directory Layout
```text
.
├── AGENTS.md                        # Studio operating contract (this file)
├── PLAN.md                          # Master 6-phase roadmap (Dec 2026 -> Jan 2028)
├── DECISIONS.md                     # Architectural & studio decision records (ADR-001..008+)
├── MY_TASKS.md                      # Immediate human-only owner checklist
├── PLAYTEST_GUIDE.md                # Blind human playtester onboarding, Latin-square & telemetry guide
├── README.md                        # Repository map & Phase 1–3 quick links
├── .github/
│   ├── ISSUE_TEMPLATE/              # Standardized prototype task & playtest templates
│   └── workflows/ci.yml             # Headless Godot 4.4 + gdtoolkit==4.3.1 automated CI
├── data/exports/                    # READ-ONLY Phase 1 Steam market CSV/JSON ground truth
├── reports/steam_market_report.md   # READ-ONLY Phase 1 final market analysis report
├── scripts/                         # Phase 1 data scripts + Phase 3 CI/sync/export scripts
├── docs/                            # Phase 2–3 strategy, specs, audits, backlog, issues map & feedback form
├── prototypes/                      # Phase 3 isolated 5-minute Godot 4.4 micro-prototypes (ADR-008)
│   ├── shared/                      # Canonical shared BaseSim, SaveManager, Telemetry, fonts & linters
│   ├── brineworks/                  # Finalist #1: BRINEWORKS (Automation + Colony Sim)
│   ├── redline_docket/              # Finalist #2: REDLINE DOCKET (Deduction / Investigation)
│   └── lantern_charter/             # Finalist #3: LANTERN CHARTER (TB Strategy + Management)
├── exports/                         # GITIGNORED build zips -> attached to GitHub Pre-Release
└── game/                            # Phase 4–6 promoted winning title ONLY (clean Godot 4 project)
```

### 3.2 Standard Godot 4 Project Subtree (Each Prototype & `game/`)
```text
<project_root>/
├── project.godot                    # Pinned Godot 4.4-stable (gl_compatibility), 1280x720 canvas_items
├── export_presets.cfg               # Single-threaded HTML5/Web (itch.io) + Windows x86_64 presets
├── data/                            # Static JSON / .tres balance & scenario tables
├── assets/
│   ├── sprites/                     # Palette-locked, postprocess_sprite.py-audited PNGs (never raw AI dumps)
│   ├── palettes/                    # Fixed 18–20 color studio LUT JSON files
│   ├── ui/                          # 9-slice panels, icons, theme.tres
│   ├── audio/                       # CC0 / procedural / audited SFX & BGM (.ogg/.wav)
│   ├── fonts/                       # MSDF Latin + CJK fallback font chain (.ttf/.otf/.tres)
│   ├── i18n/                        # strings.csv, copy_allowlist.json + .translation resources
│   └── ASSET_MANIFEST.csv           # Canonical SHA-256 & provenance ledger
├── src/
│   ├── shared/                      # Auto-synced from prototypes/shared/ via scripts/sync_shared.py
│   ├── sim/                         # PURE deterministic simulation (ZERO SceneTree/Node deps!)
│   ├── view/                        # 2D/Isometric TileMapLayer renderers, VFX, camera, audio
│   └── ui/                          # Control HUD, tooltips, overlays, save/load & menus
└── tests/
    ├── run_tests.gd                 # Headless unit + deterministic replay test entry point
    ├── run_soak.gd                  # Headless multi-seed fuzz/soak/solvability verifier
    └── unit/                        # Individual test suites
```

### 3.3 GDScript Style & Scene Conventions
- **Engine & Renderer Pin:** Pin **Godot 4.4-stable** using the **`gl_compatibility`** renderer (native Windows + Linux exports without Proton overhead on Steam Deck), preventing 3D GPU/thermal meltdowns (*Town to City*, 25-upvote reviews).
- **Static Typing Mandatory:** Enable `untyped_declaration` warnings as errors in `project.godot`. Every variable, parameter, and function MUST declare explicit types (including typed collections `Array[SimEntity]`, `Dictionary` schemas documented in comments, and `-> void` returns).
- **Naming:**
  - `snake_case`: folders, filenames (`.gd`, `.tscn`, `.tres`), variables, functions, signals.
  - `PascalCase`: `class_name`, Scene root & child Node names, custom `Resource` types.
  - `UPPER_SNAKE_CASE`: constants and enum values.
- **Godot 4 Modern APIs Only:**
  - Use `TileMapLayer` (NEVER legacy `TileMap`).
  - Use `@export`, `@onready`, `super()`, and typed `Signal.connect(callable)` (NEVER Godot 3 `export`, `onready`, or string-based `connect("sig", self, "fn")`).
- **Localization-First UI & Staged Global Rollout (Day 1 Rule):**
  - Phase 1 (`data/exports/sweet_spot_profile.csv`) proved **11+ languages incl. CJK** lifts estimated median gross revenue **3.7×** over English-only launches (`$87.1K` vs `$23.8K`, `43.9%` vs `30.4%` est. `>=10k` hit rate).
  - **Staged Verified Rollout (Zero Unverified Volunteer Flake Risk):**
    - **1.0 Launch (Wave 1 — 6 Verified Core Languages):** `en`, `zh_CN`, `ja`, `de`, `fr`, `pt_BR` (paired with trimmed 1.0 word caps `<3.5k–6.5k` words + paid native `ZH-CN`/`JA`/`DE` Store+HUD QA in the `$300` tier).
    - **Day-30 Update 1.1 (Wave 2 — Full 11–12 Languages):** Expand with `+es`, `ru`, `ko`, `it`, `zh_TW`, `pl` funded directly out of initial launch revenue (`~$300–$600` from the first `~100–200` paid sales), capturing the full 11+ language CJK/global lift cleanly inside our D0–D90 window without ever shipping broken translations. *(If `REDLINE DOCKET` wins, every shipped language MUST pass a native clue-integrity audit—never ship an unverified language.)*
  - ALL player-visible strings MUST use `tr("NAMESPACE_KEY")` keys backed by `assets/i18n/strings.csv` (using format placeholders, never word-order-breaking concatenation).
  - Configure an **MSDF (`multichannel_signed_distance_field = true`)** Latin + CJK fallback font chain (`Noto Sans` + `Noto Sans CJK SC/TC/JP/KR`, plus `JetBrains Mono` for data logs) in the root `Theme` from Phase 3.
  - **Mandatory `de_PSEUDO` `+35%` Expansion Check:** Every UI panel MUST use anchored Godot `Control` containers with fixed `custom_minimum_size` and pass an automated `+35%` pseudo-localized string expansion stress test (`de_PSEUDO`) so German/Russian/CJK text never clips or jumps layout.
- **Performance & Steam Deck Readability Budget:**
  - Target locked **120 FPS desktop / 60 FPS (< 8W APU) Steam Deck** (`1280×800`, 16:10 safe layout, user-adjustable UI Scale `85%–140%`, minimum logical font size `>= 14px` at `1280×720`, `<= 40` active draw calls, `<= 2.0 ms` sim tick, `<= 256 MB` RSS, `<= 150 MB` zipped prototype).
  - Zero unskippable intro tutorials (always provide diegetic prompts + explicit **"Skip Tutorial / Hints Off"** toggle).

---

## 4. Deterministic Simulation Separation (Model vs. View)

This is our studio's highest-leverage architectural advantage. Separating simulation logic from presentation eliminates entire classes of bugs, enables save-anywhere QoL, and allows `/swarm` agents to prove game balance headlessly.

1. **Zero Engine-Scene Coupling & Integer Coordinate Law in `src/sim/`:**
   - Scripts under `src/sim/` MUST extend `RefCounted` or `Resource` ONLY (inheriting `prototypes/shared/sim_interface.gd` `BaseSim`).
   - `src/sim/` MUST NEVER reference `Node`, `Node2D`, `Control`, `TileMapLayer`, `Input`, `Time.get_ticks_msec()`, `SceneTree`, or rendering/audio singletons.
   - **Strict Integer Simulation Coordinates:** All simulation positions, grid cells, resource quantities, and rates inside `src/sim/` MUST use **`Vector2i` and `int` (or integer fixed-point milli-units / integer tick periods)** — world-space floats exist ONLY inside `src/view/` projection helpers (eliminating *shapez 2*'s 19-upvote floating-point precision drift).
   - Removing `src/view/` and `src/ui/` completely MUST leave `tests/run_tests.gd` and `tests/run_soak.gd` passing 100%.
2. **Explicit Seeded RNG:**
   - Global `randi()` / `randf()` / `randomize()` calls are **banned** inside `src/sim/`.
   - All randomness flows through an owned `RandomNumberGenerator` instance inside `SimState` whose `seed` and `state` are serialized in save files.
3. **Command Pattern & Discrete Steps:**
   - Every player action constructs a serializable `SimCommand` dictionary/resource passed to `sim.apply_command(cmd) -> SimActionResult`.
   - Time advances ONLY via explicit `sim.step_tick()` (fixed-step automation/colony) or `sim.end_turn()` / `sim.submit_deduction()` (turn/logic games).
   - **Invariant:** `initial_state(seed) + ordered_command_log` MUST reproduce the exact final state hash (`sim.compute_state_hash()`, canonical key-sorted JSON SHA-256) deterministically across Linux, Windows, and Steam Deck.
4. **Mandatory Phase 1 QoL Guarantees (Built Into Core Architecture):**
   - **Save & Exit Anywhere:** `sim.serialize_to_dict()` / `SimState.deserialize(dict)` persisted atomically via `prototypes/shared/save_manager.gd` (write `.tmp` -> round-trip validate -> atomic rename with `.bak`) on window close, Pause -> Save & Quit, and cycle/season/case transitions. Directly eliminates *Defilade*'s 986-upvote negative review over missing mid-match save (`reports/steam_market_report.md`, Section 3A/3B).
   - **Zero-Friction Undo / Refactoring:** Command history supports instant undo (`Ctrl+Z`) and intact district/ward relocation without tearing down entire systems (directly addressing the 46.2% micromanagement/QoL complaints in Automation and 71.2% UI/UX complaints).
   - **Full Transparency Tooltips:** Every formula, throughput rate, constraint, or cost is exposed cleanly on hover/inspect to crush early 2-hour refund-window opacity (20.0%–33.3% of negative reviews in Deduction/Tactics/Systemic Strategy).
   - **Demo-to-1.0 Parity & Regression Lock:** Directly mitigating *Defilade*'s **738-upvote** (`id=243912526`) *"17 hours in the demo... released in a worse state"* failure (`data/exports/top_winners_negative_reviews.csv`), once our Public Demo locks on May 18, 2027, its golden playthrough `command_log`s, SHA-256 final hashes, UI layouts, and frame-time baselines are frozen in `tests/golden_demo_parity/` and enforced on every Phase 6 RC commit via **`godot --headless --path game -s res://tests/run_demo_parity.gd`**. 1.0 updates may ONLY expand content/polish—never regress demo responsiveness, fairness, or UX clarity.

---

## 5. GDScript Tooling, Headless CI & Verification Commands

All Phase 3+ PRs MUST pass the full automated CLI verification suite locally AND inside GitHub Actions CI before human review or merge.

> **Environment & CI Requirement (Dec 25, 2026):** `godot` and `gdtoolkit` are not installed in the Phase 2 market-research container. Task `SH-01` (P0) at the start of Phase 3 (`docs/05_phase3_prototype_backlog.md`) installs pinned **Godot 4.4-stable** (Linux headless binary) and **`gdtoolkit==4.3.1`** (`pip install "gdtoolkit==4.3.1"`) AND commits **`.github/workflows/ci.yml`** running every check below automatically on every push and pull request targeting `main` or `phase-*` branches.

### Required Verification Commands
```bash
# 1. GDScript Formatting Check (pinned gdtoolkit==4.3.1)
gdformat --check prototypes/ game/

# 2. GDScript Static Linting (pinned gdtoolkit==4.3.1)
gdlint prototypes/ game/

# 3. Godot 4.4-stable Headless Project Import & Script Parse Check (zero errors/warnings)
godot --headless --path <project_dir> --quit-after 1

# 4. Headless Unit & Deterministic Replay Test Suite (must exit 0)
godot --headless --path <project_dir> -s res://tests/run_tests.gd

# 5. Headless Soak / Fuzz / Solvability Verification (100+ seeds, 0 crashes/softlocks)
godot --headless --path <project_dir> -s res://tests/run_soak.gd -- --seeds=100 --steps=500

# 6. Phase 5–6 Demo-to-1.0 Regression & Parity Lock (mandatory on game/ post-May 18, 2027)
godot --headless --path game -s res://tests/run_demo_parity.gd

# 7. Localization Key, de_PSEUDO (+35% expansion) & CJK Glyph Coverage Audit
python3 prototypes/shared/check_i18n.py <project_dir>

# 8. Anti-Claude-Speak Copy & Tooltip Conciseness Linter (with per-project allowlist)
python3 prototypes/shared/check_copy.py <project_dir> --allowlist <project_dir>/assets/i18n/copy_allowlist.json

# 9. Sprite Post-Processing, Dimetric Angle-Drift, Tile-Seam, LUT & Asset Manifest Audit
python3 prototypes/shared/postprocess_sprite.py --verify <project_dir>

# 10. Self-Contained Shared Sync Parity Check (ensures res://src/shared matches prototypes/shared)
python3 scripts/sync_shared.py --check
```

---

## 6. Nano Banana 3 Art Pipeline, Anti-AI-Slop, Escape Hatch & Steam AI Disclosure Policy

### 6.1 Anti-AI-Slop Production Rules (Visual + Copy + UI)
Phase 1 negative-review forensics (`data/exports/top_winners_negative_reviews.csv`) exposed **two** fatal AI-slop backlash vectors: visible AI-art errors (*The Roottrees are Dead*, **153 upvotes**) AND obvious raw LLM prose / "vibe-coded" UI (*Defilade*, **526 upvotes**; *Eslabong*, **15–29 upvotes**). Both are blocked by hard pipeline gates (AI-slop risk is treated realistically as **Low — Actively Mitigated**, never assumed "Zero"):

1. **Hard Subject Restriction:** NEVER ship AI-generated human hands, faces, intricate character portraits, or images containing baked-in text. All Top 3 prototypes use purely architectural miniatures, industrial props, geometric wooden pawns, and enamel heraldic tokens.
2. **Mandatory Automated Sprite Post-Processing (`prototypes/shared/postprocess_sprite.py`):** Every raw Nano Banana 3 output MUST pass through `postprocess_sprite.py` before entering `assets/sprites/`:
   - Alpha-matte halo cleanup (`alpha < 24 -> 0`, `alpha > 235 -> 255`).
   - Locked 18–24 color Studio `.json` LUT quantization (eliminates mismatched AI saturation).
   - Strict texel-density normalization (`64×64`, `128×96`, or `128×128`), **2:1 dimetric angle-drift silhouette overlay verification** (`26.565°` iso grid template check, rejecting `> 2 px` base deviation), and **tile-seam edge-wrap continuity audit** (`mean_edge_delta <= 12`) on ground/water tiles.
   - Top-left 45° orthographic lighting consistency audit.
3. **100% Native Godot UI & Typography:** All text, numbers, labels, stamps, punch-logs, and UI borders MUST be rendered natively in Godot 4 (`Label`, `RichTextLabel`, `StyleBoxFlat`, SVG icons) — NEVER rasterized by an image generator.
4. **Anti-Claude-Speak Copy Gate (`prototypes/shared/check_copy.py`) + Domain Allowlist:** Blocks LLM clichés (*"delve"*, *"tapestry"*, *"testament"*, *"as it really looks"*), enforces concise 2-line mechanical tooltips (`<= 18` words/button), respects a per-project **`assets/i18n/copy_allowlist.json`** (preventing false positives on authentic domain terms like *Bittern*, *Reclose*, *Telex*, *Charter*), and requires a 100% Human Owner editorial pass on all English copy before external playtests/Next Fest.
5. **Canonical Asset Provenance Manifest (`assets/ASSET_MANIFEST.csv`):** Single studio-wide provenance filename across all docs and scripts (`asset_path, source_type, license_or_model, palette_lut, postprocess_sha256, human_reviewer, audit_status`).
6. **Human Visual Sign-Off Gate:** No sprite, tile, icon, or store capsule enters `game/` or Steamworks without passing `postprocess_sprite.py --verify` AND explicit Human Owner visual inspection.
7. **Zero-AI-Art Escape Hatch (Mandatory Contingency):** If Nano Banana 3 isometric tiles fail `postprocess_sprite.py` angle/seam audits after 2 regeneration attempts OR trigger **`> 1` human playtester AI-slop complaint** during Phase 3, immediately trigger the **Escape Hatch** upon Phase 4 promotion: replace all in-game sprites for the winning title with **100% deterministic pure vector/SVG** (*Redline Docket*) or **Blender headless Python orthographic matte-shaded geometric renders** (*Brineworks* / *Lantern Charter*, locked mathematically to `26.565°` dimetric / `0.000°` drift)—eliminating AI-generated visual art entirely from the build and Steam disclosure!

### 6.2 Mandatory Steam AI-Generated Content Disclosure Policy (Valve Jan 2026 Rules)
- **Zero Live-Generated AI at Runtime:** Our games NEVER invoke external LLMs, image generators, or live AI APIs during gameplay. Every shipped title runs 100% offline and deterministically (zero runtime API costs, zero moderation/hallucination liability).
- **Mandatory Pre-Generated Disclosure:** Per Valve's updated January 2026 Steamworks Content Survey, code-efficiency tools are distinct from player-consumed content, while ANY shipped player-facing art/texture/localization drafted with AI assistance (even if human-edited) MUST be disclosed honestly under **"Pre-Generated"**. Our canonical disclosure (synced verbatim across `AGENTS.md`, `docs/02_top3_prototype_specs.md` §0.4, and `docs/03_gtm_and_budget.md` §5.3, audited against `assets/ASSET_MANIFEST.csv`):
  > **AI Generated Content Disclosure**  
  > *This game was designed, directed, and playtested by a human indie developer using AI tools strictly as pre-production workflow accelerators:*  
  > - **Storefront & Capsule Art (`$200/$300` Tiers):** *Our Steam Store Main Capsule and title logo are 100% human-drawn graphic art (zero generative AI).*  
  > - **In-Game Visual Assets:** *[If Nano Banana 3 pipeline retained:] Selected static architectural/environmental base textures were initially drafted with AI image tools, then manually curated, palette-locked, edited, and inspected for visual coherence. Zero AI-generated human faces or portraits appear in the game. [If Zero-AI-Art Escape Hatch triggered in Phase 4: Remove this bullet completely—100% procedural vector/orthographic human-directed art!]*  
  > - **Text & Localization:** *All game design, English UI copy, and case/tutorial text were written and edited by the human director. Non-English localization drafts used AI-assisted translation verified against a strict term glossary and reviewed by native human proofreaders.*  
  > - **Audio & Runtime:** *All SFX and music are commercially licensed human/CC0 audio packs. The game contains **zero** live/runtime AI generation and runs 100% offline.*
- **100% Human-Drawn Graphic Main Capsule (`$200/$300` Tiers):** In our `$200 Lean` (`$80`) and `$300 Target Max` (`$110`) budget tiers (`docs/03_gtm_and_budget.md` §3.2), the Steam Main Capsule and Title Logo are commissioned as **100% human-drawn graphic/emblematic/geometric key art (ZERO AI base)** so our #1 storefront impression has zero AI involvement and zero Valve gray-area contradiction. (Only in the `$100 Floor` tier would an Owner-composited Nano Banana 3 capsule be disclosed transparently.)

---

## 7. Git, Branching, PR & Quality Gate Policy

### 7.1 Branching & Commits
- `main`: Protected milestone baseline (Phase 1 `00e17bb` -> Phase 2 PR #1 merged `37c8a75`). Never force-push or commit directly to `main`.
- Phase & feature branches:
  - `phase-2-concept-funnel` *(merged via PR #1)*
  - `phase-3-micro-prototypes` *(active — `prototypes/{shared,brineworks,redline_docket,lantern_charter}`)*
  - `phase-4-vertical-slice`, `phase-5-next-fest-demo`, `phase-6-launch`
- **Commit Format:** Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`).
- **Git Lock Rule During `/swarm`:** Only `@producer` executes `git add`, `git commit`, `git push`, `gh issue`, `gh release`, and `gh pr create` unless a different single git-shepherd is explicitly designated.
- **Never Commit:** `.godot/` import caches, `exports/` binary ZIPs (distribute via GitHub Pre-Release `gh release`), SQLite `.db` files, raw unoptimized source art dumps (`> 2 MB`), OS junk (`.DS_Store`), or credentials/tokens.

### 7.2 Mandatory Pre-Merge & Phase Exit Quality Gates
No PR or Phase Gate may pass unless ALL items below are green:
1. **Governance & Evidence Check:** Every number cites its source file and exact-vs-estimate status; Zero Brain-Rot & Zero-Gaps rules satisfied.
2. **Independent Adversarial Audit (`@critic`):** Phase 2 gate >= **85%** per category / **90/100** total (`93.5/100` PASSED); Phase 3 gate **ALL 3 prototypes >= 88/100** (`docs/06_phase3_prototype_scoring_log.md`) under the active rubric (`ADR-009`: playable core loop + Web HTML5 export + basic smoke tests; soak/CSP/perf/Windows/audio/visual polish deferred to Phase 4).
3. **Automated Technical Suite & CI (Phase 3+):** Run headless boot (`godot --headless --path <project_dir> --quit-after 1`) and basic smoke tests (`tests/run_tests.gd`). Full CI gates (`run_soak.gd`, `verify_case_solvability.gd`, `run_perf_bench.gd`, `run_demo_parity.gd`, Windows export, full audio/visual polish) are enforced on the winning title from Phase 4 onward (`ADR-009`).
4. **Asset & Disclosure Compliance (Phase 3+):** `assets/ASSET_MANIFEST.csv` complete; zero unaudited AI assets; Steam AI disclosure language aligned verbatim with `AGENTS.md` §6.2.
5. **Human Owner Sign-Off:** Final greenlight recorded in `DECISIONS.md` and corresponding task checked off in `MY_TASKS.md`.

### 7.3 Mandatory `HANDOFF.md` Rule (Every Finished Task)
- Maintain **`HANDOFF.md`** in the repository root and update it **in the same commit** after every finished task (commit + push after each finished task).
- **Hard Length Cap:** Keep `HANDOFF.md` strictly **under 60 lines** containing:
  1. Current state (branch, HEAD, active phase)
  2. Done
  3. Remaining
  4. How to run and test
  5. Critic scores
  6. Open decisions
  7. Next step

