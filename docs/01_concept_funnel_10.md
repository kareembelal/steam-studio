# Layer 1 Concept Funnel (10 → 3): Evidence-Driven Indie Game Selection

**Document Owner:** Game Director (`@concept-lead`)  
**Date:** December 25, 2026 *(Revision v2 — Iteration 2 Post-Pre-Mortem Sync addressing `M-01`, `M-02`, `M-03` from `docs/04_iteration_scoring_log.md`)*  
**Commercial Target:** **10,000+ paid Steam buyers within 90 days of launch** *(demo players tracked separately)*  
**Target Calendar:** Phase 3 Micro-Prototypes (Jan–Feb 2027) → Steam Coming Soon (**Mar 26–Apr 4, 2027**, post-Spring-Sale, pre-Apr-25 SNF cutoff) → Demo Launch (**May 18, 2027**) → Steam Next Fest (**Jun 14–21, 2027**) → **Baseline 1.0 Launch: Window B (`Tue, Oct 12, 2027`)** *(with **Window A: `Tue, Aug 24, 2027`** strictly as Green Fast-Track Option if post-SNF WLs ≥ 18k and 1.0 content lock is green)*.  
**Hard Constraints:** `$50–$300 USD` total human-leverage budget *(includes mandatory `$100` Steam Direct App Fee)* · `5–10 hrs/week` owner time · Godot 4.4-stable (`gl_compatibility`, 2D/Isometric) + Nano Banana 3 (palette-locked, dimetric-verified art pipeline with **Zero-AI-Art Escape Hatch** + **100% human-drawn graphic Main Capsule** in `$200/$300` tiers) + `/swarm` autonomous engineering & headless QA.

> **Iteration 2 Changelog (`M-01`, `M-02`, `M-03`):**
> - **`M-01`:** Corrected CSV rollup disclosure (`niche_saturation_demand_matrix.csv` sums to `907` via `matched_niches` multi-tag membership over `556` unique enriched titles; flagged stale >2× inflated 10k+ winner medians in `reports/steam_market_report.md` Table 1A); added explicit **Unbiased Census (`7.3%–8.0%`) vs. Enriched Sample (`53.8%–61.5%`)** & **Self-Published (`26.6%`, `$28.9K`) vs. Publisher-Backed (`40.3%`, `$61.7K`)** reality table + verified self-published comparables.
> - **`M-02`:** Integrated **both** late-2026 mined AI-backlash vectors (*Roottrees* `153v` visual artifacts AND *Defilade* `526v/452v/267v/77v` + *Eslabong* `29v/15v/12v/11v` raw LLM "Claudespeak" / vibe-coded UI) plus *Defilade*'s `738v` Demo-to-1.0 Parity Lock; replaced "Zero AI-slop risk" with **`Low (Actively Mitigated)`** and recalibrated AI-Studio Fit scores honestly.
> - **`M-03`:** Trimmed all three 1.0 MVP scopes & hard word-count caps to ship cleanly by `Oct 12, 2027` with **Wave 1 (`6` verified launch languages) → Wave 2 (`11–12` languages in Day-30 Update 1.1 funded by launch revenue)**: `BRINEWORKS` (**4 islands**, `<3,500` words), `REDLINE DOCKET` (**8 handcrafted cases**, `<6,500` words, Cold Cases & Wiretap deferred to 1.1), `LANTERN CHARTER` (**3 biomes × 9 buildings × 3 Seals**, `<6,000` words, upgraded dynamic lantern-light fog-carving & combo-pop visual hook).

---

## Non-Negotiable Studio Filter Rules

Every concept in this funnel was screened against three hard studio laws before entering scoring:

1. **Strict "No Brain Rot" Mandate:** Zero loot boxes, gacha mechanics, daily login streaks, FOMO countdown timers, pay-to-skip friction, or mindless endless idle/clicker loops. Every concept rewards deliberate planning, systems engineering, or logical deduction and culminates in an **explicit, finite 1.0 campaign ending / win state** (with optional structured replayability, never infinite treadmill padding).
2. **Zero-Gaps AI-Studio Execution Fit & Dual Anti-AI-Slop Mandate:** Built natively in **Godot 4.4-stable (`gl_compatibility`, 2D / Stylized Isometric `TileMapLayer` & Control UI)** with deterministic integer-grid simulation layers runnable headless, enforcing **TWO** strict anti-AI-slop guardrails derived directly from Phase 1 negative reviews:
   - **Visual Guardrail (Mitigating *The Roottrees are Dead* `id=233570843`, 153 votes):** Zero realistic human faces or hands; strict dimetric-angle & tile-seam checks (`postprocess_sprite.py`), **100% human-drawn graphic/emblematic Steam Main Capsule** in `$200/$300` tiers, truthful Valve Jan 2026 Pre-Generated AI disclosure (`assets/ASSET_MANIFEST.csv`), and a pre-defined **Zero-AI-Art Escape Hatch** (pure SVG/vector or Blender orthographic matte-shaded geometric sprites in Phase 4 if Phase 3 art triggers tester backlash). Risk is classified honestly as **`Low (Actively Mitigated)`**, never "Zero."
   - **Prose & UI Guardrail (Mitigating *Defilade* `id=244031786` 526 votes / `id=243868945` 452 votes & *Eslabong* `29v/15v/12v/11v`):** Hard 1.0 word-count caps (`<3,500` to `<6,500` words), mandatory automated Anti-Claude-Speak linting (`check_copy.py`), **100% Human Owner line-editing of all player-facing English copy**, disciplined minimal UI layouts (zero "vibe-coded button soup"), and **Demo-to-1.0 Parity Lock** (mitigating *Defilade* `id=243912526`, **738 votes**).
   - Concepts requiring 3D character rigging, real-time multiplayer netcode, frame-perfect action combat feel, or massive prose novels (>15k words) are disqualified or heavily penalized.
3. **Evidence Discipline & Metric Hygiene:** Every market benchmark cites exact Phase 1 files (`reports/steam_market_report.md`, `data/exports/*.csv`) and strictly separates **EXACT Steam API metrics** (`census_2024_2026_releases`, `price_usd`, `total_reviews`, `positive_pct`, `current_players`, `language_count`, review `votes_up`) from **EST. Boxleiter estimates** (`est_units_sold`, `est_gross_revenue_usd`, `census_10k_unit_hits`, `census_pct_crossing_10k`).

> **Data-Hygiene & Rollup Reconciliation Note (`M-01`):**
> 1. `data/exports/niche_saturation_demand_matrix.csv` sums to **`907`** across `enriched_paid_sample` (`86+73+78+156+135+226+153`) because it aggregates by **`matched_niches` multi-tag membership** over the **`556`** unique enriched paid titles in `data/exports/steam_games_enriched.csv` (where mutually exclusive `primary_niche` counts sum exactly to `556`: Deckbuilder `137`, Turn-Based Tactics `102`, Deduction/Mystery `73`, Colony Sim/City Builder `73`, Systemic Strategy `59`, Automation/Factory `58`, Tactical Roguelike/Roguelite `54`).
> 2. `reports/steam_market_report.md` Table 1A reflects an older stale report rollup whose 10k+ winner medians (`$1.10M` Colony / `$1.39M` Automation / `$727.4K` Deduction) are **>2× higher** than canonical `niche_saturation_demand_matrix.csv` figures (`$459.1K` / `$677.0K` / `$337.5K`). **Canonical CSV numbers are used as ground truth throughout this document.** Both files agree identically on all unbiased 36-month census saturation counts (`6,163` non-excluded releases), census 10k+ hit rates (`8.0%`, `8.0%`, `7.3%`, `3.0%`, `5.3%`), exact median prices, sample median gross revenues, and Opportunity Index scores.

---

## 1. Phase 1 Quantitative Grounding Summary

### Table 1.1 — Unbiased 2024–2026 Niche Saturation vs. Demand Matrix
*Canonical source: `data/exports/niche_saturation_demand_matrix.csv` (`6,163` non-excluded Steam indie releases, Jan 2024–Dec 2026; `enriched_paid_sample` = `907` `matched_niches` multi-tag appearances across `556` unique titles in `data/exports/steam_games_enriched.csv`).*

| Primary Niche | **EXACT** Census Releases (Saturation) | **EST.** Census ≥10k Hits | **EST.** Census % ≥10k *(True Unbiased Odds)* | **EXACT** Med Price (USD) | **EXACT** Med Reviews *(CSV Matched)* | **EXACT** Med Pos % *(CSV Matched)* | **EST.** Med Gross Rev *(Sample)* | **EST.** Med Gross Rev *(10k+ Winners, Canonical CSV)* | Opportunity Index | Funnel Verdict |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Colony Sim / City Builder** | **460** *(2nd Lowest)* | 37 | **8.0%** *(Tied #1)* | **$17.49** *(Highest)* | 254.5 | 82.1% | **$101.5K** *(Highest)* | **$459.1K** *(stale rpt: $1.10M)* | **21.8** *(#1)* | **PRIMARY TARGET** |
| **Deduction / Mystery** | **674** *(Moderate)* | 54 | **8.0%** *(Tied #1)* | $10.99 | **390.0** | **94.1%** *(Highest)* | **$90.3K** *(#2)* | **$337.5K** *(stale rpt: $727.4K)* | **19.9** *(#2)* | **PRIMARY TARGET** |
| **Automation / Factory** | **369** *(Lowest)* | 27 | **7.3%** *(#3)* | $14.99 | 155.0 | 85.5% | $39.6K | **$677.0K** *(#1; stale rpt: $1.39M)* | **16.7** *(#3)* | **PRIMARY TARGET** |
| **Tactical Roguelike/Roguelite** | 439 | 23 | 5.2% | $12.99 | 44.0 | 86.7% | $12.0K *(Lowest)* | $273.6K | 9.8 | Secondary / Hybrid Only |
| **Deckbuilder** | **1,047** *(Crowded)* | 55 | 5.3% | $13.99 | 146.5 | 89.7% | $37.8K | $354.5K | 8.4 | **AVOID (Red Ocean)** |
| **Turn-Based Tactics** | **1,158** *(Crowded)* | 35 | **3.0%** *(Lowest)* | $14.99 | 78.0 | 88.8% | $22.1K | $302.5K | **1.6** | **AVOID (Red Ocean)** |
| **Systemic Strategy** | **1,951** *(Most Crowded)* | 78 | 4.0% | $14.99 | 138.0 | 89.1% | $45.2K | $382.9K | **1.0** | **AVOID Standalone** |

### Table 1.2A — High-Signal Cross-Tag Intersections vs. Saturated Tag Traps
*Source: `data/exports/tag_combination_matrix.csv` (curated 556-game enriched paid sample — **NOT** cold-launch census odds; see Table 1.2B for survivorship & publisher reality check).*

| Steam Tag Combination | Sample (`n`) | **EST.** ≥10k Hits | **EST.** Sample % ≥10k *(Enriched)* | **EXACT** Med Price | **EXACT** Med Pos % *(CSV)* | **EST.** Med Gross Rev | Phase 1 Benchmarks (**EST.** Units; `[SP]`=Self-Pub, `[PB]`=Publisher-Backed) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Turn-Based Strategy + Management** | 13 | 8 | **61.5%** *(#1)* | $14.99 | 82.9% | **$166.7K** | *Our Adventurer Guild* `[SP]` (~62.7K), *Gladiator Guild Manager* `[PB]` (~58.1K), *Nordhold* `[PB]` (~48.1K) |
| **Detective + Mystery / Investigation** | 30 | 17 | **56.7%** *(#2)* | $13.49 | **95.2%** | **$142.2K** | *Duck Detective* `[SP]` (~171.5K), *The Roottrees are Dead* `[SP]` (~162.9K), *Séance of Blake Manor* `[PB: Raw Fury]` (~104.5K) |
| **Investigation + Puzzle** | 20 | 11 | **55.0%** *(#3)* | $12.49 | **94.9%** | **$143.7K** | *Blue Prince* `[PB: Raw Fury]` (~453.1K), *Duck Detective* `[SP]` (~171.5K), *The Roottrees are Dead* `[SP]` (~162.9K) |
| **Automation + Colony Sim / City Builder** | 13 | 7 | **53.8%** *(#4)* | **$21.99** | 81.4% | **$339.5K** *(#1)* | *Plan B: Terraform* `[SP]` (~61.1K), *The Crust* `[PB]` (~57.3K), *Astro Colony* `[SP]` (~43.1K) |
| **Colony Sim + Strategy** | 28 | 13 | **46.4%** | $19.99 | 81.1% | $116.6K | *Foundation* `[SP]` (~315.4K), *Space Haven* `[SP]` (~172.9K), *Becastled* `[PB]` (~96.4K) |
| **Automation + Resource Management** | 23 | 10 | **43.5%** | $19.99 | 81.5% | $123.4K | *Satisfactory* `[SP]` (~3.98M), *Plan B: Terraform* `[SP]` (~61.1K), *The Crust* `[PB]` (~57.3K) |
| **Inventory Management + Roguelike/Strategy** | 7 | 3 | 42.9% | $14.99 | 81.5% | $16.6K | *Backpack Battles* `[PB]` (~172.7K), *Yes, Your Grace 2* `[SP]` (~20.3K), *Wireworks* `[SP]` (~13.5K) |
| **Tower Defense + Roguelike/Strategy** | 39 | 13 | 33.3% | $12.99 | 84.6% | $60.9K | *Thronefall* `[SP]` (~375.9K), *Becastled* `[PB]` (~96.4K), *Emberward* `[SP]` (~84.1K) |
| **Deckbuilding + Card Battler** *(Red Ocean)* | 55 | 18 | 32.7% | $14.99 | 89.1% | $42.9K | *Balatro* `[PB: Playstack]` (~3.55M), *9 Kings* `[PB: Hooded Horse]` (~336.9K) |
| **Roguelike Deckbuilder + TB Tactics** *(Red Ocean)* | 13 | 4 | 30.8% | $14.99 | 91.2% | $53.2K | *Monster Train 2* `[PB: Big Fan]` (~145.7K), *Die in the Dungeon* `[PB]` (~60.7K) |
| **Turn-Based Tactics + Strategy RPG** *(Red Ocean)* | 27 | 8 | 29.6% | $17.99 | 89.7% | $64.7K | *Tactical Breach Wizards* `[SP]` (~355.3K), *Our Adventurer Guild* `[SP]` (~62.7K) |
| **Turn-Based Tactics + Isometric/2D** *(Trap)* | 9 | 1 | **11.1%** | $13.99 | 82.7% | $53.2K | *Tactical Breach Wizards* `[SP]` (~355.3K outlier; #2 is ~8.3K) |

### Table 1.2B — Enriched-Sample Survivorship & Self-Published Reality Check (`M-01`)
*Source: Direct audit of all `556` rows in `data/exports/steam_games_enriched.csv` vs. the `6,163`-title unbiased census (`niche_saturation_demand_matrix.csv`).*

| Cohort / Segment | Sample (`n`) | **EST.** ≥10k Hits | **EST.** % ≥10k | **EST.** Med Gross Rev | Strategic Reality for Our `$300` Self-Published Studio |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Unbiased Census — Target 3 Niches** *(All Launches)* | `369–674` / niche | `27–54` / niche | **`7.3% – 8.0%`** | N/A *(census)* | **True cold-launch baseline odds.** Still **2.4×–2.7×** stronger than Turn-Based Tactics (`3.0%`) and Deckbuilders (`5.3%`), which is why niche choice matters—NOT a 60% guarantee! |
| **Enriched Cohort — Self-Published** *(`dev==pub` CI)* | **`293`** *(+1 empty = `294`)* | `78` | **`26.6%`** *(26.5% w/ empty)* | **`$28.9K`** *($28.2K w/ empty)* | **Our true peer tier.** Enriched tag-combo rates (`53.8%–61.5%`, `n=13–30`) reflect curated high-signal games heavily lifted by publishers. Reaching 10k paid buyers self-published requires elite demo conversion, sharp visual hooks, and disciplined execution. |
| **Enriched Cohort — Publisher-Backed** *(External Pub)* | **`263`** *(`262` excl. empty)* | `106` | **`40.3%`** *(40.5% excl. empty)* | **`$61.7K`** *($62.3K excl. empty)* | **1.5× hit-rate & 2.1× revenue advantage** (Hooded Horse, Raw Fury, Playstack, Kepler Ghost). Never benchmark our `$300` wishlist curve against publisher-backed breakouts without discounting for zero-audience reach! |

*Note on exact `n=556` partition: `292` exact `dev==pub` matches + `1` case-insensitive match (`CLOUD DWELLERS`: `XinZhi`/`Xinzhi`) = `293` self-published; `262` distinct external publishers + `1` empty publisher (`魔堡乱斗`, 0 reviews) = `263` (`293 + 263 = 556`).*

**Verified Self-Published Anchor Benchmarks (`steam_games_enriched.csv`, proving 10k–170k+ units IS achievable without an external publisher):**
- **Automation / Colony Self-Pub:** *Space Haven* (`Bugbyte Ltd.`, `$24.99`, `6,264` exact rev, `84.85%` pos, `~172.9K` est., `13` langs), *Plan B: Terraform* (`Gaddy Games`, `$15.99`, `2,010` rev, `91.19%` pos, `~61.1K` est., `16` langs), *Astro Colony* (`Terad Games`, `$19.99`, `1,435` rev, `80.70%` pos, `~43.1K` est., `13` langs).
- **Deduction Self-Pub:** *The Roottrees are Dead* (`Evil Trout Inc.`, `$19.99`, `5,358` rev, `96.70%` pos, `~162.9K` est., `8` langs), *Duck Detective: The Secret Salami* (`Happy Broccoli Games`, `$9.99`, `4,912` rev, `94.91%` pos, `~171.5K` est., `4` langs).
- **Strategy / Management / Builder Self-Pub:** *Defilade* (`RBGames`, `$19.00`, `3,941` rev, `80.79%` pos, `~118.2K` est., `2` langs), *Combolands: Roguelike Citybuilder* (`Crux Games`, `$9.99`, `2,110` rev, `96.73%` pos, `~63.1K` est.), *Our Adventurer Guild* (`GreenGuy`, `$14.99`, `1,885` rev, `95.38%` pos, `~62.7K` est., `5` langs), *Terminus: Zombie Survivors* (`Longplay Studios`, `$19.99`, `1,749` rev, `94.57%` pos, `~58.2K` est., `13` langs).

### Table 1.3 — Commercial Sweet-Spot & Dual AI-Backlash / Pain-Point Guardrails (`M-02`, `M-03`)
*Sources: `data/exports/sweet_spot_profile.csv`, `data/exports/pain_point_frequency_by_niche.csv`, `data/exports/top_winners_negative_reviews.csv` (`572` helpful negative reviews across `30` hits).*

| Structural Lever | Exact Phase 1 Data Signal (`recommendation_id` verified) | Mandatory Design Implication for This Funnel |
| :--- | :--- | :--- |
| **Price Band (`sweet_spot_profile.csv`)** | `$3.00–$9.99` (`n=210`): **21.0%** est. ≥10k, **$7.2K** est. med gross. `$15.00–$19.99` (`n=126`): **47.6%** est. ≥10k, **$115.6K** est. med gross. `$20.00–$24.99` (`n=40`): **52.5%**, **$203.9K**. | **Never price below `$14.99`.** Target **`$16.99–$19.99`** with `-10%` launch / `-20%` seasonal sale cadence so perceived depth matches Steam strategy buyers. |
| **Visual Style (`sweet_spot_profile.csv`)** | **Stylized 2.5D / Hybrid** (`n=14`): **64.3%** est. ≥10k, **$208.0K** est. med gross. **Isometric / 2.5D** (`n=23`): **39.1%**, **$67.2K**. Generic **2D/Pixel** (`n=198`): **28.3%**, `$35.0K`. **3D** (`n=75`): 46.7% but hit by GPU/FPS backlash (*Town to City* `id=228137799` & `232074315`, 25v each). | Ship **high-craft Stylized Isometric 2.5D or Tactile Diegetic 2D** in Godot 4 (`gl_compatibility`, locked 120fps on Steam Deck) — zero 3D thermal meltdowns, zero generic low-effort pixel slop. |
| **Staged Localization (`sweet_spot_profile.csv` + `M-03`)** | **11+ languages incl. CJK** (`n=198`): **43.9%** est. ≥10k, **$87.1K** est. med gross — **3.7×** English-only (`n=79`, **$23.8K**). *Reality check:* `$55` cannot pay native QA on 15k words × 11 langs. | Enforce **hard 1.0 word caps (`<3.5k–6.5k` words)** and stage rollout cleanly: **Wave 1 at 1.0 = 6 Verified Core Languages (`EN, ZH-CN, JA, DE, FR, PT-BR`)** → **Wave 2 = 11–12 Languages in Day-30 Update 1.1 funded by initial launch revenue** (zero broken CJK clues, zero volunteer-flake fantasy!). |
| **Dual AI-Backlash Forensics (`M-02`)** | **Vector A (Visual):** *The Roottrees are Dead* (`id=233570843`, **153v** broken AI hand). **Vector B (Prose/Vibe-UI):** *Defilade* (`id=244031786`, **526v** *"obvious Claude text everywhere"*; `id=243868945`, **452v** *"over-reliance on AI"*; `id=243963467`, **267v**; `id=243866631`, **77v** *"vibe coded mess"*) & *Eslabong* (`id=239995330` **29v**, `id=238273712` **15v**, `id=240711315` **12v**, `id=243500096` **11v** undisclosed AI, `id=243888302` **11v**). | Zero human faces/hands + `postprocess_sprite.py` dimetric-angle/seam check + **100% human-drawn graphic Main Capsule** (`$200/$300`) + **Zero-AI-Art Escape Hatch** + `check_copy.py` Anti-Claude-Speak linter + **100% human owner edit of `<3.5k–6.5k` words** + truthful Valve Jan 2026 disclosure. |
| **Demo-to-1.0 Parity Lock (`M-02`)** | *Defilade* (`id=243912526`, **738v** — #3 most-upvoted negative review in entire dataset: *"17 hours in the demo... released in a worse state"*). | Lock core mechanics/feel validated in the May 2027 Next Fest Demo; 1.0 adds strictly additive content/polish verified against automated demo-parity tests. |
| **Automation Pain Points (`pain_point_frequency_by_niche.csv`)** | **71.2%** UI/UX, **46.2%** QoL, **31.2%** veteran burnout (`≥20h`), **53.8%** EA friction. *Plan B: Terraform* unmovable train stations (`id=214272452`, **52v**); *Sandustry* straight-line recipes & tiny map (`id=233610154` **45v**, `id=233648713` **62v**); *shapez 2* zero stakes & locked blueprints (`id=233337631` **42v**, `id=216026266` **10v**). | Engineer **Minute-1 Blueprints, 1-click District Drag-Relocate, Infinite Undo, Throughput Heatmaps**, coupled closed-loop byproducts, and escalating island chemistry twists across 4 islands. |
| **Deduction Pain Points (`pain_point_frequency_by_niche.csv`)** | **42.0%** UI/UX, **26.0%** QoL, **20.0%** `≤2h` refund churn, **0.0%** EA friction. *Séance of Blake Manor* "VN masquerading as detective game" (`id=234028040`, **107v**); *Rise of the Golden Idol* convoluted Mad-Libs (`id=228971474`, **17v**); *Duck Detective* 2h length / single-clue hunting (`id=227114341` **10v**, `id=243249995` **9v**). | Ship **complete 1.0 (8 interconnected handcrafted cases, 8–11h, zero EA)**, active instrument cross-referencing, formal **SAT-solver uniqueness proofs** (`≥2` clues/step), and tactile 1978 thriller stakes (never sterile logic homework). |
| **Colony / Strategy-Mgmt Pain Points (`pain_point_frequency_by_niche.csv`)** | Colony: **52.6%** UI/UX, **39.7%** EA pace, **24.4%** bugs/saves. Systemic: **33.3%** `≤2h` refund churn. *Defilade* no mid-match save (`id=243865972`, **986v**); *Space Haven* cube-ship / identity sprawl (`id=225549165` **675v**, `id=235801083` **331v**); *Super Fantasy Kingdom* shallow incremental (`id=221359302`, **333v**); *Keep Driving* repetitive icon match (`id=214539172`, **59v**); *Gladiator Guild* unit-freeze (`id=236639539`, **50v**); *Minami Lane* 3h mobile feel (`id=222366947`, **6v**). | Ship **complete 1.0 deterministic turn-based simulation** (zero real-time pathfinding freezes), **Save-Anywhere**, verified multi-strategy build diversity, and tactile visual diorama juice. |

---

## 2. Ten Distinct, Original Game Concepts (Comparative Funnel Portfolio)

These 10 concepts span **all three Phase 1 top opportunity lanes (2 competing original concepts per top lane)**, **2 adjacent high-interest hybrids**, and **2 Red-Ocean stress-test benchmarks**. Every concept complies with **No Brain Rot** before entering scoring.

---

### Concept C01 — *BRINEWORKS* *(Working Title — Phase 3 Slot `P1`)*
- **Elevator Pitch:** An isometric 2D tidal-archipelago automation and mini-colony logistics game where every industrial machine outputs both a vital colony resource and a volatile byproduct—forcing closed-loop engineering and live 1-click district relocation before the Cycle-30 Great Surge.
- **Target Steam Tag Combo:** `Automation` + `Colony Sim` + `Resource Management` + `Isometric` *(Automation + Colony Sim: 53.8% enriched sample ≥10k, **$339.5K** est. med gross, `$21.99` med price; Automation unbiased census: 369 releases, 7.3% ≥10k)*.
- **Target Price Band:** **`$19.99` USD** *(`$17.99` `-10%` launch week; squarely inside `$15–$24.99` 47.6%–52.5% sweet spot)*.
- **Core Player Decision Loop:**
  1. **Harvest & Couple:** Route sea-brine, clay silt, and geothermal steam through compact isometric canal barges and brass pipelines where every process splits into coupled outputs (*Desalination Still* → Fresh Water for Colony Domes + Heavy Brine; *Evaporator Pan* → Culinary Salt for integer-tick Dome throughput boost + Caustic Bittern; *Masonry Kiln* → fuses Bittern + Silt into Floodwall Sea-Glass—or unconsumed Bittern corrodes nearby soil).
  2. **Sustain & Expand:** Supply living Colony Domes (water, salt rations, heat) to boost engineering efficiency and fund Sea-Citadel tiers.
  3. **Live Refactor Under Tidal Pressure:** As predictable Spring Tides flood fertile `elev=1` shoals, use **Minute-1 Blueprints (`B`)** and **1-Click Box-Select District Drag-Relocate (`M`)** (preserving internal pipes/buffers intact, with amphibious floating `Silt Dredger` pontoons preventing tidal deadlocks) to adapt live without manual demolition tedium.
- **Explicit Win State & Trimmed 1.0 Scope (`M-03`):** Complete a **4-Island Escalating 1.0 Campaign** (`12–16 hours` complete 1.0, each island introducing a distinct coupled chemistry twist to beat `31.2%` `>=20h` veteran burnout: *Island 1 Tidal Shoals → Island 2 Geothermal Steam Condensers → Island 3 Caustic Bittern Reclamation → Island 4 Dual-Tide Sea-Citadel & Cycle-30 Great Surge*), plus deterministic **Seeded Archipelago Par Contracts** for optional optimization replayability. *(Islands 5–6 & dynamic weather storms cleanly deferred to post-launch Update 1.1.)*
- **Concrete Differentiation from Phase 1 Comparables:**
  - Fixes *Plan B: Terraform* (`[SP]`, `~61.1K` est., `id=214272452` **52v** unmovable stations) via intact **District Drag-Relocate + Infinite Undo** from Minute 1.
  - Fixes *Sandustry* (`[PB: Hooded Horse]`, `~111.5K` est., `id=233610154` **45v** linear recipes / `id=233648713` **62v** grind) via mandatory **branching closed-loop byproducts** with zero useless waste piles.
  - Fixes *shapez 2* (`[PB]`, `~249.6K` est., `id=233337631` **42v** zero stakes / `id=216026266` **10v** 4h-locked blueprints) via **living dome stakes + Minute-1 blueprints**.
  - Fixes *Town to City* (`id=228137799` **25v** 3D lag) via **120fps 2D isometric rendering**.
- **Zero-Gaps AI-Studio Check (`M-02`, `M-03`):** **PASS — AI-Slop Risk: `Low (Actively Mitigated)`.** Strict integer-tick `Vector2i` GDScript simulation enables deterministic headless soak/mass-conservation tests; terracotta/brass/teal architectural tiles + animated barges & lantern pips contain **zero human faces/hands** and pass `postprocess_sprite.py` 2:1 dimetric silhouette & seam verification (with SVG/Blender-ortho **Zero-AI-Art Escape Hatch** ready); **hard 1.0 word cap `< 3,500` words** makes 100% Human Owner copy editing (`check_copy.py`, zero Claudespeak) and **Wave-1 6-language verified launch → Wave-2 12-language Day-30 Update 1.1** effortlessly achievable on `$300`.

---

### Concept C02 — *SIGNAL YARD* *(Working Title)*
- **Elevator Pitch:** A crisp 2D schematic freight-rail automation and shunting-yard game where you wire compact track loops, automated yard switches, and programmable relay signals to deliver tightly scheduled regional industrial contracts without gridlock.
- **Target Steam Tag Combo:** `Automation` + `Resource Management` + `Trains` + `Puzzle` *(Automation + Resource Management: 43.5% enriched ≥10k, `$123.4K` est. med gross, `$19.99` med price)*.
- **Target Price Band:** **`$16.99` USD**.
- **Core Player Decision Loop:** Lay directional sidings, cargo loaders, and conditional relay sensors on constrained 2D valley maps → dispatch multi-commodity freight consists → debug throughput bottlenecks and signal deadlocks via deterministic replay → hit per-minute timetable contracts.
- **Explicit Win State & Ending:** Clear **24 Regional Freight Timetables** culminating in the Trans-Continental Express Charter (~14–18h complete 1.0).
- **Concrete Differentiation from Phase 1 Comparables:** Fixes *Plan B: Terraform*'s rigid track refactoring with instant drag-move stations and deadlock previews.
- **Zero-Gaps AI-Studio Check:** **PASS — AI-Slop Risk: `Low`.** Pure 2D schematic vector visuals (`<3,000` words) need zero character art; discrete-event engine tests cleanly headless. *Weakness:* Forfeits Colony Sim hybrid revenue (`$123.4K` vs `$339.5K`) and lacks living-world visual charm in Steam Next Fest browsing.

---

### Concept C03 — *REDLINE DOCKET* *(Working Title — Phase 3 Slot `P2`)*
- **Elevator Pitch:** A 1978 analog-forensics deduction thriller where you dismantle an 8-case industrial sabotage conspiracy on one tactile desk—cross-referencing isometric room-state blueprints, punch-card access logs, terse telexes, and a timeline scrubber with mathematically proven zero moon-logic.
- **Target Steam Tag Combo:** `Detective` + `Mystery` + `Investigation` + `Puzzle` *(Detective + Mystery/Investigation: 56.7% enriched ≥10k, `$142.2K` est. med gross, 95.2% med pos; Deduction unbiased census: 674 releases, 8.0% ≥10k, 0.0% EA negativity)*.
- **Target Price Band:** **`$16.99` USD** *(`$15.29` `-10%` launch week; mirrors self-pub *Roottrees* `$19.99` while avoiding sub-$10 trap)*.
- **Core Player Decision Loop:**
  1. **Inspect 4 Grounded 1978 Instruments:** Open each case dossier on one tactile desk: (a) **Isometric Architectural Cutaway Blueprint** marked with static post-incident Crime Scene Inspection findings + movable wooden suspect pawns, (b) **Timestamped Keycard / Switchboard Punch-Log**, (c) **Terse Redacted Telex & Facility Spec Slips**, and (d) **15-Minute Timeline Scrubber** (animating strictly logged door/power/wire events + player-placed hypothetical pawn movements—zero omniscient magic sensors!).
  2. **Pin Red-Thread Contradictions:** Snap physical red thread between two conflicting logs/facts to unlock corroborated deductions—preventing brute-force Mad-Libs clicking.
  3. **Stamp the Causal Verdict & Trigger Reconstruction:** Lock the 4–5 slot Causal Verdict Card (Culprit, Accomplice, Method, Time Window) with a heavy brass **CASE CLOSED** stamp, triggering a **10-second animated timeline crime-reconstruction climax** showing exactly how the sabotage unfolded (turning logic into visceral noir payoff—never sterile Einstein-riddle homework!).
- **Explicit Win State & Trimmed 1.0 Scope (`M-03`):** Solve **8 Interconnected Handcrafted Campaign Cases** (`8–11 hours` complete 1.0, each 45–75 min with distinct industrial settings: Vault, Drydock, Switchboard Exchange, Rail Depot, Isotope Lab, Assay Office, Embassy Telex Room) culminating in **Case 08: The Syndicate Board**, where cross-case evidence from Cases 01–07 exposes the Directorate conspiracy for a true narrative climax. *(Procedural Cold Case Desk & Wiretap Audio Waveform Scrubber cleanly deferred to Update 1.1 so 100% of human editorial craft & blind playtesting goes into 8 unforgettable handcrafted cases!)*
- **Concrete Differentiation from Phase 1 Comparables:**
  - Mitigates *The Roottrees are Dead* (`[SP]`, `~162.9K` est., `id=233570843` **153v** AI-hand backlash) via **1978 Bauhaus/Swiss-print architectural blueprints & wooden suspect pawns** (zero human faces/hands).
  - Mitigates *Defilade* (`[SP]`, `id=244031786` **526v** Claudespeak) via **hard `< 6,500`-word total script**, terse tabular/telegraphic formatting, automated `check_copy.py` linting, and **100% Human Owner line-editing** of every case clue.
  - Fixes *The Séance of Blake Manor* (`[PB: Raw Fury]`, `~104.5K` est., `id=234028040` **107v** "VN masquerading as detective game") via zero passive VN dialogue trees and 100% active spatial/temporal cross-referencing.
  - Fixes *The Rise of the Golden Idol* (`[PB: Playstack]`, `~86.2K` est., `id=228971474` **17v** Mad-Libs moon-logic) & *Duck Detective* (`[SP]`, `~171.5K` est., `id=227114341` **10v** single-clue/2h length) via a **Godot 4 headless CSP/SAT uniqueness verifier** enforcing **≥2 independent corroborating clues per deduction** across an 8–11h complete 1.0 campaign.
- **Zero-Gaps AI-Studio Check (`M-02`, `M-03`):** **PASS — AI-Slop Risk: `Low (Actively Mitigated)`.** Pure 2D UI + lightweight isometric cutaway eliminates physics/pathfinding/FPS risks; formal CSP/SAT solver guarantees zero logic holes; **hard 1.0 cap `< 6,500` words** (down from 15k) makes 100% human line-editing AND **Wave-1 6-language verified localization** (`EN, ZH-CN, JA, DE, FR, PT-BR` with paid native clue-logic audit on `ZH-CN/JA/DE` → Wave-2 12 langs in Day-30 Update 1.1) safe against clue-mistranslation bugs. *(Score honestly docked to `13/15` on AI-Studio Fit to reflect deduction players' heightened prose & translation scrutiny.)*

---

### Concept C04 — *HERBARIUM INQUEST* *(Working Title)*
- **Elevator Pitch:** A cozy 2D Victorian apothecary-mystery game where you inspect illustrated botanical specimens under a magnifying lens, match morphological leaf/spore traits to an index, and deduce who poisoned noble households across 10 courtroom inquests.
- **Target Steam Tag Combo:** `Investigation` + `Puzzle` + `Detective` + `Cozy` *(Investigation + Puzzle: 55.0% enriched ≥10k, `$143.7K` est. med gross)*.
- **Target Price Band:** **`$14.99` USD**.
- **Core Player Decision Loop:** Inspect crime-scene vials and pressed plant specimens for morphological tells → cross-reference greenhouse provenance ledgers → identify toxin and killer across 10 escalating inquests.
- **Explicit Win State & Ending:** Solve 10 Poison Inquests culminating in the Royal Apothecary Trial (~8–10h complete 1.0).
- **Concrete Differentiation from Phase 1 Comparables:** Adds multi-suspect alibi cross-checking on top of botanical identification.
- **Zero-Gaps AI-Studio Check:** **HIGH RISK (`8/15`).** Close-up magnifying-glass scrutiny of 60+ organic botanical illustrations maximizes visual AI-art tell exposure (*Roottrees* `153v`) AND cozy-mystery prose scrutiny (*Defilade* `526v`), while colliding directly with hand-illustrated *Strange Horticulture* / *Strange Antiquities*.

---

### Concept C05 — *LANTERN CHARTER* *(Working Title — Phase 3 Slot `P3`)*
- **Elevator Pitch:** A luminous 2D isometric frontier waystation and guild-expedition strategy hybrid where lantern-lit ward buildings physically carve warm light out of encroaching Dark-Fog—pairing spatial adjacency combos with deterministic, fully telegraphed squad expeditions across a 12-Season Royal Charter.
- **Target Steam Tag Combo:** `Turn-Based Strategy` + `Management` + `City Builder` + `Isometric` *(Turn-Based Strategy + Management: **#1 enriched combo hit rate at 61.5%**, **$166.7K** est. med gross; Colony Sim unbiased census: 460 releases, 8.0% ≥10k, `$17.49` med price)*.
- **Target Price Band:** **`$17.99` USD** *(`$16.19` `-10%` launch week; dead center of Colony Sim `$17.49` median and `$15–$19.99` sweet spot)*.
- **Core Player Decision Loop:**
  1. **Lantern-Lit Ward Adjacency & Combo Cascades (Turn-Based District Phase):** Place and upgrade compact isometric buildings from a tight **9-building roster** (*Forge, Apothecary, Cartographer, Granary, Watchtower, Courtyard, Timber Mill, Lantern Spire, Barracks*) on a fortified `10×10` ward grid. Every placement triggers transparent spatial trade-offs AND **visible brass-arc combo-pop cascades** (e.g., *Forge + Barracks* triggers `+2` Iron Gear surge; *Forge* next to *Apothecary* causes `-1` Morale soot unless buffered by a *Courtyard*). **Dynamic lantern-light radial shaders** carve warm flickering light cones out of creeping slate-indigo Dark-Fog as your ward expands!
  2. **Deterministic Frontier Dispatch (Turn-Based Expedition Phase):** Outfit 2–3 heraldic squads (crisp wooden/enamel isometric miniatures carrying glowing lantern pips that slice open fog corridors as they move) and route across a branching hex-frontier with **100% deterministic intent, cost, and dual-route viability** (both *Marsh-Apothecary* and *Crag-Forge* builds verified winnable `>= 85%` in headless Monte Carlo soak!).
  3. **Visible Seasonal Calamities & Charter Decrees:** Adapt to visually dramatic seasonal board shifts (Marsh Floodline, Blight Spores, Winter Ice-Creep), pick compounding Charter Decrees, and ignite the Season-12 Royal Beacon.
- **Explicit Win State & Trimmed 1.0 Scope (`M-03`):** Complete the **12-Season Royal Frontier Charter** (each run **60–90 minutes** with a crisp victory chronicle ledger). Complete 1.0 ships with **3 distinct Frontier Biomes** (*Ironmarsh, Saltcrag, Frostspire*) × **9 ward buildings** × **3 escalating Charter Difficulty Seals** = **15–22 hours** of deep, varied replayability. *(4th biome & separate tactical convoy skirmish minigame cleanly deferred to Update 1.1 so core spatial-economy + expedition balance is rock-solid by Oct 2027!)*
- **Concrete Differentiation from Phase 1 Comparables:**
  - Eliminates *Super Fantasy Kingdom* (`[PB]`, `~103.5K` est., `id=221359302` **333v** "shallow incremental") & *Minami Lane* (`[PB]`, `~174.2K` est., `id=222366947` **6v** "3-hr mobile game") via genuine spatial trade-offs, verified multi-path strategy diversity, and zero idle waiting.
  - Eliminates *Defilade* (`[SP]`, `id=243865972` **986v** missing mid-match save) & *Gladiator Guild Manager* (`[PB]`, `~58.1K` est., `id=236639539` **50v** unfixed unit-freeze bugs) via a **pure deterministic turn-based GDScript state machine**, **Save & Exit Anywhere**, and **District Placement Undo**.
  - Eliminates *Keep Driving* (`[PB: Kepler Ghost]`, `~102.1K` est., `id=214539172` **59v** repetitive icon matching) & *Becastled* (`[PB]`, `~96.4K` est., `id=232342440` **45v** abandoned/no campaign) via transparent multi-vector expedition choices and a finished-at-1.0 3-biome Charter campaign.
  - Differentiates against self-pub *Combolands* (`[SP]`, `$9.99`, `~63.1K` est.) and *Our Adventurer Guild* (`[SP]`, `$14.99`, `~62.7K` est.) by uniting cozy-readable lantern-lit diorama clarity with deterministic expedition logistics.
- **Zero-Gaps AI-Studio Check (`M-02`, `M-03`):** **PASS — AI-Slop Risk: `Low (Actively Mitigated)`.** Pure turn-based `TileMapLayer` engine prevents pathfinding freezes and locks 120fps on Steam Deck; warm amber-and-slate architectural buildings + heraldic enamel tokens avoid human anatomy and pass `postprocess_sprite.py` dimetric roof-scale/seam checks (with **Zero-AI-Art Escape Hatch** ready given cozy audiences' heightened anti-AI sensitivity); **hard 1.0 word cap `< 6,000` words** enables 100% human copy editing (`check_copy.py`) + **Wave-1 6-language verified launch → Wave-2 12-language Day-30 Update 1.1**.

---

### Concept C06 — *ORBITAL HULLWORKS* *(Working Title)*
- **Elevator Pitch:** An isometric deep-space salvage colony sim where you weld irregular derelict hull segments around structural stress ribs, balance closed-loop O2/thermal networks, and guide a stranded crew home to the Jump-Gate.
- **Target Steam Tag Combo:** `Colony Sim` + `Strategy` + `Base Building` + `Sci-Fi` *(Colony Sim + Strategy: 46.4% enriched ≥10k, `$116.6K` est. med gross, `$19.99` med price)*.
- **Target Price Band:** **`$21.99` USD**.
- **Core Player Decision Loop:** Salvage derelict modules → weld non-cubic pressurized hulls balancing thrust symmetry, O2, and reactor heat → assign autonomous crew shifts & boarding → power the Jump-Gate Core.
- **Explicit Win State & Ending:** Assemble Jump-Gate Core across 5 Sectors to reach Home Orbit (~25–35h).
- **Concrete Differentiation from Phase 1 Comparables:** Fixes *Space Haven*'s (`[SP]`, `~172.9K` est., `id=225549165` **675v**) cube-ship meta via structural thrust/mass symmetry.
- **Zero-Gaps AI-Studio Check:** **FAILS SCOPE REALISM (`4/10`).** Autonomous multi-room crew AI, atmospheric/thermal diffusion, and boarding combat risk a multi-year Early Access slog (matching Colony Sim's **39.7% EA-pace negativity**); unshippable as complete 1.0 by Oct 2027 on `5–10 hr/wk`.

---

### Concept C07 — *BASTION GRID* *(Working Title)*
- **Elevator Pitch:** A minimalist isometric masonry-maze tower defense strategy game where you spend scarce stone rations to sculpt kill-corridors, place elemental ballistae, and repel 10 escalating deterministic siege waves per fortress.
- **Target Steam Tag Combo:** `Tower Defense` + `Strategy` + `Roguelike` + `Isometric` *(TD + Roguelike/Strategy: 33.3% enriched ≥10k, `$60.9K` est. med gross, `$12.99` med price)*.
- **Target Price Band:** **`$14.99` USD**.
- **Core Player Decision Loop:** Preview deterministic siege routes → spend tight masonry budgets to lengthen choke-points → invest between turrets and quarries → repel Wave-10 Siege Boss.
- **Explicit Win State & Ending:** Defend 12 Border Fortresses across a 3-Act Siege Campaign (~12–15h complete 1.0).
- **Concrete Differentiation from Phase 1 Comparables:** Cuts *Emberward*'s (`[SP]`, `~84.1K` est., 29v) excess-block bloat and *Tangy TD*'s (`[SP]`, `~36.9K` est., 79v) Stage-5 farming wall.
- **Zero-Gaps AI-Studio Check:** **PASS technically, WEAKER market.** Trails Top 3 tag combos by 20–28 percentage points (`33.3%` vs `53.8%–61.5%`) and 2.3×–5.6× est. median gross (`$60.9K` vs `$142.2K–$339.5K`) against entrenched 2024–2026 hits (*Thronefall* `~375.9K`, *Emberward* `~84.1K`, *Nordhold* `~48.1K`).

---

### Concept C08 — *SATCHEL ALCHEMIST* *(Working Title)*
- **Elevator Pitch:** A single-player 2D spatial inventory-tetris expedition strategy game where you pack volatile alchemical flasks, brass conduits, and rations into a constrained satchel so adjacent reagents auto-brew remedies across a 10-stage plague-road journey.
- **Target Steam Tag Combo:** `Inventory Management` + `Strategy` + `Roguelike` + `2D` *(Inventory + Roguelike/Strategy: 42.9% on tiny `n=7`, **`$16.6K`** est. med gross)*.
- **Target Price Band:** **`$14.99` USD**.
- **Core Player Decision Loop:** Draft odd-shaped reagents & conduits → orient items in a 7×7 grid for deterministic multi-step reactions during turn-based road hazards → balance weight vs. potency.
- **Explicit Win State & Ending:** Deliver the Panacea Formula across 10 Frontier Milestones (45–60m runs × 5 Couriers).
- **Concrete Differentiation from Phase 1 Comparables:** Removes *Backpack Battles*'s (`[PB]`, `~172.7K` est., 79–84v) sweaty async-PvP matchmaking & rank-clamping.
- **Zero-Gaps AI-Studio Check:** **COMMERCIAL RISK.** Removing async PvP removes the viral engine that powered *Backpack Battles*, leaving a tiny `$16.6K` est. med gross cohort with heavy 120+ item balance overhead.

---

### Concept C09 — *ASHEN PHALANX* *(Working Title — Red-Ocean Stress Test)*
- **Elevator Pitch:** A deterministic 2D isometric turn-based tactical puzzle-combat campaign where a 4-unit siege-breaker squad chains shield-wall knockbacks and elevation bonuses to dismantle fortified citadels in 5 turns or fewer.
- **Target Steam Tag Combo:** `Turn-Based Tactics` + `Strategy RPG` + `Isometric` *(TBT unbiased census: **1,158 releases, 3.0% ≥10k**, Opportunity Index **1.6**; TBT + Isometric/2D: **11.1%**)*.
- **Target Price Band:** **`$17.99` USD**.
- **Core Player Decision Loop:** Preview enemy intentions on an 8×8 courtyard → sequence 4 squad abilities for knockback chains → beat 5-turn par objectives → upgrade kits across missions.
- **Explicit Win State & Ending:** Conquer 18 Citadel Encounters culminating in the High Keep Siege (~12–16h).
- **Concrete Differentiation from Phase 1 Comparables:** Deterministic zero-RNG combat clarity without *Our Adventurer Guild*'s difficulty-slider friction.
- **Zero-Gaps AI-Studio Check:** **FAILS MARKET & ART EXPECTATIONS.** Worst unbiased census odds in the entire 6,163-title study (`3.0%`). Sole isometric tactics breakout (*Tactical Breach Wizards* `~355.3K`) won on beloved bespoke character writing & animated comedy banter—our exact Zero-Gaps exclusion zone.

---

### Concept C10 — *RELIC ENGINE* *(Working Title — Red-Ocean Stress Test)*
- **Elevator Pitch:** A clockwork roguelike deckbuilder played on a 3×3 brass automaton grid where cards physically slot into gear teeth, triggering deterministic directional rotations and torque chains against guardian constructs.
- **Target Steam Tag Combo:** `Roguelike Deckbuilder` + `Turn-Based Tactics` + `Card Battler` *(Deckbuilder unbiased census: **1,047 releases, 5.3% ≥10k**; Card Battler `$42.9K` est. med gross; 36.0% veteran churn, 45.0% RNG/balance complaints)*.
- **Target Price Band:** **`$14.99` USD**.
- **Core Player Decision Loop:** Draft brass gear-cards → slot onto a 3×3 interlocking board → fire deterministic torque chains against telegraphed construct bosses → prune weak cogs.
- **Explicit Win State & Ending:** Dismantle the 3-Act Grand Clocktower (45m runs × 4 Machinists).
- **Concrete Differentiation from Phase 1 Comparables:** Reduces raw draw-RNG spikes via physical gear persistence across turns.
- **Zero-Gaps AI-Studio Check:** **FAILS SATURATION & DISCOVERABILITY.** Competing self-published on `$300` inside a 1,047-release Red Ocean overshadowed by *Balatro* (`~3.55M`), *Slay the Spire 2* (`~2.27M`), and *Monster Train 2* (`~145.7K`) is poor capital allocation.

---

## 3. Objective 100-Point Scoring Matrix & Rejection Rationale (Iteration 2 Recalibrated)

### Scoring Rubric & Anchor Definitions (100 Points Total)

| Criterion | Max Pts | Objective Anchoring Scale |
| :--- | :---: | :--- |
| **1. Market Gap & Demand** | **20** | Anchored to unbiased census % ≥10k (`7.3%–8.0%` vs `3.0%–5.3%`), enriched tag-combo demand, AND verified self-published hit proof (`steam_games_enriched.csv`): `17–20` = Top-3 census gap + strong self-pub hits; `12–16` = Solid mid-tier; `0–11` = Weak census odds or weak median gross. |
| **2. Low Saturation** | **15** | Anchored to 36-mo census releases & direct 2024–2026 incumbent crowding: `12–15` = ≤460 niche releases & open sub-lane; `8–11` = Moderate (461–700) or 1–2 close incumbents; `0–7` = Red Ocean (>1,000 releases). |
| **3. Zero Brain-Rot & Replayability** | **15** | Depth of player agency, zero dark patterns, clear finite 1.0 win state, & 10–25h replay value: `13–15` = Deep systemic/logical agency + clear ending + strong replayability; `10–12` = Solid ending, narrower replay; `<10` = Repetitive or grind-prone. |
| **4. AI-Studio Execution Fit** | **15** | Godot 4 2D/isometric fit, deterministic headless QA/solver leverage, **dual visual + prose/Claudespeak anti-AI-slop safety**, & realistic Wave-1 6-lang (`<6.5k` words) → Wave-2 12-lang localization fit: `13–15` = Clean fit with active guardrails; `9–12` = 1 notable execution/art/prose risk; `<9` = Severe dual-backlash exposure. |
| **5. Pain-Point Differentiation** | **15** | Directly resolves high-upvote mined complaints in `top_winners_negative_reviews.csv` (incl. Demo-to-1.0 Parity & dual AI-slop): `13–15` = Eliminates 3+ top-voted flaws mechanically; `10–12` = Solves 1–2; `<10` = Vulnerable to niche failure modes. |
| **6. Oct 2027 Scope Realism** | **10** | Complete, polished 1.0 MVP shippable by **Oct 12, 2027 Baseline** (Next Fest demo May 18 / Jun 14–21) on `5–10 hr/wk` owner time + `$50–$300` budget: `8–10` = Tightly trimmed modular MVP; `5–7` = Content/tuning pinch; `0–4` = High Early Access/delay failure risk. |
| **7. Streamer / Next Fest Demo Hook** | **10** | 3-second Steam capsule/GIF visual clarity (post-Feb-2027-SNF-cancellation crowded June field), 5-min prototype & 30-min Next Fest demo conversion, and creator/chat engagement: `8–10` = Instant kinetic/intellectual hook; `6–7` = Slower burn; `<6` = Spreadsheet/scroll-past risk. |

### Table 3.1 — Complete 10-Concept 100-Point Matrix (Iteration 2 Ranked High → Low)

| Rank | ID | Working Title | Primary Niche / Tag Combo | Target Price | Market Gap (20) | Low Sat. (15) | No Brain-Rot & Replay (15) | AI-Studio Fit (15) | Pain-Point Diff. (15) | Oct '27 Scope (10) | Demo / Streamer Hook (10) | **TOTAL (100)** | Status *(P3 Slot)* |
| :-: | :-: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **1** | **C01** | **BRINEWORKS** | Automation + Colony Sim + Resource Mgmt | `$19.99` | 19 | 14 | 14 | 13 | 14 | 9 | 9 | **92** | **FINALIST (`P1`)** |
| **2** | **C05** | **LANTERN CHARTER** | Turn-Based Strategy + Management + City Builder | `$17.99` | 18 | 12 | 14 | 13 | 13 | 9 | 8 | **87** | **FINALIST (`P3`)** |
| **3** | **C03** | **REDLINE DOCKET** | Detective + Mystery / Investigation + Puzzle | `$16.99` | 17 | 11 | 13 | 13 | 14 | 9 | 9 | **86** | **FINALIST (`P2`)** |
| 4 | C02 | *Signal Yard* | Automation + Resource Mgmt + Trains | `$16.99` | 14 | 13 | 13 | 14 | 11 | 8 | 6 | **79** | Rejected (#4) |
| 5 | C07 | *Bastion Grid* | Tower Defense + Roguelike/Strategy | `$14.99` | 12 | 8 | 12 | 14 | 11 | 9 | 9 | **75** | Rejected (#5) |
| 6 | C06 | *Orbital Hullworks* | Colony Sim + Strategy + Base Building | `$21.99` | 16 | 11 | 13 | 10 | 11 | 4 | 7 | **72** | Rejected (#6) |
| 7 | C04 | *Herbarium Inquest* | Investigation + Puzzle + Cozy Apothecary | `$14.99` | 16 | 10 | 11 | 8 | 11 | 8 | 8 | **72** | Rejected (#7) |
| 8 | C08 | *Satchel Alchemist* | Inventory Management + Roguelike/Strategy | `$14.99` | 10 | 10 | 12 | 12 | 10 | 8 | 7 | **69** | Rejected (#8) |
| 9 | C10 | *Relic Engine* | Roguelike Deckbuilder + TB Tactics | `$14.99` | 10 | 5 | 12 | 11 | 9 | 8 | 8 | **63** | Rejected (#9) |
| 10 | C09 | *Ashen Phalanx* | Turn-Based Tactics + Strategy RPG | `$17.99` | 7 | 4 | 12 | 10 | 8 | 7 | 7 | **55** | Rejected (#10) |

*Iteration 2 Score Calibration Notes:* `BRINEWORKS` rose `91→92` (`+1` Oct '27 Scope after trimming 6→4 islands & `<3.5k` words); `LANTERN CHARTER` held `87→87` (`-1` AI-Studio Fit for isometric/cozy AI scrutiny, `+1` Streamer/Demo Hook for upgraded dynamic lantern-light fog carving & combo-pop cascades); `REDLINE DOCKET` calibrated `88→86` (`-2` AI-Studio Fit to honestly reflect late-2026 Claudespeak/prose & translation-precision scrutiny even after trimming 12→8 cases & `<6.5k` words); `HERBARIUM INQUEST` calibrated `73→72` (`-1` AI-Studio Fit for dual botanical-art + mystery-prose backlash exposure).

### Transparent Rejection Rationale (Concepts #4 – #10)

- **#4 — *Signal Yard* (79/100) — Runner-Up, Beaten Within Automation Lane by *Brineworks* (92):** Shares Automation's lowest census saturation (`369` releases) and clean 2D execution, but forfeits the Colony Sim hybrid revenue multiplier (`$123.4K` vs. **`$339.5K`** est. med gross) and lacks kinetic living-world visuals to stand out in a crowded post-Feb-cancellation June 2027 Next Fest.
- **#5 — *Bastion Grid* (75/100) — Inferior Tag-Combo Economics & Crowded Recent Incumbents:** Tower Defense + Roguelike/Strategy delivers only **33.3%** enriched ≥10k and **`$60.9K`** est. med gross—trailing all three finalists by 20–28 percentage points and 2.3×–5.6× median revenue against *Thronefall* (`~375.9K`), *Becastled* (`~96.4K`), *Emberward* (`~84.1K`), and *Nordhold* (`~48.1K`).
- **#6 — *Orbital Hullworks* (72/100) — Disqualified on Oct 2027 Scope Realism (`4/10`):** Multi-room autonomous crew AI, atmospheric/thermal simulation, and boarding combat risk trapping the studio in a multi-year Early Access slog (Colony Sim's **39.7% EA negativity** and *Space Haven*'s `675v` identity sprawl).
- **#7 — *Herbarium Inquest* (72/100) — Unacceptable Dual AI-Backlash Exposure (`8/15`):** Close-up magnifying-glass botanical art triggers severe *Roottrees* (`153v`) visual scrutiny AND *Defilade* (`526v`) prose scrutiny while fighting *Strange Horticulture*/*Strange Antiquities* head-on.
- **#8 — *Satchel Alchemist* (69/100) — Weak Non-PvP Commercial Proof:** `Inventory Management + Roguelike/Strategy` sits at **`$16.6K`** est. med gross (`n=7`). Removing *Backpack Battles*'s async PvP removes its viral engine while retaining heavy 120+ item balance overhead.
- **#9 — *Relic Engine* (63/100) — Red-Ocean Deckbuilder Saturation:** Enters a **1,047-release** crowded niche (`5.3%` unbiased census ≥10k, `$42.9K` Card Battler est. med gross, `36.0%` veteran churn, `45.0%` RNG/balance complaints) under *Balatro* (`~3.55M`) and *Slay the Spire 2* (`~2.27M`).
- **#10 — *Ashen Phalanx* (55/100) — Worst Census Odds in Phase 1:** Turn-Based Tactics has **1,158 releases** and **3.0%** unbiased census ≥10k (Opportunity Index **1.6**; TBT+Isometric/2D only **11.1%**), while exposing our narrative/character-sprite gap vs. *Tactical Breach Wizards* (`~355.3K`).

---

## 4. Top 3 Finalists for Phase 3 Micro-Prototypes (10 → 3 Portfolio)

Our Top 3 finalists are **deliberately orthogonal across genre, player fantasy, technical risk profile, and Steam audience** so building three tiny 5-minute playable Godot 4 micro-prototypes in Phase 3 yields **maximum real-world human signal** rather than testing three clones. Prototype folder IDs (`P1` / `P2` / `P3`) remain locked for cross-document consistency with `docs/02_top3_prototype_specs.md` and `AGENTS.md`.

### Table 4.1 — Finalists Portfolio Comparison, Trimmed 1.0 MVP Scopes & Phase 3 Test Matrix

| Dimension | `P1`: **BRINEWORKS** (`C01`, Rank #1) | `P2`: **REDLINE DOCKET** (`C03`, Rank #3) | `P3`: **LANTERN CHARTER** (`C05`, Rank #2) |
| :--- | :--- | :--- | :--- |
| **Iter 2 Funnel Score** | **92 / 100** | **86 / 100** | **87 / 100** |
| **Phase 1 Gap Targeted** | **Rank #1 Gap:** Automation + Colony Sim (`369` census, `7.3%` unbiased; `53.8%` enriched combo, **`$339.5K`** med gross) | **Rank #2 Gap:** Deduction / Investigation (`674` census, `8.0%` unbiased; **`56.7%`** enriched combo, `0.0%` EA friction) | **Rank #3 Gap:** TB Strategy + Management (`460` Colony census, `8.0%` unbiased; **`61.5%`** #1 enriched combo, `$166.7K` med gross) |
| **Verified Self-Pub Anchors** | *Plan B: Terraform* (`~61.1K`), *Astro Colony* (`~43.1K`), *Space Haven* (`~172.9K`) | *The Roottrees are Dead* (`~162.9K`), *Duck Detective* (`~171.5K`) | *Combolands* (`~63.1K`), *Our Adventurer Guild* (`~62.7K`), *Defilade* (`~118.2K`) |
| **Primary Steam Tags** | `Automation`, `Colony Sim`, `Resource Management`, `Isometric` | `Detective`, `Mystery`, `Investigation`, `Puzzle` | `Turn-Based Strategy`, `Management`, `City Builder`, `Isometric` |
| **Launch Price (`-10%` Launch)** | **`$19.99`** (`$17.99` launch week) | **`$16.99`** (`$15.29` launch week) | **`$17.99`** (`$16.19` launch week) |
| **Visual Style & Anti-AI-Slop** | Terracotta/brass/teal 2D isometric saltworks + animated barges & lantern pips *(zero human faces/hands; dimetric-verified + Escape Hatch)* | 1978 Bauhaus/Swiss blueprints, tabular punch-logs & wooden pawns + 10s crime-reconstruction climax *(zero human faces/hands; human-edited copy)* | Warm amber/slate isometric diorama + **dynamic lantern-light radial fog carving** + brass-arc combo-pop cascades + enamel tokens *(zero human faces/hands; Escape Hatch)* |
| **Trimmed 1.0 MVP Scope (`M-03`, Oct 12 Baseline)** | **4 escalating Islands** (`12–16h` complete 1.0 + Seeded Archipelago Par mode; Islands 5–6 & storms → Update 1.1) | **8 interconnected handcrafted Cases** (`8–11h` complete 1.0 culminating in Case 08 Syndicate Board; Cold Cases & Wiretap → Update 1.1) | **3 Frontier Biomes × 9 Ward Buildings × 3 Charter Seals** (`15–22h` complete 1.0; 4th biome & convoy skirmish → Update 1.1) |
| **Hard 1.0 Word Cap & Staged Loc (`M-03`)** | **`< 3,500` words** · Wave 1: `6` verified langs at 1.0 → Wave 2: `12` langs D30 Update 1.1 | **`< 6,500` words** *(100% human-edited)* · Wave 1: `6` verified langs at 1.0 → Wave 2: `12` langs D30 Update 1.1 | **`< 6,000` words** *(100% human-edited)* · Wave 1: `6` verified langs at 1.0 → Wave 2: `12` langs D30 Update 1.1 |
| **5-Min Phase 3 Prototype Scope (Synced `M-04/05/06`)** | 16×16 tidal island: starter `Still+Pan` on `elev=1` forces Minute-3 **1-click Drag-Relocate** (`1-tile` snap) before Spring Tide; amphibious `Silt Dredger`; integer tick-period Salt boost; Blueprint-forced Sea-Glass target to seal Floodgate. | Case 00 (*"11:15 Vault Blackout"*): airtight grounded 1978 forensics (`11:05` audit ping, unique `R1` occupancy, `15m` auto-reclose breaker, static `11:30` crime-scene blueprint markers) → red-thread pin → brass stamp + 10s reconstruction climax. | Seasons 1–3 *Ironmarsh*: 8×8 lantern-lit ward adjacency + 6-node deterministic frontier expedition with verified **dual winning strategies** (`Marsh-Apothecary` AND `Crag-Forge` `>=85%` win rate) + dynamic fog carving; light Season-3 Beacon. |
| **Key Risk Hypothesis Tested by Humans** | Do players intuitively grasp coupled byproducts + Blueprints + 1-click drag-relocate inside 3 minutes without tutorial overload? | Do players hit a genuine *"I caught the lie!"* thriller epiphany inside 5 minutes—never feeling like sterile logic-grid homework? | Do lantern-lit adjacency cascades + dual-path deterministic expeditions feel electric & tactical—never a dry board-game spreadsheet? |
| **Phase 3 Kill Trigger** | `>40%` of testers stall on byproduct clogs inside 3 min OR skip Drag-Relocate/Blueprints despite UI cues. | `>40%` of testers brute-force the Verdict Card without understanding *why*, or rate narrative tone as dry/AI-sounding. | `>40%` of testers report the loop feels "solved/too light" or show zero replay desire after Season 3. |

### Why These 3 Finalists Maximize Self-Published Odds of 10,000+ Paid Steam Buyers Within 90 Days
1. **Zero Red-Ocean Exposure, Zero Survivorship Delusion:** Every finalist sits inside the top 3 unbiased census opportunity niches (`7.3%–8.0%`, 2.4×–2.7× stronger than Turn-Based Tactics' `3.0%` and Deckbuilders' `5.3%`) and top 4 cross-tag intersections (`53.8%–61.5%`), anchored explicitly to real self-published 2024–2026 winners (`43K–173K` est. units) rather than publisher-backed outliers.
2. **Engineered Directly Against Proven Churn & Late-2026 AI Backlash:** Every finalist mechanically eliminates high-upvote complaints from `top_winners_negative_reviews.csv`—including **both** visual AI artifacts (*Roottrees* `153v`) and raw LLM prose / vibe-UI (*Defilade* `526v/452v`, *Eslabong* `29v/15v`) plus *Defilade*'s `738v` Demo-to-1.0 Parity failure.
3. **Honest Oct 12, 2027 Scope & `$300` Localization Realism:** Trimming 1.0 MVP scopes to **4 islands (`<3.5k`w) / 8 cases (`<6.5k`w) / 3 biomes (`<6.0k`w)** makes 100% Human Owner copy editing, **Wave-1 6 verified launch languages → Wave-2 12 languages in Day-30 Update 1.1**, and bug-free 1.0 polish genuinely achievable on `5–10 hrs/week` and `$50–$300 USD`!

---

*Iteration 2 Sync Complete (`M-01`, `M-02`, `M-03` resolved on disk). Ready for `@producer` governance sync (`M-11`) and `@critic` Iteration 2 re-audit.*
