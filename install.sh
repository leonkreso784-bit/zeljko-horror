#!/bin/bash
# ŽELJKO — instaler za macOS. Skine zadnju verziju igre, instalira je i pokrene.
set -e
URL="https://github.com/leonkreso784-bit/zeljko-horror/releases/latest/download/Zeljko-mac.zip"
TMP="$(mktemp -d)"
echo ""
echo "  ŽELJKO — skidam igru (~220 MB)..."
curl -fL --progress-bar "$URL" -o "$TMP/Zeljko.zip"
echo "  Raspakiravam..."
ditto -x -k "$TMP/Zeljko.zip" "$TMP/"
DEST="/Applications"
if [ ! -w "$DEST" ]; then DEST="$HOME/Applications"; mkdir -p "$DEST"; fi
rm -rf "$DEST/Zeljko.app"
mv "$TMP/Zeljko.app" "$DEST/Zeljko.app"
xattr -dr com.apple.quarantine "$DEST/Zeljko.app" 2>/dev/null || true
rm -rf "$TMP"
echo "  Instalirano u $DEST/Zeljko.app"
echo "  Pokrećem... (ako Mac pita za mrežne veze, klikni Allow)"
open "$DEST/Zeljko.app"
