#!/usr/bin/env python3
"""Step 2: Player Pain-Point Extraction for Top Recent Indie Winners.

Pulls the most helpful NEGATIVE (and critical) English Steam reviews for the top
20–30 recent indie winners (estimated 10k–150k+ units, >=80% positive ratio) across
our strongest target niches using Valve's official public IUserReviewsService API
(`filter=all`, `review_type=2` for negative reviews — the zero-key Oct 2026
replacement for the deprecated `store.steampowered.com/appreviews/<appid>` URL).

Stores raw reviews in SQLite (`data/steam_market.db`) for resumability and exports
a clean CSV (`data/exports/top_winners_negative_reviews.csv`).

Usage:
  python3 scripts/fetch_reviews.py --target-games 28 --reviews-per-game 20
"""

from __future__ import annotations

import argparse
import csv
import sqlite3
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional

sys.path.insert(0, str(Path(__file__).resolve().parent))
import db  # noqa: E402
from collect_steam_data import RateLimitedSession  # noqa: E402

EXPORTS_DIR = Path(__file__).resolve().parent.parent / "data" / "exports"

# Deterministic pain-point taxonomy for classifying negative/critical Steam reviews
PAIN_POINT_RULES: Dict[str, List[str]] = {
    "UI / UX & Readability": [
        "ui", "interface", "tooltip", "font", "tiny text", "unreadable", "clunky",
        "menu", "inventory", "controls", "keybind", "hotkeys", "controller", "ux",
        "layout", "hud", "camera", "zoom",
    ],
    "Micromanagement & Missing QoL": [
        "micromanag", "tedious", "qol", "quality of life", "undo", "blueprint",
        "copy paste", "copy-paste", "fast forward", "speed up", "animation speed",
        "slow animation", "click", "repetitive clicks", "automation", "sort", "filter",
        "queue", "batch", "manual",
    ],
    "Balance, RNG & Difficulty Spikes": [
        "rng", "unfair", "balance", "balanced", "imbalanced", "spike", "difficulty spike",
        "punishing", "snowball", "luck", "random", "broken build", "only one build",
        "viable", "meta", "nerf", "overpowered", "cheap", "unwinnable",
    ],
    "Endgame Depth & Repetitiveness": [
        "repetitive", "shallow", "lack of content", "short", "endgame", "late game",
        "lategame", "midgame", "replayability", "samey", "gets old", "boring after",
        "nothing to do", "variety", "few maps", "few cards", "content",
    ],
    "Onboarding & Information Opacity": [
        "tutorial", "explain", "explained", "confusing", "unclear", "wiki",
        "no explanation", "obscure", "opaque", "mechanics", "learning curve",
        "guide", "onboarding", "intuitive",
    ],
    "Performance & Late-Game Lag": [
        "lag", "fps", "stutter", "performance", "optimization", "unoptimized",
        "memory leak", "slowdown", "cpu", "frame", "freeze", "late game lag",
    ],
    "Bugs, Crashes & Save Issues": [
        "bug", "bugs", "crash", "crashes", "crashing", "glitch", "softlock",
        "soft-lock", "save", "corrupt", "lost my save", "broken", "freeze",
    ],
    "Grind & Meta-Progression Padding": [
        "grind", "grindy", "grinding", "unlock", "unlocks", "meta progression",
        "metaprogression", "padding", "time sink", "slog", "wait", "waiting",
    ],
    "Early Access / Update Pace": [
        "early access", "abandoned", "updates", "update", "unfinished", "incomplete",
        "roadmap", "developer", "devs", "1.0", "rushed",
    ],
    "Localization & Language": [
        "translation", "translate", "localized", "localization", "machine translated",
        "chinese", "japanese", "korean", "spanish", "german", "french", "russian",
        "language", "english",
    ],
}


def classify_review_pain_points(text: str) -> List[str]:
    low = (text or "").lower()
    matched: List[str] = []
    for category, keywords in PAIN_POINT_RULES.items():
        if any(kw in low for kw in keywords):
            matched.append(category)
    return matched


def select_top_winners(conn: sqlite3.Connection, target_games: int = 28) -> List[sqlite3.Row]:
    """Select 20–30 recent indie winners (est. 10k–500k+ units, >=80% positive) across niches.

    Prioritizes the 10k–250k+ indie breakout band (representative of achievable indie hits)
    while ensuring balanced representation across the strongest sub-niches.
    """
    rows = conn.execute(
        """
        SELECT appid, name, primary_niche, release_date_iso, price_usd,
               total_reviews, total_negative, positive_pct,
               est_units_sold, est_gross_revenue_usd
          FROM games
         WHERE data_status = 'ok'
           AND is_aaa_or_excluded = 0
           AND is_free = 0
           AND COALESCE(est_units_sold, 0) >= 10000
           AND COALESCE(positive_pct, 0) >= 78.0
           AND COALESCE(total_negative, 0) >= 12
         ORDER BY
           CASE WHEN est_units_sold BETWEEN 10000 AND 250000 THEN 0 ELSE 1 END,
           est_units_sold DESC
        """
    ).fetchall()

    # Balanced selection: take up to 5 winners per niche first, then fill remaining slots by est_units_sold
    by_niche: Dict[str, List[sqlite3.Row]] = {}
    for r in rows:
        by_niche.setdefault(r["primary_niche"], []).append(r)

    selected: List[sqlite3.Row] = []
    seen: set[int] = set()

    # Round-robin across niches (prioritizing niches with highest winner counts)
    niche_order = sorted(by_niche.keys(), key=lambda n: len(by_niche[n]), reverse=True)
    max_per_niche = max(4, (target_games // max(len(niche_order), 1)) + 1)

    for round_idx in range(max_per_niche):
        for niche in niche_order:
            if len(selected) >= target_games:
                break
            n_list = by_niche[niche]
            if round_idx < len(n_list):
                cand = n_list[round_idx]
                if cand["appid"] not in seen:
                    selected.append(cand)
                    seen.add(cand["appid"])
        if len(selected) >= target_games:
            break

    # Top up if needed
    for r in rows:
        if len(selected) >= target_games:
            break
        if r["appid"] not in seen:
            selected.append(r)
            seen.add(r["appid"])

    return selected


def fetch_negative_reviews_for_app(
    client: RateLimitedSession,
    appid: int,
    max_reviews: int = 20,
) -> List[Dict[str, Any]]:
    """Fetch most helpful negative English reviews via Valve IUserReviewsService."""
    collected: Dict[str, Dict[str, Any]] = {}

    # Pass 1: filter=all (most helpful over past 365 days), review_type=2 (negative)
    cursor = "*"
    for _ in range(3):
        if len(collected) >= max_reviews:
            break
        data = client.get_json(
            "https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/",
            params={
                "appid": appid,
                "review_type": 2,  # 2 = negative reviews only
                "language": "english",
                "filter": "all",
                "day_range": 365,
                "num_per_page": 25,
                "cursor": cursor,
            },
        )
        if not isinstance(data, dict):
            break
        resp = data.get("response") or {}
        revs = resp.get("reviews") or []
        if not revs:
            break
        for rv in revs:
            rec_id = str(rv.get("recommendationid") or "")
            txt = (rv.get("review") or "").strip()
            # Filter out 1-word meme negative reviews (< 35 chars)
            if not rec_id or len(txt) < 35:
                continue
            collected[rec_id] = rv
        next_cursor = resp.get("cursor")
        if not next_cursor or next_cursor == cursor:
            break
        cursor = next_cursor

    # Pass 2: if still under half target, top up with filter=recent (captures older/newer edge cases)
    if len(collected) < max(8, max_reviews // 2):
        data = client.get_json(
            "https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/",
            params={
                "appid": appid,
                "review_type": 2,
                "language": "english",
                "filter": "recent",
                "num_per_page": 25,
                "cursor": "*",
            },
        )
        if isinstance(data, dict):
            for rv in (data.get("response") or {}).get("reviews") or []:
                rec_id = str(rv.get("recommendationid") or "")
                txt = (rv.get("review") or "").strip()
                if rec_id and len(txt) >= 35 and rec_id not in collected:
                    collected[rec_id] = rv

    # Sort by helpfulness (weighted_vote_score then votes_up) and take top max_reviews
    ranked = sorted(
        collected.values(),
        key=lambda r: (float(r.get("weighted_vote_score") or 0.0), int(r.get("votes_up") or 0)),
        reverse=True,
    )
    return ranked[:max_reviews]


def export_reviews_csv(conn: sqlite3.Connection) -> None:
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)
    out_path = EXPORTS_DIR / "top_winners_negative_reviews.csv"
    rows = conn.execute(
        """
        SELECT r.recommendation_id, r.appid, r.game_name, r.primary_niche,
               g.est_units_sold, g.positive_pct, g.price_usd,
               r.voted_up, r.votes_up, r.weighted_vote_score,
               r.playtime_at_review_hrs, r.playtime_forever_hrs,
               r.written_during_early_access, r.refunded, r.primarily_steam_deck,
               r.review_text
          FROM reviews r
          LEFT JOIN games g ON g.appid = r.appid
         ORDER BY r.primary_niche, COALESCE(g.est_units_sold, 0) DESC, r.votes_up DESC
        """
    ).fetchall()

    headers = [
        "recommendation_id",
        "appid",
        "game_name",
        "primary_niche",
        "est_units_sold",
        "positive_pct",
        "price_usd",
        "voted_up",
        "votes_up",
        "weighted_vote_score",
        "playtime_at_review_hrs",
        "playtime_forever_hrs",
        "written_during_early_access",
        "refunded",
        "primarily_steam_deck",
        "pain_point_categories",
        "review_text",
    ]
    with out_path.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(headers)
        for r in rows:
            cats = "; ".join(classify_review_pain_points(r["review_text"] or ""))
            clean_txt = " ".join((r["review_text"] or "").split())
            w.writerow(
                [
                    r["recommendation_id"],
                    r["appid"],
                    r["game_name"],
                    r["primary_niche"],
                    r["est_units_sold"],
                    r["positive_pct"],
                    r["price_usd"],
                    r["voted_up"],
                    r["votes_up"],
                    r["weighted_vote_score"],
                    r["playtime_at_review_hrs"],
                    r["playtime_forever_hrs"],
                    r["written_during_early_access"],
                    r["refunded"],
                    r["primarily_steam_deck"],
                    cats,
                    clean_txt[:1500],
                ]
            )
    print(f"[EXPORT] Wrote {len(rows)} negative reviews -> {out_path.name}", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="Fetch most helpful negative Steam reviews for top indie winners.")
    parser.add_argument("--target-games", type=int, default=28, help="Number of top indie winners to sample (20–30).")
    parser.add_argument("--reviews-per-game", type=int, default=20, help="Helpful negative reviews per game.")
    parser.add_argument("--db", type=Path, default=db.DEFAULT_DB_PATH, help="Path to SQLite DB.")
    args = parser.parse_args()

    conn = db.init_db(args.db)
    client = RateLimitedSession()

    winners = select_top_winners(conn, target_games=args.target_games)
    print(f"=== Step 2: Fetching Negative Reviews for {len(winners)} Top Indie Winners ===", flush=True)

    total_saved = 0
    for idx, g in enumerate(winners, 1):
        appid = int(g["appid"])
        done = conn.execute(
            "SELECT status FROM crawl_progress WHERE stage = 'reviews_neg' AND key = ?",
            (str(appid),),
        ).fetchone()
        if done and done["status"] == "done":
            print(f"  [{idx}/{len(winners)}] Skipping already-fetched {g['name']} ({appid})", flush=True)
            continue

        revs = fetch_negative_reviews_for_app(client, appid, max_reviews=args.reviews_per_game)
        for rv in revs:
            author = rv.get("author") or {}
            pt_forever = round(float(author.get("playtime_forever") or 0) / 60.0, 2)
            pt_at_rev = round(float(author.get("playtime_at_review") or 0) / 60.0, 2)
            conn.execute(
                """
                INSERT OR REPLACE INTO reviews (
                    recommendation_id, appid, game_name, primary_niche,
                    review_type, voted_up, review_text, language,
                    votes_up, votes_funny, weighted_vote_score,
                    playtime_forever_hrs, playtime_at_review_hrs,
                    timestamp_created, written_during_early_access,
                    refunded, primarily_steam_deck, fetched_at
                ) VALUES (?, ?, ?, ?, 'negative', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    str(rv["recommendationid"]),
                    appid,
                    g["name"],
                    g["primary_niche"],
                    1 if rv.get("voted_up") else 0,
                    str(rv.get("review") or ""),
                    str(rv.get("language") or "english"),
                    int(rv.get("votes_up") or 0),
                    int(rv.get("votes_funny") or 0),
                    float(rv.get("weighted_vote_score") or 0.0),
                    pt_forever,
                    pt_at_rev,
                    int(rv.get("timestamp_created") or 0),
                    1 if rv.get("written_during_early_access") else 0,
                    1 if rv.get("refunded") else 0,
                    1 if rv.get("primarily_steam_deck") else 0,
                    db.utc_now_iso(),
                ),
            )
            total_saved += 1

        conn.execute(
            "INSERT OR REPLACE INTO crawl_progress (stage, key, status, details, updated_at) "
            "VALUES ('reviews_neg', ?, 'done', ?, ?)",
            (str(appid), f"saved={len(revs)}", db.utc_now_iso()),
        )
        conn.commit()
        print(
            f"  [{idx}/{len(winners)}] {g['name'][:32]:32s} ({g['primary_niche'][:22]:22s}) -> "
            f"{len(revs)} helpful neg reviews (est {g['est_units_sold']:,} units, {g['positive_pct']}% pos)",
            flush=True,
        )

    export_reviews_csv(conn)
    print(f"[DONE] Saved {total_saved} new negative reviews across {len(winners)} indie hits.", flush=True)
    conn.close()


if __name__ == "__main__":
    main()
