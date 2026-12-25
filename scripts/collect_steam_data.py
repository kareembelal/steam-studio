#!/usr/bin/env python3
"""Step 1: Resumable, rate-limited Steam Indie Market Data Collector.

Uses ONLY free, public endpoints (no paid API keys required):
  1. Steam Popular Tags JSON:
     https://store.steampowered.com/tagdata/populartags/english
  2. Steam Store Search Results (HTML-in-JSON pagination, Released_DESC & Reviews_DESC):
     https://store.steampowered.com/search/results/
  3. Steam Storefront AppDetails API (USD pricing, metadata, languages, developers/publishers):
     https://store.steampowered.com/api/appdetails
  4. Valve User Reviews WebAPI (exact all-language total/positive/negative review counts):
     https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/
     (Note: replaces legacy store.steampowered.com/appreviews/<appid> deprecated by Valve in Oct 2026)
  5. Valve Current Players WebAPI (live CCU):
     https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/
  6. SteamSpy AppDetails API (user-voted tags with weights, owner brackets, median playtime):
     https://steamspy.com/api.php?request=appdetails&appid=<appid>

Usage:
  python3 scripts/collect_steam_data.py --pilot
  python3 scripts/collect_steam_data.py --full --max-games 650
"""

from __future__ import annotations

import argparse
import csv
import html as html_lib
import json
import random
import re
import sqlite3
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any, Dict, List, Optional, Set, Tuple
from urllib.parse import urlparse

import requests
from bs4 import BeautifulSoup

# Ensure sibling import works regardless of invocation path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import db  # noqa: E402

EXPORTS_DIR = Path(__file__).resolve().parent.parent / "data" / "exports"

USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36"
)


class RateLimitedSession:
    """Thread-safe per-host rate limiter with exponential backoff on 429/5xx."""

    HOST_INTERVALS = {
        "store.steampowered.com": 1.55,  # <= ~193 req / 5 min (Steam limit ~200 / 5 min)
        "api.steampowered.com": 0.35,
        "steamspy.com": 1.10,            # SteamSpy limit: 1 req / sec
    }

    def __init__(self) -> None:
        self._last_call: Dict[str, float] = {}
        import threading

        self._locks: Dict[str, threading.Lock] = {
            h: threading.Lock() for h in self.HOST_INTERVALS
        }
        self._global_lock = threading.Lock()
        self.session = requests.Session()
        self.session.headers.update(
            {
                "User-Agent": USER_AGENT,
                "Accept": "application/json, text/plain, */*",
                "Accept-Language": "en-US,en;q=0.9",
            }
        )
        # Age-gate bypass cookie for standard M-rated strategy/detective titles
        self.session.cookies.set("birthtime", "568022401", domain="store.steampowered.com")
        self.session.cookies.set("wants_mature_content", "1", domain="store.steampowered.com")
        self.session.cookies.set("lastagecheckage", "1-January-1988", domain="store.steampowered.com")

    def _get_lock(self, host: str):
        with self._global_lock:
            if host not in self._locks:
                import threading

                self._locks[host] = threading.Lock()
            return self._locks[host]

    def get_json(
        self,
        url: str,
        params: Optional[Dict[str, Any]] = None,
        timeout: int = 20,
        max_retries: int = 4,
    ) -> Optional[Any]:
        host = urlparse(url).netloc
        min_interval = self.HOST_INTERVALS.get(host, 1.0)
        lock = self._get_lock(host)

        for attempt in range(1, max_retries + 1):
            with lock:
                now = time.monotonic()
                elapsed = now - self._last_call.get(host, 0.0)
                if elapsed < min_interval:
                    time.sleep(min_interval - elapsed)
                self._last_call[host] = time.monotonic()

            try:
                resp = self.session.get(url, params=params, timeout=timeout)
                if resp.status_code == 200:
                    if not resp.text or not resp.text.strip():
                        return None
                    try:
                        return resp.json()
                    except ValueError:
                        return None
                if resp.status_code == 429:
                    backoff = min(90.0, (15.0 * attempt) + random.uniform(1.0, 5.0))
                    print(
                        f"  [429 RATE LIMIT] {host} — backing off {backoff:.1f}s (attempt {attempt}/{max_retries})",
                        flush=True,
                    )
                    time.sleep(backoff)
                    continue
                if resp.status_code in (500, 502, 503, 504):
                    backoff = min(30.0, (2.5 ** attempt) + random.uniform(0.5, 2.0))
                    print(
                        f"  [{resp.status_code} SERVER ERR] {host} — retrying in {backoff:.1f}s ({attempt}/{max_retries})",
                        flush=True,
                    )
                    time.sleep(backoff)
                    continue
                # Non-retryable 4xx (e.g., 400, 403, 404)
                return None
            except requests.RequestException as exc:
                backoff = min(20.0, (2.0 ** attempt) + random.uniform(0.3, 1.5))
                print(
                    f"  [NET ERR] {host}: {exc} — retrying in {backoff:.1f}s ({attempt}/{max_retries})",
                    flush=True,
                )
                time.sleep(backoff)
        return None


def sync_tag_catalog(conn: sqlite3.Connection, client: RateLimitedSession) -> Dict[int, str]:
    existing = conn.execute("SELECT tag_id, tag_name FROM tag_catalog").fetchall()
    if len(existing) >= 300:
        return {r["tag_id"]: r["tag_name"] for r in existing}
    data = client.get_json("https://store.steampowered.com/tagdata/populartags/english")
    if not isinstance(data, list):
        raise RuntimeError("Failed to fetch Steam popular tags catalog.")
    conn.executemany(
        "INSERT OR REPLACE INTO tag_catalog (tag_id, tag_name) VALUES (?, ?)",
        [(int(t["tagid"]), str(t["name"])) for t in data],
    )
    conn.commit()
    print(f"[TAGS] Cached {len(data)} official Steam tags.", flush=True)
    return {int(t["tagid"]): str(t["name"]) for t in data}


def parse_search_rows(results_html: str) -> List[Dict[str, Any]]:
    soup = BeautifulSoup(results_html, "html.parser")
    rows: List[Dict[str, Any]] = []
    for a in soup.select("a.search_result_row"):
        appid_raw = a.get("data-ds-appid")
        if not appid_raw:
            continue
        # Bundles can have comma-separated appids; skip multi-app bundles
        if "," in str(appid_raw):
            continue
        try:
            appid = int(appid_raw)
        except ValueError:
            continue

        title_el = a.select_one("span.title")
        name = title_el.get_text(strip=True) if title_el else ""

        rel_el = a.select_one(".search_released")
        rel_raw = rel_el.get_text(strip=True) if rel_el else ""
        rel_iso, rel_year = db.parse_steam_date(rel_raw)

        tag_ids: List[int] = []
        raw_tags = a.get("data-ds-tagids")
        if raw_tags:
            try:
                tag_ids = [int(x) for x in json.loads(str(raw_tags))]
            except Exception:
                tag_ids = []

        # Price from data-price-final (cents in USD when cc=us)
        price_usd: Optional[float] = None
        price_div = a.select_one("[data-price-final]")
        if price_div and price_div.get("data-price-final") is not None:
            try:
                cents = int(str(price_div.get("data-price-final")))
                price_usd = round(cents / 100.0, 2)
            except ValueError:
                price_usd = None

        # Review tooltip e.g. "Overwhelmingly Positive<br>97% of the 77,901 user reviews..."
        pos_pct: Optional[int] = None
        rev_count: Optional[int] = None
        rev_span = a.select_one(".search_review_summary")
        if rev_span and rev_span.get("data-tooltip-html"):
            tip = html_lib.unescape(str(rev_span.get("data-tooltip-html")))
            m = re.search(r"(\d+)%\s+of\s+the\s+([\d,]+)\s+user\s+reviews", tip)
            if m:
                pos_pct = int(m.group(1))
                rev_count = int(m.group(2).replace(",", ""))

        rows.append(
            {
                "appid": appid,
                "name": name,
                "release_date_raw": rel_raw,
                "release_date_iso": rel_iso,
                "release_year": rel_year,
                "search_price_usd": price_usd,
                "search_tag_ids": tag_ids,
                "search_positive_pct": pos_pct,
                "search_review_count": rev_count,
            }
        )
    return rows


def upsert_discovered(
    conn: sqlite3.Connection,
    row: Dict[str, Any],
    niche_name: str,
    tag_catalog: Dict[int, str],
) -> None:
    existing = conn.execute(
        "SELECT matched_niches, search_review_count, search_positive_pct, search_price_usd "
        "FROM discovered_apps WHERE appid = ?",
        (row["appid"],),
    ).fetchone()

    tag_names = [tag_catalog.get(tid, "") for tid in row["search_tag_ids"]]
    excl_reason = db.check_tag_exclusions(
        tag_ids=row["search_tag_ids"], tag_names=tag_names, name=row["name"]
    )
    is_excl = 1 if excl_reason else 0

    if existing:
        niches = json.loads(existing["matched_niches"] or "[]")
        if niche_name not in niches:
            niches.append(niche_name)
        rev_cnt = row["search_review_count"] if row["search_review_count"] is not None else existing["search_review_count"]
        pos_pct = row["search_positive_pct"] if row["search_positive_pct"] is not None else existing["search_positive_pct"]
        price = row["search_price_usd"] if row["search_price_usd"] is not None else existing["search_price_usd"]
        conn.execute(
            """
            UPDATE discovered_apps
               SET matched_niches = ?,
                   search_review_count = COALESCE(?, search_review_count),
                   search_positive_pct = COALESCE(?, search_positive_pct),
                   search_price_usd = COALESCE(?, search_price_usd)
             WHERE appid = ?
            """,
            (json.dumps(niches), rev_cnt, pos_pct, price, row["appid"]),
        )
    else:
        conn.execute(
            """
            INSERT INTO discovered_apps (
                appid, name, release_date_raw, release_date_iso, release_year,
                search_price_usd, search_tag_ids, search_positive_pct, search_review_count,
                matched_niches, is_excluded, exclusion_reason, discovered_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                row["appid"],
                row["name"],
                row["release_date_raw"],
                row["release_date_iso"],
                row["release_year"],
                row["search_price_usd"],
                json.dumps(row["search_tag_ids"]),
                row["search_positive_pct"],
                row["search_review_count"],
                json.dumps([niche_name]),
                is_excl,
                excl_reason,
                db.utc_now_iso(),
            ),
        )


def discover_recent_titles(
    conn: sqlite3.Connection,
    client: RateLimitedSession,
    tag_catalog: Dict[int, str],
    pilot: bool = False,
) -> None:
    """Walk Steam Store Search to build an unbiased 2024–2026 release census per niche."""
    max_pages_released = 2 if pilot else 18  # 18 * 100 = 1,800 newest games per tag combo
    max_pages_reviews = 1 if pilot else 3    # Top 300 by reviews to guarantee every hit is captured
    stage = "discover_pilot" if pilot else "discover_full"

    for niche_name, combos in db.NICHE_SEARCH_CONFIG.items():
        for combo_slug, tag_str in combos:
            prog_key = f"{combo_slug}"
            done = conn.execute(
                "SELECT status FROM crawl_progress WHERE stage = ? AND key = ?",
                (stage, prog_key),
            ).fetchone()
            if done and done["status"] == "done":
                print(f"[DISCOVER] Skipping completed {niche_name} ({combo_slug})", flush=True)
                continue

            added_in_window = 0
            # Pass A: Chronological Released_DESC from Dec 2026 back to Jan 2024
            for page in range(max_pages_released):
                start = page * 100
                data = client.get_json(
                    "https://store.steampowered.com/search/results/",
                    params={
                        "query": "",
                        "start": start,
                        "count": 100,
                        "sort_by": "Released_DESC",
                        "tags": tag_str,
                        "category1": 998,
                        "cc": "us",
                        "l": "english",
                        "infinite": 1,
                    },
                )
                if not data or not data.get("results_html"):
                    break
                rows = parse_search_rows(data["results_html"])
                if not rows:
                    break

                older_count = 0
                for r in rows:
                    if db.is_in_release_window(r["release_date_iso"]):
                        upsert_discovered(conn, r, niche_name, tag_catalog)
                        added_in_window += 1
                    elif r["release_date_iso"] and r["release_date_iso"] < db.RELEASE_WINDOW_START:
                        older_count += 1

                conn.commit()
                # Stop once the page has clearly crossed past Jan 1, 2024
                if older_count >= max(10, int(len(rows) * 0.65)):
                    break
                if len(rows) < 50:
                    break

            # Pass B: Top Reviewed (Reviews_DESC) filtered to 2024–2026 so zero breakouts are missed
            for page in range(max_pages_reviews):
                start = page * 100
                data = client.get_json(
                    "https://store.steampowered.com/search/results/",
                    params={
                        "query": "",
                        "start": start,
                        "count": 100,
                        "sort_by": "Reviews_DESC",
                        "tags": tag_str,
                        "category1": 998,
                        "cc": "us",
                        "l": "english",
                        "infinite": 1,
                    },
                )
                if not data or not data.get("results_html"):
                    break
                rows = parse_search_rows(data["results_html"])
                if not rows:
                    break
                for r in rows:
                    if db.is_in_release_window(r["release_date_iso"]):
                        upsert_discovered(conn, r, niche_name, tag_catalog)
                        added_in_window += 1
                conn.commit()
                if len(rows) < 50:
                    break

            conn.execute(
                "INSERT OR REPLACE INTO crawl_progress (stage, key, status, details, updated_at) "
                "VALUES (?, ?, 'done', ?, ?)",
                (stage, prog_key, f"rows_seen_in_window={added_in_window}", db.utc_now_iso()),
            )
            conn.commit()
            print(
                f"[DISCOVER] {niche_name} / {combo_slug}: processed {added_in_window} in-window rows",
                flush=True,
            )


def select_enrichment_candidates(
    conn: sqlite3.Connection,
    max_games: int,
    pilot: bool = False,
) -> List[Tuple[int, List[str]]]:
    """Select a high-signal, balanced sample across all 7 target niches not yet enriched."""
    rows = conn.execute(
        """
        SELECT d.appid, d.matched_niches, COALESCE(d.search_review_count, 0) AS rev_cnt,
               d.search_price_usd, d.release_year
          FROM discovered_apps d
          LEFT JOIN games g ON g.appid = d.appid AND g.data_status IN ('ok', 'excluded', 'not_game')
         WHERE d.is_excluded = 0
           AND d.release_date_iso BETWEEN ? AND ?
           AND g.appid IS NULL
        """,
        (db.RELEASE_WINDOW_START, db.RELEASE_WINDOW_END),
    ).fetchall()

    already_done = conn.execute(
        "SELECT COUNT(*) AS c FROM games WHERE data_status IN ('ok', 'excluded', 'not_game')"
    ).fetchone()["c"]
    remaining_budget = max(0, max_games - already_done)
    if remaining_budget == 0:
        return []

    # Bucket candidates by first matched niche
    by_niche: Dict[str, List[sqlite3.Row]] = {n: [] for n in db.NICHE_SEARCH_CONFIG}
    for r in rows:
        niches = json.loads(r["matched_niches"] or "[]")
        primary = niches[0] if niches else "Systemic Strategy"
        by_niche.setdefault(primary, []).append(r)

    selected: Dict[int, List[str]] = {}
    niches_list = list(db.NICHE_SEARCH_CONFIG.keys())
    per_niche_quota = max(5, remaining_budget // len(niches_list))

    rng = random.Random(42)

    for niche in niches_list:
        pool = by_niche.get(niche, [])
        if not pool:
            continue
        # Separate paid/unknown-price from F2P (keep paid strongly prioritized, plus top F2P for visibility)
        paid_pool = [r for r in pool if (r["search_price_usd"] is None or r["search_price_usd"] >= 2.99)]
        paid_sorted = sorted(paid_pool, key=lambda r: (r["rev_cnt"], r["release_year"] or 0), reverse=True)

        if pilot:
            # Pilot: top 5 + 2 mid-tier per niche (~49-50 total)
            picks = paid_sorted[:5]
            mid = [r for r in paid_sorted[5:] if r["rev_cnt"] >= 10]
            if mid:
                picks.extend(rng.sample(mid, min(3, len(mid))))
        else:
            # Full: 75% top signal by reviews (guarantees every potential 10k+ hit & strong indie title)
            #       + 25% stratified sample across smaller recent releases (5..100 reviews) for realistic medians
            top_n = int(per_niche_quota * 0.78)
            picks = list(paid_sorted[:top_n])
            rest = [r for r in paid_sorted[top_n:] if r["rev_cnt"] >= 5]
            extra_n = per_niche_quota - len(picks)
            if rest and extra_n > 0:
                picks.extend(rng.sample(rest, min(extra_n, len(rest))))

        for r in picks:
            if len(selected) >= remaining_budget:
                break
            selected[r["appid"]] = json.loads(r["matched_niches"] or "[]")

    # Top up remaining budget with highest-review unpicked paid titles across all niches
    if len(selected) < remaining_budget:
        all_paid = [
            r
            for r in rows
            if r["appid"] not in selected
            and (r["search_price_usd"] is None or r["search_price_usd"] >= 2.99)
        ]
        all_paid.sort(key=lambda r: r["rev_cnt"], reverse=True)
        for r in all_paid:
            if len(selected) >= remaining_budget:
                break
            selected[r["appid"]] = json.loads(r["matched_niches"] or "[]")

    return list(selected.items())


def fetch_single_game_bundle(
    appid: int,
    client: RateLimitedSession,
) -> Tuple[Optional[Dict], Optional[Dict], Optional[int], Optional[Dict]]:
    """Fetch appdetails, IUserReviewsService summary, live CCU, and SteamSpy concurrently."""

    def _appdetails():
        d = client.get_json(
            "https://store.steampowered.com/api/appdetails",
            params={"appids": appid, "cc": "us", "l": "english"},
        )
        if isinstance(d, dict) and str(appid) in d:
            entry = d[str(appid)]
            if entry.get("success") and isinstance(entry.get("data"), dict):
                return entry["data"]
        return None

    def _review_summary():
        d = client.get_json(
            "https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/",
            params={
                "appid": appid,
                "review_type": 0,
                "language": "all",
                "purchase_type": 0,
                "num_per_page": 1,
                "filter": "all",
                "day_range": 365,
            },
        )
        if isinstance(d, dict):
            resp = d.get("response", {})
            qs = resp.get("query_summary")
            if isinstance(qs, dict) and "total_reviews" in qs:
                return qs
        return None

    def _ccu():
        d = client.get_json(
            "https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/",
            params={"appid": appid},
        )
        if isinstance(d, dict):
            resp = d.get("response", {})
            if resp.get("result") == 1:
                return int(resp.get("player_count", 0))
        return None

    def _steamspy():
        d = client.get_json(
            "https://steamspy.com/api.php",
            params={"request": "appdetails", "appid": appid},
        )
        if isinstance(d, dict) and d.get("appid"):
            return d
        return None

    # Each host has its own rate-limiter lock, so parallelizing across distinct hosts is clean & safe!
    with ThreadPoolExecutor(max_workers=4) as pool:
        f_det = pool.submit(_appdetails)
        f_rev = pool.submit(_review_summary)
        f_ccu = pool.submit(_ccu)
        f_spy = pool.submit(_steamspy)
        return f_det.result(), f_rev.result(), f_ccu.result(), f_spy.result()


def enrich_games(
    conn: sqlite3.Connection,
    client: RateLimitedSession,
    candidates: List[Tuple[int, List[str]]],
    tag_catalog: Dict[int, str],
) -> Dict[str, int]:
    stats = {"ok": 0, "excluded": 0, "not_game": 0, "failed": 0}
    total = len(candidates)
    t0 = time.monotonic()

    for idx, (appid, matched_niches) in enumerate(candidates, 1):
        disc = conn.execute(
            "SELECT * FROM discovered_apps WHERE appid = ?", (appid,)
        ).fetchone()

        det, rev_sum, ccu, spy = fetch_single_game_bundle(appid, client)
        if det is None:
            stats["failed"] += 1
            conn.execute(
                "INSERT OR REPLACE INTO games (appid, name, data_status, fetched_at) "
                "VALUES (?, ?, 'failed', ?)",
                (appid, disc["name"] if disc else "", db.utc_now_iso()),
            )
            conn.commit()
            continue

        app_type = str(det.get("type", "")).lower()
        if app_type != "game":
            stats["not_game"] += 1
            conn.execute(
                "INSERT OR REPLACE INTO games (appid, name, app_type, is_aaa_or_excluded, "
                "exclusion_reason, data_status, fetched_at) VALUES (?, ?, ?, 1, ?, 'not_game', ?)",
                (appid, det.get("name", ""), app_type, f"app_type:{app_type}", db.utc_now_iso()),
            )
            conn.commit()
            continue

        name = det.get("name") or (disc["name"] if disc else "")
        rel_obj = det.get("release_date") or {}
        rel_raw = str(rel_obj.get("date") or (disc["release_date_raw"] if disc else ""))
        rel_iso, rel_year = db.parse_steam_date(rel_raw)
        if not rel_iso and disc:
            rel_iso = disc["release_date_iso"]
            rel_year = disc["release_year"]

        is_free = 1 if det.get("is_free") else 0
        price_ov = det.get("price_overview") or {}
        if is_free:
            price_usd = 0.0
            initial_price_usd = 0.0
            discount_pct = 0
        elif price_ov:
            # Use initial (list/base) price USD for Boxleiter & price positioning!
            initial_cents = price_ov.get("initial") or price_ov.get("final") or 0
            final_cents = price_ov.get("final") or initial_cents
            initial_price_usd = round(initial_cents / 100.0, 2)
            price_usd = initial_price_usd if initial_price_usd > 0 else round(final_cents / 100.0, 2)
            discount_pct = int(price_ov.get("discount_percent") or 0)
        else:
            price_usd = disc["search_price_usd"] if disc else None
            initial_price_usd = price_usd
            discount_pct = 0

        developers = [str(x) for x in (det.get("developers") or [])]
        publishers = [str(x) for x in (det.get("publishers") or [])]
        genres = [str(g.get("description", "")) for g in (det.get("genres") or []) if g.get("description")]
        categories = [str(c.get("description", "")) for c in (det.get("categories") or []) if c.get("description")]

        # Merge Steam Store search tag IDs with SteamSpy voted tags
        search_tag_ids = json.loads(disc["search_tag_ids"] or "[]") if disc else []
        steam_tag_names = [tag_catalog[tid] for tid in search_tag_ids if tid in tag_catalog]

        spy_tags_dict: Dict[str, int] = {}
        if spy and isinstance(spy.get("tags"), dict):
            spy_tags_dict = {str(k): int(v) for k, v in spy["tags"].items()}

        if spy_tags_dict:
            sorted_spy_tags = [k for k, _ in sorted(spy_tags_dict.items(), key=lambda kv: kv[1], reverse=True)]
            all_tag_names = sorted_spy_tags + [t for t in steam_tag_names if t not in spy_tags_dict]
        else:
            all_tag_names = steam_tag_names

        top_tags = ", ".join(all_tag_names[:12])

        # Exclusions: AAA publisher, excluded tags, coming soon, out of release window, or shovelware
        excl_reasons: List[str] = []
        if rel_obj.get("coming_soon"):
            excl_reasons.append("coming_soon")
        if rel_iso and not db.is_in_release_window(rel_iso):
            excl_reasons.append(f"outside_window:{rel_iso}")
        pub_excl = db.check_publisher_exclusion(publishers, developers)
        if pub_excl:
            excl_reasons.append(pub_excl)
        tag_excl = db.check_tag_exclusions(tag_ids=search_tag_ids, tag_names=all_tag_names, name=name)
        if tag_excl:
            excl_reasons.append(tag_excl)

        langs_list, lang_count, has_cjk = db.parse_supported_languages(det.get("supported_languages"))
        visual_style = db.classify_visual_style(all_tag_names)
        primary_niche = db.assign_primary_niche(matched_niches, all_tag_names)

        # Exact review metrics (prefer Valve IUserReviewsService; fallback to SteamSpy positive+negative)
        total_reviews = None
        total_positive = None
        total_negative = None
        positive_pct = None
        review_score_desc = None

        if rev_sum and rev_sum.get("total_reviews") is not None:
            total_reviews = int(rev_sum["total_reviews"])
            total_positive = int(rev_sum.get("total_positive", 0))
            total_negative = int(rev_sum.get("total_negative", 0))
            review_score_desc = str(rev_sum.get("review_score_desc") or "")
            if total_reviews > 0:
                positive_pct = round(100.0 * total_positive / total_reviews, 2)
        elif spy and (spy.get("positive") or spy.get("negative")):
            total_positive = int(spy.get("positive", 0))
            total_negative = int(spy.get("negative", 0))
            total_reviews = total_positive + total_negative
            if total_reviews > 0:
                positive_pct = round(100.0 * total_positive / total_reviews, 2)

        # Shovelware filter: ultra-cheap (< $2.99) paid game with < 15 reviews
        if not is_free and price_usd is not None and 0 < price_usd < 2.99 and (total_reviews or 0) < 15:
            excl_reasons.append("low_price_shovelware")

        # SteamSpy supplemental fields
        spy_owners_raw = str(spy.get("owners") or "") if spy else None
        spy_owners_low, spy_owners_high = db.parse_steamspy_owners(spy_owners_raw)
        spy_ccu = int(spy["ccu"]) if (spy and spy.get("ccu") is not None) else None
        spy_med_pt = int(spy["median_forever"]) if (spy and spy.get("median_forever") is not None) else None
        spy_avg_pt = int(spy["average_forever"]) if (spy and spy.get("average_forever") is not None) else None

        # Documented Boxleiter Estimate
        mult, est_units, est_gross, est_net = db.estimate_boxleiter(
            total_reviews=total_reviews,
            price_usd=price_usd,
            release_year=rel_year,
            positive_pct=positive_pct,
            is_free=bool(is_free),
        )

        is_excl = 1 if excl_reasons else 0
        excl_str = "; ".join(excl_reasons) if excl_reasons else None
        status = "excluded" if is_excl else "ok"
        stats[status] += 1

        meta_score = None
        if isinstance(det.get("metacritic"), dict) and det["metacritic"].get("score"):
            meta_score = int(det["metacritic"]["score"])

        conn.execute(
            """
            INSERT OR REPLACE INTO games (
                appid, name, app_type, release_date_raw, release_date_iso, release_year,
                is_free, price_usd, initial_price_usd, discount_percent,
                developers, publishers, genres, categories,
                steam_tags_json, steamspy_tags_json, top_tags,
                primary_niche, matched_niches,
                supported_languages, language_count, has_cjk,
                short_description, metacritic_score, visual_style,
                total_reviews, total_positive, total_negative, positive_pct, review_score_desc,
                current_players,
                steamspy_owners_raw, steamspy_owners_low, steamspy_owners_high,
                steamspy_ccu, steamspy_median_playtime, steamspy_avg_playtime,
                boxleiter_multiplier, est_units_sold, est_gross_revenue_usd, est_net_revenue_usd,
                is_aaa_or_excluded, exclusion_reason, data_status, fetched_at
            ) VALUES (
                ?, ?, ?, ?, ?, ?,
                ?, ?, ?, ?,
                ?, ?, ?, ?,
                ?, ?, ?,
                ?, ?,
                ?, ?, ?,
                ?, ?, ?,
                ?, ?, ?, ?, ?,
                ?,
                ?, ?, ?,
                ?, ?, ?,
                ?, ?, ?, ?,
                ?, ?, ?, ?
            )
            """,
            (
                appid,
                name,
                app_type,
                rel_raw,
                rel_iso,
                rel_year,
                is_free,
                price_usd,
                initial_price_usd,
                discount_pct,
                ", ".join(developers),
                ", ".join(publishers),
                ", ".join(genres),
                ", ".join(categories),
                json.dumps(steam_tag_names),
                json.dumps(spy_tags_dict),
                top_tags,
                primary_niche,
                json.dumps(matched_niches),
                ", ".join(langs_list),
                lang_count,
                has_cjk,
                str(det.get("short_description") or "")[:600],
                meta_score,
                visual_style,
                total_reviews,
                total_positive,
                total_negative,
                positive_pct,
                review_score_desc,
                ccu,
                spy_owners_raw,
                spy_owners_low,
                spy_owners_high,
                spy_ccu,
                spy_med_pt,
                spy_avg_pt,
                mult,
                est_units,
                est_gross,
                est_net,
                is_excl,
                excl_str,
                status,
                db.utc_now_iso(),
            ),
        )
        conn.commit()

        if idx % 20 == 0 or idx == total:
            elapsed = time.monotonic() - t0
            rate = idx / max(elapsed, 0.1)
            eta = (total - idx) / max(rate, 0.01)
            print(
                f"[ENRICH] {idx}/{total} ({elapsed:.0f}s elapsed, ETA {eta:.0f}s) | "
                f"ok={stats['ok']} excl={stats['excluded']} fail={stats['failed']} | "
                f"last={name[:28]} ({total_reviews} revs, est={est_units})",
                flush=True,
            )

    return stats


def export_csvs(conn: sqlite3.Connection) -> None:
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Clean enriched indie games CSV (valid non-excluded games)
    games_path = EXPORTS_DIR / "steam_games_enriched.csv"
    cols = [
        "appid",
        "name",
        "release_date_iso",
        "release_year",
        "primary_niche",
        "matched_niches",
        "is_free",
        "price_usd",
        "developers",
        "publishers",
        "genres",
        "top_tags",
        "visual_style",
        "language_count",
        "has_cjk",
        "supported_languages",
        "total_reviews",
        "total_positive",
        "total_negative",
        "positive_pct",
        "review_score_desc",
        "current_players",
        "steamspy_owners_raw",
        "steamspy_median_playtime",
        "boxleiter_multiplier",
        "est_units_sold",
        "est_gross_revenue_usd",
        "est_net_revenue_usd",
    ]
    rows = conn.execute(
        f"""
        SELECT {", ".join(cols)}
          FROM games
         WHERE data_status = 'ok' AND is_aaa_or_excluded = 0
         ORDER BY COALESCE(est_units_sold, 0) DESC, COALESCE(total_reviews, 0) DESC
        """
    ).fetchall()
    with games_path.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(cols)
        for r in rows:
            w.writerow([r[c] for c in cols])

    # 2. Full 2024–2026 discovery census CSV (for unbiased saturation analysis)
    census_path = EXPORTS_DIR / "steam_discovery_census.csv"
    c_cols = [
        "appid",
        "name",
        "release_date_iso",
        "release_year",
        "search_price_usd",
        "search_review_count",
        "search_positive_pct",
        "matched_niches",
        "is_excluded",
        "exclusion_reason",
    ]
    c_rows = conn.execute(
        f"""
        SELECT {", ".join(c_cols)}
          FROM discovered_apps
         WHERE release_date_iso BETWEEN ? AND ?
         ORDER BY COALESCE(search_review_count, 0) DESC
        """,
        (db.RELEASE_WINDOW_START, db.RELEASE_WINDOW_END),
    ).fetchall()
    with census_path.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(c_cols)
        for r in c_rows:
            w.writerow([r[c] for c in c_cols])

    print(
        f"[EXPORT] Wrote {len(rows)} enriched games -> {games_path.name} | "
        f"{len(c_rows)} census titles -> {census_path.name}",
        flush=True,
    )


def main() -> None:
    parser = argparse.ArgumentParser(description="Collect Steam indie market data into SQLite.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--pilot", action="store_true", help="Run fast 50-game pilot test across all niches.")
    group.add_argument("--full", action="store_true", help="Run full census discovery + deep enrichment crawl.")
    parser.add_argument(
        "--max-games",
        type=int,
        default=None,
        help="Total enriched games cap (default: 50 for --pilot, 600 for --full).",
    )
    parser.add_argument("--db", type=Path, default=db.DEFAULT_DB_PATH, help="Path to SQLite DB.")
    args = parser.parse_args()

    max_games = args.max_games if args.max_games is not None else (50 if args.pilot else 600)
    conn = db.init_db(args.db)
    client = RateLimitedSession()

    print(
        f"=== Steam Market Data Collector ({'PILOT' if args.pilot else 'FULL'}, cap={max_games}) ===",
        flush=True,
    )
    tag_catalog = sync_tag_catalog(conn, client)
    discover_recent_titles(conn, client, tag_catalog, pilot=args.pilot)

    disc_total = conn.execute(
        "SELECT COUNT(*) AS c FROM discovered_apps WHERE is_excluded = 0 AND release_date_iso BETWEEN ? AND ?",
        (db.RELEASE_WINDOW_START, db.RELEASE_WINDOW_END),
    ).fetchone()["c"]
    print(f"[DISCOVER] Total unique non-excluded 2024–2026 titles in census: {disc_total}", flush=True)

    candidates = select_enrichment_candidates(conn, max_games=max_games, pilot=args.pilot)
    print(f"[ENRICH] Selected {len(candidates)} titles to enrich.", flush=True)
    if candidates:
        stats = enrich_games(conn, client, candidates, tag_catalog)
        print(f"[ENRICH] Finished batch: {stats}", flush=True)

    export_csvs(conn)
    conn.close()


if __name__ == "__main__":
    main()
