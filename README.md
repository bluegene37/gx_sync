# genexync

Multi-warehouse, location, and hybrid POS inventory sync built with Flutter, Drift, Signals, and Supabase Postgres.

## Architecture

Inventory moves through a double-entry ledger stored in Postgres (`stock_ledger`) and materialized into `stock_balances`. Quantities stay in exact integer base units (`bigint`) and money stays in exact integer minor units (`bigint`).

Every organization gets five virtual system nodes (`SYS_SUPPLIER`, `SYS_CUSTOMER`, `SYS_IN_TRANSIT`, `SYS_QUARANTINE`, `SYS_ADJUSTMENT`) plus physical nodes arranged in a cycle-safe tree (`warehouse`, `sub_warehouse`, `location`, `department`, `pos_station`).

POS terminals store two node references: `location_node_id` for reporting and `stock_node_id` for stock deduction. A lane can share its parent location pool (`stock_node_id = location_node_id`) or draw from its own child `pos_station` node.

Offline Mode defaults to off on each device. When on, mutations queue in Drift (`sync_outbox`), apply optimistic deltas (`local_pending_deltas`), and sync in batches with idempotency keys through `sync_push_batch` and cursor pagination through `sync_pull_changes`.

## Roles and access

| Role | Scope and permissions |
| :--- | :--- |
| `owner` | Full org access. Only owners can grant, change, or remove `owner`. An org must keep at least one owner. |
| `admin` | Manages catalog, nodes, stock, POS terminals, and non-owner team roles. |
| `warehouse_manager` | Org-wide inventory, catalog, node, and POS terminal management. |
| `location_manager` | Inventory, transfers, adjustments, and POS terminals inside their assigned subtree. |
| `cashier` | POS sales and returns inside their assigned subtree. |

Row Level Security enforces `can_access_node` across direct table reads and RPCs, not just in the UI.

## Local setup

1. Install Flutter `3.50.1` (Dart `3.14.0`).
2. Run `flutter pub get`.
3. Launch in Local Demo mode (no Supabase credentials needed):
   ```bash
   flutter run
   ```
4. Launch against Supabase Cloud:
   ```bash
   flutter run \
     --dart-define=SUPABASE_URL="https://<your-project-ref>.supabase.co" \
     --dart-define=SUPABASE_PUBLISHABLE_KEY="<your-supabase-publishable-key>"
   ```

## Database migrations and tests

<!-- Gene - Dec, 30, 2026: list Wave 1 and Wave 2 migrations and 72 SQL assertions -->
<!--
Migrations live under `supabase/migrations/` and run in chronological order:

1. `20261206160000_core_schema.sql`
2. `20261206160100_rls_policies.sql`
3. `20261206160200_inventory_and_sync_rpcs.sql`
4. `20261220174000_hardening_phase2_phase3.sql`
5. `20261223180000_production_hardening.sql`
6. `20261224160000_supabase_security_hardening.sql`
7. `20261225172000_qa_production_fixes.sql`

Push pending migrations to a linked Supabase project with `supabase db push`. Verify all 37 SQL integration assertions by running `supabase/tests/inventory_sync_test.sql` against a test Postgres 17 database with Supabase `anon`/`authenticated` roles and `auth.uid()` configured (also automated in the `postgres-tests` CI job).
-->

Migrations live under `supabase/migrations/` and run in chronological order:

1. `20261206160000_core_schema.sql`
2. `20261206160100_rls_policies.sql`
3. `20261206160200_inventory_and_sync_rpcs.sql`
4. `20261220174000_hardening_phase2_phase3.sql`
5. `20261223180000_production_hardening.sql`
6. `20261224160000_supabase_security_hardening.sql`
7. `20261225172000_qa_production_fixes.sql`
8. `20261226010000_org_settings_invites_catalog.sql`
9. `20261226020000_realtime_sync_notifications.sql`
10. `20261226030000_commercial_pos_shifts_payments.sql`
11. `20261226040000_warehouse_ops_po_stocktake_lots.sql`
12. `20261226050000_valuation_cogs_analytics.sql`
13. `20261230010000_offline_shifts_receipts_returns.sql`
14. `20261230020000_crm_loyalty_tiers_promotions.sql`
15. `20261230030000_serials_kits_security_audit.sql`
16. `20261230040000_forecasting_replenishment_ap.sql`

Push pending migrations to a linked Supabase project with `supabase db push`. Verify all 72 SQL integration assertions by running `supabase/tests/inventory_sync_test.sql` against a test Postgres 17 database with Supabase `anon`/`authenticated` roles and `auth.uid()` configured (also automated in the `postgres-tests` CI job).

## Checks and CI

`.github/workflows/ci.yml` runs on pushes to `main` and pull requests:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
bash tool/vercel_build.sh
```

## Platform notes

- Android: `android/app/src/main/AndroidManifest.xml` declares `INTERNET` and `ACCESS_NETWORK_STATE`. Release builds enable R8 shrinking (`android/app/proguard-rules.pro`) and read signing credentials from a gitignored `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) or environment variables (`KEYSTORE_PATH`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`), falling back to debug signing only for local dev runs.
- iOS: `Info.plist` sets `ITSAppUsesNonExemptEncryption = false` and `ios/Runner/PrivacyInfo.xcprivacy` declares required-reason API usage. Keep `CFBundleShortVersionString` pinned during TestFlight testing and bump only the build number until App Store release.
- macOS: Both `DebugProfile.entitlements` and `Release.entitlements` grant `com.apple.security.network.client` for outbound HTTPS to Supabase inside the app sandbox.

## Web admin (Vercel)

`vercel.json` installs Flutter (`tool/vercel_install.sh`), builds `build/web` (`tool/vercel_build.sh`), and sets security and cache headers.

### 1. Import project in Vercel
- Import the repository in Vercel.
- Keep Framework Preset as `Other` (matches `"framework": null` in `vercel.json`).
- Keep Install Command, Build Command, and Output Directory (`build/web`) at their `vercel.json` defaults.

### 2. Environment variables
Add these in Vercel Project Settings -> Environment Variables (as non-secret Config values, since Flutter `--dart-define` values compile into the browser bundle):
- `SUPABASE_URL`: `https://<your-project-ref>.supabase.co`
- `SUPABASE_PUBLISHABLE_KEY`: `<your-supabase-publishable-key>`
- `SUPABASE_ANON_KEY` (optional fallback): `<your-supabase-anon-key>`
- `FLUTTER_VERSION` (optional, defaults to `3.50.1`): Flutter SDK tag for Vercel builds

Never add `SUPABASE_SERVICE_ROLE_KEY` to client environment variables. If `SUPABASE_URL` or a Supabase key is omitted, the web build still succeeds in Local Demo mode.

### 3. Supabase Auth URL configuration
In Supabase Dashboard (Authentication -> URL Configuration):
- Set Site URL to your production Vercel domain (`https://<your-project>.vercel.app`).
- Add project-scoped Redirect URLs: `https://<your-project>.vercel.app/**` and `https://<your-project>-*-<your-vercel-team>.vercel.app/**` (plus any custom domain). Do not add `https://*.vercel.app/**`, because that lets any Vercel app act as an open redirect target.
- Under Authentication -> Providers -> Email and Authentication -> MFA: keep Email Confirmations, Secure Password Change, and TOTP MFA enabled, configure a custom production SMTP provider, turn on CAPTCHA bot protection and Leaked Password Protection (HIBP), and set idle/absolute session timeouts in the dashboard.

### 4. Local web build check
```bash
# Local Demo mode build
bash tool/vercel_build.sh

# Supabase Cloud build
SUPABASE_URL="https://<your-project-ref>.supabase.co" \
SUPABASE_PUBLISHABLE_KEY="<your-supabase-publishable-key>" \
bash tool/vercel_build.sh
```

### 5. Cross-origin isolation and headers
`vercel.json` sets `Cross-Origin-Opener-Policy: same-origin`, `Cross-Origin-Embedder-Policy: require-corp`, `Content-Security-Policy`, `Strict-Transport-Security`, `Permissions-Policy`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `X-Frame-Options: DENY`, and `Content-Type: application/wasm` for `.wasm` files alongside local CanvasKit and Roboto font bundling (`--no-web-resources-cdn`). After deploying, run `window.crossOriginIsolated` in browser DevTools and confirm it returns `true` so Drift uses OPFS storage.
