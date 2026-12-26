# HANDOFF.md — Phase 3 Final State (<60 lines)

## Current State
- **Branch:** `phase-3-micro-prototypes` -> PR #2 to `main` (STOP here — do NOT start Phase 4)
- **Active Phase:** Phase 3 Build & QA Gate **COMPLETE** (`ADR-009` Web-only scope cut); awaiting human playtest bake-off.

## Done
- Phase 1 Steam Analysis (`00e17bb`) & Phase 2 Funnel/Specs/GTM (`37c8a75`, Critic `93.5/100`).
- Stream 0 (`SH-01..07`, Issues `#2–#8` closed): Godot `4.4-stable`, export templates, `gdtoolkit==4.3.1`, `prototypes/shared/`, CI, `ADR-009` (`d3afb97`).
- All 3 prototypes built, verified & committed: `brineworks` (`8758467`, `248/248`), `redline_docket` (`53923a7`, `646/646`), `lantern_charter` (`87f1ab3`, `5280/5280`).
- All 3 single-threaded HTML5/Web exports (`12 MB` each) pushed to orphan branch `phase-3-playtest-builds` & linked from Pre-Release `phase-3-playtest-v0.1`.
- Critic `ADR-009` audit complete (`docs/06_phase3_prototype_scoring_log.md`) — ALL 3 `>= 88/100`.
- `PLAYTEST_GUIDE.md` & `docs/PLAYTEST_FEEDBACK_FORM.md` finalized; **31/34 GitHub Issues closed** (`PT-03..05` `#33–#35` open w/ `awaiting-human-playtest`).

## Remaining
- **`PT-03` (`#33`):** Run 5–10 human blind playtests using `PLAYTEST_GUIDE.md` & `docs/PLAYTEST_FEEDBACK_FORM.md`.
- **`PT-04` (`#34`):** Aggregate Wave 1 scores + local telemetry JSONs.
- **`PT-05` (`#35`):** Crown 1 Phase 4 winner & unlock Phase 4 vertical slice.
- Deferred to Phase 4 (`ADR-009`): soak/CSP/perf suites, Windows `.exe` exports, audio/visual polish.

## How to Run and Test
- Local Web playtest: `unzip <proto>-web.zip -d <proto>-web && python3 -m http.server 8080 -d <proto>-web` (open `http://localhost:8080`)
- Headless boot: `godot --headless --path prototypes/<proto> --quit-after 1`
- Smoke tests: `godot --headless --path prototypes/<proto> -s res://tests/run_tests.gd`
- Re-export Web: `bash scripts/export_prototypes.sh --web-only <proto>`
- Web builds (`phase-3-playtest-builds`): `https://github.com/kareembelal/steam-studio/tree/phase-3-playtest-builds`
- Pre-Release notes: `https://github.com/kareembelal/steam-studio/releases/tag/phase-3-playtest-v0.1`

## Critic Scores (`ADR-009` Rubric, Pass >= 88/100)
- `brineworks`: **94.0 / 100 — PASS** (`Loop 27/30 | Tests 25/25 | Hook 18.5/20 | Web 14.5/15 | Spec 9/10`)
- `redline_docket`: **97.0 / 100 — PASS** (`Loop 28.5/30 | Tests 25/25 | Hook 19/20 | Web 15/15 | Spec 9.5/10`)
- `lantern_charter`: **95.0 / 100 — PASS** (`Loop 28/30 | Tests 25/25 | Hook 18.5/20 | Web 14.5/15 | Spec 9/10`)

## Open Decisions
- Which single prototype human playtesters pick as the Phase 4 winner.
- Whether to expand Capsule/Trailer budget above `$300 Target Max` after playtesting.

## Next Step
- Owner merges PR #2, sends the 3 itch.io / Pre-Release HTML5 Web links + `PLAYTEST_GUIDE.md` to 5–10 playtesters, and reports the winning prototype before starting Phase 4.
