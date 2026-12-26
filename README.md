# Autonomous AI-Assisted Indie Game Studio (`steam-studio`)

> **Mission:** Ship a deeply rewarding, zero-"brain-rot" indie PC game built with **Godot 4.4-stable (`gl_compatibility`, 2D/Isometric)**, **Nano Banana 3** (palette-locked, dimetric-audited pipeline + Zero-AI-Art Escape Hatch), and **`/swarm`** engineering — targeting **Steam Next Fest (June 14–21, 2027)** -> **Complete 1.0 Launch (Baseline Oct 12, 2027 | Fast-Track Aug 24, 2027)** -> **10,000+ Paid Steam Buyers within 90 days of launch** on a **$50–$300 USD stage-gated budget** and **5–10 hrs/week** of owner time.

---

## Quick Start (Where to Look First)

- **Human Owner (Start Here):** [`MY_TASKS.md`](MY_TASKS.md) — Immediate human-only actions (Steamworks `$100` Direct registration, recruiting 5–10 Live/Async playtesters, studio channels, Phase 3 bake-off).
- **Human Playtester Kit:** [`PLAYTEST_GUIDE.md`](PLAYTEST_GUIDE.md) & [`docs/PLAYTEST_FEEDBACK_FORM.md`](docs/PLAYTEST_FEEDBACK_FORM.md) — Zero-friction HTML5/Web & Windows playtest launch guide, 6-order Latin-square schedule, 3-min silence rule, and blind survey.
- **Master Roadmap:** [`PLAN.md`](PLAN.md) — Verified 2027 Valve calendar plan (`Mar 26–Apr 4` Coming Soon -> `Jun 14–21` Next Fest -> `Oct 12` Baseline / `Aug 24` Fast-Track 1.0) with quantitative pass/fail exit gates.
- **Studio Rules & Godot 4.4 Standards:** [`AGENTS.md`](AGENTS.md) — Non-negotiable design rules, deterministic `Vector2i` Model-View architecture, `godot --headless` & `gdtoolkit==4.3.1` CI gates, Demo-to-1.0 Parity Lock, Zero-AI-Art Escape Hatch, and Valve Jan 2026 AI disclosure rules.
- **Decision Log (ADRs):** [`DECISIONS.md`](DECISIONS.md) — Evidence-backed architectural, market, self-published reality, pricing, budget (`$300 Target Max`), and concept selection decisions (`ADR-001`–`ADR-008`).

---

## Repository Map

### Phase 1: Steam Market Intelligence (Completed — Dec 25, 2026)
- **Final Opportunity Report:** [`reports/steam_market_report.md`](reports/steam_market_report.md) — Unbiased `6,163`-title 2024–2026 Steam indie census, `556` enriched paid titles, `572` mined helpful negative reviews across `30` winners, and Top 3 ranked market gaps.
- **Structured Data Exports ([`data/exports/`](data/exports/)):**
  - [`niche_saturation_demand_matrix.csv`](data/exports/niche_saturation_demand_matrix.csv) — Saturation vs. 10k+ hit rates & Opportunity Index across 7 niches (`907` matched-niche multi-tag rollup over `556` unique enriched paid titles).
  - [`tag_combination_matrix.csv`](data/exports/tag_combination_matrix.csv) — 16 cross-tag mechanical combinations ranked by hit rate & est. gross revenue.
  - [`sweet_spot_profile.csv`](data/exports/sweet_spot_profile.csv) — Price band, visual style, and CJK/global localization lift across 556 paid titles.
  - [`pain_point_frequency_by_niche.csv`](data/exports/pain_point_frequency_by_niche.csv) — Negative review complaint frequency, 2-hour refund churn, and veteran burnout by niche.
  - [`top_15_indie_hits.csv`](data/exports/top_15_indie_hits.csv) — Comparable 35K–250K est. unit winners and complaint summaries.
  - [`top_winners_negative_reviews.csv`](data/exports/top_winners_negative_reviews.csv) — All 572 mined negative reviews with tagged complaint categories.
  - [`steam_games_enriched.csv`](data/exports/steam_games_enriched.csv) & [`steam_discovery_census.csv`](data/exports/steam_discovery_census.csv) — Full enriched & census tables (`analysis_summary.json` summary rollup).
- **Analysis Pipeline ([`scripts/`](scripts/)):**
  - [`collect_steam_data.py`](scripts/collect_steam_data.py) — Public Steam Store / WebAPI / SteamSpy data collector.
  - [`fetch_reviews.py`](scripts/fetch_reviews.py) — Valve `IUserReviewsService` helpful negative review miner.
  - [`analyze_market.py`](scripts/analyze_market.py) — Boxleiter calibration, cohort aggregation, and CSV/JSON exporter.
  - [`db.py`](scripts/db.py) — Local SQLite schema helper (`data/steam_market.db` is gitignored).

### Phase 2: Concept Funnel, Architecture, GTM & Quality Gate (Completed — PR #1 Merged)
- [`docs/01_concept_funnel_10.md`](docs/01_concept_funnel_10.md) — 10 market-grounded original concepts, recalibrated 100-point matrix, and Top 3 finalists (**BRINEWORKS `92`**, **LANTERN CHARTER `87`**, **REDLINE DOCKET `86`**) with trimmed Oct 2027 MVP scopes & word caps.
- [`docs/02_top3_prototype_specs.md`](docs/02_top3_prototype_specs.md) — Python/CSP-verified 5-minute playable micro-prototype specs, 65-citation Phase 1 pain-point traceability, Godot 4.4 deterministic architectures, Zero-AI-Art Escape Hatch, Demo-to-1.0 Parity Lock, and Dual Live/Async playtest protocol.
- [`docs/03_gtm_and_budget.md`](docs/03_gtm_and_budget.md) — De-inflated 10k paid-buyer wishlist/Next Fest funnel (`Oct 12` Baseline / `Aug 24` Fast-Track), stage-gated `$100/$200/$300` budget tiers (100% human graphic capsule, staged `6->12` lang rollout), `60–100` AI-screened creators, and Valve Jan 2026 AI disclosure.
- [`docs/04_iteration_scoring_log.md`](docs/04_iteration_scoring_log.md) — Independent adversarial `@critic` audit log, brutal Pre-Mortems for all Top 3 finalists, and rubric progression (`76.0` -> **`93.5 / 100` GATE PASSED**, all 6 categories `>= 92.5%`).
- [`docs/05_phase3_prototype_backlog.md`](docs/05_phase3_prototype_backlog.md) & [`docs/05_phase3_prototype_backlog.json`](docs/05_phase3_prototype_backlog.json) — 34 atomic P0/P1/P2 GitHub-Issue-ready tasks (`24 P0`, `7 P1`, `3 P2`, validated acyclic DAG).

### Phase 3–6 Workspace, Playtest Kit & Issue Templates
- [`prototypes/`](prototypes/) — Isolated 5-minute Godot 4.4 micro-prototypes (`brineworks`, `redline_docket`, `lantern_charter`, plus `shared/` headless QA/telemetry harness & `scripts/sync_shared.py`).
- [`docs/phase3_github_issues.json`](docs/phase3_github_issues.json) — Live GitHub Issue mapping for all 34 Phase 3 tasks.
- [`docs/06_phase3_prototype_scoring_log.md`](docs/06_phase3_prototype_scoring_log.md) — Independent `@critic` Phase 3 prototype QA & playability gate log (`>= 88/100` across all 3 builds).
- [`PLAYTEST_GUIDE.md`](PLAYTEST_GUIDE.md) & [`docs/PLAYTEST_FEEDBACK_FORM.md`](docs/PLAYTEST_FEEDBACK_FORM.md) — Human bake-off guide, Latin-square schedule, and blind survey template (HTML5/Web + Windows binaries hosted on GitHub Pre-Release `phase-3-playtest-v0.1`).
- [`game/`](game/) — Promoted Phase 3 winner (Phase 4 vertical slice -> Phase 5 Next Fest demo -> Phase 6 complete 1.0 launch).
- [`.github/ISSUE_TEMPLATE/prototype_task.md`](.github/ISSUE_TEMPLATE/prototype_task.md) — Standardized engineering/art/QA task template for Phase 3+ builds.
- [`.github/ISSUE_TEMPLATE/playtest_report.md`](.github/ISSUE_TEMPLATE/playtest_report.md) — Standardized human playtest scoring & bug report template.

---

## Core Non-Negotiables
1. **Zero "Brain Rot":** No loot boxes, gacha, daily streaks, FOMO timers, or endless mindless idle loops. Real thinking, real strategy/deduction, and a real ending/win state.
2. **Zero-Gaps Execution Fit:** Godot 4 2D/isometric + deterministic headless `src/sim/` + Nano Banana 3 palette-locked pipeline + `/swarm`. Zero 3D rigging, zero real-time netcode, zero massive prose novels.
3. **Evidence & Transparency:** Strict separation of exact Steam metrics vs. Boxleiter estimates vs. projections, zero visible AI art artifacts, and proactive Valve Pre-Generated AI Content disclosure.
