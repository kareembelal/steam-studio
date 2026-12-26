# DECISIONS.md — Studio Architecture & Strategy Decision Log (ADR)

> Structured record of all binding commercial, design, technical, and governance decisions for `kareembelal/steam-studio`. Every decision cites exact Phase 1 evidence (`reports/steam_market_report.md`, `data/exports/*.csv`) and strictly separates **EXACT Steam API metrics** from **ESTIMATED Boxleiter metrics** and **INDUSTRY BENCHMARKS / PROJECTIONS**.

---

## ADR-001: Target Market Niches, Red-Ocean Exclusions & Self-Published Reality Check
- **Date:** 2026-12-25 (Updated Iteration 2 per `M-01`, `M-08`, `M-11`)
- **Status:** Accepted
- **Context & Evidence:** Phase 1 analyzed **`6,163`** unbiased non-excluded 2024–2026 Steam indie releases (`data/exports/steam_discovery_census.csv`), **`556`** deeply enriched paid titles (`data/exports/steam_games_enriched.csv`), and **`572`** helpful negative reviews across **`30`** recent winners (`data/exports/top_winners_negative_reviews.csv`).
  - **Data-Hygiene Clarification (CSV vs. Report):** `data/exports/niche_saturation_demand_matrix.csv` aggregates the `556` unique enriched titles via a **`matched_niches` multi-tag rollup** whose `enriched_paid_sample` column sums to **`907`** (whereas `primary_niche` in `steam_games_enriched.csv` partitions the `556` titles cleanly: Deckbuilder `137`, TBT `102`, Deduction `73`, Colony `73`, Systemic `59`, Automation `58`, TactRog `54`). `reports/steam_market_report.md` Table 1A reflects an older rollup whose 10k+ winner medians (`$1.10M / $1.39M / $727.4K`) exceed canonical CSV values (`$459.1K / $677.0K / $337.5K`). All studio decisions cite canonical CSV figures directly.
  - **Unbiased 6,163-Title Census Odds (`data/exports/niche_saturation_demand_matrix.csv`):**
    - **Colony Sim / City Builder:** `460` exact census releases, `37` est. `>=10k` hits (**`8.0%`** unbiased census hit rate — tied #1), exact median price **`$17.49`** (highest), est. sample med gross **`$101.5K`**, Opportunity Index **`21.8`** (#1).
    - **Deduction / Mystery:** `674` exact releases, `54` est. `>=10k` hits (**`8.0%`** unbiased census hit rate — tied #1), exact med price `$10.99`, est. sample med gross **`$90.3K`**, Opportunity Index **`19.9`** (#2), **`0.0%`** Early Access negative review friction (`pain_point_frequency_by_niche.csv`).
    - **Automation / Factory:** **`369`** exact releases (lowest saturation of all 7 niches), `27` est. `>=10k` hits (**`7.3%`** unbiased census hit rate), exact med price `$14.99`, est. sample med gross `$39.6K` (CSV 10k+ winner med `$677.0K`), Opportunity Index **`16.7`** (#3).
    - **Red Oceans Rejected as Standalone Pitches:** **Turn-Based Tactics** (`1,158` releases, **`3.0%`** unbiased census hit rate — lowest, Opportunity Index `1.6`), **Deckbuilder** (`1,047` releases, **`5.3%`** hit rate, `36.0%` veteran churn `>=20h`), and generic **Systemic Strategy** (`1,951` releases, **`4.0%`** hit rate, `33.3%` `<=2h` refund-window churn).
  - **Enriched Sample Tag Combos vs. Self-Published Penalty (`tag_combination_matrix.csv` & `steam_games_enriched.csv`):**
    - High-signal enriched intersections (note: enriched sample survivorship rates are higher than the `7.3%–8.0%` unbiased census rates above!): **Turn-Based Strategy + Management** (`61.5%`, `8/13`, `$166.7K`), **Detective + Mystery/Investigation** (`56.7%`, `17/30`, `$142.2K`), **Investigation + Puzzle** (`55.0%`, `11/20`, `$143.7K`), **Automation + Colony Sim** (`53.8%`, `7/13`, **`$339.5K`** #1 highest, `$21.99` med price).
    - **Honest Self-Published Reality Check (`steam_games_enriched.csv`):** Self-published titles (`n=293` case-insensitive `dev==pub`: `78/293` = **`26.6%`** est. `>=10k`, **`$28.9K`** est. med gross) trail external publisher-backed titles (`n=262` excl. 1 blank-pub row `魔堡乱斗`: `106/262` = **`40.5%`**, **`$62.3K`**; or `106/263` = `40.3%` / `$61.7K` if blank grouped non-matching). Yet strong self-published hits exist in all 3 target lanes (*Space Haven* `~172.9K`, *Duck Detective* `~171.5K`, *The Roottrees are Dead* `~162.9K`, *Defilade* `~118.2K`, *Combolands* `~63.1K`, *Plan B: Terraform* `~61.1K`, *Terminus* `~58.2K`, *Astro Colony* `~43.1K`).
- **Decision:** Focus Phase 2–3 concept selection exclusively on the **Top 3 validated blue-ocean / hybrid gaps** while calibrating GTM wishlists honestly to self-published zero-audience baselines rather than publisher-backed medians.
- **Consequences:** Delivers **2.4×–2.7×** higher unbiased census odds (`7.3%–8.0%` vs `3.0%` TBT) while keeping GTM conversion math brutally honest.

---

## ADR-002: Engine & Architecture Stack — Godot 4.4-stable (`gl_compatibility`, 2D/Isometric) + Headless `Vector2i` Core
- **Date:** 2026-12-25
- **Status:** Accepted (Synced to [`docs/02_top3_prototype_specs.md`](docs/02_top3_prototype_specs.md) §0 & `AGENTS.md` §3–§5)
- **Context & Evidence:**
  - From [`data/exports/sweet_spot_profile.csv`](data/exports/sweet_spot_profile.csv): **Stylized 2.5D / Hybrid** (`64.3%`, `$208.0K`, `n=14`) and **Isometric / 2.5D** (`39.1%`, `$67.2K`, `n=23`) outperform generic 2D/Pixel (`28.3%`, `$35.0K`, `n=198`) while avoiding 3D GPU/thermal blowups (*Town to City*, `id=228137799` & `id=232074315`, 25 votes each).
  - *shapez 2* suffered 19-upvote floating-point coordinate drift (`id=224096746`); *Magicraft* suffered Linux/Proton mouse-release bugs (`id=222475976`).
  - Budget ceiling (`$50–$300` total) precludes engine royalties or 3D character-rigging contractors.
- **Decision:** Standardize on **Godot 4.4-stable** (`gl_compatibility` renderer, native Windows + Linux/Steam Deck builds), pinned **`gdtoolkit==4.3.1`**, GitHub Actions headless CI (`.github/workflows/ci.yml`), and **strict Model-View separation** (`src/sim/` pure `RefCounted` logic with strict **`Vector2i` / `int`** coords & integer tick periods, runnable via `godot --headless`). Reject Unity/Unreal/3D rigging/real-time netcode/action combat.
- **Consequences:** `$0` engine cost, locked 120 FPS desktop / 60 FPS (<8W) Steam Deck performance, zero float-drift corruption, automated headless CI & 100-seed soak testing, atomic Save-Anywhere + Infinite Undo, and **Demo-to-1.0 Parity Lock (`tests/run_demo_parity.gd`)**.

---

## ADR-003: Non-Negotiable "Zero Brain-Rot" Game Design Policy
- **Date:** 2026-12-25
- **Status:** Accepted
- **Context:** Studio founding mandate + commercial alignment with Steam's core premium strategy/deduction audience (which punishes shallow loops like *Super Fantasy Kingdom* [`333` upvotes] and *Minami Lane* in `data/exports/top_winners_negative_reviews.csv`).
- **Decision:** Permanently ban loot boxes, gacha, daily streaks, FOMO timers, pay-to-skip mechanics, and endless mindless idle loops. Require every prototype and 1.0 title to reward active player reasoning/creativity and culminate in a real, satisfying **win state / ending**.
- **Consequences:** Protects durable word-of-mouth, `>= 88%–90%` positive Steam sentiment, and creator appeal.

---

## ADR-004: Nano Banana 3 Pipeline, Dual Anti-AI-Slop Guardrails, Escape Hatch & Valve Jan 2026 Disclosure
- **Date:** 2026-12-25 (Updated Iteration 2 per `M-07`, `M-10`, `M-11`)
- **Status:** Accepted (Synced verbatim across `AGENTS.md` §6, `docs/02` §0.4, `docs/03` §5)
- **Context & Evidence:** Mining all 572 rows of `data/exports/top_winners_negative_reviews.csv` exposed **four** real AI backlash vectors:
  1. **Visual AI-Art Artifacts:** *The Roottrees are Dead* (`id=233570843`, **153 upvotes**; `29` & `25` upvotes `<2h` refunds over broken AI hands).
  2. **Raw LLM Copy ("Claudespeak"):** *Defilade* (`id=244031786`, **526 upvotes**; `267` upvotes) and *Eslabong* (**15–29 upvotes**).
  3. **Unchecked "Vibe-Coded" UI Jitter & Demo Regressions:** *Defilade* (**738** *"demo better than 1.0"*, **452**, **77** upvotes) and *Eslabong* (**11–12** upvotes).
  4. **Concealed AI Usage:** *Eslabong* (**11** & **5** upvotes for omitting disclosure).
- **Decision:** Rate residual AI-slop risk honestly as **`Low (Actively Mitigated)`** and enforce 6 concrete technical/editorial gates:
  1. **Zero Runtime AI:** 100% offline deterministic builds (zero runtime LLM/image APIs).
  2. **Strict Visual Pipeline + Dimetric/Seam Checks:** Hard ban on human hands, faces, portraits, and baked-in text; every Nano Banana 3 tile passes `prototypes/shared/postprocess_sprite.py` (alpha cleanup, fixed 18–24 color LUT, **`26.565°` dimetric angle-drift check**, **tile-seam edge-wrap audit**) and is logged in canonical **`assets/ASSET_MANIFEST.csv`**.
  3. **Zero-AI-Art Escape Hatch:** If Nano Banana 3 fails angle/seam audits after 2 retries OR triggers **`> 1` human tester AI-art complaint in Phase 3**, immediately pivot the promoted Phase 4 winner to **100% pure vector/SVG** (*Redline Docket*) or **Blender headless orthographic matte-shaded renders** (*Brineworks* / *Lantern Charter*) — removing AI visual assets completely from the build and Steam disclosure!
  4. **Anti-Claude-Speak Copy Gate + 100% Human Edit:** Enforce `prototypes/shared/check_copy.py --allowlist <proj>/assets/i18n/copy_allowlist.json` + mandatory Human Owner rewrite of all English UI/store text.
  5. **100% Human-Drawn Graphic Main Capsule (`$200/$300` Tiers):** Commission a **100% human-drawn graphic/emblematic Main Capsule + Vector Title Logo (ZERO AI base)** at `$80/$110` so our #1 storefront image is completely AI-free with zero Valve gray-area contradiction.
  6. **Verbatim Valve Jan 2026 Disclosure:** Publish the exact canonical Pre-Generated disclosure (`AGENTS.md` §6.2 / `docs/02` §0.4 / `docs/03` §5.3).
- **Consequences:** Eliminates both visual and prose AI review-bomb vectors while giving the studio a clean exit to zero AI art if human testers dislike Nano Banana 3 tiles.

---

## ADR-005: Complete 1.0 Launch (`Oct 12` Baseline | `Aug 24` Fast-Track), `$16.99–$19.99` Pricing & Staged `6->12` Localization
- **Date:** 2026-12-25 (Updated Iteration 2 per `M-03`, `M-09`, `M-10`, `M-11`)
- **Status:** Accepted (Synced to `docs/01` §4, `docs/03` §2.3–2.5, §4.3)
- **Context & Evidence:**
  - **Pricing (`sweet_spot_profile.csv`):** Sub-`$10` crashes to `21.0%` (`$7.2K`, `n=210`) vs. `$15.00–$19.99` (`47.6%`, `$115.6K`, `n=126`) and `$20.00–$24.99` (`52.5%`, `$203.9K`, `n=40`).
  - **Localization (`sweet_spot_profile.csv` & `$55` Reality):** `6–10` global/CJK languages already lifts est. med gross **`2.5×`** (`$59.1K`, `n=143`) and `11+` lifts **`3.66×`** (`$87.1K`, `n=198`) vs English-only (`$23.8K`). However, unpaid volunteer localization for `14k–15k` words × `11` languages fails at `>70%` flake rate—whereas trimming 1.0 word budgets (`<3.5k–6.5k` words) and staging `6` verified core langs at 1.0 -> `12` langs in D30 Update 1.1 funded by launch revenue eliminates broken Day-1 translations!
  - **Schedule & Valve Cooldown Reality:** Only 5.5 weeks exist between Post-SNF (`Jun 22`) and `Aug 2` RC submit (severe crunch risk!). **Window B (`Tue, Oct 12, 2027`)** gives a clean 13-week RC runway (`Sep 21` RC submit), absorbs post-Feb-SNF-cancellation crowding, avoids early-Oct Autumn Sale blackout, and clears Valve's 30-day cooldown (`Nov 11`) in time for the **Dec Winter Sale (`-20%` wishlist email!)** inside D0–D90!
- **Decision:**
  1. Ship **Complete 1.0 ONLY (NO Early Access)** with **Window B (`Tue, Oct 12, 2027`) as Operating Baseline** and **Window A (`Tue, Aug 24, 2027`) as Conditional Green Fast-Track ONLY** (`>= 18k` post-SNF WLs + RC ready `Aug 2`).
  2. Price strictly at **`$19.99` (BRINEWORKS) / `$16.99` (REDLINE DOCKET) / `$17.99` (LANTERN CHARTER)** (`-10%` 14-day launch discount, Valve recommended PPP, `-20%` first seasonal sale inside D0–90).
  3. **Staged Verified Localization:** Ship **Wave 1 (`6` verified core langs: `EN, ZH-CN, DE, FR, JA, PT-BR`)** at 1.0 launch (zero unverified languages, especially for *Redline Docket* clues!) -> expand to **Wave 2 (`12` verified langs: `+ES-ES, RU, KO, IT, ZH-TW, PL`)** in **Day-30 Update 1.1** funded directly out of initial launch revenue (`$300–$600` from first `~100–200` paid copies).
- **Consequences:** Eliminates 5.5-week crunch and volunteer-flake risk while still unlocking the 11+ language CJK revenue lift inside our D0–D90 campaign window.

---

## ADR-006: Stage-Gated Human-Leverage Cash Budget Strategy (`$100 Floor` / `$200 Lean` / `$300 Target Max`)
- **Date:** 2026-12-25 (Updated Iteration 2 per `M-10`, `M-11`)
- **Status:** Accepted (Synced to [`docs/03_gtm_and_budget.md`](docs/03_gtm_and_budget.md) §3)
- **Context:** Total available pre-launch cash budget is `$50–$300 USD`. Valve's mandatory **Steam Direct App Fee alone is `$100 USD`** upfront (recouped after `$1,000` AGR = `70–82` copies), making `$50` upfront impossible. Paid ads at `$0.27–$1.50/WL` buy negligible volume on `$100–$200`, while `68%–88%` of Next Fest wishlists come from store browsers who never launch the demo (`[INDUSTRY BENCHMARK]`).
- **Decision:** Enforce **$0 paid ads**, **stage-gated release** (spend ONLY `$100` in Phase 2; unlock remaining `$0/$100/$200` ONLY AFTER humans pick the Phase 3 winner!), and realistic scope per dollar:
  - **Tier A — `$100` Hard Floor:** `$100` Steam Direct fee + `$0` external (Owner vector/in-game capsule composite; Sonniss GDC / Kenney CC0 audio; OBS + DaVinci Resolve trailer).
  - **Tier B — `$200` Lean:** `$100` Steam Direct fee + **`$80`** **100% human-drawn graphic/emblematic Main Capsule + Vector Logo (ZERO AI base)** + **`$20`** commercial DMCA-safe audio bundle.
  - **Tier C — `$300` Target Max *(Recommended)*:** `$100` Steam Direct fee + **`$110`** **100% human-drawn graphic/emblematic Main Capsule + Vector Logo (ZERO AI base)** + **`$35`** DMCA-safe audio/OST bundle + **`$55`** paid native micro-proofreading of `~1,200–1,500` highest-visibility Store Page + Tutorial/HUD Glossary words (`ZH-CN ~$20`, `JA ~$20`, `DE ~$15`), with Day-30 Wave-2 `6->12` lang expansion self-funded from launch revenue.
- **Consequences:** Protects Owner downside (`$0` wasted on killed prototypes), keeps the `$110` capsule brief realistic and 100% AI-free, and brings net long-term cash risk down to `$0 / $100 / $200` after just `70–82` paid copies.

---

## ADR-007: Phase 2 Concept Funnel Selection (10 Concepts -> Top 3 Playable Micro-Prototypes)
- **Date:** 2026-12-25 (Updated Iteration 2 per `M-01`, `M-02`, `M-03`, `M-11`)
- **Status:** Accepted (Synced to [`docs/01_concept_funnel_10.md`](docs/01_concept_funnel_10.md) Iteration 2 & [`docs/02_top3_prototype_specs.md`](docs/02_top3_prototype_specs.md))
- **Context:** Screened **10 distinct original concepts** across all 3 Phase 1 top opportunity lanes (2 per lane), 2 adjacent hybrids, and 2 Red-Ocean stress tests against a recalibrated 100-point rubric incorporating unbiased census vs. self-published benchmarks, dual visual+prose AI-slop safety, and trimmed Oct 12, 2027 MVP scope realism. All 3 finalists advance to 5-minute Godot 4 micro-prototypes so **5–10 human playtesters** pick the single winner.
- **Decision — Top 3 Finalists Promoted to Phase 3 (Prototype Folder IDs `P1/P2/P3` Locked):**
  1. **P1 — `BRINEWORKS`** (`C01`, Rank #1, **92/100**, `prototypes/p1_brineworks/`):
     - **Tags & Price:** `Automation` + `Colony Sim` + `Resource Management` + `Isometric` | **`$19.99`** (`$17.99` launch).
     - **Trimmed 1.0 MVP Scope & Word Cap:** **4 escalating Islands** (`12–16h` complete 1.0 campaign + Seeded Archipelago Par mode; Islands 5–6 & weather storms -> Update 1.1) | **`< 3,500` words**.
     - **Verified P3 Prototype:** 16×16 tidal island with starter `Still+Pan` on `elev=1`, Cycle-6 Dome Tier-2 expansion, `20 Sea-Glass` target forcing BOTH `B` Blueprint & `M` 1-click Drag-Relocate (`1-tile` snap), amphibious floating `Silt Dredger`, and integer `180t->120t` Salt boost.
  2. **P3 — `LANTERN CHARTER`** (`C05`, Rank #2, **87/100**, `prototypes/p3_lantern_charter/`):
     - **Tags & Price:** `Turn-Based Strategy` + `Management` + `City Builder` + `Isometric` | **`$17.99`** (`$16.19` launch).
     - **Trimmed 1.0 MVP Scope & Word Cap:** **3 Frontier Biomes × 9 Ward Buildings × 3 Charter Seals** (`15–22h` complete 1.0; 4th biome -> Update 1.1) | **`< 6,000` words**.
     - **Verified P3 Prototype:** 8×8 lantern-lit ward adjacency + dynamic radial lantern fog-carving & brass-arc combo-pop cascades + 6-node deterministic frontier expedition (`N2` `+4 Salvaged Timber` + 1×/season Supply Exchange) Python-verified for **3 distinct 100%-winning archetypes** (`Crag-Forge`, `Marsh-Apothecary`, `Barracks-Grit` vs `8.9%` random bot).
  3. **P2 — `REDLINE DOCKET`** (`C03`, Rank #3, **86/100**, `prototypes/p2_redline_docket/`):
     - **Tags & Price:** `Detective` + `Mystery` + `Investigation` + `Puzzle` | **`$16.99`** (`$15.29` launch).
     - **Trimmed 1.0 MVP Scope & Word Cap:** **8 handcrafted interconnected Conspiracy Cases** (`8–11h` culminating in Case 08 Syndicate Board; Procedural Cold Case Desk & Wiretap Scrubber deferred to Update 1.1) | **`< 6,500` words** *(100% human-edited)*.
     - **Verified P3 Prototype:** Case 00 (*"11:15 Vault Blackout"*) exhaustively CSP-verified (`1/192` unique valid solution, `11:05` Safe Weight-Plate Ping `420g`, unique `R1` occupancy, `15m` thermal auto-reclose breaker, grounded `11:30` Crime Scene Markers) + 10s animated crime-reconstruction climax.
- **Rejected Concepts (#4 – #10) & Rationale:**
  - *Signal Yard* (`C02`, **79/100**): Beaten in Automation lane by *Brineworks* (`92`); forfeits Colony Sim `$339.5K` hybrid multiplier and living-world visual hook.
  - *Bastion Grid* (`C07`, **75/100**): Tower Defense + Strategy (`33.3%`, `$60.9K` med gross) trails Top 3 against *Thronefall*, *Emberward*, *Nordhold*.
  - *Orbital Hullworks* (`C06`, **72/100**): Disqualified on Oct 2027 Scope Realism (`4/10` — multi-year Early Access crew/hull sim trap).
  - *Herbarium Inquest* (`C04`, **72/100**): Dual AI-backlash risk (`8/15` AI-Studio Fit — magnifying-glass botanical art + mystery prose) vs *Strange Horticulture*.
  - *Satchel Alchemist* (`C08`, **69/100**): Weak non-PvP proof (`$16.6K` med gross on `n=7`) + heavy 120+ item balance burden.
  - *Relic Engine* (`C10`, **63/100**): Red-Ocean Deckbuilder saturation (`1,047` releases, `5.3%` unbiased census) under *Balatro* / *Slay the Spire 2*.
  - *Ashen Phalanx* (`C09`, **55/100**): Worst census odds (`1,158` releases, `3.0%` unbiased census, `11.1%` TBT+Iso) + exposes character-writing gap.
- **Consequences:** All three finalists are mathematically verified, trimmed to realistic Oct 12, 2027 MVPs with `<3.5k–6.5k` word caps, and strictly bounded to 6 weeks of Phase 3 prototyping before real humans pick one winner.

---

## ADR-008: Phase 3 Execution Approval, `$300 Target Max` Tier, Canonical Paths & Binary Export Distribution
- **Date:** 2026-12-26
- **Status:** Accepted (Human Owner approved PR #1 -> merged to `main` at `37c8a75`; Phase 3 active on branch `phase-3-micro-prototypes`)
- **Context:** Following `@critic`'s **93.5 / 100 GATE PASSED** verdict (`docs/04_iteration_scoring_log.md`) and Layer 3 Backlog Sanity PASS (`34` atomic tasks), the Human Owner approved Phase 3 execution, selected our recommended **`$300 Target Max`** cash tier, requested cleaner unprefixed prototype paths, and prioritized frictionless playtest delivery (HTML5/Web for itch.io + native Windows x86_64) without bloating Git history with large binary archives.
- **Decision:**
  1. **Active Budget Tier — `$300 Target Max` (with Post-Playtest Expansion Option):** Lock the `$300 Target Max` pre-launch allocation (`$100` Steam Direct fee now; `$110` 100% human-drawn graphic Main Capsule + `$35` DMCA-safe audio + `$55` native `ZH-CN`/`JA`/`DE` Store+HUD QA gated behind Phase 3 winner selection), while explicitly preserving an **Owner option to expand the Capsule/Trailer budget AFTER human playtesters pick the single winning prototype** in Phase 3.
  2. **Canonical Prototype Directory Paths:** Standardize on **`prototypes/brineworks/`**, **`prototypes/redline_docket/`**, **`prototypes/lantern_charter/`**, and **`prototypes/shared/`** (superseding Phase 2 planning shorthand `p1_brineworks`/`p2_redline_docket`/`p3_lantern_charter`). Local playtest telemetry logs follow `playtest_<proto>_<tester_id>.json` with `<proto>` in `{brineworks, redline_docket, lantern_charter}`.
  3. **Self-Contained Export Sync (`scripts/sync_shared.py`):** Because Godot 4 `.pck` exports only bundle files inside each project's `res://` root, shared core `.gd` and font files under `prototypes/shared/` are synchronized into `prototypes/<proto>/src/shared/` via `scripts/sync_shared.py` (enforced in `.github/workflows/ci.yml` via `--check`). HTML5/Web exports disable Emscripten threads (`threads/emscripten=false`) so itch.io hosting works out of the box without SharedArrayBuffer/COOP/COEP headers.
  4. **GitHub Pre-Release Binary Distribution (`exports/` Gitignored):** Packaged playtest builds (`exports/{brineworks,redline_docket,lantern_charter}-{web,win64}.zip`) are excluded from Git via `.gitignore` and attached to a **GitHub Pre-Release (`phase-3-playtest-v0.1`)** via `gh release create`, keeping repository size lean and well below GitHub limits.
  5. **GitHub Issues as Shared Swarm State:** Track all 34 Phase 3 backlog items live as GitHub Issues mapped in `docs/phase3_github_issues.json`. Engineering/QA/Packaging/Guide tasks (`31` issues) close with CLI verification evidence; human playtest execution & winner gate tasks (`PT-03`, `PT-04`, `PT-05`) stay **OPEN** with label `awaiting-human-playtest`.
- **Consequences:** Clean repo paths, zero-friction browser & Windows testing for 5–10 humans, zero git-bloat binary commits, and crystal-clear GitHub Issue traceability across the entire Phase 3 swarm.

---

## ADR-009: Phase 3 Throwaway Micro-Prototype Scope Cut, Updated Critic Rubric & Mandatory `HANDOFF.md`
- **Date:** 2026-12-26
- **Status:** Accepted (Owner override; supersedes heavier Phase 3 full-suite rules in `ADR-008` and `docs/05_phase3_prototype_backlog.json`)
- **Context:** Builders hit individual model quota right after drafting nearly complete prototypes on disk. Because Phase 3 micro-prototypes are **throwaway tests to validate whether the core loop is fun** with 5–10 human playtesters, burning quota on exhaustive soak/CSP/perf harnesses, Windows desktop exports, or audio/visual polish slows down human validation.
- **Decision:**
  1. **Scope Cut (Keep vs. Defer):**
     - **KEEP:** Playable 5-minute core loop, single-threaded **Web (HTML5)** itch.io-ready export (`exports/<proto>-web.zip`), and basic headless smoke tests (`godot --headless --quit-after 1` + `tests/run_tests.gd`). Preserve existing uncommitted work on disk.
     - **DEFER (Phase 4 / Post-Winner):** Soak, formal CSP, and perf suites (`run_soak.gd`, `verify_case_solvability.gd`, `run_perf_bench.gd`), Windows x86_64 `.exe` exports, and audio/visual polish passes.
  2. **Updated Phase 3 Critic Rubric (`>= 88 / 100` Pass Mark Preserved):**
     - **Playable Core Loop & Clarity (30 pts)** — end-to-end 5-min loop, clear UI/controls, real win/loss state, zero brain-rot.
     - **Smoke Tests & Zero Bugs/Softlocks (25 pts)** — zero parse/runtime errors on headless boot, `tests/run_tests.gd` passes, no softlocks.
     - **Core Hook Feel in First 5 Minutes (20 pts)** — signature mechanic lands cleanly in the opening 5 minutes.
     - **Web (HTML5) Export Readiness (15 pts)** — clean single-threaded HTML5 export (`index.html/js/wasm/pck`) ready for itch.io.
     - **Spec Alignment & Basic Hygiene (10 pts)** — faithful core loop per `docs/02_top3_prototype_specs.md` & clean code/copy hygiene (deferred suites/Windows/audio/visual polish explicitly exempt from deductions).
  3. **Quota-Safe Sequential Swarm Rules:** Only **ONE** worker active at a time; no new agents spawned; do not wake `@producer` or `@architect` unless blocked; models pinned (`brineworks-dev`/`redline-dev`/`lantern-dev` keep current; `architect`/`critic` -> `gemini-4-neon-high`; `producer` -> `gemini-4-hydrogen-high`); order `brineworks-dev` -> `redline-dev` -> `lantern-dev` -> `critic` once -> targeted fixes only; board posts `<5` lines; commit + push after each finished task.
  4. **Mandatory `HANDOFF.md` Rule (Added to `AGENTS.md` §7.3):** Maintain repo-root `HANDOFF.md` (`<60` lines: current state, done, remaining, how to run/test, critic scores, open decisions, next step) and update it in the **same commit** after every finished task.
- **Consequences:** Rapid, low-quota delivery of 3 fun, playtester-ready HTML5 micro-prototypes with zero wasted polish before humans pick the single Phase 4 winner.

