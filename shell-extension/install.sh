#!/usr/bin/env bash
# Deploy shell extension: cheatsheet + Hypr 0.55 launcher fix (Shortcuts.qml)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
EXT="$REPO/shell-extension"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/caelestia"
SRC="/etc/xdg/quickshell/caelestia"

echo "==> Syncing base Caelestia shell to $DEST"
mkdir -p "$DEST"
rsync -a --no-owner --no-group --delete \
  --exclude '.git' \
  "$SRC/" "$DEST/"

echo "==> Installing shell extension (cheatsheet + Shortcuts.qml)"
rsync -a --no-owner --no-group "$EXT/" "$DEST/"

find "$DEST" -type f \( -name '*.sh' -o -name '*.qml' -o -name '*.js' -o -name '*.py' \) -exec sed -i 's/\r$//' {} + 2>/dev/null || true
chmod +x "$DEST/scripts/parse-keybinds.py" 2>/dev/null || true

chown -R "$(id -un):$(id -gn)" "$DEST"

echo "==> Done. Restart shell:"
echo "    qs -c caelestia kill; caelestia shell -d"
