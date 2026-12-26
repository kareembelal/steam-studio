#!/usr/bin/env python3
"""Synchronize prototypes/shared/ core GDScript & font files into each self-contained prototype."""

from __future__ import annotations

import argparse
import hashlib
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
SHARED_DIR = REPO_ROOT / "prototypes" / "shared"
PROTOTYPES = ("brineworks", "redline_docket", "lantern_charter")

SHARED_GD_FILES = (
    "sim_interface.gd",
    "test_runner_base.gd",
    "save_manager.gd",
    "app_settings.gd",
    "telemetry_logger.gd",
    "i18n_font_manager.gd",
)

SHARED_FONT_FILES = (
    "LiberationSans-Regular.ttf",
    "LiberationMono-Regular.ttf",
    "NotoSansCJK-Subset.otf",
    "studio_font_chain.tres",
    "mono_font_chain.tres",
    "OFL_LICENSE.txt",
)


def file_sha256(path: Path) -> str:
    h = hashlib.sha256()
    h.update(path.read_bytes())
    return h.hexdigest()


def sync_prototype(proto_name: str, check_only: bool) -> list[str]:
    proto_dir = REPO_ROOT / "prototypes" / proto_name
    if not (proto_dir / "project.godot").is_file():
        return []

    drifts: list[str] = []
    # 1. Sync core GDScript files into prototypes/<proto>/src/shared/
    dst_gd_dir = proto_dir / "src" / "shared"
    for fname in SHARED_GD_FILES:
        src = SHARED_DIR / fname
        dst = dst_gd_dir / fname
        if not src.is_file():
            drifts.append(f"Missing canonical shared script: {src}")
            continue
        if check_only:
            if not dst.is_file() or file_sha256(src) != file_sha256(dst):
                drifts.append(f"Drift detected: {dst.relative_to(REPO_ROOT)} != {src.relative_to(REPO_ROOT)}")
        else:
            dst_gd_dir.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)

    # 2. Sync OFL fonts & .tres fallback chains into prototypes/<proto>/fonts/
    dst_font_dir = proto_dir / "fonts"
    for fname in SHARED_FONT_FILES:
        src = SHARED_DIR / "fonts" / fname
        dst = dst_font_dir / fname
        if not src.is_file():
            drifts.append(f"Missing canonical shared font: {src}")
            continue
        if check_only:
            if not dst.is_file() or file_sha256(src) != file_sha256(dst):
                drifts.append(f"Drift detected: {dst.relative_to(REPO_ROOT)} != {src.relative_to(REPO_ROOT)}")
        else:
            dst_font_dir.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)

    return drifts


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync prototypes/shared/ into self-contained prototypes.")
    parser.add_argument("--check", action="store_true", help="Verify zero drift without writing files")
    parser.add_argument("--proto", choices=PROTOTYPES, help="Sync a single prototype only")
    args = parser.parse_args()

    targets = (args.proto,) if args.proto else PROTOTYPES
    all_drifts: list[str] = []
    synced_count = 0
    for proto in targets:
        if (REPO_ROOT / "prototypes" / proto / "project.godot").is_file():
            synced_count += 1
        all_drifts.extend(sync_prototype(proto, check_only=args.check))

    if all_drifts:
        for d in all_drifts:
            print(f"[sync_shared] ERROR: {d}", file=sys.stderr)
        return 1

    mode = "CHECK PASS" if args.check else "SYNCED"
    print(f"[sync_shared] {mode}: {synced_count} active prototype(s) verified against prototypes/shared/.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
