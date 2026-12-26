#!/usr/bin/env python3
"""SH-06: Deterministic sprite post-processor, dimetric/seam auditor, and ASSET_MANIFEST verifier."""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ALPHA_LOW_CUTOFF: int = 24
ALPHA_HIGH_SNAP: int = 235
MAX_DIMETRIC_DRIFT_PX: float = 2.0
MAX_SEAM_DELTA: float = 12.0
MANIFEST_TRACKED_EXTS: set[str] = {".png", ".svg", ".wav", ".ogg", ".ttf", ".otf"}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def parse_hex_color(raw: str) -> tuple[int, int, int]:
    s = raw.strip().lstrip("#")
    if len(s) != 6:
        raise ValueError(f"Invalid hex color: {raw}")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def load_palette(palette_path: Path) -> list[tuple[int, int, int]]:
    data = json.loads(palette_path.read_text(encoding="utf-8"))
    raw_colors: list[str] = []
    if isinstance(data, list):
        raw_colors = [str(c) for c in data]
    elif isinstance(data, dict):
        if "palette" in data and isinstance(data["palette"], list):
            raw_colors = [str(c) for c in data["palette"]]
        elif "colors" in data and isinstance(data["colors"], list):
            raw_colors = [str(c) for c in data["colors"]]
        elif "colors" in data and isinstance(data["colors"], dict):
            raw_colors = [str(v) for v in data["colors"].values()]
        else:
            for v in data.values():
                if isinstance(v, str) and v.strip().startswith("#"):
                    raw_colors.append(v)
    if not raw_colors:
        raise ValueError(f"No hex colors found in palette LUT: {palette_path}")
    return [parse_hex_color(c) for c in raw_colors]


def nearest_palette_rgb(
    r: int, g: int, b: int, palette: list[tuple[int, int, int]]
) -> tuple[int, int, int]:
    best = palette[0]
    best_dist = 10**9
    for pr, pg, pb in palette:
        # Perceptual weighted squared RGB distance
        dr = r - pr
        dg = g - pg
        db = b - pb
        dist = 2 * dr * dr + 4 * dg * dg + 3 * db * db
        if dist < best_dist:
            best_dist = dist
            best = (pr, pg, pb)
    return best


def clean_and_quantize_image(
    img: Image.Image, palette: list[tuple[int, int, int]], target_size: tuple[int, int] | None = None
) -> Image.Image:
    rgba = img.convert("RGBA")
    if target_size is not None and rgba.size != target_size:
        rgba = rgba.resize(target_size, Image.Resampling.NEAREST)
    w, h = rgba.size
    pixels = rgba.load()
    cache: dict[tuple[int, int, int], tuple[int, int, int]] = {}
    for y in range(h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if a < ALPHA_LOW_CUTOFF:
                pixels[x, y] = (0, 0, 0, 0)
                continue
            new_a = 255 if a > ALPHA_HIGH_SNAP else 255
            rgb = (r, g, b)
            mapped = cache.get(rgb)
            if mapped is None:
                mapped = nearest_palette_rgb(r, g, b, palette)
                cache[rgb] = mapped
            pixels[x, y] = (mapped[0], mapped[1], mapped[2], new_a)
    return rgba


def check_alpha_halo(img: Image.Image) -> list[str]:
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    fringe_count = 0
    for y in range(h):
        for x in range(w):
            a = px[x, y][3]
            if (0 < a < ALPHA_LOW_CUTOFF) or (ALPHA_HIGH_SNAP < a < 255):
                fringe_count += 1
    if fringe_count > 0:
        return [f"Detected {fringe_count} semi-transparent alpha halo pixels"]
    return []


def check_palette_compliance(img: Image.Image, palette: list[tuple[int, int, int]]) -> list[str]:
    rgba = img.convert("RGBA")
    allowed = set(palette)
    w, h = rgba.size
    px = rgba.load()
    bad = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= ALPHA_LOW_CUTOFF and (r, g, b) not in allowed:
                bad += 1
    if bad > 0:
        return [f"{bad} opaque pixel(s) outside locked palette LUT"]
    return []


def check_dimetric_angle_drift(img: Image.Image) -> list[str]:
    """Audit bottom-half 2:1 dimetric (26.565 deg) diamond base footprint alignment."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    # Bottom half of a 128x64 diamond (anchored at bottom-center of sprite)
    diamond_h = min(64, h)
    y_top = h - diamond_h
    y_mid = y_top + diamond_h // 2
    y_bot = h - 1
    cx = w / 2.0
    half_w = min(w / 2.0, diamond_h * 1.0)

    deviations: list[float] = []
    for y in range(y_mid + 2, y_bot - 1):
        # Expected half-width at row y for exact 2:1 dimetric slope (dx/dy = 2.0)
        frac = float(y_bot - y) / max(1.0, float(y_bot - y_mid))
        exp_left = cx - half_w * frac
        exp_right = cx + half_w * frac
        xs = [x for x in range(w) if px[x, y][3] >= ALPHA_LOW_CUTOFF]
        if not xs:
            continue
        obs_left = float(min(xs))
        obs_right = float(max(xs))
        # Check horizontal symmetry & slope deviation
        asym = abs((cx - obs_left) - (obs_right - cx))
        slope_dev = max(abs(obs_left - exp_left), abs(obs_right - exp_right))
        deviations.append(min(slope_dev, asym + slope_dev * 0.5))

    if not deviations:
        return ["Empty bottom footprint: cannot verify 26.565 deg dimetric base"]
    mean_dev = sum(deviations) / len(deviations)
    if mean_dev > MAX_DIMETRIC_DRIFT_PX:
        return [
            f"Dimetric 26.565 deg base drift {mean_dev:.2f}px exceeds {MAX_DIMETRIC_DRIFT_PX:.1f}px"
        ]
    return []


def check_tile_seam_continuity(img: Image.Image) -> list[str]:
    """Compare opposing northwest/southeast & northeast/southwest diamond edges for tileable tiles."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    half_w = w // 2
    half_h = h // 2
    deltas: list[float] = []
    steps = max(4, min(half_w, half_h) - 3)
    for i in range(2, steps):
        t = i / float(steps)
        # NW edge pixel vs SE opposite interior edge pixel
        x_nw = int(round(half_w - t * (half_w - 3)))
        y_nw = int(round(2 + t * (half_h - 3)))
        x_se = int(round(w - 1 - x_nw))
        y_se = int(round(h - 1 - y_nw))
        if 0 <= x_nw < w and 0 <= y_nw < h and 0 <= x_se < w and 0 <= y_se < h:
            p1 = px[x_nw, y_nw]
            p2 = px[x_se, y_se]
            if p1[3] >= ALPHA_LOW_CUTOFF and p2[3] >= ALPHA_LOW_CUTOFF:
                d = (abs(p1[0] - p2[0]) + abs(p1[1] - p2[1]) + abs(p1[2] - p2[2])) / 3.0
                deltas.append(d)
    if not deltas:
        return []
    mean_delta = sum(deltas) / len(deltas)
    if mean_delta > MAX_SEAM_DELTA:
        return [
            f"Tile-seam mean_edge_delta {mean_delta:.2f} exceeds {MAX_SEAM_DELTA:.1f} threshold"
        ]
    return []


def check_lighting_quadrant(img: Image.Image) -> list[str]:
    """Ensure top-left 45-deg key lighting is not severely inverted (BR >> TL)."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    tl_lums: list[float] = []
    br_lums: list[float] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < ALPHA_LOW_CUTOFF:
                continue
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            if x < w // 2 and y < h // 2:
                tl_lums.append(lum)
            elif x >= w // 2 and y >= h // 2:
                br_lums.append(lum)
    if tl_lums and br_lums:
        tl_mean = sum(tl_lums) / len(tl_lums)
        br_mean = sum(br_lums) / len(br_lums)
        if br_mean - tl_mean > 45.0:
            return [
                f"Inverted lighting: bottom-right lum ({br_mean:.1f}) >> top-left ({tl_mean:.1f})"
            ]
    return []


def generate_diamond_mask(out_path: Path) -> None:
    img = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.polygon([(64, 0), (127, 32), (64, 63), (0, 32)], fill=(255, 255, 255, 255))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    img.save(out_path)


def verify_project_manifest(project_dir: Path) -> list[str]:
    errors: list[str] = []
    assets_dir = project_dir / "assets"
    manifest_path = assets_dir / "ASSET_MANIFEST.csv"
    if not manifest_path.is_file():
        return [f"Missing canonical provenance manifest: {manifest_path}"]

    required_cols = {
        "asset_path",
        "source_type",
        "license_or_model",
        "palette_lut",
        "postprocess_sha256",
        "human_reviewer",
        "audit_status",
    }
    rows_by_rel: dict[str, dict[str, str]] = {}
    with manifest_path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames or not required_cols.issubset(set(reader.fieldnames)):
            return [f"{manifest_path}: header must include {sorted(required_cols)}"]
        for line_no, row in enumerate(reader, start=2):
            rel = (row.get("asset_path") or "").strip().replace("\\", "/")
            if not rel:
                errors.append(f"{manifest_path}:{line_no}: empty asset_path")
                continue
            rows_by_rel[rel] = row

    # Discover all tracked binary/art/audio/font assets under assets/
    discovered: set[str] = set()
    for file_path in sorted(assets_dir.rglob("*")):
        if not file_path.is_file():
            continue
        if file_path.name in {"ASSET_MANIFEST.csv", "OFL_LICENSE.txt"}:
            continue
        if file_path.suffix.lower() not in MANIFEST_TRACKED_EXTS:
            continue
        rel = file_path.relative_to(project_dir).as_posix()
        discovered.add(rel)
        if rel not in rows_by_rel:
            errors.append(f"Unmanifested asset missing from ASSET_MANIFEST.csv: {rel}")
            continue

        row = rows_by_rel[rel]
        actual_sha = sha256_file(file_path)
        expected_sha = (row.get("postprocess_sha256") or "").strip().lower()
        if actual_sha != expected_sha:
            errors.append(
                f"{rel}: SHA-256 mismatch (manifest={expected_sha[:12]}.., actual={actual_sha[:12]}..)"
            )
        if not (row.get("human_reviewer") or "").strip():
            errors.append(f"{rel}: missing human_reviewer in ASSET_MANIFEST.csv")
        status = (row.get("audit_status") or "").strip().upper()
        if status not in {"APPROVED", "PASS"}:
            errors.append(f"{rel}: audit_status '{status}' must be APPROVED or PASS")

        # Validate PNG sprite cleanliness & palette lock
        if file_path.suffix.lower() == ".png":
            img = Image.open(file_path)
            for err in check_alpha_halo(img):
                errors.append(f"{rel}: {err}")
            lut_rel = (row.get("palette_lut") or "").strip()
            if lut_rel and lut_rel.lower() not in {"n/a", "none", "-"}:
                lut_path = project_dir / lut_rel
                if not lut_path.is_file():
                    errors.append(f"{rel}: referenced palette_lut not found: {lut_rel}")
                else:
                    pal = load_palette(lut_path)
                    for err in check_palette_compliance(img, pal):
                        errors.append(f"{rel}: {err}")
            img.close()

    # Catch stale manifest rows pointing to nonexistent files
    for rel in sorted(rows_by_rel.keys()):
        if not (project_dir / rel).is_file():
            errors.append(f"ASSET_MANIFEST.csv references missing file: {rel}")

    return errors


def run_self_test() -> int:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        palette_path = root / "lut.json"
        palette_path.write_text(
            json.dumps({"palette": ["#153A4B", "#2A7B88", "#EAE2D0", "#C86443", "#22252A"]}),
            encoding="utf-8",
        )
        palette = load_palette(palette_path)

        # 1. Clean dimetric diamond tile should pass alpha, palette, angle, seam, lighting
        clean = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(clean)
        d.polygon([(64, 0), (127, 32), (64, 63), (0, 32)], fill=(42, 123, 136, 255))
        q = clean_and_quantize_image(clean, palette)
        if (
            check_alpha_halo(q)
            or check_palette_compliance(q, palette)
            or check_dimetric_angle_drift(q)
            or check_tile_seam_continuity(q)
            or check_lighting_quadrant(q)
        ):
            print("[postprocess_sprite self-test] FAIL: valid diamond tile rejected", file=sys.stderr)
            return 1

        # 2. Tilted/asymmetric base sprite (>2px drift) must fail dimetric check
        tilted = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
        dt = ImageDraw.Draw(tilted)
        dt.polygon([(64, 0), (120, 32), (85, 63), (10, 32)], fill=(200, 100, 67, 255))
        if not check_dimetric_angle_drift(tilted):
            print("[postprocess_sprite self-test] FAIL: missed tilted base drift", file=sys.stderr)
            return 1

        # 3. High-delta seam tile (>12) must fail seam audit
        bad_seam = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
        ds = ImageDraw.Draw(bad_seam)
        ds.polygon([(64, 0), (127, 32), (64, 63), (0, 32)], fill=(234, 226, 208, 255))
        ds.polygon([(64, 32), (127, 32), (64, 63)], fill=(21, 58, 75, 255))
        if not check_tile_seam_continuity(bad_seam):
            print("[postprocess_sprite self-test] FAIL: missed high-delta seam", file=sys.stderr)
            return 1

        # 4. Alpha halo fringe PNG must fail alpha check
        halo = clean.copy()
        halo.putpixel((64, 1), (42, 123, 136, 12))
        if not check_alpha_halo(halo):
            print("[postprocess_sprite self-test] FAIL: missed alpha halo fringe", file=sys.stderr)
            return 1

        # 5. Unmanifested asset must fail --verify
        proj = root / "proj"
        (proj / "assets" / "sprites").mkdir(parents=True)
        (proj / "assets" / "palettes").mkdir(parents=True)
        (proj / "assets" / "palettes" / "lut.json").write_text(
            palette_path.read_text(encoding="utf-8"), encoding="utf-8"
        )
        sprite_p = proj / "assets" / "sprites" / "tile.png"
        q.save(sprite_p)
        manifest_p = proj / "assets" / "ASSET_MANIFEST.csv"
        manifest_p.write_text(
            "asset_path,source_type,license_or_model,palette_lut,postprocess_sha256,human_reviewer,audit_status\n",
            encoding="utf-8",
        )
        if not verify_project_manifest(proj):
            print("[postprocess_sprite self-test] FAIL: missed unmanifested asset", file=sys.stderr)
            return 1

        # Add valid manifest entry -> must pass
        manifest_p.write_text(
            "asset_path,source_type,license_or_model,palette_lut,postprocess_sha256,human_reviewer,audit_status\n"
            f"assets/sprites/tile.png,procedural_code,PIL,assets/palettes/lut.json,{sha256_file(sprite_p)},architect,APPROVED\n",
            encoding="utf-8",
        )
        ver_errs = verify_project_manifest(proj)
        if ver_errs:
            print(f"[postprocess_sprite self-test] FAIL on valid manifest: {ver_errs}", file=sys.stderr)
            return 1

    print(
        "[postprocess_sprite] self-test PASSED "
        "(quantization, dimetric drift, seam delta, alpha halo, and manifest SHA-256 verified)."
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Sprite post-processor & ASSET_MANIFEST verifier.")
    parser.add_argument("--self-test", action="store_true", help="Run internal self-test suite")
    parser.add_argument("--verify", type=Path, help="Verify all assets & ASSET_MANIFEST.csv in project")
    parser.add_argument("--input", type=Path, help="Input raw sprite PNG")
    parser.add_argument("--output", type=Path, help="Output quantized sprite PNG")
    parser.add_argument("--palette", type=Path, help="Studio LUT JSON file")
    parser.add_argument(
        "--kind",
        choices=["iso_tile", "iso_building", "icon", "prop"],
        default="prop",
        help="Sprite geometry category",
    )
    parser.add_argument("--size", help="Optional WxH target size (e.g. 128x64)")
    parser.add_argument("--gen-mask", type=Path, help="Generate canonical 128x64 diamond mask PNG")
    args = parser.parse_args()

    if args.gen_mask:
        generate_diamond_mask(args.gen_mask)
        print(f"[postprocess_sprite] Generated diamond mask: {args.gen_mask}")
        return 0
    if args.self_test:
        return run_self_test()
    if args.verify:
        errs = verify_project_manifest(args.verify)
        if errs:
            for e in errs:
                print(f"[postprocess_sprite] ERROR: {e}", file=sys.stderr)
            return 1
        print(f"[postprocess_sprite] PASS: {args.verify} (manifest, SHA-256, alpha & LUTs OK)")
        return 0

    if not (args.input and args.output and args.palette):
        parser.error("Provide --self-test, --verify <dir>, or --input/--output/--palette")

    target_size: tuple[int, int] | None = None
    if args.size:
        w_s, h_s = args.size.lower().split("x")
        target_size = (int(w_s), int(h_s))

    palette = load_palette(args.palette)
    raw_img = Image.open(args.input)
    out_img = clean_and_quantize_image(raw_img, palette, target_size)

    audit_errs: list[str] = []
    audit_errs.extend(check_alpha_halo(out_img))
    audit_errs.extend(check_palette_compliance(out_img, palette))
    audit_errs.extend(check_lighting_quadrant(out_img))
    if args.kind in {"iso_tile", "iso_building"}:
        audit_errs.extend(check_dimetric_angle_drift(out_img))
    if args.kind == "iso_tile":
        audit_errs.extend(check_tile_seam_continuity(out_img))

    if audit_errs:
        for e in audit_errs:
            print(f"[postprocess_sprite] REJECT {args.input}: {e}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)
    out_img.save(args.output)
    print(f"[postprocess_sprite] OK -> {args.output} (sha256={sha256_file(args.output)})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
