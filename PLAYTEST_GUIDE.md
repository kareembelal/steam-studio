# PLAYTEST_GUIDE.md — Phase 3 Blind Micro-Prototype Bake-Off Guide

> **Welcome, Founding Playtester!**  
> You are helping choose which **ONE** of three original 5-minute PC strategy/puzzle micro-prototypes becomes our studio's full 2027 Steam release. Your brutally honest reaction—especially confusion, boredom, or *"aha!"* moments—is worth more than months of guesswork.  
> **Total Time:** `~25–30 minutes` (`3 × 5–8 min` prototypes + `6 min` quick survey) | **Zero Marketing Spam** | **Reward:** Credited under *"Founding Playtesters"* in 1.0 + **1 free Steam 1.0 launch key**.

---

## 1. How to Launch the 3 Builds (Zero-Friction Options)

Download the three `12 MB` single-threaded HTML5/Web packages from our **GitHub Pre-Release `phase-3-playtest-v0.1`** / isolated [`phase-3-playtest-builds`](https://github.com/kareembelal/steam-studio/tree/phase-3-playtest-builds) branch (or use itch.io links shared by the owner):
- **Direct Downloads:** [brineworks-web.zip](https://github.com/kareembelal/steam-studio/raw/phase-3-playtest-builds/brineworks-web.zip) · [redline_docket-web.zip](https://github.com/kareembelal/steam-studio/raw/phase-3-playtest-builds/redline_docket-web.zip) · [lantern_charter-web.zip](https://github.com/kareembelal/steam-studio/raw/phase-3-playtest-builds/lantern_charter-web.zip)

### Option A — Play in Browser (HTML5 / Web — Fastest, Zero Install!)
- **Via itch.io / hosted link (Recommended):** Click the private URL for each prototype in your assigned order below. Works on Chrome, Firefox, Edge, and Safari (single-threaded Godot 4.4 Web export — no special browser flags needed).
- **Or run a downloaded `*-web.zip` locally in 10 seconds:**
  ```bash
  unzip brineworks-web.zip -d brineworks-web && cd brineworks-web
  python3 -m http.server 8080
  # Open http://localhost:8080 in your browser
  ```

### Option B — Windows Desktop *(Deferred to Phase 4 per `ADR-009`)*
Native Windows `.exe` builds are deferred until humans select the Phase 4 winner from the HTML5/Web bake-off above (to build locally later: `bash scripts/export_prototypes.sh <proto>`).

> **First Prompt on Every Build:** Enter your assigned **Tester ID** (e.g., `T-01`) on the title screen so the local telemetry log tags your run cleanly.

---

## 2. Counterbalanced 6-Order Latin-Square Schedule (Eliminates Order Fatigue)

The Host assigns each tester a row below so all three games are tested equally in 1st, 2nd, and 3rd position (`A = BRINEWORKS`, `B = REDLINE DOCKET`, `C = LANTERN CHARTER`):

| Tester ID | Session Mode | Assigned Play Order | 1st Prototype | 2nd Prototype | 3rd Prototype |
| :-: | :--- | :-: | :--- | :--- | :--- |
| **`T-01`** | Live Discord (25m) | `A → B → C` | **BRINEWORKS** | **REDLINE DOCKET** | **LANTERN CHARTER** |
| **`T-02`** | Live Discord (25m) | `A → C → B` | **BRINEWORKS** | **LANTERN CHARTER** | **REDLINE DOCKET** |
| **`T-03`** | Live Discord (25m) | `B → A → C` | **REDLINE DOCKET** | **BRINEWORKS** | **LANTERN CHARTER** |
| **`T-04`** | Async Video (OBS) | `B → C → A` | **REDLINE DOCKET** | **LANTERN CHARTER** | **BRINEWORKS** |
| **`T-05`** | Async Video (OBS) | `C → A → B` | **LANTERN CHARTER** | **BRINEWORKS** | **REDLINE DOCKET** |
| **`T-06`** | Async Video (OBS) | `C → B → A` | **LANTERN CHARTER** | **REDLINE DOCKET** | **BRINEWORKS** |
| **`T-07`** | Live Discord (25m) | `A → B → C` | **BRINEWORKS** | **REDLINE DOCKET** | **LANTERN CHARTER** |
| **`T-08`** | Async Video (OBS) | `B → C → A` | **REDLINE DOCKET** | **LANTERN CHARTER** | **BRINEWORKS** |
| **`T-09`** | Live Discord (25m) | `C → A → B` | **LANTERN CHARTER** | **BRINEWORKS** | **REDLINE DOCKET** |
| **`T-10`** | Async Video (OBS) | `A → C → B` | **BRINEWORKS** | **LANTERN CHARTER** | **REDLINE DOCKET** |

---

## 3. Unified Testing Rules (Live & Async Modes)

1. **Think Aloud Naturally:** Say whatever crosses your mind (*"Wait, what does Bittern do?"*, *"Oh! Sato was alone in Lobby!"*, *"This button feels tiny"*). If testing **Async**, record your screen + mic with **OBS Studio** or **Steam Game Recording** (1080p or 720p, unlisted YouTube/Google Drive link).
2. **The 3-Minute Zero-Coaching Silence Rule (`0:00–3:00`):**
   - Launch each prototype **completely cold** (do NOT read design docs beforehand!).
   - For the first **3 minutes**, the Host stays **100% silent** and gives zero hints—we need to measure where real Steam buyers get stuck before the 2-hour refund window.
   - Only ask for (or accept) a hint if you stall for **`> 90 seconds`** or hit a bug.
3. **5–8 Minute Play Window per Build:** Play until you reach the **Win or Loss** screen (or hit the **8-minute cap**).
4. **Score Immediately After Each Build:** Fill out that prototype's section in [`docs/PLAYTEST_FEEDBACK_FORM.md`](docs/PLAYTEST_FEEDBACK_FORM.md) **BEFORE** opening the next build so memories don't blur together!
5. **Final Forced Choice:** After playing all 3, fill out Part 3 (Rank `#1 Winner`, `#2 Runner-Up`, `#3 Cut`) and tell us honestly which ONE you'd wishlist on Steam today.

---

## 4. Quick Controls Reference (Zero Spoilers)

All three builds support **Atomic Save & Exit Anywhere (`ESC`)**, **UI Scale (`85%–140%`)**, **Skip Hints toggle**, and **1-click Undo (`Z` / `Ctrl+Z`)**:

| Prototype | Core Controls | Special Shortcuts |
| :--- | :--- | :--- |
| **BRINEWORKS**<br>*(Isometric Tidal Factory × Colony)* | Left-Click place/select · Right-Click/Drag or WASD pan · Mouse Wheel zoom · `Space` Pause/Resume | **`B`** Minute-1 Blueprint Stamp · **`M`** 1-Click District Drag-Relocate *(click-start / click-end supported!)* · **`H`** Flow Bottleneck Heatmap · **`T`** Tide Forecast · **`Z`** Undo · **`ESC`** Pause/Save |
| **REDLINE DOCKET**<br>*(1978 Forensics Workbench)* | 100% Point-and-Click / Tap (zero mandatory drag!) · Click any Punch-Log row to snap the `11:00–11:30` Timeline Scrubber | **`R`** Pin/Unpin Red-Thread Contradiction · **`← / →`** `-1m / +1m` Timeline step · **`1 / 2 / 3`** Switch Right Instrument Tabs · **`Z`** Undo · **`ESC`** Pause/Save |
| **LANTERN CHARTER**<br>*(Turn-Based Ward × Frontier)* | Left-Click place building or dispatch squad · Hover any tile/node for exact before/after preview | **`Tab`** Toggle Ward ↔ Frontier Map · **`E`** Charter Supply Exchange (`1×/season`) · **`Z`** Free Build Undo · **`ESC`** Pause/Save |

---

## 5. Exporting Your Privacy-Safe Local Telemetry JSON

Our builds contain **zero network sockets or hidden analytics**—everything stays strictly local on your machine until you send it to us:

- **On Web (HTML5 / Browser):** At the Win/Loss screen (or Pause menu), click **`Copy Telemetry JSON`** (copies `playtest_<proto>_<tester_id>.json` straight to your clipboard) OR **`Download Telemetry JSON`** and paste/attach it in your feedback form!
- **On Windows / Linux Desktop:** Click **`Copy Log Folder Path`** on the Win/Loss screen, or grab the 3 files directly from:
  - **Windows:** `%APPDATA%\Godot\app_userdata\<PrototypeName>\playtest_logs\playtest_<proto>_<tester_id>.json`
  - **Linux / Steam Deck:** `~/.local/share/godot/app_userdata/<PrototypeName>/playtest_logs/playtest_<proto>_<tester_id>.json`
- Expected filenames: `playtest_brineworks_<tester_id>.json`, `playtest_redline_docket_<tester_id>.json`, `playtest_lantern_charter_<tester_id>.json`.

---

## 6. Host Scoring Gate Summary (Owner Reference — `PLAN.md` & `docs/02` §5.2)

Archive all returned surveys + JSON logs under `docs/playtest_results/wave1/` and run `python3 prototypes/shared/aggregate_playtests.py` (`PT-04`):

| Gate Metric | Pass Target for Phase 4 Winner | Kill / Contingency Trigger |
| :--- | :--- | :--- |
| **Wishlist Intent (`$16.99–$19.99`)** | **`>= 70%`** `"Yes — Definitely"` | `< 50%` across all 3 -> pause Phase 4 for 10-day iteration + 5 fresh testers |
| **Strategic / Logical Agency (Zero Brain-Rot)** | **`>= 4.0 / 5.0`** mean | `< 3.5 / 5.0` or `> 40%` report shallow/brute-force loop |
| **First-3-Min Clarity & UI Readability** | **`>= 3.8 / 5.0`** AND **`<= 20%`** stuck in 0:00–3:00 | `> 40%` stall/confused despite heatmap/scrubber/preview |
| **Visual Cohesion & AI-Artifact Audit** | **`>= 3.8 / 5.0`** AND `<= 1` flagged AI artifact | **`> 1` tester flags "looks AI-generated / cheap"** -> **AUTOMATIC Zero-AI-Art Escape Hatch** in Phase 4! |
| **Win/Loss Completion & Hook** | **`>= 60%`** finish inside 8m; Q5 **`>= 3.8 / 5.0`** | `> 40%` quit early out of boredom/reading fatigue |
| **Weighted Forced-Choice Rank** | Highest total (`#1 = 3 pts`, `#2 = 1 pt`, `#3 = 0 pts`) | Tie (`<=10%`) breaks on `"Would pay $16.99–$19.99"` Yes %, then lower Oct 12 scope risk |
| **Technical Stability** | **`0` crashes**, **`0` softlocks**, `p99 FPS >= 60` | Any reproducible save corruption or progression blocker |
