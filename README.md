# genexync

Multi-warehouse, location, and hybrid POS inventory sync.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Web Admin (Vercel)

`vercel.json` configures Vercel to install Flutter (`tool/vercel_install.sh`), build the web admin (`tool/vercel_build.sh`), and serve `build/web`.

### 1. Import Project in Vercel
- Import the repository in Vercel.
- Keep **Framework Preset** as `Other` (matches `"framework": null` in `vercel.json`).
- Keep **Install Command**, **Build Command**, and **Output Directory** (`build/web`) at their `vercel.json` defaults.

### 2. Environment Variables
Add these in **Vercel Project Settings -> Environment Variables** (as **Config** / non-secret variables, since Flutter `--dart-define` values are compiled into the browser bundle):
- `SUPABASE_URL`: `https://<your-project-ref>.supabase.co`
- `SUPABASE_PUBLISHABLE_KEY`: `<your-supabase-publishable-key>`
- `SUPABASE_ANON_KEY` *(optional fallback)*: `<your-supabase-anon-key>`
- `FLUTTER_VERSION` *(optional, defaults to `3.50.1`)*: Flutter SDK tag for Vercel builds

> Never add `SUPABASE_SERVICE_ROLE_KEY` to Vercel client environment variables. If `SUPABASE_URL` or a Supabase key is omitted, the web build still succeeds in Local Demo mode.

### 3. Supabase Auth URL Configuration
In your Supabase Dashboard (**Authentication -> URL Configuration**):
- Set **Site URL** to your production Vercel domain (`https://<your-project>.vercel.app`).
- Add `https://*.vercel.app/**` (and any custom domain) to **Redirect URLs** so preview and production sign-in redirects succeed.

### 4. Local Build Check
```bash
# Local Demo mode build
bash tool/vercel_build.sh

# Supabase Cloud build
SUPABASE_URL="https://<your-project-ref>.supabase.co" \
SUPABASE_PUBLISHABLE_KEY="<your-supabase-publishable-key>" \
bash tool/vercel_build.sh
```

### 5. Cross-Origin Isolation (Drift OPFS)
`vercel.json` sets `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp` along with `Content-Type: application/wasm` for `.wasm` files and local CanvasKit bundling (`--no-web-resources-cdn`). After deploying, run `window.crossOriginIsolated` in the browser DevTools console and confirm it returns `true` so Drift uses OPFS storage.
