#!/usr/bin/env python3
"""Step 3: Steam Market Analysis Engine, CSV Exporter, and Report Generator.

Reads `data/steam_market.db`, computes unbiased saturation + demand matrices,
sweet-spot profiles, tag-combination opportunity scores, and negative-review
pain-point diagnostics, writes clean CSV exports to `data/exports/`, and
produces a structured Markdown report at `reports/steam_market_report.md`.

All estimated metrics (Boxleiter units & gross/net revenue) are explicitly
flagged as ESTIMATES alongside exact Steam metrics.

Usage:
  python3 scripts/analyze_market.py
"""

from __future__ import annotations

import argparse
import csv
import json
import sqlite3
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import db  # noqa: E402
from fetch_reviews import PAIN_POINT_RULES, classify_review_pain_points  # noqa: E402

ROOT_DIR = Path(__file__).resolve().parent.parent
EXPORTS_DIR = ROOT_DIR / "data" / "exports"
REPORTS_DIR = ROOT_DIR / "reports"


def safe_median(vals: List[float]) -> Optional[float]:
    clean = [v for v in vals if v is not None]
    if not clean:
        return None
    return round(float(statistics.median(clean)), 2)


def safe_mean(vals: List[float]) -> Optional[float]:
    clean = [v for v in vals if v is not None]
    if not clean:
        return None
    return round(float(statistics.mean(clean)), 2)


def pct(num: int, den: int) -> float:
    return round(100.0 * num / den, 1) if den > 0 else 0.0


def fmt_usd(val: Optional[float]) -> str:
    if val is None:
        return "N/A"
    if val >= 1_000_000:
        return f"\\${val / 1_000_000:.2f}M"
    if val >= 1_000:
        return f"\\${val / 1_000:.1f}K"
    return f"\\${val:.2f}"


def fmt_usd_plain(val: Optional[float]) -> str:
    if val is None:
        return "N/A"
    if val >= 1_000_000:
        return f"${val / 1_000_000:.2f}M"
    if val >= 1_000:
        return f"${val / 1_000:.1f}K"
    return f"${val:.2f}"


def load_data(conn: sqlite3.Connection) -> Tuple[List[sqlite3.Row], List[sqlite3.Row], List[sqlite3.Row]]:
    census = conn.execute(
        """
        SELECT * FROM discovered_apps
         WHERE is_excluded = 0
           AND release_date_iso BETWEEN ? AND ?
        """,
        (db.RELEASE_WINDOW_START, db.RELEASE_WINDOW_END),
    ).fetchall()

    games = conn.execute(
        """
        SELECT * FROM games
         WHERE data_status = 'ok'
           AND is_aaa_or_excluded = 0
           AND release_date_iso BETWEEN ? AND ?
        """,
        (db.RELEASE_WINDOW_START, db.RELEASE_WINDOW_END),
    ).fetchall()

    reviews = conn.execute("SELECT * FROM reviews").fetchall()
    return census, games, reviews


def compute_niche_matrix(
    census: List[sqlite3.Row],
    games: List[sqlite3.Row],
) -> List[Dict[str, Any]]:
    """Combine unbiased 2024–2026 release census with deep enriched metrics per niche."""
    # Census counts per niche (a game can appear in multiple niches if tagged with both)
    census_by_niche: Dict[str, List[sqlite3.Row]] = defaultdict(list)
    for c in census:
        niches = json.loads(c["matched_niches"] or "[]")
        for n in niches:
            census_by_niche[n].append(c)

    # Enriched paid games grouped by niche membership (and primary niche)
    enriched_by_niche: Dict[str, List[sqlite3.Row]] = defaultdict(list)
    for g in games:
        if g["is_free"]:
            continue
        niches = json.loads(g["matched_niches"] or "[]")
        if g["primary_niche"] and g["primary_niche"] not in niches:
            niches.append(g["primary_niche"])
        for n in set(niches):
            enriched_by_niche[n].append(g)

    # Map appid -> enriched game for census cross-lookup
    enriched_map = {g["appid"]: g for g in games}

    matrix: List[Dict[str, Any]] = []
    for niche in db.NICHE_SEARCH_CONFIG.keys():
        c_rows = census_by_niche.get(niche, [])
        e_rows = enriched_by_niche.get(niche, [])
        if not c_rows and not e_rows:
            continue

        # Paid census titles (exclude F2P & <$2.99 micro-apps for fair commercial saturation)
        paid_census = [
            c for c in c_rows
            if c["search_price_usd"] is None or c["search_price_usd"] >= 2.99
        ]
        # Estimate 10k+ units across the FULL paid census:
        # Use exact enriched est_units_sold if enriched; else search_review_count * 32 >= 10,000 (~313 reviews)
        census_10k_hits = 0
        census_100k_hits = 0
        census_revs_list: List[int] = []
        for c in paid_census:
            eg = enriched_map.get(c["appid"])
            if eg and eg["est_units_sold"] is not None:
                units = eg["est_units_sold"]
                revs = eg["total_reviews"] or 0
            else:
                revs = c["search_review_count"] or 0
                units = revs * 32
            census_revs_list.append(revs)
            if units >= 10_000:
                census_10k_hits += 1
            if units >= 100_000:
                census_100k_hits += 1

        enr_10k = [g for g in e_rows if (g["est_units_sold"] or 0) >= 10_000]
        prices = [g["price_usd"] for g in e_rows if g["price_usd"] and g["price_usd"] > 0]
        revs_all = [g["total_reviews"] for g in e_rows if g["total_reviews"] is not None]
        est_revs_all = [g["est_gross_revenue_usd"] for g in e_rows if g["est_gross_revenue_usd"] is not None]
        est_revs_10k = [g["est_gross_revenue_usd"] for g in enr_10k if g["est_gross_revenue_usd"] is not None]
        pos_pcts = [g["positive_pct"] for g in e_rows if g["positive_pct"] is not None]
        playtimes = [
            g["steamspy_median_playtime"] / 60.0
            for g in e_rows
            if g["steamspy_median_playtime"] and g["steamspy_median_playtime"] > 0
        ]

        census_n = len(paid_census)
        hit_rate_census = pct(census_10k_hits, census_n)
        hit_rate_enriched = pct(len(enr_10k), len(e_rows))

        # Opportunity Index: favors high census hit-rate & strong median winner revenue, penalizes extreme saturation
        med_rev = safe_median(est_revs_all) or 0.0
        opp_score = round(
            (hit_rate_census * 2.2)
            + (min(med_rev, 400_000) / 15_000.0)
            - (census_n / 180.0),
            1,
        )

        matrix.append(
            {
                "niche": niche,
                "census_2024_2026_releases": census_n,
                "enriched_paid_sample": len(e_rows),
                "census_10k_unit_hits": census_10k_hits,
                "census_100k_unit_hits": census_100k_hits,
                "census_pct_crossing_10k": hit_rate_census,
                "sample_pct_crossing_10k": hit_rate_enriched,
                "median_price_usd": safe_median(prices),
                "median_exact_reviews_sample": safe_median(revs_all),
                "median_positive_pct": safe_median(pos_pcts),
                "median_playtime_hrs": safe_median(playtimes),
                "est_median_gross_rev_sample_usd": safe_median(est_revs_all),
                "est_median_gross_rev_10k_winners_usd": safe_median(est_revs_10k),
                "opportunity_index": opp_score,
            }
        )

    matrix.sort(key=lambda r: (r["census_pct_crossing_10k"], r["est_median_gross_rev_sample_usd"] or 0), reverse=True)
    return matrix


def compute_tag_combinations(games: List[sqlite3.Row]) -> List[Dict[str, Any]]:
    """Evaluate high-signal 2-tag mechanics combinations inside the enriched paid indie pool."""
    # Curated strategic sub-niches & cross-tag hybrids (tag names matched case-insensitively)
    COMBOS: List[Tuple[str, Tuple[str, ...]]] = [
        ("Automation + Resource Management", ("automation", "resource management")),
        ("Automation + Base Building", ("automation", "base building")),
        ("Automation + Colony Sim / City Builder", ("automation", "colony sim")),
        ("Colony Sim + Strategy", ("colony sim", "strategy")),
        ("City Builder + Resource Management", ("city builder", "resource management")),
        ("Detective + Mystery / Investigation", ("detective", "mystery")),
        ("Investigation + Puzzle", ("investigation", "puzzle")),
        ("Roguelike Deckbuilder + Turn-Based Tactics", ("roguelike deckbuilder", "turn-based tactics")),
        ("Deckbuilding + Card Battler", ("deckbuilding", "card battler")),
        ("Tactical + Roguelike/Roguelite", ("tactical", "roguelite")),
        ("Turn-Based Tactics + Strategy RPG", ("turn-based tactics", "tactical rpg")),
        ("Turn-Based Tactics + Isometric/2D", ("turn-based tactics", "isometric")),
        ("Traditional Roguelike + Turn-Based", ("traditional roguelike", "turn-based")),
        ("Inventory Management + Roguelike/Strategy", ("inventory management", "strategy")),
        ("Tower Defense + Roguelike/Strategy", ("tower defense", "strategy")),
        ("Auto Battler + Roguelite/Strategy", ("auto battler", "strategy")),
        ("Turn-Based Strategy + Management", ("turn-based strategy", "management")),
    ]

    paid_games = [g for g in games if not g["is_free"]]
    results: List[Dict[str, Any]] = []

    for label, req_tags in COMBOS:
        matched: List[sqlite3.Row] = []
        for g in paid_games:
            spy_tags = set(k.lower() for k in json.loads(g["steamspy_tags_json"] or "{}").keys())
            st_tags = set(t.lower() for t in json.loads(g["steam_tags_json"] or "[]"))
            all_t = spy_tags | st_tags
            if all(rt in all_t for rt in req_tags):
                matched.append(g)

        if len(matched) < 5:
            continue
        hits_10k = [g for g in matched if (g["est_units_sold"] or 0) >= 10_000]
        prices = [g["price_usd"] for g in matched if g["price_usd"] and g["price_usd"] > 0]
        revs = [g["est_gross_revenue_usd"] for g in matched if g["est_gross_revenue_usd"] is not None]
        pos = [g["positive_pct"] for g in matched if g["positive_pct"] is not None]
        top_ex = sorted(matched, key=lambda x: x["est_units_sold"] or 0, reverse=True)[:3]

        results.append(
            {
                "tag_combination": label,
                "sample_count": len(matched),
                "hits_10k_count": len(hits_10k),
                "pct_crossing_10k": pct(len(hits_10k), len(matched)),
                "median_price_usd": safe_median(prices),
                "median_positive_pct": safe_median(pos),
                "est_median_gross_rev_usd": safe_median(revs),
                "top_examples": "; ".join(f"{x['name']} (~{x['est_units_sold']:,} est)" for x in top_ex if x["est_units_sold"]),
            }
        )

    results.sort(key=lambda r: (r["pct_crossing_10k"], r["est_median_gross_rev_usd"] or 0), reverse=True)
    return results


def compute_sweet_spot(games: List[sqlite3.Row]) -> Dict[str, List[Dict[str, Any]]]:
    paid = [g for g in games if not g["is_free"] and g["price_usd"] and g["price_usd"] > 0]

    # 1. Price bands
    def price_band(p: float) -> str:
        if p < 10.0:
            return "$3.00–$9.99"
        if p < 15.0:
            return "$10.00–$14.99"
        if p < 20.0:
            return "$15.00–$19.99"
        if p < 25.0:
            return "$20.00–$24.99"
        if p < 30.0:
            return "$25.00–$29.99"
        return "$30.00+"

    band_order = ["$3.00–$9.99", "$10.00–$14.99", "$15.00–$19.99", "$20.00–$24.99", "$25.00–$29.99", "$30.00+"]
    price_rows: List[Dict[str, Any]] = []
    for band in band_order:
        grp = [g for g in paid if price_band(g["price_usd"]) == band]
        if not grp:
            continue
        hits = [g for g in grp if (g["est_units_sold"] or 0) >= 10_000]
        price_rows.append(
            {
                "dimension": "Price Band",
                "bucket": band,
                "games": len(grp),
                "hits_10k": len(hits),
                "pct_10k": pct(len(hits), len(grp)),
                "median_exact_reviews": safe_median([g["total_reviews"] for g in grp]),
                "est_median_gross_rev_usd": safe_median([g["est_gross_revenue_usd"] for g in grp]),
                "median_positive_pct": safe_median([g["positive_pct"] for g in grp]),
            }
        )

    # 2. Visual style (2D vs Isometric vs 3D)
    vis_groups: Dict[str, List[sqlite3.Row]] = defaultdict(list)
    for g in paid:
        vis_groups[g["visual_style"] or "Unspecified / Stylized"].append(g)

    visual_rows: List[Dict[str, Any]] = []
    for style, grp in sorted(vis_groups.items(), key=lambda kv: len(kv[1]), reverse=True):
        hits = [g for g in grp if (g["est_units_sold"] or 0) >= 10_000]
        visual_rows.append(
            {
                "dimension": "Visual Style",
                "bucket": style,
                "games": len(grp),
                "hits_10k": len(hits),
                "pct_10k": pct(len(hits), len(grp)),
                "median_exact_reviews": safe_median([g["total_reviews"] for g in grp]),
                "est_median_gross_rev_usd": safe_median([g["est_gross_revenue_usd"] for g in grp]),
                "median_positive_pct": safe_median([g["positive_pct"] for g in grp]),
            }
        )

    # 3. Localization tiers & CJK impact
    def loc_bucket(g: sqlite3.Row) -> str:
        cnt = g["language_count"] or 1
        cjk = bool(g["has_cjk"])
        if cnt == 1:
            return "English Only (1 lang)"
        if cnt <= 5 and not cjk:
            return "2–5 langs (No CJK)"
        if cnt <= 5 and cjk:
            return "2–5 langs (With CJK)"
        if cnt <= 10:
            return "6–10 langs (Global/CJK)"
        return "11+ langs (Full Global)"

    loc_order = [
        "English Only (1 lang)",
        "2–5 langs (No CJK)",
        "2–5 langs (With CJK)",
        "6–10 langs (Global/CJK)",
        "11+ langs (Full Global)",
    ]
    loc_rows: List[Dict[str, Any]] = []
    for lb in loc_order:
        grp = [g for g in paid if loc_bucket(g) == lb]
        if not grp:
            continue
        hits = [g for g in grp if (g["est_units_sold"] or 0) >= 10_000]
        loc_rows.append(
            {
                "dimension": "Localization",
                "bucket": lb,
                "games": len(grp),
                "hits_10k": len(hits),
                "pct_10k": pct(len(hits), len(grp)),
                "median_exact_reviews": safe_median([g["total_reviews"] for g in grp]),
                "est_median_gross_rev_usd": safe_median([g["est_gross_revenue_usd"] for g in grp]),
                "median_positive_pct": safe_median([g["positive_pct"] for g in grp]),
            }
        )

    return {"price": price_rows, "visual": visual_rows, "localization": loc_rows}


def analyze_pain_points(reviews: List[sqlite3.Row]) -> Tuple[List[Dict[str, Any]], Dict[int, Dict[str, Any]]]:
    """Compute niche-level and per-game negative review pain-point frequencies & churn timing."""
    by_niche: Dict[str, List[sqlite3.Row]] = defaultdict(list)
    by_app: Dict[int, List[sqlite3.Row]] = defaultdict(list)

    for r in reviews:
        by_niche[r["primary_niche"] or "Other"].append(r)
        by_app[int(r["appid"])].append(r)

    niche_pain_rows: List[Dict[str, Any]] = []
    for niche, rlist in sorted(by_niche.items()):
        cat_counts: Counter[str] = Counter()
        pts = [r["playtime_at_review_hrs"] for r in rlist if r["playtime_at_review_hrs"] is not None]
        refund_churn = sum(1 for p in pts if p <= 2.0)
        vet_churn = sum(1 for p in pts if p >= 20.0)
        ea_pct = pct(sum(1 for r in rlist if r["written_during_early_access"]), len(rlist))
        for r in rlist:
            for c in classify_review_pain_points(r["review_text"] or ""):
                cat_counts[c] += 1
        top3 = cat_counts.most_common(4)
        niche_pain_rows.append(
            {
                "niche": niche,
                "neg_reviews_analyzed": len(rlist),
                "games_sampled": len({r["appid"] for r in rlist}),
                "median_playtime_at_neg_review_hrs": safe_median(pts),
                "refund_window_churn_pct_le_2h": pct(refund_churn, len(pts)),
                "veteran_churn_pct_ge_20h": pct(vet_churn, len(pts)),
                "early_access_neg_pct": ea_pct,
                "top_pain_points": "; ".join(f"{k} ({pct(v, len(rlist))}%)" for k, v in top3),
                "category_counts": dict(cat_counts),
            }
        )

    app_pain_map: Dict[int, Dict[str, Any]] = {}
    for appid, rlist in by_app.items():
        cat_counts = Counter()
        for r in rlist:
            for c in classify_review_pain_points(r["review_text"] or ""):
                cat_counts[c] += 1
        pts = [r["playtime_at_review_hrs"] for r in rlist if r["playtime_at_review_hrs"] is not None]
        top_rev = sorted(rlist, key=lambda x: (x["votes_up"] or 0), reverse=True)
        quotes = [
            " ".join((r["review_text"] or "").split())[:220]
            for r in top_rev[:3]
        ]
        app_pain_map[appid] = {
            "neg_sampled": len(rlist),
            "median_neg_playtime_hrs": safe_median(pts),
            "top_categories": [f"{k} ({v}/{len(rlist)})" for k, v in cat_counts.most_common(3)],
            "sample_quotes": quotes,
        }

    return niche_pain_rows, app_pain_map


def select_top_15_hits(
    games: List[sqlite3.Row],
    app_pain_map: Dict[int, Dict[str, Any]],
) -> List[Dict[str, Any]]:
    """Select Top 15 comparable recent indie hits (clean indie-scope 10k-250k+ hits with extracted negative reviews)."""
    # Exclude licensed major-IP games and social-party voice-chat games from studio strategy comparables
    EXCLUDE_COMPARABLE_APPIDS = {
        2920570,  # Dale & Dawson Stationery Supplies (multiplayer social party game)
    }
    EXCLUDE_NAME_TOKENS = ("star trek", "pronoun palace")

    paid = [
        g for g in games
        if not g["is_free"]
        and int(g["appid"]) not in EXCLUDE_COMPARABLE_APPIDS
        and not any(tok in (g["name"] or "").lower() for tok in EXCLUDE_NAME_TOKENS)
        and (g["est_units_sold"] or 0) >= 10_000
        and (g["positive_pct"] or 0) >= 79.0
    ]

    # Prefer games with negative review data so every comparable has real extracted complaints
    with_revs = [g for g in paid if int(g["appid"]) in app_pain_map]
    without_revs = [g for g in paid if int(g["appid"]) not in app_pain_map]

    # Balance across niches (up to 3 per niche) so Top 15 spans all key indie strategy sub-niches
    by_niche: Dict[str, List[sqlite3.Row]] = defaultdict(list)
    for g in sorted(with_revs, key=lambda x: x["est_units_sold"] or 0, reverse=True):
        by_niche[g["primary_niche"]].append(g)

    chosen: List[sqlite3.Row] = []
    seen: set[int] = set()
    for rnd in range(3):
        for niche in sorted(by_niche.keys(), key=lambda n: len(by_niche[n]), reverse=True):
            if len(chosen) >= 15:
                break
            if rnd < len(by_niche[niche]):
                cand = by_niche[niche][rnd]
                if cand["appid"] not in seen:
                    chosen.append(cand)
                    seen.add(cand["appid"])
        if len(chosen) >= 15:
            break

    # Fill remainder by est_units_sold
    for g in sorted(with_revs + without_revs, key=lambda x: x["est_units_sold"] or 0, reverse=True):
        if len(chosen) >= 15:
            break
        if g["appid"] not in seen:
            chosen.append(g)
            seen.add(g["appid"])

    chosen.sort(key=lambda x: x["est_units_sold"] or 0, reverse=True)

    out: List[Dict[str, Any]] = []
    for g in chosen:
        pain = app_pain_map.get(int(g["appid"]), {})
        out.append(
            {
                "appid": g["appid"],
                "name": g["name"],
                "primary_niche": g["primary_niche"],
                "release_date_iso": g["release_date_iso"],
                "price_usd": g["price_usd"],
                "visual_style": g["visual_style"],
                "language_count": g["language_count"],
                "has_cjk": g["has_cjk"],
                "exact_total_reviews": g["total_reviews"],
                "exact_positive_pct": g["positive_pct"],
                "exact_current_players": g["current_players"],
                "steamspy_median_playtime_hrs": round((g["steamspy_median_playtime"] or 0) / 60.0, 1)
                if g["steamspy_median_playtime"]
                else None,
                "boxleiter_multiplier": g["boxleiter_multiplier"],
                "est_units_sold": g["est_units_sold"],
                "est_gross_revenue_usd": g["est_gross_revenue_usd"],
                "top_tags": g["top_tags"],
                "developers": g["developers"],
                "publishers": g["publishers"],
                "neg_reviews_sampled": pain.get("neg_sampled", 0),
                "median_neg_playtime_hrs": pain.get("median_neg_playtime_hrs"),
                "top_complaints": "; ".join(pain.get("top_categories", [])),
            }
        )
    return out


def write_csv(path: Path, rows: List[Dict[str, Any]], fieldnames: Optional[List[str]] = None) -> None:
    if not rows:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    cols = fieldnames or [k for k in rows[0].keys() if k != "category_counts"]
    with path.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)


def main() -> None:
    parser = argparse.ArgumentParser(description="Analyze Steam market data and export CSVs + summary JSON.")
    parser.add_argument("--db", type=Path, default=db.DEFAULT_DB_PATH, help="Path to SQLite DB.")
    args = parser.parse_args()

    conn = db.init_db(args.db)
    census, games, reviews = load_data(conn)
    print(
        f"=== Step 3: Analyzing {len(census)} census titles | {len(games)} enriched indie games | {len(reviews)} negative reviews ===",
        flush=True,
    )

    niche_matrix = compute_niche_matrix(census, games)
    tag_combos = compute_tag_combinations(games)
    sweet_spot = compute_sweet_spot(games)
    niche_pains, app_pain_map = analyze_pain_points(reviews)
    top_15 = select_top_15_hits(games, app_pain_map)

    # Export clean CSVs
    write_csv(EXPORTS_DIR / "niche_saturation_demand_matrix.csv", niche_matrix)
    write_csv(EXPORTS_DIR / "tag_combination_matrix.csv", tag_combos)
    write_csv(
        EXPORTS_DIR / "sweet_spot_profile.csv",
        sweet_spot["price"] + sweet_spot["visual"] + sweet_spot["localization"],
    )
    write_csv(EXPORTS_DIR / "pain_point_frequency_by_niche.csv", niche_pains)
    write_csv(EXPORTS_DIR / "top_15_indie_hits.csv", top_15)

    # Save structured summary JSON for inspection & report generation
    summary_path = EXPORTS_DIR / "analysis_summary.json"
    summary_payload = {
        "counts": {
            "census_2024_2026_non_excluded": len(census),
            "enriched_games_valid": len(games),
            "enriched_paid_games": sum(1 for g in games if not g["is_free"]),
            "enriched_10k_unit_hits": sum(1 for g in games if not g["is_free"] and (g["est_units_sold"] or 0) >= 10_000),
            "negative_reviews_analyzed": len(reviews),
        },
        "niche_matrix": niche_matrix,
        "tag_combos": tag_combos,
        "sweet_spot": sweet_spot,
        "niche_pains": niche_pains,
        "top_15_hits": top_15,
    }
    summary_path.write_text(json.dumps(summary_payload, indent=2), encoding="utf-8")

    # Print executive console digest
    print("\n--- NICHE SATURATION VS. DEMAND MATRIX ---")
    for r in niche_matrix:
        print(
            f"  {r['niche']:30s} | Census={r['census_2024_2026_releases']:4d} | "
            f"10k+Hits={r['census_10k_unit_hits']:3d} ({r['census_pct_crossing_10k']:4.1f}%) | "
            f"MedPrice=${r['median_price_usd'] or 0:5.2f} | "
            f"EstMedRev={fmt_usd_plain(r['est_median_gross_rev_sample_usd']):>8s} | "
            f"OppIdx={r['opportunity_index']:5.1f}"
        )

    print("\n--- TOP 15 COMPARABLE INDIE HITS ---")
    for i, h in enumerate(top_15, 1):
        print(
            f"  {i:2d}. {h['name'][:30]:30s} [{h['primary_niche'][:18]:18s}] "
            f"${h['price_usd'] or 0:5.2f} | {h['exact_total_reviews'] or 0:6,d} revs ({h['exact_positive_pct'] or 0:4.1f}%) | "
            f"Est={h['est_units_sold'] or 0:7,d} units / {fmt_usd_plain(h['est_gross_revenue_usd']):>7s} | "
            f"Pains: {h['top_complaints'][:60]}"
        )

    print(f"\n[EXPORT] All CSVs written to {EXPORTS_DIR}", flush=True)
    conn.close()


if __name__ == "__main__":
    main()
