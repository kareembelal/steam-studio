#!/usr/bin/env python3
"""SH-07: Anti-Claude-Speak copy & tooltip conciseness linter with domain allowlist."""

from __future__ import annotations

import argparse
import csv
import json
import re
import sys
import tempfile
from pathlib import Path

BANNED_CLICHES: tuple[str, ...] = (
    "delve",
    "tapestry",
    "testament",
    "as it really looks",
    "a natural city",
    "works town",
    "beacon of hope",
    "symphony of",
    "embark on a journey",
    "ever-evolving",
    "seamlessly",
    "meticulously",
    "intricate dance",
    "dive into",
    "unleash the power",
    "vibrant world",
)

SHORT_UI_SUFFIXES: tuple[str, ...] = ("_BTN", "_BUTTON", "_TOOLTIP", "_TIP", "_LABEL")
TELEX_MARKERS: tuple[str, ...] = ("_TELEX", "TELEX_")
MAX_UI_WORDS: int = 18
MAX_TELEX_WORDS: int = 32


def load_allowlist(path: Path | None) -> tuple[set[str], set[str]]:
    if path is None or not path.is_file():
        return set(), set()
    data = json.loads(path.read_text(encoding="utf-8"))
    allowed_terms = {str(t).lower().strip() for t in data.get("allowed_terms", [])}
    exempt_keys = {str(k).strip() for k in data.get("exempt_keys", [])}
    return allowed_terms, exempt_keys


def count_words(text: str) -> int:
    return len(re.findall(r"[A-Za-z0-9'#\-]+", text))


def audit_copy(project_dir: Path, allowlist_path: Path | None = None) -> list[str]:
    errors: list[str] = []
    csv_path = project_dir / "assets" / "i18n" / "strings.csv"
    if not csv_path.is_file():
        return [f"Missing localization table: {csv_path}"]

    if allowlist_path is None:
        default_allow = project_dir / "assets" / "i18n" / "copy_allowlist.json"
        if default_allow.is_file():
            allowlist_path = default_allow
    allowed_terms, exempt_keys = load_allowlist(allowlist_path)

    with csv_path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames or "keys" not in reader.fieldnames or "en" not in reader.fieldnames:
            return [f"{csv_path}: header must include 'keys' and 'en'"]
        for line_no, row in enumerate(reader, start=2):
            key = (row.get("keys") or "").strip()
            en_text = (row.get("en") or "").strip()
            if not key or not en_text or key in exempt_keys:
                continue

            low = en_text.lower()
            for phrase in BANNED_CLICHES:
                if phrase in allowed_terms:
                    continue
                if re.search(r"\b" + re.escape(phrase) + r"\b", low):
                    errors.append(
                        f"{csv_path}:{line_no}: key '{key}' contains banned LLM cliché '{phrase}'"
                    )

            wc = count_words(en_text)
            upper_key = key.upper()
            if any(upper_key.endswith(s) or s in upper_key for s in SHORT_UI_SUFFIXES):
                if wc > MAX_UI_WORDS:
                    errors.append(
                        f"{csv_path}:{line_no}: key '{key}' UI/tooltip has {wc} words "
                        f"(limit <= {MAX_UI_WORDS})"
                    )
            if any(m in upper_key for m in TELEX_MARKERS):
                if wc > MAX_TELEX_WORDS:
                    errors.append(
                        f"{csv_path}:{line_no}: key '{key}' telex slip has {wc} words "
                        f"(limit <= {MAX_TELEX_WORDS})"
                    )

    return errors


def run_self_test() -> int:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        i18n = root / "assets" / "i18n"
        i18n.mkdir(parents=True)
        csv_path = i18n / "strings.csv"
        allow_path = i18n / "copy_allowlist.json"

        # 1. Clean terse copy + allowlisted domain term passes
        csv_path.write_text(
            "keys,en\n"
            'BW_STILL_TOOLTIP,"4 Sea Brine -> 2 Fresh Water + 2 Heavy Brine (180t)."\n'
            'RD_TELEX_01,"10:45 SATO checked out Hex Driver #W3. B-4 manual throw holds 15m auto-reclose."\n',
            encoding="utf-8",
        )
        allow_path.write_text(
            json.dumps({"allowed_terms": ["bittern", "reclose"], "exempt_keys": []}),
            encoding="utf-8",
        )
        if audit_copy(root, allow_path):
            print("[check_copy self-test] FAIL: rejected valid terse copy", file=sys.stderr)
            return 1

        # 2. Banned cliché caught with exact line & key
        csv_path.write_text(
            "keys,en\n"
            'BAD_LORE,"Delve into a rich tapestry of industry as it really looks."\n',
            encoding="utf-8",
        )
        errs = audit_copy(root, allow_path)
        if not any("BAD_LORE" in e and "delve" in e for e in errs):
            print(f"[check_copy self-test] FAIL: missed cliché: {errs}", file=sys.stderr)
            return 1

        # 3. Over-long tooltip (>18 words) caught unless exempted in allowlist
        csv_path.write_text(
            "keys,en\n"
            'LONG_TOOLTIP,"This button tooltip rambles on far too long with twenty extra words '
            'that clutter the player interface unnecessarily on screen."\n',
            encoding="utf-8",
        )
        errs_len = audit_copy(root, allow_path)
        if not any("LONG_TOOLTIP" in e and "limit <= 18" in e for e in errs_len):
            print(f"[check_copy self-test] FAIL: missed >18w tooltip: {errs_len}", file=sys.stderr)
            return 1

        allow_path.write_text(
            json.dumps({"allowed_terms": [], "exempt_keys": ["LONG_TOOLTIP"]}),
            encoding="utf-8",
        )
        if audit_copy(root, allow_path):
            print("[check_copy self-test] FAIL: did not honor exempt_keys", file=sys.stderr)
            return 1

    print("[check_copy] self-test PASSED (cliché, >18w tooltip, and allowlist verified).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Anti-Claude-Speak copy & conciseness linter.")
    parser.add_argument("project_dir", nargs="?", help="Path to Godot prototype directory")
    parser.add_argument("--allowlist", type=Path, default=None, help="Path to copy_allowlist.json")
    parser.add_argument("--self-test", action="store_true", help="Run internal self-test suite")
    args = parser.parse_args()

    if args.self_test:
        return run_self_test()
    if not args.project_dir:
        parser.error("Provide <project_dir> or --self-test")

    errors = audit_copy(Path(args.project_dir), args.allowlist)
    if errors:
        for err in errors:
            print(f"[check_copy] ERROR: {err}", file=sys.stderr)
        return 1
    print(f"[check_copy] PASS: {args.project_dir} (zero Claudespeak, concise tooltips OK)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
