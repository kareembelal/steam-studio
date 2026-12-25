# Steam GTM, Pricing, Playtesting & Budget Strategy (`$50–$300 USD`) — Iteration 2

**Document Owner:** Steam GTM, Pricing, Playtesting & Budget Strategist (`@gtm-lead`)  
**Date:** December 25, 2026 *(Iteration 2 — Mitigates Critic Audit `M-08`, `M-09`, `M-10` & Pre-Mortem Risks)*  
**Commercial North Star:** **10,000 Paid Steam Buyers within 90 days of 1.0 launch** *(Free Demo Players tracked strictly as a separate secondary reach metric—never conflated)*  
**Verified 2027 Valve Calendar:** **Steam Spring Sale Mar 18–25, 2027** → **Coming Soon LIVE Mar 26 – Apr 4, 2027** → **SNF Registration Cutoff Apr 25, 2027** → **Early Public Demo May 18, 2027** *(submitted Apr 26)* → **Steam Next Fest June 14–21, 2027** *(Feb 2027 Next Fest **cancelled by Valve**)* → **Baseline Complete 1.0 Launch: Tue, Oct 12, 2027** *(Conditional Green Fast-Track: **Tue, Aug 24, 2027**)*  
**Hard Constraints:** **`$50–$300 USD`** total human-leverage cash cap *(CRITICAL REALITY CHECK: mandatory Steam Direct App Fee alone is **`$100 USD`** → stage-gated plans at **`$100 Floor` / `$200 Lean` / `$300 Target Max`**)* · **`5–10 hours/week`** Human Owner hard ceiling · Complete 1.0 release (NO Early Access) · Zero Brain-Rot · Honest Valve Jan 2026 AI Disclosure + Zero-AI-Art Escape Hatch.

---

## Epistemological Legend (Metric Hygiene Standard)

Every quantitative figure in this strategy is explicitly labeled by source type so projections are never confused with empirical Steam ground truth:

- **`[EXACT — Phase 1 CSV]`** — Directly measured from Valve Steam API / Storefront API / SteamSpy in Phase 1 exports (`data/exports/niche_saturation_demand_matrix.csv`, `sweet_spot_profile.csv`, `tag_combination_matrix.csv`, `top_15_indie_hits.csv`, `steam_games_enriched.csv`, `pain_point_frequency_by_niche.csv`, `top_winners_negative_reviews.csv`).
- **`[EST. — Phase 1 Boxleiter]`** — Estimated units sold and gross revenue modeled in Phase 1 (`est_units_sold`, `est_gross_revenue_usd` using `YearBase × PriceFactor × SentimentFactor` and `0.72` revenue realization factor before Steam's 30% cut).
- **`[INDUSTRY BENCHMARK]`** — Published third-party Steam market research (Chris Zukowski / *HowToMarketAGame* 2025–2026 Next Fest & wishlist-inflation studies; *GameDiscoverCo* 2024–2026 conversion datasets; official *Valve Steamworks* 2026–2027 documentation).
- **`[PROJECTION]`** — Forward-looking studio scenarios, funnel milestones, and unit-economics models for our 2027 launch.

> **Data-Hygiene Note on Phase 1 Rollups (`M-08` Verified):** `data/exports/niche_saturation_demand_matrix.csv` sums to **`907`** across its `enriched_paid_sample` column because it aggregates the **`556`** unique enriched paid titles by **`matched_niches` multi-tag membership** (Colony Sim `n=86`, Automation `n=78`, Deduction `n=73`, etc.). True mutually exclusive **`primary_niche`** counts in `data/exports/steam_games_enriched.csv` sum to exactly **`556`** (Deckbuilder `137`, Turn-Based Tactics `102`, Deduction / Mystery `73`, Colony Sim / City Builder `73`, Systemic Strategy `59`, Automation / Factory `58`, Tactical Roguelike `54`). Meanwhile, `reports/steam_market_report.md` Table 1A reflects an older stale multi-tag rollup whose 10k+ winner medians (`$1.10M / $1.39M / $727.4K`) exceed canonical CSV values (`$459.1K / $677.0K / $337.5K`). Both match identically on all 36-month unbiased census saturation counts (`6,163` total non-excluded releases), unbiased census 10k+ hit rates (`8.0%`, `8.0%`, `7.3%`), exact median prices, and sample median gross revenues. **All tables below cite canonical CSV values directly.**

---

## 1. Phase 1 Commercial Grounding & The Self-Published Reality Check

### 1.1 Commercial Sweet-Spot Evidence (`data/exports/sweet_spot_profile.csv` & `steam_games_enriched.csv`)

Across all **`556`** deeply enriched 2024–2026 paid Steam indie titles (`184` crossing `10,000+` estimated units, `33.1%` enriched-sample hit rate `[EST. — Phase 1 Boxleiter]` — contrasted against unbiased 6,163-title census odds of **`7.3%–8.0%`** in our target lanes):

| Commercial Lever | Phase 1 Ground Truth (`sweet_spot_profile.csv` / `steam_games_enriched.csv`) | Binding GTM Rule for Our Studio |
| :--- | :--- | :--- |
| **Price Band — Avoid Sub-`$10` Trap** | `$3.00–$9.99` (`n=210`): **`21.0%`** est. ≥10k, **`$7.2K`** est. med gross. `$10.00–$14.99` (`n=156`): `26.3%`, `$35.3K`. **`$15.00–$19.99`** (`n=126`): **`47.6%`** est. ≥10k, **`$115.6K`** est. med gross. **`$20.00–$24.99`** (`n=40`): **`52.5%`**, **`$203.9K`** `[EXACT/EST. — Phase 1 CSV]`. Top exact prices among all `184` 10k+ hits: **`$19.99`** (`42` hits), **`$14.99`** (`28`), `$9.99` (`19`), **`$24.99`** (`18`), `$29.99` (`10`), **`$17.99`** (`9`) `[EXACT — Phase 1 CSV]`. | **Hard floor: never list below `$14.99`.** Price our Top 3 finalists strictly in **`$16.99–$19.99`** (`$15.29–$17.99` launch week) to signal core-strategy depth and protect unit economics. |
| **Localization — 3.7× Revenue Lift** | **English-only (1 lang)** (`n=79`): `30.4%` est. ≥10k, **`$23.8K`** est. med gross. **6–10 langs (Global/CJK)** (`n=143`): **`32.2%`**, **`$59.1K`** (`2.48×` English-only). **11+ langs (Full Global)** (`n=198`): **`43.9%`** est. ≥10k, **`$87.1K`** est. med gross (**`3.66×`** English-only!) `[EXACT/EST. — Phase 1 CSV]`. Among 10k+ winners by `primary_niche`, CJK support appears in **`100.0%`** (`30/30`) of Colony Sim hits, **`90.0%`** (`18/20`) of Automation hits, and **`68.4%`** (`26/38`) of Deduction hits `[EXACT — Phase 1 CSV]`. | **Staged 6 → 12 Global Rollout (Zero Unverified Volunteer Flake):** Ship **6 verified languages incl. `ZH-CN`/`JA`** at 1.0 (capturing the `6–10` lang `$59.1K` tier cleanly on `$55` QA + trimmed `<3.5k–6.5k` word caps), then expand to **11–12 verified languages** in **Day-30 Update 1.1** funded directly out of early launch revenue! |
| **Release Seasonality (Aug–Oct Advantage)** | In `steam_games_enriched.csv`, sample 10k+ hit rates by release month are **August `40.0%`** (`20/50`), **September `40.0%`** (`20/50`), and **October `34.9%`** (`15/43`) vs. crowded Q4 holiday months **November `25.4%`** (`17/67`) and **December `11.8%`** (`4/34`) `[EXACT/EST. — Phase 1 CSV]`. | Launching **mid-October 2027 (Baseline)** or **late August 2027 (Fast-Track)** avoids both Summer Sale fatigue (late June–July) and November–December AAA/Winter Sale burial. |
| **Early Access Backlash vs. Complete 1.0** | Early Access friction appears in **`53.8%`** of Automation negative reviews and **`39.7%`** of Colony Sim negative reviews (*Space Haven*, *Becastled*), vs. **`0.0%`** in Deduction / Mystery (`pain_point_frequency_by_niche.csv`) `[EXACT — Phase 1 CSV]`. | **Ship Complete 1.0 ONLY (zero Early Access).** Trimmed, high-polish complete campaigns (`8–22h` + replayability) eliminate EA skepticism and trigger immediate full-release Steam visibility. |

### 1.2 Honest Self-Published vs. Publisher-Backed Reality (`data/exports/steam_games_enriched.csv`, `M-08` Verified)

We will **not** pretend self-publishing on `$300` matches the automatic distribution lift of Hooded Horse, Raw Fury, or Playstack. Exact breakdown across all **`556`** titles in `steam_games_enriched.csv` (`293 + 262 + 1 = 556`):

- **Self-Published (`developers.lower() == publishers.lower()`, `n=293`; `292` exact matches + `1` case-variant *CLOUD DWELLERS* `XinZhi`/`Xinzhi`):** **`26.6%`** crossed 10k est. units (`78/293`), **`$28,939`** est. median gross `[EXACT/EST. — Phase 1 CSV]`.
- **External Publisher-Backed (`publishers != ""` & `developers.lower() != publishers.lower()`, `n=262`):** **`40.5%`** crossed 10k est. units (`106/262`), **`$62,282`** est. median gross `[EXACT/EST. — Phase 1 CSV]`.
- **Blank Publisher Field (`n=1`, *魔堡乱斗*, `0` units):** Counting this 1 row under non-matching yields `n=263` (`40.3%`, `$61,728`), or under self-published yields `n=294` (`26.5%`, `$28,742`).

**Strategic Implication:** Self-published studios face a **`~14` percentage-point hit-rate penalty** (`26.6%` vs `40.5%`) and **`>2×` lower median revenue**—which is WHY our plan avoids hyped 5-week fantasy timelines, uses **Window B (`Oct 12, 2027`)** as our realistic baseline, and keeps a **zero-upfront boutique marketing/CJK partner option** open post-Next Fest! At the same time, **self-published indies regularly break 40K–175K+ units across all three Top 3 lanes** (`steam_games_enriched.csv`):

| Self-Published Comparable Hit | Niche Lane | Exact List Price | Exact Langs (CJK) | Exact Reviews (`% Pos`) | **EST.** Units Sold | **EST.** Gross Rev | GTM Lesson for Our Studio |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Space Haven** *(May 2026 1.0)* | Colony Sim | `$24.99` | `13` (Yes) | `6,264` (`84.9%`) | `~172.9K` | `~$3.11M` | Clear isometric systemic fantasy carries premium `$20+` price. |
| **Duck Detective: Secret Salami** *(May 2024)* | Deduction | `$9.99` | `4` (Yes) | `4,912` (`94.9%`) | `~171.5K` | `~$1.23M` | Distinctive stylized hook + streamer readability drove viral word-of-mouth (underpriced at `$9.99`). |
| **The Roottrees are Dead** *(Jan 2025)* | Deduction | `$19.99` | `8` (Yes) | `5,358` (`96.7%`) | `~162.9K` | `~$2.34M` | Self-published 2D UI deduction hit **`$19.99`** & `$2.34M`—proves massive self-pub upside (had viral itch.io jam base + warns against AI-art slop). |
| **Defilade** *(Dec 2026)* | Systemic Strategy | `$19.00` | `2` (Yes) | `3,941` (`80.8%`) | `~118.2K` | `~$1.62M` | Sticky free demo (*"17 hours in the demo"*, `738` votes) launched a self-pub breakout—AND proves our mandatory **Demo-to-1.0 Parity Lock**. |
| **Combolands** *(Aug 2026)* | Colony / City | `$9.99` | `10` (Yes) | `2,110` (`96.7%`) | `~63.1K` | `~$454K` | Clean compact August launch + 10 langs + high positive score. |
| **Plan B: Terraform** *(Aug 2025)* | Automation + Colony | `$15.99` | `16` (Yes) | `2,010` (`91.2%`) | `~61.1K` | `~$703K` | Self-published Automation+Colony hit in August with 16 langs; proves *Brineworks*'s exact lane. |
| **Terminus: Zombie Survivors** *(Aug 2024)* | TB Strategy / Surv | `$19.99` | `13` (Yes) | `1,749` (`94.6%`) | `~58.2K` | `~$837K` | Crisp 2D turn-based systemic indie, self-published at `$19.99`, 13 langs, August release. |
| **Astro Colony** *(Jun 2026)* | Automation + Colony | `$19.99` | `13` (Yes) | `1,435` (`80.7%`) | `~43.1K` | `~$620K` | Self-published `$19.99` automation-colony hybrid with 13 langs. |

---

## 2. Brutally Honest 10,000-User Funnel Math & 2027 Wishlist Trajectory (`M-09`)

### 2.1 Defining "10,000 Steam Users Within 90 Days" (Zero Metric Gaming)

We explicitly separate **two distinct metrics** and hold our plan accountable to the **harder commercial standard**:

1. **PRIMARY NORTH STAR (Commercial Accountability): `10,000 Paid Steam Buyers` within 90 days of 1.0 launch** (`D0–D90`). At the 2026–2027 Boxleiter multiplier (`~30×`), `10,000` paid units corresponds to **`~333` exact Steam user reviews** `[EST. — Phase 1 Boxleiter]`.
2. **SECONDARY LEADING INDICATOR (Top-of-Funnel Reach): `10,000+ Combined Steam Players (Free Demo Players + Paid Buyers)`**. Useful for tracking pre-launch Next Fest validation, **never** substituted for paid unit targets to declare fake victory.

#### Unit Economics at 10,000 Paid Units (`[PROJECTION]` using Phase 1 `0.72` realization factor & Valve 30% cut)

| Finalist | List Price (USD) | Launch Week (`-10%`) | 1st Seasonal Sale (`-20%`) | Realized Gross / Unit (`×0.72`) | Net / Unit (Post-30% Steam, Pre-Tax) | **10k Units Est. Gross** | **10k Units Est. Net** | Exact Copies to Recoup `$100` Steam Fee (`$1,000` AGR) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **BRINEWORKS (`C01`)** | **`$19.99`** | `$17.99` | `$15.99` | `$14.39` | `$10.07` | **`$143,928`** | **`$100,750`** | **`70` copies** |
| **LANTERN CHARTER (`C05`)** | **`$17.99`** | `$16.19` | `$14.39` | `$12.95` | `$9.07` | **`$129,528`** | **`$90,670`** | **`78` copies** |
| **REDLINE DOCKET (`C03`)** | **`$16.99`** | `$15.29` | `$13.59` | `$12.23` | `$8.56` | **`$122,328`** | **`$85,630`** | **`82` copies** |

*(Note: Valve recoups the `$100` Steam Direct fee automatically once the app crosses `$1,000` Adjusted Gross Revenue `[INDUSTRY BENCHMARK — Steamworks Docs]`. Even `100–200` Week-1 copies immediately generate **`$856–$2,014` net revenue**, which also self-funds our Day-30 Wave 2 `6 → 12` language expansion!)*

### 2.2 Backwards-Engineering the 10,000 Paid-User Wishlist Funnel (2026 Inflation-Adjusted)

**Brutal 2026 Market Truth (`[INDUSTRY BENCHMARK]`):**
- **Wishlist Inflation Is Real:** Chris Zukowski's October 2026 *HowToMarketAGame* survey (`n=160`) proved 2023–2025 first-month sales per wishlist fell **~50%** vs. 2020–2022, yet launch wishlists remain the #1 predictor of unit sales (**`R² = 0.72`** log-log, Spearman **`0.87`**; **`R² = 0.75`** combined with last-30-day velocity) `[INDUSTRY BENCHMARK]`.
- **Week-1 Conversion Benchmarks (*GameDiscoverCo*, ~420 launches):** Median Week-1 wishlist-to-sales ratio is **`10.5%`** (`25th pct: 4.8%`, `75th pct: 26.0%`, `90th pct: 59.9%`; median for `25,000+` WL games is **`~15%`**) `[INDUSTRY BENCHMARK]`.
- **90-Day Cumulative Ratio (`[PROJECTION]`):** Combining Launch Week (`D0–D7`) + Organic Tail & Day-30 Update 1.1 (`6 → 12` langs + Steam Update Visibility Round) + **First `-20%` Seasonal Sale Wishlist Email Blast** (`D38–D65`) + Complete-the-Set Bundles typically yields **`1.8×–2.3×` Week-1 conversion** (`20%` Conservative / `30%` Standard Base / `40%` High-Execution Oct-12 Base / `50%` Upside).

#### Table 2.1 — Backwards-Engineered Launch Wishlist Scenarios for `10,000` Paid Buyers (`D0–D90`) `[PROJECTION]`

| Scenario | Assumed Week-1 Ratio (`D0–D7`) | Assumed D8–D90 Tail + Update 1.1 + `-20%` Sale | **Cumulative 90-Day WL-to-Paid Ratio** | **Required Launch-Day Wishlists** | Est. Week-1 Paid Units | Est. D8–D90 Paid Units | Est. 90-Day Paid Units | Reality Assessment |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Conservative** *(Inflation Headwind)* | `10.0%` *(~Median)* | `+10.0%` | **`20.0%`** | **`50,000`** | `5,000` | `5,000` | **`10,000`** | Modest `82%–87%` reviews; weak organic tail. Unlikely on `$300` self-pub without a publishing partner or extended runway. |
| **Standard Base (30%)** | `15.0%` *(25k+ Median)* | `+15.0%` | **`30.0%`** | **`33,500`** | `5,025` | `5,025` | **`10,050`** | Requires strong Demo breakout + viral creator pickup or Fast-Track momentum. At `25,000` Baseline WLs, `30%` yields **`7,500` paid units** (`75%` of North Star — logged honestly!). |
| **Oct 12 High-Execution Baseline (40%)** | **`18.0%`** *(Fresh high-intent demo WLs)* | **`+22.0%`** *(D30 `6→12` lang Update 1.1 + D65 Winter Sale `-20%` + Bundles)* | **`40.0%`** | **`25,000`** | **`4,500`** *(New & Trending)* | **`5,500`** *(Dec Winter Sale spike!)* | **`10,000`** | **Realistic Operating Target for Window B (`Oct 12, 2027`):** `>=91%` Positive reviews, sticky `>=45m` demo, Day-30 Update 1.1 doubling global language reach (`6→12`), and Day-65 **Steam Winter Sale `-20%`** (the #1 Steam traffic event of the year!). |
| **Upside / Breakout (50%)** | `25.0%` *(~75th Pct)* | `+25.0%` | **`50.0%`** | **`20,000`** | `5,000` | `5,000` | **`10,000`** | `>=93%` Very/Overwhelmingly Positive, sticky demo, 2+ strong mid/flagship genre YouTubers driving fresh non-wishlist launch buyers. |
| *Reality Check: Cold Launch Failure* | *`7.0%`* | *`+5.0%`* | *`12.0%`* | *`8,000` (if launched early)* | *`560`* | *`400`* | ***`960` (FAIL)*** | **Proves why `<10,000` launch wishlists is a HARD DO-NOT-LAUNCH trigger.** Launching cold guarantees commercial failure. |

### 2.3 Verified 2027 Valve Calendar & Why **Window B (`Tue, Oct 12, 2027`)** Is Our Realistic Baseline (`M-09`)

**Critical Verified 2027 Steamworks Dates (`[INDUSTRY BENCHMARK — Steamworks Upcoming Events, Nov–Dec 2026]`):**
1. **Steam Next Fest February 2027 — CANCELLED by Valve.** *Strategic Impact:* June 14–21, 2027 is the **first Next Fest of 2027**, concentrating two quarters of indie backlog AND high player traffic. We **explicitly discount** naive SNF wishlist expectations because sub-1k games will be buried and mid-tier competition will be fierce.
2. **Steam Spring Sale 2027:** **Thu, Mar 18 – Thu, Mar 25, 2027**. *Fix for Schedule Collision (`M-09`):* Launching Coming Soon **Fri, Mar 26 – Sun, Apr 4, 2027** avoids Spring Sale noise, gives **6 full weeks post-Phase-3** (`Feb 14 → Mar 26`) to finish the vertical slice, 100% human Main Capsule (`$80–$110`), and 60s gameplay trailer (`Weeks 11–12`), AND still beats the **April 25 SNF Registration Cutoff** by 3+ weeks!
3. **Valve Build Review Buffer (Nov 2026 Notice):** Up to **`12` business days** → submit Public Demo **Mon, Apr 26, 2027** (approved by **Wed, May 12** → **Early Public Demo Launch Tue, May 18, 2027**, 4 full weeks pre-SNF!); submit Baseline 1.0 RC **Tue, Sep 21, 2027** (approved by **Thu, Oct 7** → **Launch Tue, Oct 12, 2027**).
4. **Steam Next Fest June 2027:** **Mon, Jun 14 – Mon, Jun 21, 2027** *(10am PT)*.
5. **Steam Summer Sale 2027:** **Thu, Jun 24 – Thu, Jul 8, 2027** *(3 days post-SNF — explicitly modeled as a low-wishlist dead zone in Table 2.2!)*.
6. **Steam Autumn Sale 2027:** **TBD by Valve** *(permanently moved to **early October** starting in 2025; 2026 ran Oct 1–8)*.
7. **Why Window B (`Tue, Oct 12, 2027`) Is Our Realistic Operating BASELINE (with Window A `Tue, Aug 24` as Conditional Fast-Track Only):**
   - **Solves the 5.5-Week Scope Crunch:** Window A (`Aug 24`) leaves only `5.5` weeks between Post-SNF Gate (`Jun 22`) and RC Lock (`Aug 2`). **Window B (`Oct 12`) provides 13 full weeks to RC (`Jun 22 → Sep 21`)**—enough for polished Complete 1.0 execution on `5–10 hrs/wk` owner time AND realistic zero-audience wishlist building!
   - **Avoids Autumn Sale Blackout & Catches Steam Winter Sale (`-20%`):** Launching `Tue, Oct 12` (immediately after early-Oct Autumn Sale ends) runs a 14-day `-10%` launch discount (`Oct 12–26`), clears Valve's strict 30-day release cooldown on **Thu, Nov 11** (same day as our **Day-30 Update 1.1 expanding 6 → 12 languages!**), and unlocks our **first `-20%` automatic Steam wishlist notification email** right inside **Steam Winter Sale 2027 (`~Thu, Dec 16`, Day 65)**—the biggest buying week on Steam—squarely within our 90-day window (`Oct 12, 2027 – Jan 10, 2028`)!
   - **Conditional Green Fast-Track (`Window A: Tue, Aug 24, 2027`):** Unlocked **ONLY** if on June 22 we simultaneously have **`>= 18,000` post-SNF WLs** AND trimmed 1.0 RC content already locked for `Mon, Aug 2` submission (clearing 30-day cooldown `Sep 23` to catch early-Oct Autumn Sale `-20%`).

**June 2026 Steam Next Fest Benchmarks (`[INDUSTRY BENCHMARK — HowToMarketAGame, July 2026, n=119]`):**
- **`0–999` pre-fest WLs:** Median **`234`** WLs earned (`30th pct: 159`, `70th pct: 492`) → slop-pile burial.
- **`1,000–9,999` pre-fest WLs:** Median **`1,200`** earned (`70th pct: 2,000`, breakout max `42,000`).
- **`10,000–99,999` pre-fest WLs:** Median **`5,400`** earned (`70th pct: 9,700`, breakout max `31,000`).
- **Pre-Fest Momentum (`2-wk` prior adds):** `5k` base + `2k` momentum → **`46%`** odds of `3,000+` SNF WLs (`10k` base + `2k` momentum → **`56%`**; `1k` base + `500` momentum → only `10%`) `[INDUSTRY BENCHMARK]`.
- **Early Demo (`2.5×` lift) & Storefront Dominance (`68%–88%`):** Releasing the public demo weeks before SNF yields **`~2.5×`** more SNF wishlists; **`68%–88%`** of SNF wishlists come from store browsers who never boot the demo; median June 2026 demo-to-WL conversion = **`~19%`** (`<12%` = STOP & FIX) `[INDUSTRY BENCHMARK]`.

### 2.4 De-Inflated Zero-Audience Wishlist Trajectory: Baseline (`Oct 12`) vs. Fast-Track (`Aug 24`) `[PROJECTION]`

| Calendar Window | Milestone / Catalyst | **Baseline Path (`Oct 12` Launch)**<br>Delta → Cum. WLs | **Green Fast-Track (`Aug 24`)**<br>Delta → Cum. WLs | Primary Zero-Cash Acquisition Engine | Mandatory Diagnostic Check |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **Mar 26 – Apr 4, 2027** *(1.5 wks)* | **Steam "Coming Soon" LIVE** *(Post-Spring Sale; 3+ wks before Apr 25 SNF cutoff!)* | `+400` → **`400`** | `+400` → **`400`** | Honest zero-audience reveal burst: 60s gameplay trailer + 100% human graphic capsule on niche subreddits, Bluesky/X, YouTube Shorts, Steam discovery. | If `<250` WLs in 14 days → **immediate Capsule CTR & first-5s Trailer overhaul before Demo!** |
| **Apr 5 – May 17, 2027** *(6 wks)* | **Wave 2 Steam Playtest (`30–50` humans) + SNF Reg (`by Apr 25`) + Demo Submit (`Apr 26` → approved `May 12`)** | `+900` *(`~150/wk`)* → **`1,300`** | `+1,100` → **`1,500`** | Weekly 15s GIF devlogs, Steam Playtest opt-in buzz, 1st `$0` 3rd-party fest submission (*TurnBasedThursdayFest / Cerebral Puzzle / Tacticon*). Crosses critical `1,000+` pre-demo floor! | Verify Wave 2 median session `>=35m` & `<15%` 15-min drop-off; Demo passes 100-seed headless soak. |
| **May 18 – May 31, 2027** *(2 wks)* | **EARLY PUBLIC DEMO LAUNCH (`Tue, May 18`)** *(4 wks pre-SNF → `2.5×` early-demo lift!)* | `+2,200` *(`~1,100/wk`)* → **`3,500`** | `+3,500` → **`5,000`** | Separate Steam Demo Store Page + Demo Reviews (`>=90%` Positive), **Wave 1 AI-Screened Creators (`25–30` micro/mid channels)** live on YouTube/Twitch, Reddit Demo AMA. | **HARD DEMO GATE:** Demo-to-WL MUST be **`>=18%`** (`<12%` = halt outreach & patch loop!). Median playtime **`>=40m`**. |
| **Jun 1 – Jun 13, 2027** *(2 wks)* | **Pre-SNF 2-Week Momentum Surge** *(Feeds HTMAG momentum regression)* | `+2,500` *(`~1,250/wk`)* → **`6,000`** | `+4,500` → **`9,500`** | Demo Update v0.9 (adds Wave 1 localized Demo Store Page in 6 languages incl. `ZH-CN`/`JA`), **Wave 2 AI-Screened Creators (`25–35` mid channels)** timed for pre-SNF weekend. | Enter SNF with **`>=5k–6k` base + `>=2k` 2-wk momentum** (escapes crowded June 2027 slop pile!). |
| **Jun 14 – Jun 21, 2027** *(1 wk)* | **STEAM NEXT FEST JUNE 2027** *(Discounted explicitly for Feb '27 cancellation crowding!)* | **`+5,000`** *(range `3.5k–8k`)* → **`11,000`** | **`+8,500`** → **`18,000`** | Valve SNF algorithmic featuring (Day 4–7 top banner bounce), 24h crash/UX hotfixes, Owner Steam forum/Discord engagement, looping broadcast. | **POST-SNF GATE (`Tue, Jun 22`):** See Section 2.5 (`>=18k` + RC green = optional Aug 24; `8k–17.9k` = Baseline Oct 12; `<8k` = Hold). |
| **Jun 22 – Jul 12, 2027** *(3 wks)* | **Steam Summer Sale Dead Zone (`Jun 24–Jul 8`)** | `+600` *(`~200/wk`)* → **`11,600`** | `+2,000` → **`20,000`** | *Honest trough during Summer Sale blackout:* Demo stays live gathering baseline traffic while `/swarm` executes 1.0 content sprint. | Zero wasted marketing pushes during Summer Sale noise. |
| **Jul 13 – Sep 20, 2027** *(10 wks — Baseline)*<br>*(Fast-Track: Jul 13 – Aug 9)* | **Post-Summer Growth Sprint & CJK Push** *(Fast-Track RC submit `Aug 2`)* | `+8,400` *(`~840/wk`)* → **`20,000`** | `+4,000` → **`24,000`** | Demo v1.0 Content Refresh + **2nd Creator Wave (`20–30` AI-screened + Bilibili/Japanese niche creators)** + `1–2` `$0` 3rd-party Steam Fests + **optional zero-upfront CJK/marketing partner pitch**. | Verify **Demo-to-1.0 Parity Lock** (*Defilade* 738v guardrail) + 6-lang native QA completion. |
| **Sep 21 – Oct 11, 2027** *(3 wks — Baseline)*<br>*(Fast-Track: Aug 10 – Aug 23)* | **1.0 RC Lock (`Sep 21` → approved `Oct 7`) + Launch Embargo (`Sep 28` date lock)** | `+5,000` *(`~1,667/wk`)* → **`25,000`** | `+6,000` → **`30,000`** | Send 1.0 review keys to **`60–100` total AI-screened creators** (re-activating every Demo creator) + Popular Upcoming organic Steam traffic (`>=10k` WLs qualifies; `25k+` ranks strongly!). | Confirm `>=15–20` verified creators publishing Launch Week. |
| **Oct 12, 2027 – Jan 10, 2028** *(Days 0–90 — Baseline)* | **1.0 LAUNCH (`Tue, Oct 12`) + 90-DAY CAMPAIGN** | *Wk 1: `~4,500` units*<br>*D8–90: `~5,500` units* → **`10,000` Paid Units** *(or `7,500` at 30% Std Base)* | *Aug 24 Launch:*<br>*`30k × 33.5%` → **`10,050` Paid Units*** | **D0–D14 (`Oct 12–26`):** `-10%` Launch Discount + Launch Email + Creators.<br>**D30 (`Thu, Nov 11`):** **Update 1.1 (`6 → 12` Verified Languages funded by launch revenue!) + Steam Update Visibility Round.**<br>**D65 (`~Dec 16`):** **Steam Winter Sale (`-20%` off → fires 2nd Wishlist Email Blast!)** + Complete-the-Set Bundles (`2–4` indie peers, `$0`). | Hit `10` reviews Day 1, `50` reviews Day 3, **`>=90%` Positive**, **`<8%` refund rate**, `>=333` reviews by Day 90. |

### 2.5 Post-Next Fest Decision Gate (`Tuesday, June 22, 2027`)

| Post-SNF Status (June 22, 2027) | Exact Quantitative Trigger | Binding Studio Action |
| :--- | :--- | :--- |
| **GREEN FAST-TRACK — Optional Window A (`Tue, Aug 24, 2027`)** | **`>= 18,000` wishlists** post-SNF **AND** Demo-to-WL **`>= 18%`** **AND** Demo Pos **`>= 88%`** **AND** trimmed 1.0 MVP RC-ready by `Aug 2` | Optionally accelerate to **Aug 24, 2027** (catches early-Oct Autumn Sale `-20%` inside D0–90). *If 1.0 content/QA is not 100% locked by July 20, stay on Oct 12—NEVER ship a rushed 1.0!* |
| **ON-TRACK BASELINE — Execute Window B (`Tue, Oct 12, 2027`)** | **`8,000 – 17,999` wishlists** post-SNF **AND** Demo-to-WL **`>= 14%`** **AND** Demo Pos **`>= 85%`** | Execute **Baseline Oct 12, 2027** launch! Use the full 13-week RC runway (`Jun 22 → Sep 21`) for: (1) complete 1.0 polish & Demo Parity Lock, (2) Demo v1.0 refresh + Wave 2 CJK/EU creators + `$0` 3rd-party fests, (3) **optional zero-upfront marketing/CJK-distribution pitch** to indie-boutique publishers (*Hooded Horse, Future Friends, Playstack, WhisperGames, Gamirror*) — signing ONLY if terms beat self-published ROI. Captures **Nov 11 Update 1.1 (6→12 langs)** + **Dec Winter Sale `-20%`** inside D0–90! |
| **RED — HARD HOLD (Do Not Launch Cold)** | **`< 8,000` wishlists** post-SNF **OR** Demo-to-WL **`< 12%`** **OR** Demo Pos **`< 78%`** | **FREEZE launch date.** Diagnose exact broken link using Section 2.6 (Capsule CTR vs. Store Page bounce vs. Demo minute-5 quit point). Overhaul art/hook/gameplay loop and re-validate on a fresh Demo build before committing our one-shot launch visibility spike. |

### 2.6 Diagnostic Storefront & Demo Funnel Guardrails (`[INDUSTRY BENCHMARK]` & `[PROJECTION]`)

| Funnel Stage | Healthy Target | Yellow Warning | Red Halt / Fix Trigger | Primary Fix Lever (`$0–$110`) |
| :--- | :---: | :---: | :---: | :--- |
| **Steam Capsule CTR** *(Impressions → Page Visits)* | `>= 3.0%` | `1.8% – 2.9%` | `< 1.8%` | Replace Main/Small Capsule contrast, silhouette clarity, and logo legibility at `231×87px`. |
| **Store Page Visit → Wishlist** | `>= 10% – 15%` | `6% – 9.9%` | `< 6%` | Re-cut trailer first 5 seconds (instant kinetic gameplay hook, zero studio logos); tighten short description & GIFs. |
| **Demo Downloads → Demo Playtime** | `>= 40–60 min` median | `20 – 39 min` | `< 20 min` | Audit opt-in funnel drop-off logs; fix first-3-minute onboarding friction & UI readability. |
| **Demo Player → Wishlist** *(HTMAG Jun '26)* | **`>= 19%`** *(Median+)* | `12% – 18.9%` | **`< 12%`** *(STOP!)* | Demo lacks a compelling mid-game cliffhanger CTA or core loop fails to grip—fix BEFORE creator outreach. |
| **Launch 2-Hour Refund Rate** | **`< 8%`** | `8% – 12%` | **`> 12%`** | Emergency 24h patch for onboarding/UI/performance/save issues (Phase 1 showed `20%–33%` `<2h` churn in Deduction/Strategy!). |

---

## 3. Realistic `$50–$300 USD` Tiered Human-Leverage Budget (`M-10`)

### 3.1 Critical Reality Check on the `$50–$300` Range

> **HARD FINANCIAL TRUTH:** Valve's mandatory **Steam Direct App Fee is `$100 USD`** per app (paid upfront via Steamworks; recouped automatically AFTER `$1,000` Adjusted Gross Revenue = ~`70–82` copies). **It is mathematically impossible to publish on Steam for `$50 USD` upfront.** Therefore, **`$100 USD` is the absolute Floor Tier**, **`$200 USD`** is the **Lean Tier**, and **`$300 USD`** is our **Target Max Tier** (recommended).

**Stage-Gated Cash Release Rule (Protects Owner Downside):**
- **Phase 2 (Dec 25, 2026 – Jan 3, 2027):** Spend **`$100 USD` ONLY** (Steam Direct Fee—must start immediately so Valve's up-to-30-day identity/bank/tax review clears well ahead of Phase 4).
- **Phase 3 (Jan 4 – Feb 14, 2027):** Spend **`$0 USD`**. Build all 3 five-minute micro-prototypes and run human playtesting on zero additional cash.
- **Phase 4–5 (Feb 15 – May 31, 2027):** Unlock the remaining **`$0 / $100 / $200 USD`** ONLY AFTER real humans pick the single winning prototype!

### 3.2 ROI-Ranked Tiered Budget Allocation (`$100 Floor` / `$200 Lean` / `$300 Target Max`)

| Priority & Spend Category | ROI Justification (Backed by Steam Data) | **`$100` Floor** *(Absolute Minimum)* | **`$200` Lean** *(High-Impact Visuals)* | **`$300` Target Max** *(Recommended Optimal)* | Exact Execution & Zero-Cost / Low-Cost Strategy (`M-10` Verified) |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **1. Steam Direct App Fee** *(Mandatory Gate)* | Unlocks Steamworks AppID, Steam Playtest (`$0`), Next Fest (`$0`), Demo AppID (`$0`), Cloud Saves, Regional Pricing. Recouped at `$1,000` AGR (`~70–82` copies). | **`$100`** | **`$100`** | **`$100`** | Pay Week 0–1 on `partner.steamgames.com`. Complete W-8BEN/W-9 & bank verification immediately. |
| **2. 100% Human-Drawn Graphic Main Capsule + Vector Title Logo** *(ZERO AI Base in `$200/$300` Tiers!)* | **Highest-ROI marketing dollar on Steam:** **`68%–88%`** of SNF wishlists come from store browsers who never boot the demo (`[INDUSTRY BENCHMARK]`). Keeps our #1 storefront image **100% AI-free**! | `$0` | **`$80`** | **`$110`** | **Floor (`$0`):** Owner designs a clean 100% vector/geometric graphic + actual Godot 4 gameplay vignette in Photopea/Figma/Inkscape (AI-free if using pure vector/in-game art; if Nano Banana 3 concept art is used on capsule, MUST disclose in Steam survey!).<br>**Lean (`$80`) / Max (`$110`):** Commission a vetted human graphic illustrator (itch.io, Bluesky, r/INAT, Fiverr indie graphic artists) with a **tightly scoped, realistic `$80–$110` brief: a bold 100% human-drawn graphic / geometric / emblematic key visual + custom Vector Title Logo** (NO complex painterly multi-character scenes that cost `$400–$800`, and **ZERO Nano Banana 3 base** — cleanly cropped to Header, Small, Vertical, and Library Capsules with zero Valve AI-capsule ambiguity!). |
| **3. Cohesive DMCA-Safe SFX & Soundtrack (OST)** | Protects creator monetization (zero copyright strikes!) and elevates perceived `$16.99–$19.99` craft. | `$0` | **`$20`** | **`$35`** | **Floor (`$0`):** **Sonniss GDC Game Audio Bundles** (free 20GB+ royalty-free pro commercial SFX!), Kenney CC0 UI clicks, Freesound CC0, Godot pitch-randomized layering + CC0/CC-BY ambient stems.<br>**Lean/Max (`$20–$35`):** 1 cohesive commercial royalty-free indie music/SFX bundle (*Ovani Sound* / *Humble Bundle Game Dev Audio* / *itch.io* composer pack) matching the winner's exact tone — 100% DMCA-safe for YouTube/Twitch! |
| **4. Staged Wave 1 Native Localization QA (`6` Core Langs at 1.0 → `12` in Update 1.1)** | Phase 1 proves **6–10 langs lifts med gross `2.5×` (`$59.1K`)** and **11+ langs lifts `3.7×` (`$87.1K`)** (`sweet_spot_profile.csv`). **Zero reliance on flaky unpaid volunteers for Day-1 quality!** | `$0` | `$0` | **`$55`** | **Trimmed Word Caps (`M-03`):** `<3.5k`w (*Brineworks*), `<6.5k`w (*Redline Docket*), `<6.0k`w (*Lantern Charter*).<br>**Wave 1 (1.0 Launch — `6` Verified Core Langs: `EN, ZH-CN, DE, FR, JA, PT-BR`):** In `$300` tier, spend **`$55`** on **paid native micro-proofreading (`~1,200–1,500` highest-visibility words: Steam Store Page + Capsule Subtitle + Core HUD/Tutorial Glossary)** across our Top 3 non-English revenue languages (**`ZH-CN` `~$20`, `JA` `~$20`, `DE` `~$15`** via Alconost Nitro / vetted per-word native reviewers at `~$0.03–$0.04/word`), paired with strict glossary-locked back-translation QA. *Hard Rule:* Any language failing native spot-check (especially *Redline Docket* clues) is held until Wave 2 rather than shipping broken!<br>**Wave 2 (Day-30 Update 1.1 — Expand to `12` Langs):** Reinvest **`$300–$600` from the first `~100–200` launch sales (`$856–$2,014` net)** for paid native QA of `ES-ES, RU, KO, IT, ZH-TW, PL` + full in-game polish — capturing the 11+ lang lift BEFORE Day-65 Winter Sale! |
| **5. Gameplay Trailer (60s Reveal & 45s Launch)** | Gameplay-first trailers (instant hook at `0:02`, zero logo fluff) outperform expensive cinematics on Steam. | `$0` | `$0` | `$0` | **All Tiers (`$0`):** Scripted Godot 4 camera paths + **OBS Studio** (`60fps`, 1080p) + **DaVinci Resolve (Free)** editing + DMCA-safe bundle audio. Edited by Owner in Weeks 11–12 (`~5` hrs total). |
| **6. Playtesting, Headless CI QA, Hosting & Outreach** | Eliminates crashes and 2-hour refund churn with zero agency retainers. | `$0` | `$0` | `$0` | **All Tiers (`$0`):** Godot 4.4 (`$0`), GitHub Actions headless CI (`$0`), **Steam Playtest** (`$0`), itch.io (`$0`), Discord (`$0`), Google Forms/Sheets (`$0`), GitHub Pages PressKit (`$0`), direct Gmail creator outreach (`$0`). |
| **TOTAL PRE-LAUNCH CASH SPEND** | *Strictly enforces `$50–$300` cap (100% stage-gated after Phase 3 winner)* | **`$100`** | **`$200`** | **`$300`** | *Post-launch Steam Direct recoupment (`-$100` at `$1,000` AGR) lowers net out-of-pocket risk to `$0 / $100 / $200`; Day-30 Wave 2 loc is 100% self-funded from launch revenue!* |

> **Why Zero Dollars Go to Paid Ads:** At `$0.27–$1.50` per wishlist (`[INDUSTRY BENCHMARK]`), `$110` buys only `75–400` wishlists—irrelevant toward `25,000` wishlists. Investing that `$110` into a **100% human-drawn, high-CTR graphic Main Capsule** multiplies conversion across every single free Steam Next Fest, Discovery Queue, and creator impression (`10×–30×` higher ROI!).

---

## 4. Finalist-Specific Steam Positioning, Pricing, Creators, Demo & Localization

Synced 1:1 with the Iteration 2 trimmed 1.0 MVP scopes and word caps in [`docs/01_concept_funnel_10.md`](01_concept_funnel_10.md) (`M-03`) and [`docs/02_top3_prototype_specs.md`](02_top3_prototype_specs.md).

### 4.1 Finalist Side-by-Side Steam Positioning Matrix

| GTM Dimension | Finalist #1: **BRINEWORKS (`C01`)** | Finalist #2: **REDLINE DOCKET (`C03`)** | Finalist #3: **LANTERN CHARTER (`C05`)** |
| :--- | :--- | :--- | :--- |
| **Phase 1 Niche & Combo Proof** *(Unbiased Census vs. Enriched Sample)* | **Unbiased Census:** Automation `369` releases *(lowest sat)*, **`7.3%`** ≥10k; Colony Sim `460`, **`8.0%`** (`niche_saturation_demand_matrix.csv`).<br>**Enriched Tag Combo (`n=13`):** **`53.8%`** ≥10k, **`$339.5K`** est. med gross *(#1 in study)*, `$21.99` med price (`tag_combination_matrix.csv`). | **Unbiased Census:** Deduction `674` releases, **`8.0%`** *(tied #1)*, `94.1%` med pos, **`0.0%` EA friction**.<br>**Enriched Tag Combos:** Detective+Mystery (`n=30`) **`56.7%` / `$142.2K`**; Investigation+Puzzle (`n=20`) **`55.0%` / `$143.7K`**. | **Unbiased Census:** Colony/City `460` releases, **`8.0%`** *(tied #1)*, `$17.49` med price, **`$101.5K`** #1 niche sample med.<br>**Enriched Tag Combo (`n=13`):** **TB Strategy + Management** **`61.5%` (#1 hit rate!) / `$166.7K`** *(avoid `TB Tactics + Isometric` `11.1%` trap!)*. |
| **Trimmed Complete 1.0 Scope & Word Cap (`M-03`)** | **4 escalating Islands** (`12–16h` complete 1.0 + Seeded Archipelago Par; extra islands/storms → Update 1.1). **Hard text cap: `< 3,500` words** *(easiest 6→12 lang CJK fit!)*. | **8 tightly crafted interconnected Conspiracy Cases** (`8–11h` complete 1.0 culminating in Case 08 Syndicate Board; Procedural Cold Cases & wiretap → Update 1.1). **Hard text cap: `< 6,500` words**. | **3 distinct Frontier Biomes × 9 ward buildings × 3 Charter Seals** (`15–22h` complete 1.0; 4th biome → Update 1.1). **Hard text cap: `< 6,000` words**. |
| **Exact Primary 5-Tag Steam Stack** *(From `steam_games_enriched.csv` winner tag freqs)* | 1. `Automation`<br>2. `Colony Sim`<br>3. `Resource Management`<br>4. `City Builder`<br>5. `Base-Building` | 1. `Detective`<br>2. `Mystery`<br>3. `Investigation`<br>4. `Puzzle`<br>5. `Logic` | 1. `Turn-Based Strategy`<br>2. `Management`<br>3. `City Builder`<br>4. `Colony Sim`<br>5. `Strategy` |
| **Secondary Tags (Slots 6–12)** | `Isometric`, `Building`, `Strategy`, `Simulation`, `Logistics`, `Singleplayer`, `2D` | `Point & Click`, `1970s` / `Retro`, `Singleplayer`, `Noir`, `Board Game`, `2D`, `Choices Matter` | `Isometric`, `Resource Management`, `Base-Building`, `Replay Value`, `Tactical`, `Singleplayer`, `2D` |
| **Toxic Tags to EXCLUDE** | NO `Clicker`, `Idler`, `Early Access`, `Casual`, `Voxel`, `3D` | NO `Visual Novel` *(triggers Blake Manor 107v backlash!)*, `Hidden Object`, `Dating Sim`, `Walking Simulator` | NO `Deckbuilder` *(1,047 Red Ocean)*, `Idle`, `Incremental`, `Early Access`, `Turn-Based Tactics` in top 5 |
| **100% Human-Drawn `$110` Graphic Capsule Brief** *(ZERO AI Base)* | Bold sunlit terracotta sea-citadel & turquoise tidal wave crest emblem + brass-pipe typography (high contrast at `231×87px`). | Iconic 1978 Swiss/Bauhaus architectural red-thread dossier motif + bold crimson `REDACTED` stamp & wooden pawn silhouette. | Dramatic high-contrast amber lantern-ward silhouette cutting through midnight slate fog + crisp enamel heraldic crest typography. |
| **Launch Price & Discount Cadence** | **`$19.99`** *(Top exact 10k+ price: 42 hits!)*<br>• Launch (`D0–D14`): **`-10%` → `$17.99`**<br>• 1st Seasonal (`D38–65`): **`-20%` → `$15.99`** | **`$16.99`** *(Wave 2 Van Westendorp check vs **`$17.99`**; `$14.99` floor if 8 cases `<8h`)*<br>• Launch (`D0–D14`): **`-10%` → `$15.29`**<br>• 1st Seasonal: **`-20%` → `$13.59`** | **`$17.99`** *(Dead-center of Colony Sim `$17.49` median!)*<br>• Launch (`D0–D14`): **`-10%` → `$16.19`**<br>• 1st Seasonal: **`-20%` → `$14.39`** |
| **Regional Pricing Policy** | Valve recommended regional PPP matrix across all 39 Steam currencies (`ZH-CN`, `PT-BR`, `RU`, `PL`, `TR` accessibility without overpricing LATAM/Asia). | Valve PPP baseline + clean `ZH-CN` (`¥58–¥62`) and `JA` (`¥1,900–¥2,000`) psychological rounding. | Valve PPP baseline (`ZH-CN` `¥62–¥68`, `DE/FR` `€17.49`, `JA` `¥2,000`). |
| **Next Fest Demo Hook (First 60s → 45m Slice → Cliffhanger)** | **0:00–1:00:** Watch turquoise tide rise onto a terracotta saltworks island; lift an entire active refinery district in 1 click to High Ground while caustic Bittern feeds a Sea-Glass Kiln!<br>**Slice (45–60m):** Full Island 1 + Island 2 Preview (with Minute-1 Blueprints + 1-click District Relocate + floating Dredger).<br>**Cliffhanger:** Preview Island 3 Geothermal Steam chain + 1-click Wishlist CTA. *(Locked to 1.0 via Demo Parity Lock!)* | **0:00–1:00:** Crisp 1978 architectural cutaway + wooden suspect pawns; scrub the 15-min power/keycard timeline, pin physical red thread across a Vault alibi lie, slam the brass `CASE CLOSED` stamp!<br>**Slice (40–50m):** Complete Case 00 (*11:15 Vault Blackout*) + full Case 01 (*Foundry Sabotage*) with animated 10s noir crime-reconstruction climax.<br>**Cliffhanger:** Redacted Syndicate Directorate memo pointing to Case 02 + 1-click Wishlist CTA *(prevents streamer watch-and-done cannibalization!)*. | **0:00–1:00:** Watch warm amber lantern light dynamically carve back midnight fog across an isometric ward as a Forge+Barracks adjacency pops (`+2 Iron` combo cascade), then launch a telegraphed frontier convoy!<br>**Slice (45–60m):** Full 6-Season *Ironmarsh* Mini-Charter (Instant Undo + Save-Anywhere + multiple viable build paths + Season-6 Beacon climax).<br>**Cliffhanger:** Unlock *Saltcrag* & *Frostspire* biome previews + Charter Seal II preview + 1-click Wishlist CTA. |
| **Complete-the-Set Bundle Partners (`$0` Post-Launch)** | Pitch 2–4 peer indies at D30–D60: *Plan B: Terraform*, *Sandustry*, *Beltmatic*, *Astro Colony*, *Minami Lane*. | Pitch 2–4 peer indies at D30–D60: *The Roottrees are Dead*, *Duck Detective*, *Rise of the Golden Idol*, *The Crimson Diamond*, *Lost Wiki: Kozlovka*. | Pitch 2–4 peer indies at D30–D60: *Our Adventurer Guild*, *Nordhold*, *Thronefall*, *Keep Driving*, *Combolands*, *Terminus*. |

### 4.2 Right-Sized Creator / Streamer Pitch Strategy (`60–100` AI-Screened Channels, `<= 10 hr/wk` Cap, `M-10`)

**Why `60–100` Hyper-Targeted Niche Creators Beat `250` Cold Blasts:**
- **Time-Budget Reality:** Sending **`10–15` personalized emails/week over `7–8` weeks** (`May–Jun` + `Sep–Oct` re-activation) requires **`~45–60 minutes/week`** of Owner time (using `/swarm`-prepared contact sheets with verified YouTube "About" emails and recent comparable videos), staying safely inside our **`5–10 hr/wk`** ceiling!
- **Mandatory Creator Anti-AI Policy Pre-Screen (`M-10`):** Before ANY email goes out, `/swarm` screens every candidate creator's public channel/Bluesky/X stance. **Never pitch creators with a known strict boycott of Steam Pre-Generated AI disclosures** (unless we exercise our **Zero-AI-Art Escape Hatch** in Phase 4 to remove AI art completely!).
- **Zero Mega-Celebrity Dependency:** Mega-channels (`>250K` subs such as *Northernlion*, *RTGame*, *Joseph Anderson*) are **EXCLUDED from Base conversion models**—treated strictly as unmodeled lottery upside. Our Base funnel relies exclusively on reachable **Tier 1 Micro (`2K–20K` subs, `~40–55` channels; `15%–30%` reply rate `[INDUSTRY BENCHMARK]`)** and **Tier 2 Core Mid-Tier (`20K–150K` subs, `~20–45` channels; `500–2,500` WLs/video `[PROJECTION]`)** genre specialists!

**Finalist-Specific Reachable Creator Archetypes & 1-Line Subject Hooks:**
1. **If `BRINEWORKS` wins:** Automation & cozy-colony mid/micro specialists (*Glidercat, Charlie Pryor, JD Plays, KatherineOfSky, Nilaus, Biffa, Drae, Splattercat, plus 15–20 micro factory/city-builder YouTubers & Chinese Bilibili factory creators — all AI-policy pre-screened*).
   - *Subject Hook:* `[Steam Key] Tidal factory-colony sim where you drag-relocate whole districts in 1 click`
2. **If `REDLINE DOCKET` wins:** Cerebral puzzle & deduction specialists (*Aliensrock, About Oliver, Keith Ballard, PlayFrame, Gab Smolders, plus 25–40 micro logic/mystery puzzle YouTubers & Japanese/Chinese detective streamers — all AI-policy pre-screened*).
   - *Subject Hook:* `[Steam Key] 1978 analog-blueprint detective game — SAT-verified logic, zero moon-logic, zero VN walls`
3. **If `LANTERN CHARTER` wins:** Turn-based strategy & roguelite-management showcases (*Splattercat, Nookrium, Wanderbots, Retromation, Olexa, Pravus, Angory Tom, plus 25–40 micro strategy/city-builder YouTubers — all AI-policy pre-screened*).
   - *Subject Hook:* `[Steam Key] Turn-based isometric ward builder + lantern-lit frontier expeditions (60m runs, save-anywhere)`

**Zero-Fluff 5-Line Outreach Email Template (`<100` Words, Human Director Voice):**
> **Subject:** `[Steam Key] <1-Sentence Mechanical Hook> — <Game Name> (Free 45-Min Demo)`  
> Hi [Creator Name] — saw your video on [Specific Comparable Game from Phase 1].  
> I'm [Owner Name], an indie creative director building **<Game Name>**, a [1-sentence hook directly solving that comparable's #1 frustration].  
> Complete 1.0 launch (no Early Access), 100% DMCA-safe audio, crisp 45-minute playable Steam demo live now.  
> **Steam Key:** `XXXXX-XXXXX-XXXXX` | **Steam Page:** `[link]` | **30s Gameplay GIF/Trailer:** `[link]`  
> Zero obligation—if it's up your alley, I'd love to see how you break it! — [Owner Name]

*(Anti-Scam Guardrail: Cross-check every creator email directly against their official YouTube "About" tab or Twitch panel; ignore unsolicited lookalike Gmail key requests.)*

### 4.3 Realistic Staged Localization Ladder: `6` Verified Langs at 1.0 → `12` in Day-30 Update 1.1 (`M-10`)

Grounded in **`data/exports/sweet_spot_profile.csv`** (`6–10` langs = **`$59.1K`** [`2.48×` English-only `$23.8K`]; `11+` langs = **`$87.1K`** [`3.66×` English-only]) and exact prevalence across all **`184`** `10k+` winners in **`data/exports/steam_games_enriched.csv`**:

| Priority Rank | Language (Steam Code) | Prevalence in Phase 1 `10k+` Winners (`n=184`, `[EXACT — Phase 1 CSV]`) | Ship Wave | Quality & Funding Model (`M-10` — Zero Volunteer-Flake Fantasy!) |
| :-: | :--- | :---: | :---: | :--- |
| **1** | **English (`EN`)** | **`99.5%`** (`183/184`) | **Wave 1 (Demo + 1.0)** | **100% Human-Written/Edited by Owner** + `check_copy.py` Anti-Claude-Speak gate |
| **2** | **Simplified Chinese (`ZH-CN`)** | **`80.4%`** (`148/184`) | **Wave 1 (Demo + 1.0)** | Trimmed `<3.5k–6.5k`w glossary-locked draft + **PAID Native Store/Tutorial/HUD QA (`~$20`)** |
| **3** | **German (`DE`)** | **`75.0%`** (`138/184`) | **Wave 1 (Demo + 1.0)** | Glossary-locked draft + **PAID Native Store/Tutorial/HUD QA (`~$15`)** + `de_PSEUDO` `+35%` layout test |
| **4** | **French (`FR`)** | **`71.2%`** (`131/184`) | **Wave 1 (Demo + 1.0)** | Glossary-locked back-translation QA + native spot-check *(hold for Wave 2 if unverified on Redline Docket!)* |
| **5** | **Japanese (`JA`)** | **`69.6%`** (`128/184`) | **Wave 1 (Demo + 1.0)** | Glossary-locked draft + **PAID Native Store/Tutorial/HUD QA (`~$20`)** |
| **6** | **Portuguese — Brazil (`PT-BR`)** | **`63.6%`** (`117/184`) | **Wave 1 (Demo + 1.0)** | Glossary-locked back-translation QA + native spot-check *(hold for Wave 2 if unverified on Redline Docket!)* |
| **7** | **Spanish — Spain (`ES-ES`)** | **`66.3%`** (`122/184`) | **Wave 2 (D30 Update 1.1)** | **Paid native QA funded by Week 1–2 Launch Revenue (`$300–$600` total for all 6 Wave-2 langs)** |
| **8** | **Russian (`RU`)** | **`64.1%`** (`118/184`) | **Wave 2 (D30 Update 1.1)** | Paid native QA funded by launch revenue |
| **9** | **Korean (`KO`)** | **`59.2%`** (`109/184`) | **Wave 2 (D30 Update 1.1)** | Paid native QA funded by launch revenue |
| **10** | **Italian (`IT`)** | **`46.2%`** (`85/184`) | **Wave 2 (D30 Update 1.1)** | Paid native QA funded by launch revenue |
| **11** | **Traditional Chinese (`ZH-TW`)** | **`46.2%`** (`85/184`) | **Wave 2 (D30 Update 1.1)** | Taiwan-native terminology adaptation of `ZH-CN`, funded by launch revenue |
| **12** | **Polish (`PL`)** | **`44.6%`** (`82/184`) | **Wave 2 (D30 Update 1.1)** | Paid native QA funded by launch revenue |

**Hard Quality Gate:**
- **CJK Font & `+35%` Expansion Built in Phase 3:** Open-source **Noto Sans / Noto Sans CJK** (OFL, `$0`) bundled in `prototypes/shared/` + `de_PSEUDO` headless UI overflow CI check (`docs/02` §0.3).
- **Zero-Broken-Clue Rule (If `REDLINE DOCKET` wins):** Zero idioms or English wordplay in clues; canonical IDs (`Badge #04`, `Vault B`, `11:15`) never mutate across languages; **any language lacking verified clue-integrity sign-off is held for paid Day-30 Update 1.1 rather than shipping broken on Day 1** (even `4` rock-solid languages `EN/ZH-CN/JA/DE` at Launch → `12` at Day-30 beats 12 broken languages!).

---

## 5. Steam AI-Generated Content Disclosure & Anti-Backlash Strategy (`M-10`)

### 5.1 Valve's Verified 2026 Steamworks AI Policy (`[INDUSTRY BENCHMARK — Steamworks Content Survey, Jan/Nov 2026]`)

Valve's Content Survey (clarified **January 16, 2026**) splits AI use into two explicit rules:
1. **Development Efficiency Tooling (Code Assistants, CI, Automated Headless Tests):** Explicitly **outside** the focus of the disclosure section; Valve focuses on **content that ships with the game or store page and is consumed by players**.
2. **Pre-Generated AI Content (MUST DISCLOSE):** Any player-consumed asset created *with the help of AI tools* during development—explicitly covering **art, textures, sprites, audio/SFX, narrative text, store capsules (if AI-assisted), AND machine/LLM-assisted localization**. Even human-edited Nano Banana 3 sprites still count as Pre-Generated AI and MUST be disclosed.
3. **Zero Live-Generated AI:** Our studio ships **ZERO runtime/live-generated AI** (no live LLM NPCs, no runtime image gen, no external API keys).
4. **Zero-AI-Art Escape Hatch (`docs/02` `M-07`):** Because our `$200/$300` Main Capsule is already **100% human-drawn graphic art (zero AI base)**, if Nano Banana 3 isometric tiles show dimetric drift OR trigger `>1` tester AI complaint in Phase 3, Phase 4 pivots the winning game's sprites to **100% procedural vector/SVG or Blender orthographic matte-shaded geometric renders**—eliminating AI-generated visual assets entirely from our Steam disclosure!

### 5.2 Empirical Phase 1 Forensic Map: All 4 Real AI Backlash Triggers (`data/exports/top_winners_negative_reviews.csv`)

A November 2026 tally (`~63,600` Steam releases) found **`49.9%`** of October 2026 launches carried an AI disclosure `[INDUSTRY BENCHMARK]`. Our own Phase 1 negative-review dataset proves **four exact failure modes** we engineer out:

| Backlash Vector | Exact Phase 1 Forensic Evidence (`top_winners_negative_reviews.csv` `[EXACT — Phase 1 CSV]`) | Our Studio's Structural Immunity |
| :--- | :--- | :--- |
| **1. Visible AI-Art Artifacts** | ***The Roottrees are Dead*** — **`153` votes** (`15.43h`, broken hand), plus **`29` votes** (`1.67h`) & **`25` votes** (`1.32h`) inside `<2h` refund window. | **Zero realistic human faces/hands** across all Top 3 finalists + **100% human-drawn graphic Main Capsule** (`$80/$110`) + `postprocess_sprite.py` dimetric-angle/seam check + **Zero-AI-Art Escape Hatch**! |
| **2. Raw "Claudespeak" UI/Lore Prose** | ***Defilade*** — **`526` votes** (`2.5h`): *"obvious Claude text everywhere"*; **`267` votes** (`2.28h`). ***Eslabong*** — **`15` votes**: *"blatent claudespeak."* | **100% Human English Copy Rewrite** + automated `check_copy.py` Anti-Claude-Speak linter (`AGENTS.md` §5) + terse game-manual word caps (`<3.5k–6.5k` words). |
| **3. Unchecked "Vibe-Coded" UI Jitter & Demo Regressions** | ***Defilade*** — **`738` votes** (*"17h in demo, 1.0 worse"*), **`452` votes** (`0.83h`, *"feels like made by AI"*), **`77` votes** (`0.28h`, *"vibe coded mess"*). ***Eslabong*** — **`12` & `11` votes** (shifting UI boxes). | Deterministic `Vector2i` `src/sim/` + anchored multi-res layouts (`1280×800`, `1920×1080`, `2560×1440`) + **Demo-to-1.0 Parity Lock** + `100–1,000`-seed CI soak/SAT tests + 3 waves of real human playtesting! |
| **4. Hiding / Omitting Disclosure** | ***Eslabong*** — **`11` votes** (`3.28h`): *"doesn't disclose... on its store page"*; **`5` votes**: *"No official statement."* | **Proactive Transparency:** Accurate Valve Pre-Generated survey + canonical asset provenance log **`assets/ASSET_MANIFEST.csv`** (synced across `AGENTS.md`, `docs/02`, `docs/03`). |

### 5.3 Canonical Steam Store Page AI Disclosure Copy (Synced With `AGENTS.md` & `docs/02`)

*(Cross-verified directly against **`assets/ASSET_MANIFEST.csv`** prior to store submission; never over-claim or under-claim!)*

> **AI Generated Content Disclosure**  
> *This game was designed, directed, and playtested by a human indie developer using AI tools strictly as pre-production workflow accelerators:*  
> - **Storefront & Capsule Art (`$200/$300` Tiers):** *Our Steam Store Main Capsule and title logo are 100% human-drawn graphic art (zero generative AI).*  
> - **In-Game Visual Assets:** *[If Nano Banana 3 pipeline retained:] Selected static architectural/environmental base textures were initially drafted with AI image tools, then manually curated, palette-locked, edited, and inspected for visual coherence. Zero AI-generated human faces or portraits appear in the game. [If Zero-AI-Art Escape Hatch triggered in Phase 4: Remove this bullet completely—100% procedural vector/orthographic human-directed art!]*  
> - **Text & Localization:** *All game design, English UI copy, and case/tutorial text were written and edited by the human director. Non-English localization drafts used AI-assisted translation verified against a strict term glossary and reviewed by native human proofreaders.*  
> - **Audio & Runtime:** *All SFX and music are commercially licensed human/CC0 audio packs. The game contains **zero** live/runtime AI generation and runs 100% offline.*

### 5.4 Showing Up as the Human Creative Director

1. **Named Real Person:** Consistent personal founder handle + real creative voice across Steam Developer Page, Bluesky/X, Reddit, Discord, and patch notes.
2. **Weekly Craft Proof (`30m/wk`):** Post 1 short before/after gameplay GIF per week showing concrete human design iteration driven by playtesters.
3. **Calm Transparency Rule:** If questioned on AI disclosure in Steam Discussions, reply once factually (*"Disclosed transparently up front so everyone can make an informed call—free 45-minute demo is right here if you'd like to judge the craft directly."*) and never argue.

---

## 6. Three-Wave Human Playtesting & Recruitment Plan (`5–10` → `30–50` → Public Demo, `M-10` Synced)

### Wave 1 — Phase 3 Bake-Off (`5–10` Humans | Target Window: Feb 1–14, 2027)

- **Recruitment Target:** Recruit **`12–15`** qualified PC gamers starting **Week 0–1 (Dec 25, 2026 – Jan 15, 2027)** so **`8–10`** complete all 3 micro-prototypes (minimum hard exit gate: `n >= 5`).
- **Audience Mix (Zero "Polite Friends/Family" Bias):** `50%` Core Niche Buyers (`$15–$25` strategy/automation/deduction regulars) + `50%` General PC Indie Gamers (stress-tests first-2-minute UI opacity).
- **Exact `$0` Channels:** Gaming acquaintances/Discords (`5–6` leads), `r/playmygame`, `r/DestroyMyGame`, `r/gamedev` Feedback Friday, Godot Discord `#showcase` + mutual playtest swaps with 3–4 indie devs.
- **Incentive (`$0` Cash):** **"Founding Playtesters"** credit in 1.0 + **1 free 1.0 Steam Launch Key**.
- **Standardized Counterbalanced Protocol (Synced 100% with `docs/02` §5 & `.github/ISSUE_TEMPLATE/playtest_report.md`):**
  - **Rotation:** **6-order Latin-square counterbalancing** across *Brineworks*, *Redline Docket*, and *Lantern Charter*.
  - **Session Mode (`M-10` Time-Cap Guardrail):** Supports **BOTH** (a) **Live Discord Screen-Share** (`30 min`, `4–5` testers) **AND** (b) **Async Recorded Video Playtest** (`4–5` testers record an unedited think-aloud clip via OBS/Loom/Windows Game Bar + attach local telemetry JSON + complete the issue template) — keeping Owner effort strictly inside **`<= 8 hrs/wk`** during Weeks 6–7!
  - **Strict `3-Minute` Zero-Coaching Silence Rule:** For the first **`3 minutes`** of each build, the Owner gives **zero hints or control explanations** (matching `docs/02` §5 and `.github/ISSUE_TEMPLATE/playtest_report.md`!).
  - **Canonical Telemetry Filename:** Each build writes local-only **`playtest_<proto>_<tester_id>.json`** (`docs/02` §0.5) attached to `.github/ISSUE_TEMPLATE/playtest_report.md`.
- **Winner Selection Gate:** **`>=70%`** wishlist intent, **`>=4.0/5.0`** Strategic/Logical Agency, **`>=3.8/5.0`** UI Readability, **`<=20%`** stuck in first 3 minutes, AND `#1` forced-choice rank. (If none hit `>=50%`, run a 10-day loop-fix iteration before Phase 4.)

### Wave 2 — Phase 4 Vertical Slice (`30–50` Humans | Target Window: Mar 29 – Apr 18, 2027)

- **Infrastructure (`$0`):** Built-in **Steam Playtest** enabled immediately on our live Steam Coming Soon page (`Mar 26 – Apr 4`), recruiting from Wave 1 referrals (`10–15`), Steam "Request Access" organic signups (`15–25`), and 1–2 niche subreddits/Discord (`15–25`).
- **Goal & Exit Gate:** Crush Phase 1's `20%–33%` `<2h` refund-window churn BEFORE Next Fest! Require **`n >= 20` completions** (target `30–50`), median session **`>=35–45 min`** (`>=60%` slice completion), **`<15%`** quit-in-confusion inside first 15 minutes, **`0`** save-loss bugs, locked **`>=60fps`** on baseline iGPU / Steam Deck + 1 Van Westendorp price check validating exact launch price.

### Wave 3 — Phase 5 Early Public Steam Demo → Next Fest (`500–5,000+` Players | May 18 – Jun 21, 2027)

- **Infrastructure (`$0`):** Separate **Steam Demo AppID** with **Steam Demo Reviews enabled** + in-game end-of-demo 1-click **Wishlist on Steam** CTA + opt-in feedback/bug form.
- **Early Launch Advantage:** Submit demo build **Mon, Apr 26, 2027** (clears Valve's 12-business-day review by **Wed, May 12**) and launch publicly **Tue, May 18, 2027 (4 full weeks pre-SNF)** to capture the `2.5×` early-demo lift, earn `>=50` Positive Demo Reviews, and run 48h UX/balance hotfix cycles before June 14 Next Fest!

---

## 7. Owner Weekly Playbook (`5–10 Hours/Week` Hard Cap, `M-10` Verified)

### 7.1 Phase-by-Phase Weekly Time Budget (Guaranteed `<= 10 hrs/wk`, Zero Burnout Crunch)

| Studio Phase | Calendar Dates | Weekly Owner Cap | Taste / Playtest / Visual QA | Community / Social / Creators (`60–100` Total) | Steamworks / Admin / Loc | AI `/swarm` Handles (`0` Owner Hrs) |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **Phase 2: Funnel & Setup** | Dec 25, 2026 – Jan 3, 2027 | **`5.0 hrs/wk`** | `1.0h` (Approve Top 3 & PR) | `2.5h` (Recruit 12–15 testers, open socials/Discord) | `1.5h` (Steamworks signup + `$100` fee) | All Phase 2 docs, backlog JSON, git/PRs. |
| **Phase 3: 3× Micro-Protos** | Jan 4 – Feb 14, 2027 *(6 wks)* | **`6.0–8.0 hrs/wk`** | `3.5–4.5h` (Visual audit + `4–5` live + `4–5` async video reviews in Wks 6–7) | `1.5–2.0h` (Tester scheduling + 1 devlog GIF/wk) | `1.0–1.5h` (Confirm Valve tax/bank approval) | 100% Godot 4 code, Nano Banana 3 / vector pipelines, 100-seed CI tests, builds. |
| **Phase 4: Vertical Slice & Coming Soon** | Feb 15 – Apr 18, 2027 *(9 wks)* | **`6.5–8.5 hrs/wk`** | `2.5h` (Weekly build play + Wave 2 triage + human English copy rewrite) | `2.5h` (60s Trailer edit Wks 11–12, 1–2 GIFs/wk, Wave 2 recruiting) | `1.5–3.5h` (`$110` human capsule brief, **Coming Soon Mar 26–Apr 4**, **SNF reg by Apr 25**) | Vertical slice engineering, Steamworks SDK, Steam Deck scaling, CI tests. |
| **Phase 5: Demo & Next Fest** | Apr 19 – Jun 27, 2027 *(10 wks)* | **`7.5–9.5 hrs/wk`** *(Peak <= 10h!)* | `2.0h` (Demo sign-off + daily SNF triage list) | **`4.0–5.5h`** (`10–15` AI-screened creator emails/wk = `~1h/wk`, Discord/Steam forum replies, SNF Q&A) | `1.5–2.0h` (Demo submit `Apr 26`, `$55` Wave 1 native loc QA handoff, `Jun 22` gate call) | All demo hotfixes, 6-lang `.csv`/`.po` & font CI checks, pre-screened creator contact sheets. |
| **Phase 6A: 1.0 Polish & Baseline Launch** | Jun 28 – Oct 12, 2027 *(15 wks; or Aug 24 Fast-Track)* | **`6.5–8.5 hrs/wk`** | `2.5h` (Trimmed 1.0 playthrough + human copy/art audit + Demo Parity check) | `2.5–3.5h` (Launch trailer cut, re-activating `60–100` creators, bundle partner DMs) | `1.5–2.5h` (RC upload `Sep 21`, pricing/discount setup, **Click Release `Oct 12`!**) | Trimmed 1.0 completion (`4` islands / `8` cases / `3` biomes), 1,000-seed CI soak, Cloud/Achievements. |
| **Phase 6B: 90-Day Post-Launch** | Oct 12, 2027 – Jan 10, 2028 | **`5.0–7.0 hrs/wk`** | `1.5h` (Feedback triage for D30 Update 1.1) | `2.5–3.5h` (Steam review replies, bundle launches, Winter Sale push) | `1.0–2.0h` (Fund Wave 2 `6→12` paid native loc from launch revenue + schedule `-20%` Winter Sale) | 24h hotfixes, Update 1.1 (`6→12` langs + deferred extras), regression CI. |

### 7.2 Standard Weekly Operating Rhythm (Repeatable `7.0 hr` Template)

- **Monday (`1.5 hrs`):** Play latest `/swarm` build (`30m`), inspect new assets against `assets/ASSET_MANIFEST.csv` (`30m`), log human taste priorities (`30m`).
- **Wednesday (`2.0 hrs`):** Post 1 crisp 15s gameplay GIF devlog (`30m`), send **`10–15`** personalized AI-screened creator emails (`45m`), reply to Discord/Steam Discussions (`45m`).
- **Friday (`2.0 hrs`):** Watch 1–2 async playtest videos (or 1 live Discord test) + check Steam wishlist conversion dashboard (`1.0h`), human-edit new English strings or handle Steamworks admin (`1.0h`).
- **Weekend (`1.5 hrs` optional buffer):** Trailer edits, artist/translator check-ins, or live Next Fest / Launch-Week community support. **Hard stop at `10 hours/week`!**

---

## 8. Cross-Document Synchronization Summary (For `@producer` `M-11`)

Every Iteration 2 mitigation (`M-08`, `M-09`, `M-10`) is now locked in `docs/03_gtm_and_budget.md`. `@producer` should sync these exact updated parameters into `PLAN.md`, `DECISIONS.md`, `MY_TASKS.md`, and `.github/ISSUE_TEMPLATE/playtest_report.md`:
1. **CSV Rollup & Self-Pub Hygiene (`M-08`):** `niche_saturation_demand_matrix.csv` sums to `907` (`matched_niches` multi-tag rollup of `556` enriched titles; `primary_niche` sums to `556`); self-published = `26.6%` (`78/293` case-insensitive, `$28.9K` med gross) vs external publisher-backed = `40.5%` (`106/262`, `$62.3K`; `+1` blank-pub = `556`).
2. **Schedule Fix & Baseline Launch (`M-09`):** Coming Soon LIVE moved to **`Mar 26 – Apr 4, 2027`** (post-Spring Sale Mar 18–25, clears Wk 11–12 trailer edit, beats Apr 25 SNF cutoff by 3+ wks); **Window B (`Tue, Oct 12, 2027`)** is now **Operating Baseline** (`25k` launch WLs → `10k` paid buyers via D30 `6→12` lang Update 1.1 + D65 Winter Sale `-20%`; RC submit `Tue, Sep 21` → approved `Oct 7`); **Window A (`Tue, Aug 24, 2027`)** is **Conditional Green Fast-Track ONLY** (`>=18k` post-SNF WLs + trimmed 1.0 RC ready by `Aug 2`).
3. **Budget, Capsule, Localization & Playtest Sync (`M-10`):** `$80/$110` Main Capsule is **100% human-drawn graphic/emblematic art + vector logo (ZERO AI base)**; staged localization (**6 verified core langs `EN/ZH-CN/DE/FR/JA/PT-BR`** at 1.0 with `$55` paid Store/HUD QA on `ZH-CN`/`JA`/`DE` → **12 verified langs in Day-30 Update 1.1 funded by launch revenue**); **`60–100` AI-policy-screened niche creators** (`<=10 hr/wk`); canonical **`assets/ASSET_MANIFEST.csv`**; **`3-minute` silence rule**; **`playtest_<proto>_<tester_id>.json`**; **Async Video Recording** playtest option; and **Demo-to-1.0 Parity Lock**.
