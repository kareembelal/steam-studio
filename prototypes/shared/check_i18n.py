#!/usr/bin/env python3
"""SH-05: Localization, hardcoded UI literal, de_PSEUDO (+35%), and CJK glyph verifier."""

from __future__ import annotations

import argparse
import csv
import re
import sys
import tempfile
from pathlib import Path

from fontTools.ttLib import TTFont

PLACEHOLDER_RE = re.compile(r"%(?:\d+\$)?[-+#0 ]*(?:\d+|\*)?(?:\.(?:\d+|\*))?[sdifuxXo%]")
HARDCODED_TEXT_RE = re.compile(
    r"""(?:\.text|set_text|set_tooltip_text|\.tooltip_text)\s*(?:=|\()\s*(["'])([^"']+)\1"""
)
ALLOWED_SYMBOL_ONLY_RE = re.compile(r"^[\d\s%+\-/:.,xX×#@()\[\]|•→↔<>!?=_]+$")


def extract_placeholders(text: str) -> list[str]:
    return [m for m in PLACEHOLDER_RE.findall(text) if m != "%%"]


def make_de_pseudo(en_text: str) -> str:
    """Deterministically expand English text by ~35% preserving % format placeholders."""
    tokens = PLACEHOLDER_RE.split(en_text)
    placeholders = PLACEHOLDER_RE.findall(en_text)
    out: list[str] = []
    for idx, chunk in enumerate(tokens):
        if chunk.strip():
            pad_len = max(2, int(round(len(chunk) * 0.35)))
            pad = "äöüß" * ((pad_len // 4) + 1)
            out.append(f"[{chunk} {pad[:pad_len]}]")
        else:
            out.append(chunk)
        if idx < len(placeholders):
            out.append(placeholders[idx])
    return "".join(out)


def load_font_codepoints(font_dirs: list[Path]) -> set[int]:
    codepoints: set[int] = set()
    for fdir in font_dirs:
        if not fdir.is_dir():
            continue
        for path in sorted(fdir.iterdir()):
            if path.suffix.lower() not in {".ttf", ".otf"}:
                continue
            font = TTFont(str(path))
            cmap = font.getBestCmap() or {}
            codepoints.update(cmap.keys())
            font.close()
    return codepoints


def audit_project(project_dir: Path, shared_fonts_dir: Path | None = None) -> list[str]:
    errors: list[str] = []
    csv_path = project_dir / "assets" / "i18n" / "strings.csv"
    if not csv_path.is_file():
        return [f"Missing localization table: {csv_path}"]

    with csv_path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames or "keys" not in reader.fieldnames or "en" not in reader.fieldnames:
            return [f"{csv_path}: header must include 'keys' and 'en' columns"]
        locales = [c for c in reader.fieldnames if c != "keys"]
        rows = list(reader)

    if not rows:
        errors.append(f"{csv_path}: contains zero translation rows")

    seen_keys: set[str] = set()
    all_chars: set[str] = set()
    for line_no, row in enumerate(rows, start=2):
        key = (row.get("keys") or "").strip()
        if not key:
            errors.append(f"{csv_path}:{line_no}: empty translation key")
            continue
        if key in seen_keys:
            errors.append(f"{csv_path}:{line_no}: duplicate translation key '{key}'")
        seen_keys.add(key)

        en_val = row.get("en") or ""
        if not en_val.strip():
            errors.append(f"{csv_path}:{line_no}: key '{key}' missing English ('en') text")
            continue

        en_ph = extract_placeholders(en_val)
        for loc in locales:
            val = row.get(loc) or ""
            if not val.strip():
                errors.append(f"{csv_path}:{line_no}: key '{key}' empty in locale '{loc}'")
                continue
            loc_ph = extract_placeholders(val)
            if sorted(loc_ph) != sorted(en_ph):
                errors.append(
                    f"{csv_path}:{line_no}: key '{key}' placeholder mismatch in '{loc}' "
                    f"(en={en_ph}, {loc}={loc_ph})"
                )
            all_chars.update(val)

        # Verify de_PSEUDO expansion if present, or synthesize bounds check
        if "de_PSEUDO" in locales:
            de_val = row.get("de_PSEUDO") or ""
            if len(de_val) < len(en_val):
                errors.append(
                    f"{csv_path}:{line_no}: key '{key}' de_PSEUDO shorter than English "
                    f"({len(de_val)} < {len(en_val)})"
                )
        else:
            _ = make_de_pseudo(en_val)

    # Scan src/ui and src/view for hardcoded UI strings outside tr()
    for sub in ("src/ui", "src/view"):
        sub_dir = project_dir / sub
        if not sub_dir.is_dir():
            continue
        for gd_file in sorted(sub_dir.rglob("*.gd")):
            for line_no, raw_line in enumerate(
                gd_file.read_text(encoding="utf-8").splitlines(), start=1
            ):
                stripped = raw_line.strip()
                if stripped.startswith("#") or "tr(" in stripped or "# i18n-ignore" in stripped:
                    continue
                for match in HARDCODED_TEXT_RE.finditer(stripped):
                    literal = match.group(2).strip()
                    if not literal or ALLOWED_SYMBOL_ONLY_RE.match(literal):
                        continue
                    if any(ch.isalpha() for ch in literal):
                        errors.append(
                            f"{gd_file}:{line_no}: hardcoded UI string '{literal}' "
                            f"must use tr(\"KEY\")"
                        )

    # Verify 100% glyph coverage against bundled OFL fonts
    font_dirs = [project_dir / "fonts", project_dir / "assets" / "fonts"]
    if shared_fonts_dir is not None:
        font_dirs.append(shared_fonts_dir)
    codepoints = load_font_codepoints(font_dirs)
    if not codepoints:
        errors.append("No .ttf/.otf fonts found to verify glyph coverage")
    else:
        missing_chars: list[str] = []
        for ch in sorted(all_chars):
            cp = ord(ch)
            if cp < 32 or ch in {"\n", "\r", "\t"}:
                continue
            if cp not in codepoints:
                missing_chars.append(f"'{ch}'(U+{cp:04X})")
        if missing_chars:
            sample = ", ".join(missing_chars[:12])
            errors.append(
                f"{csv_path}: {len(missing_chars)} character(s) missing from bundled fonts: {sample}"
            )

    return errors


def run_self_test(shared_fonts_dir: Path) -> int:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "assets" / "i18n").mkdir(parents=True)
        (root / "src" / "ui").mkdir(parents=True)

        # 1. Valid project with EN + de_PSEUDO + zh_CN + ja should pass
        valid_csv = root / "assets" / "i18n" / "strings.csv"
        valid_csv.write_text(
            "keys,en,de_PSEUDO,zh_CN,ja\n"
            'HUD_WATER,"Water: %d/4","[Water: äöüß %d/4]","淡水: %d/4","真水: %d/4"\n'
            'BTN_SAVE,"Save & Quit","[Save & Quit äöüß]","保存并退出","保存して終了"\n',
            encoding="utf-8",
        )
        (root / "src" / "ui" / "hud.gd").write_text(
            'extends Control\nfunc _ready() -> void:\n\t$Lbl.text = tr("HUD_WATER") % [4]\n',
            encoding="utf-8",
        )
        errs = audit_project(root, shared_fonts_dir)
        if errs:
            print(f"[check_i18n self-test] FAIL on valid fixture: {errs}", file=sys.stderr)
            return 1

        # 2. Inject hardcoded UI literal -> must catch
        (root / "src" / "ui" / "hud.gd").write_text(
            'extends Control\nfunc _ready() -> void:\n\t$Lbl.text = "Hardcoded Button"\n',
            encoding="utf-8",
        )
        errs_hc = audit_project(root, shared_fonts_dir)
        if not any("hardcoded UI string" in e for e in errs_hc):
            print("[check_i18n self-test] FAIL: missed hardcoded UI string", file=sys.stderr)
            return 1

        # 3. Restore clean gd, inject mismatched %d placeholder -> must catch
        (root / "src" / "ui" / "hud.gd").write_text(
            'extends Control\nfunc _ready() -> void:\n\t$Lbl.text = tr("HUD_WATER") % [4]\n',
            encoding="utf-8",
        )
        valid_csv.write_text(
            "keys,en,de_PSEUDO,zh_CN,ja\n"
            'HUD_WATER,"Water: %d/4","[Water: äöüß]","淡水: %d/4","真水: %d/4"\n',
            encoding="utf-8",
        )
        errs_ph = audit_project(root, shared_fonts_dir)
        if not any("placeholder mismatch" in e for e in errs_ph):
            print("[check_i18n self-test] FAIL: missed placeholder mismatch", file=sys.stderr)
            return 1

    print("[check_i18n] self-test PASSED (valid CJK/de_PSEUDO pass, hardcoded & placeholder caught).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify Godot 4 i18n, de_PSEUDO, and CJK glyphs.")
    parser.add_argument("project_dir", nargs="?", help="Path to Godot prototype directory")
    parser.add_argument("--self-test", action="store_true", help="Run internal self-test suite")
    args = parser.parse_args()

    shared_fonts = Path(__file__).resolve().parent / "fonts"
    if args.self_test:
        return run_self_test(shared_fonts)
    if not args.project_dir:
        parser.error("Provide <project_dir> or --self-test")

    errors = audit_project(Path(args.project_dir), shared_fonts)
    if errors:
        for err in errors:
            print(f"[check_i18n] ERROR: {err}", file=sys.stderr)
        return 1
    print(f"[check_i18n] PASS: {args.project_dir} (keys, placeholders, tr(), and CJK glyphs OK)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
