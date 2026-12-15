#!/bin/bash
# Builds the developer tools packages from this fork's sources and installs
# them where Search keeps downloaded ones, in place of Office Commun's.
#
#   scripts/install-devtools.sh          both packages
#   scripts/install-devtools.sh full     just Developer Tools Full
#
# Each is installed as its own version plus 1000, so a package from Office
# Commun's feed never looks newer. Quit and reopen Search afterwards: a
# package already loaded stays loaded until then.
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-all}" in
  all) PRODUCTS=(DevToolsLite DevToolsFull) ;;
  lite) PRODUCTS=(DevToolsLite) ;;
  full) PRODUCTS=(DevToolsFull) ;;
  *) echo "usage: $0 [all|lite|full]" >&2; exit 1 ;;
esac

SEARCH_SIGN_IDENTITY=- ./build.sh release devtools

ARCH="${SEARCH_ARCH:-$(uname -m)}"
OUT="build"; [ "$ARCH" = "x86_64" ] && OUT="build/intel"
HOME_DIR="$HOME/Library/Application Support/Search/DevTools"

for PRODUCT in "${PRODUCTS[@]}"; do
  ENTRY="$OUT/devtools/$PRODUCT.entry.json"
  BUNDLE="$OUT/devtools/$PRODUCT.bundle"
  ID="$(plutil -extract id raw -o - "$ENTRY")"
  VERSION=$(( $(plutil -extract version raw -o - "$ENTRY") + 1000 ))
  DEST="$HOME_DIR/$ID"
  STAGE="$DEST/.staging-$$"
  rm -rf "$STAGE"
  mkdir -p "$STAGE"
  ditto --norsrc --noextattr --noacl "$BUNDLE" "$STAGE/$PRODUCT.bundle"
  cp "$ENTRY" "$STAGE/package.json"
  plutil -replace version -integer "$VERSION" "$STAGE/package.json"
  plutil -replace url -string "https://localhost/devtools/$(plutil -extract file raw -o - "$ENTRY")" "$STAGE/package.json" 2>/dev/null \
    || plutil -insert url -string "https://localhost/devtools/$(plutil -extract file raw -o - "$ENTRY")" "$STAGE/package.json"
  plutil -convert json "$STAGE/package.json"
  # Only this version stays, as Search itself leaves it after an install.
  find "$DEST" -mindepth 1 -maxdepth 1 ! -name ".staging-$$" -exec rm -rf {} +
  mv "$STAGE" "$DEST/$VERSION"
  echo "installed $PRODUCT as $ID $VERSION"
done
echo "Quit Search and open it again to load them."
