# HANDOFF.md — Phase 3 Live State (<60 lines)

## Current State
- **Branch:** `phase-3-micro-prototypes` (from merged `main` `37c8a75`)
- **Active Phase:** Phase 3 Throwaway Micro-Prototypes (`ADR-009` scope cut active)
- **Active Rule:** Sequential 1 worker at a time (`redline-dev` -> `lantern-dev` -> `critic`); Web HTML5 only; commit+push after each task.

## Done
- Phase 1 (`00e17bb`) & Phase 2 (`37c8a75`, Critic `93.5/100`).
- Stream 0 (`SH-01..07`, Issues `#2–#8` closed) + `ADR-009` + `--web-only` export (`d3afb97`).
- **`brineworks`** (`P1-01..08`, Issues `#9–#16`): boot OK, `run_tests.gd` **248/248 PASS** (`C-01` & Gold Par `@C10`), `gdformat`/`gdlint`/`check_i18n`/`check_copy`/`postprocess_sprite` OK, `exports/brineworks-web.zip` (`12M`).

## Remaining
- Finish `redline_docket`: run `--web-only` Web export + verify.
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
- Wake `@redline-dev` to produce and verify `exports/redline_docket-web.zip`.
