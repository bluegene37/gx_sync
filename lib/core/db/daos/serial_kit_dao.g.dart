// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'serial_kit_dao.dart';

// ignore_for_file: type=lint
mixin _$SerialKitDaoMixin on DatabaseAccessor<AppDatabase> {
  $InventorySerialsTableTable get inventorySerialsTable =>
      attachedDatabase.inventorySerialsTable;
  $ProductBomComponentsTableTable get productBomComponentsTable =>
      attachedDatabase.productBomComponentsTable;
  $OrgMemberPinsTableTable get orgMemberPinsTable =>
      attachedDatabase.orgMemberPinsTable;
  $AuditLogsTableTable get auditLogsTable => attachedDatabase.auditLogsTable;
  SerialKitDaoManager get managers => SerialKitDaoManager(this);
}

class SerialKitDaoManager {
  final _$SerialKitDaoMixin _db;
  SerialKitDaoManager(this._db);
  $$InventorySerialsTableTableTableManager get inventorySerialsTable =>
      $$InventorySerialsTableTableTableManager(
        _db.attachedDatabase,
        _db.inventorySerialsTable,
      );
  $$ProductBomComponentsTableTableTableManager get productBomComponentsTable =>
      $$ProductBomComponentsTableTableTableManager(
        _db.attachedDatabase,
        _db.productBomComponentsTable,
      );
  $$OrgMemberPinsTableTableTableManager get orgMemberPinsTable =>
      $$OrgMemberPinsTableTableTableManager(
        _db.attachedDatabase,
        _db.orgMemberPinsTable,
      );
  $$AuditLogsTableTableTableManager get auditLogsTable =>
      $$AuditLogsTableTableTableManager(
        _db.attachedDatabase,
        _db.auditLogsTable,
      );
}
