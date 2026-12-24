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

# Gene - Dec, 24, 2026: reject non-HTTPS URLs and secret/service_role keys before web build
check_supabase_url() {
  local raw_url="$1"
  if [ -z "$raw_url" ]; then
    return 0
  fi
  case "$raw_url" in
    https://*|http://localhost|http://localhost/*|http://localhost:*|http://127.0.0.1|http://127.0.0.1/*|http://127.0.0.1:*)
      return 0
      ;;
    *)
      echo "Error: SUPABASE_URL must use https:// (http:// is only allowed for localhost or 127.0.0.1)." >&2
      exit 1
      ;;
  esac
}

check_supabase_client_key() {
  local key_name="$1"
  local raw_key="$2"
  if [ -z "$raw_key" ]; then
    return 0
  fi
  case "$raw_key" in
    sb_secret_*)
      echo "Error: $key_name looks like a Supabase secret key; never bundle it in client builds." >&2
      exit 1
      ;;
  esac
  if command -v python3 >/dev/null 2>&1; then
    if ! SUPABASE_KEY_TO_CHECK="$raw_key" python3 - <<'PY'
import base64, json, os, sys
key = os.environ.get("SUPABASE_KEY_TO_CHECK", "").strip()
parts = key.split(".")
if len(parts) == 3:
    try:
        padded = parts[1] + "=" * (-len(parts[1]) % 4)
        payload = json.loads(base64.urlsafe_b64decode(padded).decode("utf-8"))
        if isinstance(payload, dict) and payload.get("role") in ("service_role", "supabase_admin"):
            sys.exit(1)
    except Exception:
        pass
PY
    then
      echo "Error: $key_name is a service_role or supabase_admin JWT; never bundle it in client builds." >&2
      exit 1
    fi
  fi
}

check_supabase_url "$RESOLVED_SUPABASE_URL"
check_supabase_client_key "SUPABASE_PUBLISHABLE_KEY" "$RESOLVED_SUPABASE_PUBLISHABLE_KEY"
check_supabase_client_key "SUPABASE_ANON_KEY" "$RESOLVED_SUPABASE_ANON_KEY"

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
