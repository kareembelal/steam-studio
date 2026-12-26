# Phase 3 Playtest Builds (HTML5 / Web v0.1)

Isolated orphan branch holding the three **12 MB single-threaded Godot 4.4 HTML5/Web** playtest packages so `main` and `phase-3-micro-prototypes` stay lightweight.

## Direct Downloads
- **BRINEWORKS (94.0 / 100):** https://github.com/kareembelal/steam-studio/raw/phase-3-playtest-builds/brineworks-web.zip
- **REDLINE DOCKET (97.0 / 100):** https://github.com/kareembelal/steam-studio/raw/phase-3-playtest-builds/redline_docket-web.zip
- **LANTERN CHARTER (95.0 / 100):** https://github.com/kareembelal/steam-studio/raw/phase-3-playtest-builds/lantern_charter-web.zip

## How to Play (Zero Install)
- **itch.io:** Upload each `.zip` as an HTML5 project and check **"This file will be played in the browser"** (single-threaded build — no SharedArrayBuffer / COOP/COEP headers required).
- **Local browser test:**
  ```bash
  unzip brineworks-web.zip -d brineworks-web && python3 -m http.server 8080 -d brineworks-web
  # Open http://localhost:8080
  ```

See `PLAYTEST_GUIDE.md` and `docs/PLAYTEST_FEEDBACK_FORM.md` on `phase-3-micro-prototypes` / `main`. Windows `.exe` builds and heavy soak/CSP/perf/polish passes are deferred to Phase 4 per `ADR-009`.
