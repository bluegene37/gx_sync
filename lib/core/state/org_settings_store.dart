// Gene - Dec, 30, 2026: merge synced maxCashierDiscountBps from AppSettingsTable without changing Drift schema v10
// Gene - Dec, 25, 2026: reactive Signals store watching synced org_settings from Drift
import 'dart:async';

import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:signals_flutter/signals_flutter.dart';

class OrgSettingsStore {
  OrgSettingsStore({required AppDatabase db, required String orgId}) {
    settings = signal<OrgSettings>(OrgSettings(orgId: orgId));
    _sub = db.catalogDao.watchOrgSettings(orgId).listen((value) {
      settings.value = value.copyWith(maxCashierDiscountBps: _maxDiscountBps);
    });
    _discountCapSub = db.settingsDao
        .watchOrgMaxCashierDiscountBps(orgId)
        .listen((bps) {
          _maxDiscountBps = bps;
          settings.value = settings.value.copyWith(maxCashierDiscountBps: bps);
        });
  }

  late final Signal<OrgSettings> settings;
  StreamSubscription<OrgSettings>? _sub;
  StreamSubscription<int>? _discountCapSub;
  int _maxDiscountBps = 1000;

  Future<void> dispose() {
    return Future.wait<void>([
      if (_sub != null) _sub!.cancel(),
      if (_discountCapSub != null) _discountCapSub!.cancel(),
    ]);
  }
}
// class OrgSettingsStore {
//   OrgSettingsStore({required AppDatabase db, required String orgId}) {
//     settings = signal<OrgSettings>(OrgSettings(orgId: orgId));
//     _sub = db.catalogDao.watchOrgSettings(orgId).listen((value) {
//       settings.value = value;
//     });
//   }
//
//   late final Signal<OrgSettings> settings;
//   StreamSubscription<OrgSettings>? _sub;
//
//   Future<void> dispose() async {
//     await _sub?.cancel();
//   }
// }
