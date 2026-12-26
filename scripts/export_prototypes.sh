#!/usr/bin/env bash
# PT-01: Multi-platform Godot 4.4-stable release exporter (HTML5/Web + optional Windows x86_64)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXPORT_ROOT="${REPO_ROOT}/exports"
PROTOS=()
WEB_ONLY=0
MAX_ZIP_MB=150

while [ "$#" -gt 0 ]; do
  case "$1" in
    --web-only)
      WEB_ONLY=1
      ;;
    *)
      PROTOS+=("$1")
      ;;
  esac
  shift
done

if [ "${#PROTOS[@]}" -eq 0 ]; then
  PROTOS=("brineworks" "redline_docket" "lantern_charter")
fi

export PATH="${HOME}/.local/bin:${PATH}"

if ! command -v godot >/dev/null 2>&1; then
  echo "[export_prototypes] ERROR: godot binary not found on PATH." >&2
  exit 1
fi

echo "[export_prototypes] Syncing shared core & fonts into prototypes..."
python3 "${REPO_ROOT}/scripts/sync_shared.py"

mkdir -p "${EXPORT_ROOT}"

for proto in "${PROTOS[@]}"; do
  pdir="${REPO_ROOT}/prototypes/${proto}"
  if [ ! -f "${pdir}/project.godot" ]; then
    echo "[export_prototypes] ERROR: Missing ${pdir}/project.godot" >&2
    exit 1
  fi
  if [ ! -f "${pdir}/export_presets.cfg" ]; then
    echo "[export_prototypes] ERROR: Missing ${pdir}/export_presets.cfg" >&2
    exit 1
  fi

  if [ "${WEB_ONLY}" -eq 1 ]; then
    echo "=== Exporting ${proto} (Import + Web HTML5 only) ==="
  else
    echo "=== Exporting ${proto} (Import + Web + Windows Desktop) ==="
  fi
  # Ensure resources & translations are freshly imported before export
  godot --headless --path "${pdir}" --import

  # 1. HTML5 / Web (single-threaded itch.io-ready)
  web_dir="${EXPORT_ROOT}/${proto}_web"
  rm -rf "${web_dir}" "${EXPORT_ROOT}/${proto}-web.zip"
  mkdir -p "${web_dir}"
  godot --headless --path "${pdir}" --export-release "Web" "${web_dir}/index.html"
  (cd "${web_dir}" && zip -qr "${EXPORT_ROOT}/${proto}-web.zip" .)

  # Verify Web archive integrity
  for req in index.html index.wasm index.pck index.js; do
    if [ ! -f "${web_dir}/${req}" ]; then
      echo "[export_prototypes] ERROR: Missing Web artifact ${web_dir}/${req}" >&2
      exit 1
    fi
  done

  zlist=("${EXPORT_ROOT}/${proto}-web.zip")

  if [ "${WEB_ONLY}" -eq 0 ]; then
    # 2. Windows Desktop x86_64
    win_dir="${EXPORT_ROOT}/${proto}_win64"
    rm -rf "${win_dir}" "${EXPORT_ROOT}/${proto}-win64.zip"
    mkdir -p "${win_dir}"
    godot --headless --path "${pdir}" --export-release "Windows Desktop" "${win_dir}/${proto}.exe"
    (cd "${win_dir}" && zip -qr "${EXPORT_ROOT}/${proto}-win64.zip" .)

    if [ ! -f "${win_dir}/${proto}.exe" ] || [ ! -f "${win_dir}/${proto}.pck" ]; then
      echo "[export_prototypes] ERROR: Missing Windows .exe or .pck in ${win_dir}" >&2
      exit 1
    fi
    zlist+=("${EXPORT_ROOT}/${proto}-win64.zip")
  fi

  # Verify package size <= 150 MB
  for zfile in "${zlist[@]}"; do
    size_mb=$(du -m "${zfile}" | cut -f1)
    echo "  -> ${zfile} (${size_mb} MB)"
    if [ "${size_mb}" -gt "${MAX_ZIP_MB}" ]; then
      echo "[export_prototypes] ERROR: ${zfile} exceeds ${MAX_ZIP_MB} MB cap (${size_mb} MB)" >&2
      exit 1
    fi
  done
done

echo "[export_prototypes] ALL EXPORTS SUCCEEDED!"
ls -lh "${EXPORT_ROOT}"/*.zip
