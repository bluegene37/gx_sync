#!/usr/bin/env bash
# Gene - Dec, 8, 2026: install Flutter SDK and web artifacts during Vercel builds
set -euo pipefail

export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"
FLUTTER_DIR="${FLUTTER_DIR:-$PWD/.vercel_flutter}"

if [ -n "${VERCEL:-}" ]; then
  git config --global --add safe.directory "$PWD" || true
  git config --global --add safe.directory "$FLUTTER_DIR" || true
fi

if [ -x "$FLUTTER_DIR/bin/flutter" ]; then
  CURRENT_REF="$(git -C "$FLUTTER_DIR" describe --tags --exact-match 2>/dev/null || git -C "$FLUTTER_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  if [ "$CURRENT_REF" = "$FLUTTER_VERSION" ]; then
    echo "Reusing cached Flutter SDK ($FLUTTER_VERSION) at $FLUTTER_DIR."
  else
    echo "Cached Flutter ref '$CURRENT_REF' does not match '$FLUTTER_VERSION'; reinstalling."
    rm -rf "$FLUTTER_DIR"
  fi
fi

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  echo "Cloning Flutter $FLUTTER_VERSION into $FLUTTER_DIR..."
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

"$FLUTTER_DIR/bin/flutter" --version
"$FLUTTER_DIR/bin/flutter" config --no-analytics --enable-web
"$FLUTTER_DIR/bin/flutter" precache --web
"$FLUTTER_DIR/bin/flutter" pub get
