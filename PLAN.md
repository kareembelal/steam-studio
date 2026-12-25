# PLAN.md — Master Studio Roadmap (Dec 2026 -> Jan 2028)

> **Today's Date:** December 25, 2026  
> **Primary Commercial North Star:** **10,000 Paid Steam Buyers within 90 days of 1.0 launch** *(with Free Demo Players tracked transparently as a separate secondary top-of-funnel reach metric — never conflated with paid units; synced to [`docs/03_gtm_and_budget.md`](docs/03_gtm_and_budget.md) §2.1).*  
> **Verified 2027 Valve Calendar:** Feb 2027 Steam Next Fest **CANCELLED** · Steam Spring Sale **Mar 18–25, 2027** · Steam Coming Soon LIVE **Mar 26 – Apr 4, 2027** *(post-Spring Sale, 3+ wks pre-cutoff!)* · Next Fest Registration Cutoff **April 25, 2027** · Public Demo Submit **Mon, Apr 26, 2027** *(12 bus. days -> approved May 12)* · Early Public Demo LIVE **Tue, May 18, 2027** · **Steam Next Fest June 14–21, 2027** · Steam Summer Sale **Jun 24–Jul 8, 2027**.  
> **1.0 Launch Strategy (De-Inflated Zero-Audience Baseline):** **Operating Baseline = Window B (`Tuesday, October 12, 2027`)** *(13-week RC runway post-SNF -> `Sep 21` RC submit -> `25k` launch WLs -> `Nov 11` D30 Update 1.1 `6->12` verified langs -> `~Dec 16` D65 Steam Winter Sale `-20%` wishlist email inside D0–90!)*. **Conditional Green Fast-Track ONLY = Window A (`Tuesday, August 24, 2027`)** *(exercised ONLY if post-SNF wishlists `>= 18,000` AND trimmed 1.0 MVP RC is 100% locked by `Aug 2`)*.  
> **Hard Constraints:** `$50–$300 USD` total cash budget (`$100` Steam Direct fee alone -> **`$100 Floor` / `$200 Lean` / `$300 Target Max`** stage-gated tiers; `$0` over `$100` spent before Phase 3 winner); `5–10 hours/week` Human Owner time; **Zero Brain-Rot**; **Zero-Gaps Godot 4.4-stable (`gl_compatibility`) + Nano Banana 3 (with Zero-AI-Art Escape Hatch) + `/swarm` execution**.

---

## Timeline Overview (55 Weeks: Dec 25, 2026 -> Jan 10, 2028)

```text
2026 Dec  [Phase 1: DONE] -> [Phase 2: Concept Funnel, Architecture, GTM & Governance (Dec 25 - Jan 3)]
2027 Jan  [Phase 3: 3x 5-Min Playable Micro-Prototypes & Human Bake-Off (Jan 4 - Feb 14)]
2027 Feb  [Phase 4: Winning Vertical Slice, Capsule/Trailer, Coming Soon & Wave 2 (Feb 15 - Apr 18)]
2027 Mar      ├── Wks 11-12: Finish 100% human graphic Main Capsule + 60s gameplay trailer
              └── TARGET (POST-SPRING SALE Mar 18-25): Steam "Coming Soon" LIVE Mar 26 - Apr 4, 2027
2027 Apr      ├── HARD DEADLINE: Register for Steam Next Fest June 2027 by Apr 25, 2027
              └── HARD DEADLINE: Submit Public Demo build Mon Apr 26 (12 bus. days -> approved May 12)
2027 May  [Phase 5: Early Public Demo, 6-Lang Store/Demo QA & Creator Waves (Apr 19 - Jun 27)]
              └── MILESTONE: Early Public Demo LIVE Tue May 18 (4 wks pre-SNF -> 2.5x early-demo lift)
2027 Jun      ├── MILESTONE: STEAM NEXT FEST JUNE 14-21, 2027 (Confirmed; crowded post-Feb cancel!)
              └── DECISION GATE (Tue Jun 22): >=18k+RC Green Fast-Track (Aug 24) | 8k-17.9k Baseline (Oct 12) | <8k Red (Hold)
2027 Jul  [Phase 6A: 1.0 MVP Content Lock, Demo-to-1.0 Parity Lock & 6-Lang QA (Jun 28 - Sep 21 / Oct 12)]
2027 Aug      └── CONDITIONAL FAST-TRACK (Window A): Tue Aug 24, 2027 ONLY if >=18k post-SNF & RC ready Aug 2
2027 Sep      └── BASELINE RC LOCK: Submit 1.0 RC Tue Sep 21 -> approved Oct 7 -> Lock Date Sep 28
2027 Oct      └── OPERATING BASELINE (Window B): Complete 1.0 Launch Tue Oct 12, 2027 (-10% Launch)
2027 Nov      └── D30 (Thu Nov 11): Free Update 1.1 expanding 6 -> 12 Verified Langs (funded by launch revenue!)
2027 Dec-Jan  └── D65 (~Dec 16): Steam Winter Sale (-20% 2nd Wishlist Email!) + $0 Bundles -> 10,000 Paid Buyers (D0-90 ends Jan 10, 2028)
```

---

## Phase 1: Steam Market Intelligence & Opportunity Discovery — ✅ DONE
- **Dates:** Completed December 25, 2026 (baseline commit `00e17bb`)
- **Outputs Delivered:** [`reports/steam_market_report.md`](reports/steam_market_report.md) + 8 exports in [`data/exports/`](data/exports/) (`6,163` unbiased 2024–2026 census releases, `556` deeply enriched paid titles, `572` mined helpful negative reviews across `30` hits).
- **Verified Key Findings Governing Phases 2–6 (`[EXACT / EST. — Phase 1 CSV]`):**
  - *CSV Rollup & Self-Pub Reality Hygiene:* `niche_saturation_demand_matrix.csv` sums to `907` via a `matched_niches` multi-tag rollup over the `556` unique enriched paid titles (`primary_niche` sums to `556`). In `steam_games_enriched.csv`, **Self-Published (`n=293` case-insensitive)** hits `10k+` at **`26.6%` (`$28.9K` est. med gross)** vs. **External Publisher-Backed (`n=262`, excl. 1 blank-pub row = `40.5%` / `$62.3K`; `263` grouped = `40.3%` / `$61.7K`)**. Enriched tag-combo rates (`53.8%–61.5%`) sit above unbiased 6,163-title census odds (`7.3%–8.0%`) and are discounted explicitly in our funnel math.
  - **Best Opportunities (Unbiased Census):** Automation / Factory (`369` releases — lowest saturation, `7.3%` est. `>=10k`; Automation + Colony Sim = `53.8%` enriched, `$339.5K` est. med gross), Deduction / Mystery (`674` releases, `8.0%` est. `>=10k`, `0.0%` Early Access negativity), Colony Sim / City Builder (`460` releases, `8.0%` est. `>=10k`, `$17.49` exact med price, `$101.5K` est. sample med), and Turn-Based Strategy + Management (`61.5%` enriched combo, `$166.7K` est. med gross).
  - **Red Oceans Rejected:** Standalone Turn-Based Tactics (`1,158` releases, `3.0%` census `>=10k`) and pure Deckbuilders (`1,047` releases, `5.3%` census `>=10k`).
  - **Commercial Sweet Spot:** `$15.00–$19.99` (`47.6%`, `$115.6K`) & `$20.00–$24.99` (`52.5%`, `$203.9K`) crush sub-`$10` (`21.0%`, `$7.2K`). **6–10 global/CJK langs** lifts est. med gross **`2.5×`** (`$59.1K`) and **11+ langs incl. CJK** lifts **`3.66×` (`3.7×`)** (`$87.1K` vs `$23.8K`).
- **Exit Gate:** ✅ PASSED.

---

## Phase 2: Concept Funnel, Architecture, GTM & Studio Governance — ✅ GATE PASSED (`93.5 / 100`) — PR Ready for Owner Approval
- **Dates:** December 25, 2026 – January 3, 2027 (**Weeks 0–1**, 10 days)
- **Owner Time:** `5.0 hrs` total (`1.5h` Steamworks signup, `2.5h` playtester recruiting + studio socials/Discord, `1.0h` Top 3 & PR approval).
- **Cash Spend Gate:** **`$100 USD` ONLY** (mandatory Steam Direct App Fee — paid immediately to clear Valve's up-to-30-day identity/tax/bank verification window + release wait; recouped automatically at `$1,000` AGR = `70–82` paid copies).
- **Deliverables:**
  1. [`docs/01_concept_funnel_10.md`](docs/01_concept_funnel_10.md) — 10 grounded concepts, Iteration 2 recalibrated 100-point matrix, Top 3 finalists (**BRINEWORKS `92`**, **LANTERN CHARTER `87`**, **REDLINE DOCKET `86`**) with trimmed 1.0 MVP scopes & hard word caps.
  2. [`docs/02_top3_prototype_specs.md`](docs/02_top3_prototype_specs.md) — Python/CSP-verified 5-minute playable loops, 65-citation Phase 1 pain-point traceability, Godot 4.4-stable (`gl_compatibility`) `Vector2i` architecture, Nano Banana 3 dimetric/seam pipeline + Zero-AI-Art Escape Hatch, Demo-to-1.0 Parity Lock, and Dual Live/Async human playtest protocol.
  3. [`docs/03_gtm_and_budget.md`](docs/03_gtm_and_budget.md) — De-inflated zero-audience 10k paid-buyer funnel (`Oct 12` Baseline / `Aug 24` Fast-Track), verified 2027 Valve calendar, stage-gated `$100/$200/$300` tiers (100% human-drawn graphic Main Capsule, staged `6->12` lang rollout), `60–100` AI-screened creators (`<=10 hr/wk`), Valve Jan 2026 AI disclosure.
  4. [`docs/04_iteration_scoring_log.md`](docs/04_iteration_scoring_log.md) — Independent adversarial `@critic` audit, brutal Pre-Mortems for all 3 finalists, Iteration 1 (`76.0/100`) -> Iteration 2 (**`93.5/100` GATE PASSED**).
  5. [`docs/05_phase3_prototype_backlog.md`](docs/05_phase3_prototype_backlog.md) & [`docs/05_phase3_prototype_backlog.json`](docs/05_phase3_prototype_backlog.json) — 34 atomic P0/P1/P2 GitHub-Issue-ready build & playtest tasks for Phase 3.
  6. Root governance & scaffolding: `AGENTS.md`, `PLAN.md`, `DECISIONS.md`, `MY_TASKS.md`, `README.md`, `.github/ISSUE_TEMPLATE/*`, `prototypes/.gitkeep`, `game/.gitkeep`.
- **Measurable Pass/Fail Exit Criteria:**
  - [x] `@critic` scores **`>= 85%` in ALL 6 rubric categories** (`92.5%–96.7%`) AND **`>= 90 / 100` Total** (**`93.5 / 100`**) in `docs/04_iteration_scoring_log.md`.
  - [x] Every Pre-Mortem kill risk (`M-01`–`M-11` + carryover notes `C-01`–`C-03`) has a concrete, file-verified mitigation.
  - [x] `docs/05_phase3_prototype_backlog.json` parses cleanly (`34` tasks, acyclic DAG) covering all 3 prototypes + shared Godot 4.4 headless CI harness + playtest instrumentation.
  - [ ] PR from `phase-2-concept-funnel` -> `main` is reviewed and merged by Human Owner.
  - [ ] Human Owner initiates Steamworks Partner registration & `$100` Steam Direct fee payment (`MY_TASKS.md` Task #1).

---

## Phase 3: Three Playable 5-Minute Micro-Prototypes & Human Playtest Bake-Off
- **Dates:** January 4, 2027 – February 14, 2027 (**Weeks 2–7**, 6 weeks)
- **Owner Time:** `6.0–8.0 hrs/week` (`3.5–4.5h` visual artifact checks + Live/Async playtest review in Wks 6–7, `1.5–2.0h` tester scheduling + 1 GIF/wk, `1.0–1.5h` Steamworks approval check).
- **Cash Spend Gate:** **`$0` additional spend** (cumulative `$100 USD`; remaining `$0/$100/$200` strictly locked until humans pick the winner!).
- **Top 3 Finalist Micro-Prototypes Under Test (Synced to `docs/01` & `docs/02` Iteration 2):**

| Prototype ID & Directory | Finalist Title (Iter 2 Score) | Target Price (`-10%` Launch) | Verified 5-Minute Playable Micro-Prototype Scope (`M-04/05/06`) | Trimmed 1.0 MVP Scope & Word Cap (`M-03`) | Phase 3 Kill Trigger |
| :--- | :--- | :---: | :--- | :--- | :--- |
| **P1** (`prototypes/p1_brineworks/`) | **BRINEWORKS** (`92/100`) | `$19.99` (`$17.99`) | 16×16 tidal island (*Tidegate Shoal*): starter `Still+Pan` on `elev=1` + Cycle-6 Dome Tier-2 (`4 Water`) + **`20` Sea-Glass target by Cycle 14** mathematically forces **BOTH `B` Blueprint AND `M` 1-Click Drag-Relocate** (`1-tile` port auto-snap); amphibious floating `Silt Dredger`; integer tick-period `3:2` Salt boost (`180t->120t`). | **4 escalating Islands** (`12–16h` + Seeded Archipelago Par; Islands 5–6/storms -> Update 1.1) · **`< 3,500` words** | `> 40%` stall/confused by byproduct clogs in first 3 min despite heatmap UI. |
| **P2** (`prototypes/p2_redline_docket/`) | **REDLINE DOCKET** (`86/100`) | `$16.99` (`$15.29`) | Case 00 (*"11:15 Vault Blackout"*): airtight CSP-verified (`1/192` unique solution) 1978 workbench (`11:05` Safe Weight-Plate Ping `420g`, unique `R1` occupancy after Kramer exits `11:04`, `15m` auto-reclose breaker, static `11:30` Crime Scene Inspection Markers) -> red-thread pin -> brass Verdict Stamp + 10s crime-reconstruction climax. | **8 handcrafted interconnected Cases** (`8–11h` culminating in Case 08 Syndicate Board; Cold Cases & Wiretap -> Update 1.1) · **`< 6,500` words** | `> 40%` brute-force Verdict Card without understanding *why*, or report reading boredom. |
| **P3** (`prototypes/p3_lantern_charter/`) | **LANTERN CHARTER** (`87/100`) | `$17.99` (`$16.19`) | Seasons 1–3 *Ironmarsh*: 8×8 lantern-lit ward adjacency (Forge/Apothecary/Courtyard/Granary/Barracks) + 6-node deterministic frontier expedition (`N2` `+4 Salvaged Timber` + 1×/season `Charter Supply Exchange`) with **3 Python-verified 100%-winning archetypes** (`Crag-Forge`, `Marsh-Apothecary`, `Barracks-Grit` vs `8.9%` random-bot) + dynamic radial lantern fog carving & combo-pop cascades. | **3 Frontier Biomes × 9 Ward Buildings × 3 Charter Seals** (`15–22h`; 4th biome -> Update 1.1) · **`< 6,000` words** | `> 40%` say loop feels "too light / solved on turn 1" or express zero replay desire. |

- **Weekly Execution Cadence:**
  - **Week 2 (Jan 4–10):** Install pinned **Godot 4.4-stable (`gl_compatibility`)** + **`gdtoolkit==4.3.1`** + commit **`.github/workflows/ci.yml`**; build `prototypes/shared/` (`sim_interface.gd`, `save_manager.gd`, `telemetry_logger.gd` writing `playtest_<proto>_<tester_id>.json`, MSDF Latin+CJK font chain, `check_i18n.py` incl. `de_PSEUDO`, `check_copy.py` + `copy_allowlist.json`, `postprocess_sprite.py` incl. `26.565°` dimetric angle-drift & tile-seam audits); implement `src/sim/` pure `Vector2i` deterministic cores for P1, P2, P3 in parallel.
  - **Weeks 3–4 (Jan 11–24):** Build 2D/isometric `src/view/` + `src/ui/` for all 3 micro-prototypes, apply LUT-locked Nano Banana 3 assets (zero human faces/hands) + human visual & copy audit, wire mandatory Phase 1 QoL baselines (atomic Save & Quit, Undo, tooltips, explicit win/loss state).
  - **Week 5 (Jan 25–31):** Run headless unit, replay, `100`-seed soak/solvability suites (P1 mass-conservation & forced Blueprint/Relocate proof; P2 exhaustive `1/192` CSP uniqueness verifier; P3 3-archetype `>=85%` vs random `<10%` diversity soak), and `run_perf_bench.gd`; package native Windows + Linux builds (`<= 150 MB`); Owner smoke test.
  - **Weeks 6–7 (Feb 1–14):** Conduct **6-order Latin-square counterbalanced blind playtests** with **5–10 recruited humans** (`50%` Core Niche Buyers / `50%` General PC Indie; **Dual Mode: `3–5` Live 25-min Discord Screen-Shares + `3–5` Async Self-Recorded Videos** so Owner stays `<= 8 hrs/wk`; unified **3-Minute Zero-Coaching Silence Rule**; `.github/ISSUE_TEMPLATE/playtest_report.md` + `playtest_<proto>_<tester_id>.json`). Crown **1 winner**, archive losing 2 in `prototypes/`, promote winner to `game/`.
- **Measurable Pass/Fail Exit Criteria:**
  - [ ] **Technical & CI Pass:** `.github/workflows/ci.yml` green for all 3 prototypes (`gdformat --check`, `gdlint`, `godot --headless` parse, `run_tests.gd`, `run_soak.gd` with `0` crashes/softlocks across `100` seeds, `check_i18n.py`, `check_copy.py --allowlist`, `postprocess_sprite.py --verify`; `p99 FPS >= 60`).
  - [ ] **Playtest Sample Pass:** Minimum **5** (target **8–10**) qualified human playtesters complete all 3 builds in Latin-square order.
  - [ ] **Winner Threshold (`docs/02` §5.2):** Winning prototype achieves:
    - **`>= 70%`** Steam wishlist intent at `$16.99–$19.99`.
    - **`>= 4.0 / 5.0`** Strategic/Logical Agency score (Zero Brain-Rot verified).
    - **`>= 3.8 / 5.0`** UI/Readability score AND **`<= 20%`** stuck without hints in first 3 minutes.
    - **`>= 3.8 / 5.0`** Visual Cohesion (note: **`> 1` tester AI-slop flag automatically triggers the Zero-AI-Art Escape Hatch** in Phase 4!).
    - **`>= 60%`** finish cleanly inside 8 min, Q5 **`>= 3.8 / 5.0`**, AND highest weighted forced-choice rank (`#1=3, #2=1, #3=0`).
  - [ ] **Steamworks Admin Pass:** Valve Partner identity, bank, and tax verification **APPROVED** (by Feb 14, 2027).
  - [ ] **Fail / Pivot Contingency:** If NO prototype hits `>= 50%` wishlist intent, pause Phase 4 for one 10-day iteration on the highest-scoring build + 5 fresh testers before Go/Kill.

---

## Phase 4: Winning Vertical Slice, Steam Store Page Launch & Playtest Wave 2
- **Dates:** February 15, 2027 – April 18, 2027 (**Weeks 8–16**, 9 weeks)
- **Owner Time:** `7.0–9.0 hrs/week` (`2.5h` weekly build play + Wave 2 triage + human English copy rewrite, `3.0h` reveal trailer edit in Wks 11–12 + 2 GIFs/wk, `2.0–3.5h` human capsule artist brief + Steamworks Coming Soon setup + SNF registration by Apr 25).
- **Cash Spend Gate (Stage-Gated AFTER Phase 3 Winner):**
  - `$100` Floor: `$0` extra (`$100` cumulative).
  - `$200` Lean: `+$80` **100% human-drawn graphic Main Capsule + Vector Logo (ZERO AI base)** + `+$20` DMCA-safe audio pack (`$200` cumulative).
  - `$300` Target Max *(Recommended)*: `+$110` **100% human-drawn graphic/emblematic Main Capsule + Vector Logo (ZERO AI base)** + `+$35` DMCA-safe audio pack (`$245` cumulative; `$55` held for Phase 5 native `ZH-CN`/`JA`/`DE` Store+HUD QA).
- **Key Milestones:**
  - **Feb 15 – Mar 25 (Weeks 8–13 — 6 Full Weeks Pre-Reveal!):** Expand winning prototype in `game/` into a cohesive **40–60 minute vertical slice** (triggering **Zero-AI-Art Escape Hatch** to pure vector SVG or Blender orthographic renders if Phase 3 flagged `>1` AI-art issue!), finalize DMCA-safe audio, Steam Cloud saves, Steam Deck `1280×800` scaling, and 100% human-edited English UI copy. Complete 100% human-drawn Main Capsule + edit 60s gameplay reveal trailer (Wks 11–12, zero schedule collision!).
  - **Mar 26 – Apr 4, 2027 (Target Reveal Window — Immediately Post-Spring Sale `Mar 18–25`!):** **LAUNCH STEAM "COMING SOON" STORE PAGE** (still 3+ full weeks ahead of the April 25 SNF cutoff!) with verbatim Valve Jan 2026 Pre-Generated AI disclosure (`AGENTS.md` §6.2) and exact 5-tag stack (`docs/03` §4.1).
  - **Apr 5 – Apr 18 (Weeks 15–16):** Run **Wave 2 Steam Playtest (`30–50` external humans, min `n >= 20`)** via `$0` Steam Playtest opt-in; patch top first-15-min friction points; run quick Van Westendorp price check; **REGISTER FOR STEAM NEXT FEST JUNE 14–21, 2027 BEFORE THE APRIL 25, 2027 CUTOFF**.
- **Measurable Pass/Fail Exit Criteria:**
  - [ ] Steam "Coming Soon" page **LIVE during `Mar 26 – Apr 4, 2027`** (zero Valve rejections; verbatim Valve Jan 2026 disclosure published; 100% human graphic Main Capsule in `$200/$300` tiers).
  - [ ] Confirmed **Steam Next Fest June 14–21, 2027 registration** on or before **April 25, 2027**.
  - [ ] Wave 2 Playtest (`n >= 20`, target `30–50`) achieves: median session **`>= 35–45 min`** (or `>= 60%` slice win), **`< 15%`** quit-in-confusion in first 15 minutes, **`0`** save-loss bugs, locked **`>= 60 FPS`** on Steam Deck / baseline iGPU.
  - [ ] Honest Zero-Audience Reveal Diagnostic (`docs/03` §2.4 & §2.6): Target **`>= 400`** wishlists in first 14 days and **`>= 1,300`** pre-demo floor by May 17 (Capsule CTR `>= 3.0%`, Visit->WL `>= 10%`). If `< 250` WLs in first 14 days or CTR `< 1.8%` -> **immediate Capsule + Trailer first-5s overhaul before May 18 Demo launch**.

---

## Phase 5: Early Public Demo, Wave-1 6-Language Localization & Steam Next Fest June 2027
- **Dates:** April 19, 2027 – June 27, 2027 (**Weeks 17–26**, 10 weeks)
- **Owner Time:** `8.0–10.0 hrs/week` *(Hard Cap)* (`2.0h` demo sign-off & SNF bug triage, `4.5–5.5h` emailing **`60–100` AI-policy-screened niche creators** at `10–15` emails/wk = `~45m/wk` + Discord/Steam replies, `1.5–2.0h` Valve Apr 26 demo submit, `$55` native QA handoff, Jun 22 Gate call).
- **Cash Spend Gate:** Final **`$55 USD`** in `$300 Target Max` tier for paid native proofreading (`~1,200–1,500` highest-visibility Store Page + Tutorial/HUD Glossary words across `ZH-CN` `~$20`, `JA` `~$20`, `DE` `~$15`), reaching `$300` pre-launch cap!
- **Key Milestones (Synced to Valve's 12-Business-Day Review Buffer):**
  - **Mon, April 26, 2027 (HARD DEADLINE):** Submit separate **Steam Demo AppID** build to Valve review (`12` business days -> approved by **Wed, May 12, 2027**). Freeze golden playthroughs & state hashes in `tests/golden_demo_parity/` for **Demo-to-1.0 Parity Lock (`tests/run_demo_parity.gd`)**.
  - **Tue, May 18, 2027 (EARLY PUBLIC DEMO LAUNCH — 4 weeks pre-SNF!):** Launch Public Demo early (`45–60 min` slice + cliffhanger + 1-click Wishlist CTA + Demo Reviews enabled) for the **`2.5×` early-demo Next Fest lift**, paired with **Wave 1 AI-Screened Creators (`25–30` micro/mid channels)** and 48-hour UX hotfixes.
  - **Jun 1 – Jun 13 (Pre-SNF 2-Week Momentum Surge):** Drop Demo Update v0.9 adding **Wave-1 Verified Core Languages (`6` langs: `EN`, `ZH-CN`, `DE`, `FR`, `JA`, `PT-BR`)** + **Wave 2 AI-Screened Creators (`25–35` mid channels)** targeting **`6,000` Baseline** (`9,500` Fast-Track) pre-SNF WLs with `>= 2,000` 2-week momentum to escape the crowded post-Feb-cancellation SNF pile.
  - **June 14–21, 2027 (CONFIRMED):** **STEAM NEXT FEST JUNE 2027** — Daily 24h crash/UX hotfix triage, looping gameplay broadcast, Human Owner live community Q&A.
  - **Tue, June 22, 2027:** Execute hard **Post-Next-Fest Go / Baseline / Hold Decision Gate**.
- **Measurable Pass/Fail Exit Criteria (June 22, 2027 — De-Inflated per `docs/03` §2.5):**
  - [ ] Public Demo approved and live **May 18, 2027** (`>= 4` weeks before SNF start) + `tests/run_demo_parity.gd` golden hashes locked.
  - [ ] Demo Quality: **`>= 85%–88%`** Positive Steam Demo Reviews, **`>= 40–60 min`** median playtime, **`>= 18%`** Demo-to-WL conversion (`< 12%` triggers immediate outreach halt & demo fix!), **`< 1%`** crash rate.
  - [ ] **Post-Next-Fest Decision Gate (June 22, 2027):**
    - **ON-TRACK OPERATING BASELINE (`8,000 – 17,999` WLs AND Demo-to-WL `>= 14%` AND Demo Pos `>= 85%`):** Execute **Window B (`Tue, Oct 12, 2027`)** — full 13-week RC runway (`Jun 22 -> Sep 21`) for trimmed 1.0 MVP polish, Demo v1.0 refresh, CJK Bilibili/Japanese creator push, `$0` 3rd-party fests, and optional zero-upfront marketing/CJK-partner pitch (*Hooded Horse, Future Friends, Playstack, WhisperGames, Gamirror*) ONLY if ROI beats self-publishing -> targets **`25,000` launch WLs** by Oct 12!
    - **CONDITIONAL GREEN FAST-TRACK (`>= 18,000` WLs AND Demo-to-WL `>= 18%` AND Demo Pos `>= 88%` AND trimmed 1.0 MVP RC-ready by `Aug 2`):** Optionally accelerate to **Window A (`Tue, Aug 24, 2027`)** — *if 1.0 content/QA is not 100% locked by July 20, stay on Oct 12; NEVER ship a rushed 1.0!*
    - **RED — HARD HOLD (`< 8,000` WLs OR Demo-to-WL `< 12%` OR Demo Pos `< 78%`):** **FREEZE launch date.** Diagnose broken funnel link (Capsule CTR vs Store bounce vs Demo drop-off) and fix before spending our one-shot launch spike.

---

## Phase 6: Trimmed 1.0 MVP Launch (`Oct 12` Baseline | `Aug 24` Fast-Track) & 90-Day Growth Campaign
- **Dates:** June 28, 2027 – **Tuesday, October 12, 2027 (Operating Baseline)** *(or Aug 24 Fast-Track)* -> **+90 Days (January 10, 2028)**
- **Owner Time:** `7.0–9.5 hrs/week` pre-launch -> `5.0–7.0 hrs/week` D0–D90 post-launch (hard cap `<= 10 hrs/wk`).
- **Cash Spend Gate:** **`$0`** pre-launch spend over `$300 USD` cap! Post-launch Day-30 Update 1.1 localization expansion (`6 -> 12` verified languages) is **100% self-funded out of initial launch revenue (`$300–$600` from the first `~100–200` paid sales = `$856–$2,014` net)**, and `$100` Steam Direct fee recoups automatically at `70–82` copies!
- **Key Milestones (Operating Baseline — Window B `Oct 12, 2027`):**
  - **Jun 28 – Sep 20 (12 Weeks Clean Build & Polish — Zero 5.5-Week Crunch!):** Complete trimmed 1.0 MVP campaign (**4 Islands** / **8 Handcrafted Cases** / **3 Biomes × 9 Bldgs × 3 Seals**), verify late-game anti-burnout escalation, complete **Wave-1 `6` Verified Core Languages (`EN, ZH-CN, DE, FR, JA, PT-BR`)** (hard rule: never ship an unverified language, especially for *Redline Docket* clues!), wire Steam Achievements & Steam Cloud, run **Demo-to-1.0 Parity Lock (`tests/run_demo_parity.gd`)**, and execute post-Summer-Sale growth sprint (`Jul 13 -> Sep 20`: Demo v1.0 refresh, Wave 2 CJK/EU creators, `$0` 3rd-party Steam fests).
  - **Tue, Sep 21, 2027 (Baseline 1.0 RC Submit):** Upload 1.0 Release Candidate (`12` business days -> approved **Oct 7**); run `1,000`-seed headless regression soak; lock Release Date **Tue, Sep 28** (Valve 14-day rule); send 1.0 review keys to **`60–100` total AI-screened creators** at D-14. *(Conditional Fast-Track shifts RC submit to `Mon, Aug 2` -> launch `Tue, Aug 24`.)*
  - **Complete 1.0 Launch Day (`Tue, Oct 12, 2027` Baseline | `Tue, Aug 24` Fast-Track):**
    - Ship **Complete 1.0 ONLY (Zero Early Access)** at locked finalist price (**BRINEWORKS `$19.99`**, **REDLINE DOCKET `$16.99`**, **LANTERN CHARTER `$17.99`**) with **14-day `-10%` Launch Discount** + Valve recommended regional PPP across all 39 currencies.
  - **90-Day Post-Launch Cadence (D0 – D90: Oct 12, 2027 – Jan 10, 2028):**
    - **D0–D7:** 24-hour hotfix turnaround on any crash/save/loc bug; cross `10` reviews Day 1 and `50` reviews Day 3 targeting **`>= 90%` Positive** and **`< 8%` refund rate**.
    - **D30 (`Thu, Nov 11` Baseline / `Sep 23` Fast-Track):** Ship free **Update `1.1`** — expands localization from **`6 -> 12` Verified Languages (`+ES-ES, RU, KO, IT, ZH-TW, PL` funded from initial launch revenue!)** + deferred post-launch content (e.g., Island 5 / Cold Case Desk / Biome 4) + fires Steam Update Visibility Round; clears Valve's 30-day post-release discount cooldown!
    - **D65 (`~Dec 16` Baseline / Early-Oct Fast-Track):** Join **Steam Winter Sale 2027** (or Autumn Sale for Fast-Track) at **`-20%` off** -> fires Valve's **2nd automatic Wishlist Discount Email** to all remaining wishlisters squarely inside D0–D90, paired with **Complete-the-Set Steam Bundles** (`2–4` peer indies, `$0` cash)!
- **Measurable 90-Day Exit Criteria (North Star):**
  - [ ] **Primary Commercial Target:** **`>= 10,000` Paid Steam Buyers** within 90 days of launch (`~333+` exact user reviews at 2026–2027 Boxleiter calibration; `~$122.3K–$143.9K` est. gross / `~$85.6K–$100.8K` est. net `[PROJECTION]`).
  - [ ] **Secondary Reach Metric (Reported Separately):** Track total combined Steam players (Free Demo + Paid Buyers) transparently without ever substituting demo downloads for paid units.
  - [ ] **Quality & Retention:** **`>= 88%–90%` Positive** all-language Steam rating, **`< 8%`** 2-hour refund rate, **`0`** Demo-to-1.0 parity regressions, **`0`** critical save-loss bugs.
  - [ ] **Financial Discipline:** Pre-launch cash spend verified **`<= $300 USD`** (`$100` Steam fee recouped after `70–82` copies; Wave-2 `6->12` loc self-funded from launch revenue).

---

## Schedule & Commercial Risk Buffer Summary

| Risk Vector | Calendar / Structural Buffer |
| :--- | :--- |
| Valve identity/tax/bank review delay (up to 30 days) | Started **Dec 25, 2026** (90+ days ahead of `Mar 26 – Apr 4` Coming Soon window). |
| Coming Soon vs. Trailer & Spring Sale collision | Moved Coming Soon to **`Mar 26 – Apr 4, 2027`** (post-Spring Sale `Mar 18–25`, 6 full weeks after Phase 3 for human Capsule + Wk 11–12 Trailer, still 3+ weeks pre-Apr-25 SNF cutoff!). |
| 5.5-week post-SNF 1.0 crunch blowup | **Oct 12, 2027** is Operating Baseline (**13-week RC runway** post-SNF + trimmed 1.0 MVP scopes: `4` islands / `8` cases / `3` biomes); `Aug 24` is optional Fast-Track ONLY. |
| Volunteer localization flake / broken CJK clues | Hard word caps (`<3.5k–6.5k`w) + **Staged `6 -> 12` Verified Rollout** (`$55` paid Store+HUD QA on `ZH-CN`/`JA`/`DE` at 1.0 -> launch revenue funds Wave-2 `6->12` in D30 Update 1.1 before Winter Sale!). |
| Nano Banana 3 isometric drift or AI-art backlash | **100% human-drawn graphic Main Capsule** (`$80/$110`, zero AI base) + `postprocess_sprite.py` `26.565°` dimetric/seam checks + automatic **Zero-AI-Art Escape Hatch** (SVG / Blender orthographic) if `>1` tester flags AI art in Phase 3! |
| Owner time crunch (`> 10 hrs/wk`) | AI `/swarm` owns code/CI/QA/research; outreach right-sized to **`60–100` AI-screened niche creators** (`~45m/wk`); Dual **Live + Async Video** playtesting keeps Owner strictly `<= 10 hrs/wk`. |
