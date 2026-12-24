// Gene - Dec, 24, 2026: add security tests for client key/URL checks, cache wipe, and signup password rules
import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/app/genexync_app.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/auth/workspace_entry_screen.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _makeSyntheticJwt(Map<String, dynamic> payload) {
  final header = base64Url
      .encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})))
      .replaceAll('=', '');
  final body = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  return '$header.$body.synthetic_sig';
}

User _makeSyntheticUser(String id, String email) => User(
  id: id,
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  email: email,
  createdAt: '2026-12-24T00:00:00Z',
);

class _FakeGoTrueClient extends Fake implements GoTrueClient {
  _FakeGoTrueClient({this.user});

  User? user;
  int signOutCalls = 0;
  final _authCtrl = StreamController<AuthState>.broadcast();

  @override
  User? get currentUser => user;

  @override
  Stream<AuthState> get onAuthStateChange => _authCtrl.stream;

  @override
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    signOutCalls++;
    user = null;
  }

  Future<void> close() => _authCtrl.close();
}

class _FakeSupabaseClient extends Fake implements SupabaseClient {
  _FakeSupabaseClient(this._auth);

  final _FakeGoTrueClient _auth;

  @override
  GoTrueClient get auth => _auth;

  @override
  SupabaseQueryBuilder from(String table) {
    throw StateError('Simulated offline network');
  }
}

Future<void> _seedCachedOrgRows(AppDatabase db, String orgId) async {
  await db.syncOutboxDao.applyPullPage(
    orgId,
    'all',
    SyncPullResponse(
      nextCursor: 5,
      hasMore: false,
      stockNodes: [
        StockNode(
          id: 'node-$orgId',
          orgId: orgId,
          parentId: null,
          nodeType: StockNodeType.warehouse,
          code: 'WH_MAIN',
          name: 'Main Warehouse',
          isSystem: false,
          allowNegativeStock: false,
          isActive: true,
          syncSeq: 1,
        ),
      ],
      stockBalances: [
        ServerStockBalance(
          orgId: orgId,
          nodeId: 'node-$orgId',
          productId: 'prod-1',
          onHandBase: 42,
          syncSeq: 2,
        ),
      ],
    ),
  );
  await db.settingsDao.setBoundPosTerminalId('pos-$orgId');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => call.method == 'check' ? <String>['none'] : null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (call) async => null,
    );
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      null,
    );
  });

  group('GenexyncEnv client guardrails', () {
    test('rejects sb_secret keys and privileged JWT roles', () {
      expect(
        GenexyncEnv.isForbiddenSecretKey('sb_secret_synthetic_key_123'),
        isTrue,
      );
      expect(
        GenexyncEnv.isForbiddenSecretKey(
          _makeSyntheticJwt({'role': 'service_role'}),
        ),
        isTrue,
      );
      expect(
        GenexyncEnv.isForbiddenSecretKey(
          _makeSyntheticJwt({'role': 'supabase_admin'}),
        ),
        isTrue,
      );
      expect(
        GenexyncEnv.isForbiddenSecretKey('sb_publishable_synthetic_key_123'),
        isFalse,
      );
      expect(
        GenexyncEnv.isForbiddenSecretKey(_makeSyntheticJwt({'role': 'anon'})),
        isFalse,
      );
      expect(GenexyncEnv.isForbiddenSecretKey(''), isFalse);
    });

    test('allows HTTPS and local dev HTTP Supabase URLs only', () {
      expect(
        GenexyncEnv.isAllowedSupabaseUrl('https://example.supabase.co'),
        isTrue,
      );
      expect(
        GenexyncEnv.isAllowedSupabaseUrl('http://127.0.0.1:54321'),
        isTrue,
      );
      expect(
        GenexyncEnv.isAllowedSupabaseUrl('http://localhost:54321'),
        isTrue,
      );
      expect(GenexyncEnv.isAllowedSupabaseUrl('http://10.0.2.2:54321'), isTrue);
      expect(
        GenexyncEnv.isAllowedSupabaseUrl('http://example.supabase.co'),
        isFalse,
      );
      expect(
        GenexyncEnv.isAllowedSupabaseUrl('ftp://example.supabase.co'),
        isFalse,
      );
      expect(GenexyncEnv.isAllowedSupabaseUrl('not-a-url'), isFalse);
      expect(GenexyncEnv.isAllowedSupabaseUrl(''), isFalse);
    });
  });

  group('WorkspaceSessionStore cache isolation & sign-out', () {
    test(
      'clears previous user Drift rows and bound POS when entering cloud org',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final auth = _FakeGoTrueClient(
          user: _makeSyntheticUser('user-2', 'user2@example.com'),
        );
        addTearDown(auth.close);
        final client = _FakeSupabaseClient(auth);
        final session = WorkspaceSessionStore(
          db: db,
          isSupabaseConfigured: true,
          deviceId: 'test-device',
          supabaseClientProvider: () => client,
        );
        addTearDown(session.dispose);

        const cachedOrg = OrgSummary(
          id: 'org-prev',
          name: 'Prev Org',
          slug: 'prev-org',
          role: 'owner',
        );
        const nextOrg = OrgSummary(
          id: 'org-next',
          name: 'Next Org',
          slug: 'next-org',
          role: 'cashier',
          scopedNodeId: 'node-branch',
        );

        await db.settingsDao.saveCachedOrg(
          cachedOrg,
          userId: 'user-1',
          userEmail: 'user1@example.com',
        );
        await _seedCachedOrgRows(db, cachedOrg.id);
        await _seedCachedOrgRows(db, nextOrg.id);

        await session.enterSupabaseOrg(nextOrg);

        expect(await db.catalogDao.getNodes(cachedOrg.id), isEmpty);
        expect(await db.catalogDao.getNodes(nextOrg.id), isEmpty);
        expect(await db.settingsDao.getBoundPosTerminalId(), isNull);
        final saved = await db.settingsDao.getCachedOrg();
        expect(saved?.userId, 'user-2');
        expect(saved?.org.id, nextOrg.id);
      },
    );

    test(
      'clears stale wider-scope Drift rows when role or scopedNodeId changes',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final auth = _FakeGoTrueClient(
          user: _makeSyntheticUser('user-1', 'user1@example.com'),
        );
        addTearDown(auth.close);
        final client = _FakeSupabaseClient(auth);
        final session = WorkspaceSessionStore(
          db: db,
          isSupabaseConfigured: true,
          deviceId: 'test-device',
          supabaseClientProvider: () => client,
        );
        addTearDown(session.dispose);

        const wideOrg = OrgSummary(
          id: 'org-1',
          name: 'Acme',
          slug: 'acme',
          role: 'owner',
        );
        const narrowedOrg = OrgSummary(
          id: 'org-1',
          name: 'Acme',
          slug: 'acme',
          role: 'cashier',
          scopedNodeId: 'node-branch-1',
        );

        await db.settingsDao.saveCachedOrg(
          wideOrg,
          userId: 'user-1',
          userEmail: 'user1@example.com',
        );
        await _seedCachedOrgRows(db, wideOrg.id);

        await session.enterSupabaseOrg(narrowedOrg);

        expect(await db.catalogDao.getNodes(wideOrg.id), isEmpty);
        expect(await db.settingsDao.getBoundPosTerminalId(), isNull);
      },
    );

    test('restoreSupabaseSessionIfPresent refuses null or mismatched cached userId', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.settingsDao.setOfflineModeEnabled(true);
      const org = OrgSummary(
        id: 'org-1',
        name: 'Acme',
        slug: 'acme',
        role: 'owner',
      );

      final auth = _FakeGoTrueClient(
        user: _makeSyntheticUser('user-2', 'user2@example.com'),
      );
      addTearDown(auth.close);
      final client = _FakeSupabaseClient(auth);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: true,
        deviceId: 'test-device',
        supabaseClientProvider: () => client,
      );
      addTearDown(session.dispose);

      // Null userId in legacy cache must not restore
      await db.settingsDao.saveCachedOrg(org);
      await session.restoreSupabaseSessionIfPresent();
      expect(session.activeWorkspace.value, isNull);

      // Different userId must not restore
      await db.settingsDao.saveCachedOrg(org, userId: 'user-1');
      await session.restoreSupabaseSessionIfPresent();
      expect(session.activeWorkspace.value, isNull);
    });

    test('signOut from org-picker calls Supabase signOut and wipes cached org data', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final auth = _FakeGoTrueClient(
        user: _makeSyntheticUser('user-1', 'user1@example.com'),
      );
      addTearDown(auth.close);
      final client = _FakeSupabaseClient(auth);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: true,
        deviceId: 'test-device',
        supabaseClientProvider: () => client,
      );
      addTearDown(session.dispose);

      const org = OrgSummary(
        id: 'org-1',
        name: 'Acme',
        slug: 'acme',
        role: 'owner',
      );
      await db.settingsDao.saveCachedOrg(org, userId: 'user-1');
      await _seedCachedOrgRows(db, org.id);
      session.isAuthenticated.value = true;
      session.userEmail.value = 'user1@example.com';

      expect(session.activeWorkspace.value, isNull);
      await session.signOut();

      expect(auth.signOutCalls, 1);
      expect(session.isAuthenticated.value, isFalse);
      expect(await db.settingsDao.getCachedOrg(), isNull);
      expect(await db.settingsDao.getBoundPosTerminalId(), isNull);
      expect(await db.catalogDao.getNodes(org.id), isEmpty);
    });
  });

  group('Signup password policy UI', () {
    testWidgets('enforces 8+ chars with upper, lower, and digit on Sign Up', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final settings = SettingsStore(db: db);
      final session = WorkspaceSessionStore(db: db, isSupabaseConfigured: true);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: WorkspaceEntryScreen(
            sessionStore: session,
            settingsStore: settings,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Register'));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(
        find.byKey(const ValueKey('auth-email-field')),
        'user@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('auth-password-field')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('auth-submit-btn')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('Use 8+ chars with upper, lower, and a number.'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await settings.dispose();
        await session.dispose();
        await db.close();
      });
      await tester.pump(const Duration(milliseconds: 100));
    });
  });
}
