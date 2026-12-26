#!/usr/bin/env bash
# Repeatable Linux CI & devbox setup for pinned Godot 4.4-stable + Export Templates + gdtoolkit==4.3.1
set -euo pipefail

GODOT_VERSION="4.4-stable"
GODOT_TEMPLATE_DIR="${HOME}/.local/share/godot/export_templates/4.4.stable"
INSTALL_BIN_DIR="${HOME}/.local/bin"
INSTALL_TEMPLATES="${INSTALL_TEMPLATES:-1}"

mkdir -p "${INSTALL_BIN_DIR}"

echo "[install_godot_ci] Installing Python tooling (setuptools<81, gdtoolkit==4.3.1, pillow, pyyaml, fonttools)..."
python3 -m pip install --quiet "setuptools<81" "gdtoolkit==4.3.1" pillow pyyaml fonttools

if command -v godot >/dev/null 2>&1 && godot --version | grep -q "^4\.4\.stable"; then
  echo "[install_godot_ci] Godot 4.4-stable already installed: $(godot --version)"
else
  echo "[install_godot_ci] Downloading Godot ${GODOT_VERSION} Linux x86_64..."
  TMP_ZIP="/tmp/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  TMP_DIR="/tmp/godot_${GODOT_VERSION}_extract"
  curl -fsSL -o "${TMP_ZIP}" \
    "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  rm -rf "${TMP_DIR}"
  unzip -oq "${TMP_ZIP}" -d "${TMP_DIR}"
  mv "${TMP_DIR}/Godot_v${GODOT_VERSION}_linux.x86_64" "${INSTALL_BIN_DIR}/godot"
  chmod +x "${INSTALL_BIN_DIR}/godot"
  rm -rf "${TMP_ZIP}" "${TMP_DIR}"
  if [ -w /usr/local/bin ]; then
    ln -sf "${INSTALL_BIN_DIR}/godot" /usr/local/bin/godot
  fi
fi

export PATH="${INSTALL_BIN_DIR}:${PATH}"

if [ "${INSTALL_TEMPLATES}" = "1" ]; then
  if [ -f "${GODOT_TEMPLATE_DIR}/web_nothreads_release.zip" ] && [ -f "${GODOT_TEMPLATE_DIR}/windows_release_x86_64.exe" ]; then
    echo "[install_godot_ci] Godot 4.4-stable Web + Windows export templates already present."
  else
    echo "[install_godot_ci] Downloading Godot ${GODOT_VERSION} export templates (Web + Windows only)..."
    mkdir -p "${GODOT_TEMPLATE_DIR}"
    TMP_TPZ="/tmp/Godot_v${GODOT_VERSION}_export_templates.tpz"
    curl -fsSL -o "${TMP_TPZ}" \
      "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz"
    unzip -oqj "${TMP_TPZ}" "templates/web_*" "templates/windows_*" "templates/version.txt" -d "${GODOT_TEMPLATE_DIR}/"
    rm -f "${TMP_TPZ}"
  fi
fi

echo "[install_godot_ci] Verification:"
godot --version
gdlint --version
gdformat --version
echo "[install_godot_ci] Done."
