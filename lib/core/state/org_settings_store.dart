// Gene - Dec, 25, 2026: reactive Signals store watching synced org_settings from Drift
import 'dart:async';

import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:signals_flutter/signals_flutter.dart';

class OrgSettingsStore {
  OrgSettingsStore({required AppDatabase db, required String orgId}) {
    settings = signal<OrgSettings>(OrgSettings(orgId: orgId));
    _sub = db.catalogDao.watchOrgSettings(orgId).listen((value) {
      settings.value = value;
    });
  }

  late final Signal<OrgSettings> settings;
  StreamSubscription<OrgSettings>? _sub;

  Future<void> dispose() async {
    await _sub?.cancel();
  }
}
