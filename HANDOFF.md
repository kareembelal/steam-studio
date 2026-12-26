# HANDOFF.md — Phase 3 Live State (<60 lines)

## Current State
- **Branch:** `phase-3-micro-prototypes` (from merged `main` `37c8a75`, Checkpoint 1 `4e9269f`)
- **Active Phase:** Phase 3 Throwaway Micro-Prototypes (`ADR-009` scope cut active)
- **Active Rule:** Sequential 1 worker at a time (`brineworks-dev` -> `redline-dev` -> `lantern-dev` -> `critic`); Web HTML5 only; commit+push after each task.

## Done
- Phase 1 Steam analysis (`00e17bb`) & Phase 2 Funnel/Specs/GTM (`37c8a75`, Critic `93.5/100`).
- Stream 0 (`SH-01..07`, Issues `#2–#8` closed): Godot `4.4-stable`, export templates, `gdtoolkit==4.3.1`, `prototypes/shared/`, CI, `PLAYTEST_GUIDE.md`, 34 GitHub Issues (`#2–#35`).
- `ADR-009` scope cut + updated 100-pt Critic rubric (`>=88` pass) logged in `DECISIONS.md` & `AGENTS.md`.
- `scripts/export_prototypes.sh` supports `--web-only`.
- Uncommitted drafts exist for all 3 prototypes (`brineworks` tests 248/248, `redline_docket` tests 646/646, `lantern_charter` tests 5280/5280).

## Remaining
- Finish `brineworks`: fix boot parse errors, 5 `gdlint` + 1 `tr()` + `gdformat`, clean `.translation`, Web export.
- Finish `redline_docket`: run Web export + verify.
- Finish `lantern_charter`: `gdformat` 1 file, clean `.translation`, Web export.
- Run `critic` audit once (`docs/06_phase3_prototype_scoring_log.md`), fix any `<88` items only.
- Upload 3 Web `.zip` builds to GitHub Pre-Release `phase-3-playtest-v0.1`, close `PT-01/02`, open PR #2, STOP (no Phase 4).

## How to Run and Test
- Boot: `godot --headless --path prototypes/<proto> --quit-after 1`
- Smoke tests: `godot --headless --path prototypes/<proto> -s res://tests/run_tests.gd`
- Web export: `bash scripts/export_prototypes.sh --web-only <proto>`
- Deferred (`ADR-009`): `run_soak.gd`, `verify_case_solvability.gd`, `run_perf_bench.gd`, Windows `.exe`, audio/visual polish.

## Critic Scores (Pass >= 88/100, `ADR-009` Rubric)
- `brineworks`: pending
- `redline_docket`: pending
- `lantern_charter`: pending

## Open Decisions
- None for Phase 3; human playtest bake-off (`PT-03..05`) picks Phase 4 winner.

## Next Step
- Wake `@brineworks-dev` to fix remaining defects and produce `exports/brineworks-web.zip`.
