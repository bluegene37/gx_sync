#!/usr/bin/env bash
# Gene - Dec, 8, 2026: build genexync Flutter Web admin for Vercel with compile-time Supabase defines
set -euo pipefail

export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true

LOCAL_FLUTTER="${FLUTTER_DIR:-$PWD/.vercel_flutter}/bin/flutter"
if [ -x "$LOCAL_FLUTTER" ]; then
  FLUTTER_BIN="$LOCAL_FLUTTER"
elif command -v flutter >/dev/null 2>&1; then
  FLUTTER_BIN="$(command -v flutter)"
else
  echo "Error: Flutter binary not found at $LOCAL_FLUTTER or on PATH." >&2
  exit 1
fi

RESOLVED_SUPABASE_URL="${SUPABASE_URL:-${NEXT_PUBLIC_SUPABASE_URL:-}}"
RESOLVED_SUPABASE_PUBLISHABLE_KEY="${SUPABASE_PUBLISHABLE_KEY:-${NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY:-}}"
RESOLVED_SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-${NEXT_PUBLIC_SUPABASE_ANON_KEY:-}}"

DART_DEFINES=()
if [ -n "$RESOLVED_SUPABASE_URL" ]; then
  DART_DEFINES+=("--dart-define=SUPABASE_URL=$RESOLVED_SUPABASE_URL")
fi
if [ -n "$RESOLVED_SUPABASE_PUBLISHABLE_KEY" ]; then
  DART_DEFINES+=("--dart-define=SUPABASE_PUBLISHABLE_KEY=$RESOLVED_SUPABASE_PUBLISHABLE_KEY")
fi
if [ -n "$RESOLVED_SUPABASE_ANON_KEY" ]; then
  DART_DEFINES+=("--dart-define=SUPABASE_ANON_KEY=$RESOLVED_SUPABASE_ANON_KEY")
fi

if [ -z "$RESOLVED_SUPABASE_URL" ] || { [ -z "$RESOLVED_SUPABASE_PUBLISHABLE_KEY" ] && [ -z "$RESOLVED_SUPABASE_ANON_KEY" ]; }; then
  echo "Warning: SUPABASE_URL or Supabase key is missing; building genexync web admin in Local Demo mode."
else
  echo "Supabase Cloud configuration detected; injecting compile-time defines."
fi

"$FLUTTER_BIN" build web \
  --release \
  --no-web-resources-cdn \
  --web-content-hash \
  ${DART_DEFINES[@]+"${DART_DEFINES[@]}"}

for artifact in \
  "build/web/index.html" \
  "build/web/flutter_bootstrap.js" \
  "build/web/sqlite3.wasm" \
  "build/web/drift_worker.js" \
  "build/web/canvaskit/canvaskit.wasm"; do
  if [ ! -f "$artifact" ]; then
    echo "Error: expected build artifact missing: $artifact" >&2
    exit 1
  fi
done

echo "Verified genexync build/web output artifacts."
