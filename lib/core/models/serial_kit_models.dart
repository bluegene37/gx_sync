// Gene - Dec, 30, 2026: Milestone 9 & 10 models for serialized inventory, kits/BOMs, floor PINs, and audit logs
import 'dart:convert';

enum SerialStatus {
  inStock('in_stock', 'In Stock'),
  inTransit('in_transit', 'In Transit'),
  sold('sold', 'Sold'),
  quarantined('quarantined', 'Quarantined'),
  scrapped('scrapped', 'Scrapped');

  const SerialStatus(this.wire, this.label);
  final String wire;
  final String label;

  static SerialStatus fromWire(String value) {
    for (final s in SerialStatus.values) {
      if (s.wire == value) return s;
    }
    throw ArgumentError.value(value, 'value', 'Unknown SerialStatus');
  }
}

enum KitMode {
  none('none', 'Standard'),
  virtual('virtual', 'Virtual Bundle'),
  assembled('assembled', 'Assembled Kit');

  const KitMode(this.wire, this.label);
  final String wire;
  final String label;

  static KitMode fromWire(String value) {
    for (final m in KitMode.values) {
      if (m.wire == value) return m;
    }
    return KitMode.none;
  }
}

class InventorySerial {
  const InventorySerial({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.serialNo,
    this.nodeId,
    this.lotId,
    this.status = SerialStatus.inStock,
    this.unitCostMinor = 0,
    this.lastSaleId,
    this.warrantyExpiresAt,
    this.notes = '',
    required this.updatedAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String productId;
  final String serialNo;
  final String? nodeId;
  final String? lotId;
  final SerialStatus status;
  final int unitCostMinor;
  final String? lastSaleId;
  final DateTime? warrantyExpiresAt;
  final String notes;
  final DateTime updatedAt;
  final int syncSeq;

  bool isWarrantyActiveAt(DateTime now) {
    final exp = warrantyExpiresAt;
    return exp != null && !exp.isBefore(now);
  }

  factory InventorySerial.fromJson(Map<String, dynamic> json) {
    return InventorySerial(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      productId: json['product_id'] as String,
      serialNo: json['serial_no'] as String,
      nodeId: json['node_id'] as String?,
      lotId: json['lot_id'] as String?,
      status: SerialStatus.fromWire(json['status'] as String? ?? 'in_stock'),
      unitCostMinor: (json['unit_cost_minor'] as num?)?.toInt() ?? 0,
      lastSaleId: json['last_sale_id'] as String?,
      warrantyExpiresAt: json['warranty_expires_at'] != null
          ? DateTime.tryParse(json['warranty_expires_at'] as String)
          : null,
      notes: json['notes'] as String? ?? '',
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now().toUtc(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'org_id': orgId,
    'product_id': productId,
    'serial_no': serialNo,
    'node_id': nodeId,
    'lot_id': lotId,
    'status': status.wire,
    'unit_cost_minor': unitCostMinor,
    'last_sale_id': lastSaleId,
    'warranty_expires_at': warrantyExpiresAt?.toUtc().toIso8601String(),
    'notes': notes,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'sync_seq': syncSeq,
  };
}

class ProductBomComponent {
  const ProductBomComponent({
    required this.orgId,
    required this.parentProductId,
    required this.componentProductId,
    required this.qtyBase,
    this.syncSeq = 0,
  });

  final String orgId;
  final String parentProductId;
  final String componentProductId;
  final int qtyBase;
  final int syncSeq;

  factory ProductBomComponent.fromJson(Map<String, dynamic> json) {
    return ProductBomComponent(
      orgId: json['org_id'] as String,
      parentProductId: json['parent_product_id'] as String,
      componentProductId: json['component_product_id'] as String,
      qtyBase: (json['qty_base'] as num).toInt(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toRpcJson() => {
    'component_product_id': componentProductId,
    'qty_base': qtyBase,
  };
}

class BomComponentInput {
  const BomComponentInput({
    required this.componentProductId,
    required this.qtyBase,
  });

  final String componentProductId;
  final int qtyBase;

  Map<String, dynamic> toRpcJson() => {
    'component_product_id': componentProductId,
    'qty_base': qtyBase,
  };
}

class OrgMemberPin {
  const OrgMemberPin({
    required this.orgId,
    required this.userId,
    required this.role,
    required this.pinSalt,
    required this.pinHashSha256,
    required this.updatedAt,
    this.syncSeq = 0,
  });

  final String orgId;
  final String userId;
  final String role;
  final String pinSalt;
  final String pinHashSha256;
  final DateTime updatedAt;
  final int syncSeq;

  factory OrgMemberPin.fromJson(Map<String, dynamic> json) {
    return OrgMemberPin(
      orgId: json['org_id'] as String,
      userId: json['user_id'] as String,
      role: json['role'] as String,
      pinSalt: json['pin_salt'] as String,
      pinHashSha256: json['pin_hash_sha256'] as String,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now().toUtc(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.orgId,
    this.actorUserId,
    this.authorizerUserId,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.summary = '',
    this.metadata = const {},
    required this.occurredAt,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String? actorUserId;
  final String? authorizerUserId;
  final String action;
  final String entityType;
  final String entityId;
  final String summary;
  final Map<String, dynamic> metadata;
  final DateTime occurredAt;
  final int syncSeq;

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['metadata'];
    Map<String, dynamic> parsedMeta = const {};
    if (rawMeta is Map) {
      parsedMeta = Map<String, dynamic>.from(rawMeta);
    } else if (rawMeta is String && rawMeta.isNotEmpty) {
      final decoded = jsonDecode(rawMeta);
      if (decoded is Map) {
        parsedMeta = Map<String, dynamic>.from(decoded);
      }
    }
    return AuditLogEntry(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      actorUserId: json['actor_user_id'] as String?,
      authorizerUserId: json['authorizer_user_id'] as String?,
      action: json['action'] as String,
      entityType: json['entity_type'] as String,
      entityId: json['entity_id'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      metadata: parsedMeta,
      occurredAt: json['occurred_at'] != null
          ? DateTime.parse(json['occurred_at'] as String)
          : DateTime.now().toUtc(),
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

List<String> parseSerialNosJson(dynamic raw) {
  if (raw == null) return const [];
  if (raw is List) {
    return [for (final item in raw) item.toString()];
  }
  if (raw is String && raw.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [for (final item in decoded) item.toString()];
      }
    } catch (_) {}
  }
  return const [];
}
