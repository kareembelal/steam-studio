"""SQLite schema, Steam niche taxonomy, exclusion filters, and Boxleiter estimator.

All estimated metrics (units sold, gross/net revenue) are prefixed with `est_`
so they remain strictly separated from exact Steam API metrics.
"""

from __future__ import annotations

import json
import re
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Set, Tuple

DEFAULT_DB_PATH = Path(__file__).resolve().parent.parent / "data" / "steam_market.db"

# Target release window: last 36 months relative to Dec 25, 2026 (2024-01-01 to 2026-12-25)
RELEASE_WINDOW_START = "2024-01-01"
RELEASE_WINDOW_END = "2026-12-25"

# Primary niche queries against Steam Store Search (always combined with Indie=492 & Games category1=998)
NICHE_SEARCH_CONFIG: Dict[str, List[Tuple[str, str]]] = {
    "Tactical Roguelike/Roguelite": [
        ("tactical_roguelite", "492,1708,3959"),
        ("tactical_roguelike", "492,1708,1716"),
        ("traditional_roguelike", "492,454187"),
    ],
    "Deckbuilder": [
        ("roguelike_deckbuilder", "492,1091588"),
        ("deckbuilding", "492,32322"),
    ],
    "Automation / Factory": [
        ("automation", "492,255534"),
    ],
    "Colony Sim / City Builder": [
        ("colony_sim", "492,220585"),
        ("city_builder", "492,4328"),
    ],
    "Deduction / Mystery": [
        ("mystery_investigation", "492,5716,8369"),
        ("detective", "492,5613"),
    ],
    "Systemic Strategy": [
        ("resource_mgmt_strategy", "492,8945,9"),
        ("turn_based_strategy", "492,1741"),
    ],
    "Turn-Based Tactics": [
        ("turn_based_tactics", "492,14139"),
        ("tactical_rpg", "492,21725"),
    ],
}

# Steam Tag IDs to exclude (brain-rot, clickers, idlers, NSFW, casual slop, non-games)
EXCLUDED_TAG_IDS: Set[int] = {
    615955,  # Idler
    379975,  # Clicker
    9130,    # Hentai
    12095,   # Sexual Content
    6650,    # Nudity
    9551,    # Dating Sim
    1738,    # Hidden Object
    1665,    # Match 3
    13070,   # Solitaire
    10437,   # Trivia
    8013,    # Software
    87,      # Utilities
    1445,    # Software Training
}

# Lowercase tag-name exclusions checked against SteamSpy user tags
EXCLUDED_TAG_NAMES: Set[str] = {
    "idler",
    "clicker",
    "incremental",
    "hentai",
    "nsfw",
    "sexual content",
    "nudity",
    "adult only",
    "dating sim",
    "hidden object",
    "match 3",
    "solitaire",
    "trivia",
    "software",
    "utilities",
    "video production",
    "design & illustration",
    "web publishing",
    "education",
    "accounting",
    "benchmark",
    "typing",
    "mahjong",
    "jigsaw",
}

# Major AAA / large corporate publishers (case-insensitive substring match)
AAA_PUBLISHER_KEYWORDS: Tuple[str, ...] = (
    "electronic arts",
    "ubisoft",
    "activision",
    "blizzard",
    "bethesda",
    "2k",
    "take-two",
    "sony interactive",
    "playstation publishing",
    "xbox game studios",
    "microsoft",
    "square enix",
    "bandai namco",
    "capcom",
    "sega",
    "konami",
    "paradox interactive",
    "warner bros",
    "valve",
    "nintendo",
    "epic games",
    "riot games",
    "rockstar games",
    "cd projekt",
    "nexon",
    "netease",
    "tencent",
    "krafton",
    "koei tecmo",
    "atlus",
    "fromsoftware",
    "thq nordic",
    "deep silver",
    "focus entertainment",
    "frontier developments",
    "amplitude studios",
    "firaxis",
    "gearbox publishing",
    "wizards of the coast",
    "devolver",  # Wait: keep Devolver? Devolver is AA/indie publisher! Do NOT exclude indie publishers!
)
# Refine: keep indie-boutique publishers (Devolver, Hooded Horse, Raw Fury, Coffee Stain, Playstack, Klei, Chucklefish, etc.)
AAA_PUBLISHER_KEYWORDS = tuple(k for k in AAA_PUBLISHER_KEYWORDS if k != "devolver")

# Visual style classification tag sets
VISUAL_2D_TAGS = {"2d", "pixel graphics", "hand-drawn", "2d platformer", "cartoon", "cartoony", "minimalist", "top-down", "text-based"}
VISUAL_ISO_TAGS = {"isometric", "2.5d"}
VISUAL_3D_TAGS = {"3d", "first-person", "third person", "realistic", "voxel", "low-poly", "low poly"}

CJK_LANGUAGES = {"simplified chinese", "traditional chinese", "japanese", "korean"}


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def get_connection(db_path: Path = DEFAULT_DB_PATH) -> sqlite3.Connection:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(db_path), timeout=30)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA synchronous=NORMAL;")
    return conn


def init_db(db_path: Path = DEFAULT_DB_PATH) -> sqlite3.Connection:
    conn = get_connection(db_path)
    conn.executescript(
        """
        CREATE TABLE IF NOT EXISTS tag_catalog (
            tag_id INTEGER PRIMARY KEY,
            tag_name TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS discovered_apps (
            appid INTEGER PRIMARY KEY,
            name TEXT,
            release_date_raw TEXT,
            release_date_iso TEXT,
            release_year INTEGER,
            search_price_usd REAL,
            search_tag_ids TEXT,
            search_positive_pct INTEGER,
            search_review_count INTEGER,
            matched_niches TEXT,
            is_excluded INTEGER DEFAULT 0,
            exclusion_reason TEXT,
            discovered_at TEXT
        );

        CREATE TABLE IF NOT EXISTS games (
            appid INTEGER PRIMARY KEY,
            name TEXT,
            app_type TEXT,
            release_date_raw TEXT,
            release_date_iso TEXT,
            release_year INTEGER,
            is_free INTEGER DEFAULT 0,
            price_usd REAL,
            initial_price_usd REAL,
            discount_percent INTEGER,
            developers TEXT,
            publishers TEXT,
            genres TEXT,
            categories TEXT,
            steam_tags_json TEXT,
            steamspy_tags_json TEXT,
            top_tags TEXT,
            primary_niche TEXT,
            matched_niches TEXT,
            supported_languages TEXT,
            language_count INTEGER,
            has_cjk INTEGER DEFAULT 0,
            short_description TEXT,
            metacritic_score INTEGER,
            visual_style TEXT,
            total_reviews INTEGER,
            total_positive INTEGER,
            total_negative INTEGER,
            positive_pct REAL,
            review_score_desc TEXT,
            current_players INTEGER,
            steamspy_owners_raw TEXT,
            steamspy_owners_low INTEGER,
            steamspy_owners_high INTEGER,
            steamspy_ccu INTEGER,
            steamspy_median_playtime INTEGER,
            steamspy_avg_playtime INTEGER,
            boxleiter_multiplier REAL,
            est_units_sold INTEGER,
            est_gross_revenue_usd REAL,
            est_net_revenue_usd REAL,
            is_aaa_or_excluded INTEGER DEFAULT 0,
            exclusion_reason TEXT,
            data_status TEXT,
            fetched_at TEXT
        );

        CREATE TABLE IF NOT EXISTS reviews (
            recommendation_id TEXT PRIMARY KEY,
            appid INTEGER NOT NULL,
            game_name TEXT,
            primary_niche TEXT,
            review_type TEXT,
            voted_up INTEGER,
            review_text TEXT,
            language TEXT,
            votes_up INTEGER,
            votes_funny INTEGER,
            weighted_vote_score REAL,
            playtime_forever_hrs REAL,
            playtime_at_review_hrs REAL,
            timestamp_created INTEGER,
            written_during_early_access INTEGER,
            refunded INTEGER,
            primarily_steam_deck INTEGER,
            fetched_at TEXT
        );

        CREATE TABLE IF NOT EXISTS crawl_progress (
            stage TEXT NOT NULL,
            key TEXT NOT NULL,
            status TEXT NOT NULL,
            details TEXT,
            updated_at TEXT,
            PRIMARY KEY (stage, key)
        );

        CREATE INDEX IF NOT EXISTS idx_discovered_year ON discovered_apps(release_year, is_excluded);
        CREATE INDEX IF NOT EXISTS idx_games_niche ON games(primary_niche, is_aaa_or_excluded);
        CREATE INDEX IF NOT EXISTS idx_games_units ON games(est_units_sold);
        CREATE INDEX IF NOT EXISTS idx_reviews_appid ON reviews(appid, voted_up);
        """
    )
    conn.commit()
    return conn


def parse_steam_date(raw: Optional[str]) -> Tuple[Optional[str], Optional[int]]:
    """Parse Steam release date strings like '23 Jan, 2025' or 'Jan 23, 2025' -> ('2025-01-23', 2025)."""
    if not raw:
        return None, None
    s = raw.strip()
    if not s or any(tok in s.lower() for tok in ("coming soon", "to be announced", "tba", "tbd")):
        return None, None
    # Strip trailing notes or weird whitespace
    s = re.sub(r"\s+", " ", s)
    formats = (
        "%d %b, %Y",
        "%b %d, %Y",
        "%d %B, %Y",
        "%B %d, %Y",
        "%b %Y",
        "%B %Y",
        "%Y-%m-%d",
        "%d %b %Y",
        "%b %d %Y",
    )
    for fmt in formats:
        try:
            dt = datetime.strptime(s, fmt)
            return dt.strftime("%Y-%m-%d"), dt.year
        except ValueError:
            continue
    # Fallback: quarter or year-only strings like "Q1 2025" or "2025"
    m_year = re.search(r"\b(20\d{2})\b", s)
    if m_year and not re.search(r"Q[1-4]", s, re.I):
        yr = int(m_year.group(1))
        return f"{yr}-06-15", yr
    return None, None


def is_in_release_window(date_iso: Optional[str]) -> bool:
    if not date_iso:
        return False
    return RELEASE_WINDOW_START <= date_iso <= RELEASE_WINDOW_END


def check_tag_exclusions(
    tag_ids: Optional[Iterable[int]] = None,
    tag_names: Optional[Iterable[str]] = None,
    name: Optional[str] = None,
    top_n_tags: int = 8,
) -> Optional[str]:
    """Return an exclusion reason if game matches clicker/idler/NSFW/slop criteria, else None.

    Only inspects the top_n_tags highest-voted tags to avoid false positives from minor joke tags.
    """
    if tag_ids:
        hit_ids = set(list(tag_ids)[:top_n_tags]) & EXCLUDED_TAG_IDS
        if hit_ids:
            return f"excluded_tag_id:{sorted(hit_ids)}"
    if tag_names:
        lower_names = {t.strip().lower() for t in list(tag_names)[:top_n_tags] if t}
        hit_names = lower_names & EXCLUDED_TAG_NAMES
        if hit_names:
            return f"excluded_tag_name:{sorted(hit_names)}"
    if name:
        low = name.lower()
        for bad in ("hentai", "waifu", "sex with", "banana clicker", "idle clicker"):
            if bad in low:
                return f"excluded_title:{bad}"
    return None


def check_publisher_exclusion(publishers: Iterable[str], developers: Iterable[str]) -> Optional[str]:
    joined = " | ".join(list(publishers) + list(developers)).lower()
    for kw in AAA_PUBLISHER_KEYWORDS:
        if kw in joined:
            return f"aaa_publisher:{kw}"
    return None


def classify_visual_style(tag_names: Iterable[str]) -> str:
    low = {t.strip().lower() for t in list(tag_names)[:15] if t}
    has_iso = bool(low & VISUAL_ISO_TAGS)
    has_2d = bool(low & VISUAL_2D_TAGS)
    has_3d = bool(low & VISUAL_3D_TAGS)
    if has_iso and not (has_3d and not has_2d):
        return "Isometric / 2.5D"
    if has_2d and not has_3d:
        return "2D / Pixel / Stylized"
    if has_2d and has_3d:
        return "Stylized 2.5D / Hybrid"
    if has_3d:
        return "3D"
    return "Unspecified / Stylized"


def parse_supported_languages(raw_html: Optional[str]) -> Tuple[List[str], int, int]:
    """Strip HTML from Steam's supported_languages field -> (languages_list, count, has_cjk)."""
    if not raw_html:
        return [], 0, 0
    # Cut off Steam's footnote "<br><strong>*</strong>languages with full audio support"
    cleaned = re.split(r"<br\s*/?>", raw_html, maxsplit=1, flags=re.I)[0]
    cleaned = re.sub(r"<[^>]+>", "", cleaned)
    cleaned = cleaned.replace("*", "")
    langs = [x.strip() for x in cleaned.split(",") if x.strip()]
    has_cjk = 1 if any(l.lower() in CJK_LANGUAGES for l in langs) else 0
    return langs, len(langs), has_cjk


def parse_steamspy_owners(raw: Optional[str]) -> Tuple[Optional[int], Optional[int]]:
    """Parse SteamSpy owners string like '20,000 .. 50,000' -> (20000, 50000)."""
    if not raw or ".." not in raw:
        return None, None
    parts = raw.split("..")
    try:
        low = int(re.sub(r"[^\d]", "", parts[0]))
        high = int(re.sub(r"[^\d]", "", parts[1]))
        return low, high
    except ValueError:
        return None, None


def estimate_boxleiter(
    total_reviews: Optional[int],
    price_usd: Optional[float],
    release_year: Optional[int],
    positive_pct: Optional[float],
    is_free: bool = False,
) -> Tuple[Optional[float], Optional[int], Optional[float], Optional[float]]:
    """Documented Boxleiter-style estimator calibrated for 2024–2026 Steam indie titles.

    Methodology (transparently flagged as ESTIMATE vs. exact Steam metrics):
    - Year baseline multiplier (reviews-to-units):
        2026 -> 30.0 (recent launches have higher early-adopter review propensity)
        2025 -> 32.0
        2024 -> 35.0 (older catalog titles accumulate quieter seasonal-sale buyers)
        Other -> 33.0
    - Price-tier adjustment factor:
        < $5.00         -> 1.15x
        $5.00 - $9.99   -> 1.05x
        $10.00 - $19.99 -> 1.00x (core indie baseline)
        $20.00 - $29.99 -> 0.92x
        >= $30.00       -> 0.85x
    - High-enthusiasm conservative adjustment:
        positive_pct >= 90% -> 0.95x (passionate players review slightly more frequently)
    - Gross revenue realization factor:
        0.72 * list_price (accounts for regional pricing, launch/seasonal discounts, refunds;
        still gross before Steam's 30% platform cut).
    - Net revenue (illustrative post-Steam 30% cut, pre-tax/publisher):
        0.70 * est_gross_revenue_usd.

    Returns: (multiplier, est_units_sold, est_gross_revenue_usd, est_net_revenue_usd)
    """
    if total_reviews is None or total_reviews < 0:
        return None, None, None, None

    year_base_map = {2026: 30.0, 2025: 32.0, 2024: 35.0}
    year_base = year_base_map.get(release_year or 2025, 33.0)

    if is_free or price_usd is None or price_usd <= 0:
        # For F2P titles, review-to-player multiplier is higher (~50x), revenue cannot be estimated from box price.
        mult = round(year_base * 1.5, 2)
        est_players = int(round(total_reviews * mult))
        return mult, est_players, None, None

    if price_usd < 5.0:
        price_factor = 1.15
    elif price_usd < 10.0:
        price_factor = 1.05
    elif price_usd < 20.0:
        price_factor = 1.00
    elif price_usd < 30.0:
        price_factor = 0.92
    else:
        price_factor = 0.85

    sentiment_factor = 0.95 if (positive_pct is not None and positive_pct >= 90.0) else 1.00
    multiplier = round(year_base * price_factor * sentiment_factor, 2)

    est_units = int(round(total_reviews * multiplier))
    est_gross_rev = round(est_units * price_usd * 0.72, 2)
    est_net_rev = round(est_gross_rev * 0.70, 2)
    return multiplier, est_units, est_gross_rev, est_net_rev


def assign_primary_niche(matched_niches: List[str], tag_names: Iterable[str]) -> str:
    """Assign primary niche using highest-ranked tags first (ordered by SteamSpy vote weight)."""
    ordered = [t.strip().lower() for t in tag_names if t]
    # Walk tags in rank order (most voted first!) to find the game's core genre identity
    tag_to_niche = {
        "roguelike deckbuilder": "Deckbuilder",
        "deckbuilding": "Deckbuilder",
        "card battler": "Deckbuilder",
        "automation": "Automation / Factory",
        "colony sim": "Colony Sim / City Builder",
        "city builder": "Colony Sim / City Builder",
        "detective": "Deduction / Mystery",
        "investigation": "Deduction / Mystery",
        "social deduction": "Deduction / Mystery",
        "traditional roguelike": "Tactical Roguelike/Roguelite",
        "turn-based tactics": "Turn-Based Tactics",
        "tactical rpg": "Turn-Based Tactics",
    }
    for tag in ordered[:10]:
        if tag in tag_to_niche:
            return tag_to_niche[tag]

    low_top10 = set(ordered[:10])
    if "mystery" in low_top10 and ("puzzle" in low_top10 or "point & click" in low_top10 or "story rich" in low_top10):
        return "Deduction / Mystery"
    if "tactical" in low_top10 and ("roguelike" in low_top10 or "roguelite" in low_top10):
        return "Tactical Roguelike/Roguelite"
    if "resource management" in low_top10 or "turn-based strategy" in low_top10:
        return "Systemic Strategy"

    if matched_niches:
        priority = [
            "Deckbuilder",
            "Automation / Factory",
            "Colony Sim / City Builder",
            "Deduction / Mystery",
            "Tactical Roguelike/Roguelite",
            "Turn-Based Tactics",
            "Systemic Strategy",
        ]
        for p in priority:
            if p in matched_niches:
                return p
        return matched_niches[0]
    return "Systemic Strategy"
