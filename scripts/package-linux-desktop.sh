#!/usr/bin/env bash
set -euo pipefail

# Packages Linux desktop assets (.desktop launcher + Halftone Wave icon) alongside bloodstream_ui.
OUT_DIR="${1:?usage: package-linux-desktop.sh OUT_DIR}"
mkdir -p "${OUT_DIR}"
cp assets/icon.png "${OUT_DIR}/bloodstream.png"

cat > "${OUT_DIR}/bloodstream.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Bloodstream
Comment=Dev-first remote workspace over Tailscale
Exec=bloodstream_ui
Icon=bloodstream
Terminal=false
Categories=Development;Network;RemoteAccess;
EOF
echo "ok: packaged Linux desktop entry and icon in ${OUT_DIR}"
