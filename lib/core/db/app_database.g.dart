// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $OrgSettingsTableTable extends OrgSettingsTable
    with TableInfo<$OrgSettingsTableTable, OrgSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrgSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('USD'),
  );
  static const VerificationMeta _currencySymbolMeta = const VerificationMeta(
    'currencySymbol',
  );
  @override
  late final GeneratedColumn<String> currencySymbol = GeneratedColumn<String>(
    'currency_symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(r'$'),
  );
  static const VerificationMeta _defaultTaxRateBpsMeta = const VerificationMeta(
    'defaultTaxRateBps',
  );
  @override
  late final GeneratedColumn<int> defaultTaxRateBps = GeneratedColumn<int>(
    'default_tax_rate_bps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _taxInclusiveMeta = const VerificationMeta(
    'taxInclusive',
  );
  @override
  late final GeneratedColumn<bool> taxInclusive = GeneratedColumn<bool>(
    'tax_inclusive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tax_inclusive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _receiptHeaderMeta = const VerificationMeta(
    'receiptHeader',
  );
  @override
  late final GeneratedColumn<String> receiptHeader = GeneratedColumn<String>(
    'receipt_header',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _receiptFooterMeta = const VerificationMeta(
    'receiptFooter',
  );
  @override
  late final GeneratedColumn<String> receiptFooter = GeneratedColumn<String>(
    'receipt_footer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Thank you for your business.'),
  );
  static const VerificationMeta _lowStockDefaultThresholdMeta =
      const VerificationMeta('lowStockDefaultThreshold');
  @override
  late final GeneratedColumn<int> lowStockDefaultThreshold =
      GeneratedColumn<int>(
        'low_stock_default_threshold',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(10),
      );
  static const VerificationMeta _skuPrefixMeta = const VerificationMeta(
    'skuPrefix',
  );
  @override
  late final GeneratedColumn<String> skuPrefix = GeneratedColumn<String>(
    'sku_prefix',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('SKU'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    orgId,
    currencyCode,
    currencySymbol,
    defaultTaxRateBps,
    taxInclusive,
    receiptHeader,
    receiptFooter,
    lowStockDefaultThreshold,
    skuPrefix,
    updatedAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'org_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrgSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('currency_symbol')) {
      context.handle(
        _currencySymbolMeta,
        currencySymbol.isAcceptableOrUnknown(
          data['currency_symbol']!,
          _currencySymbolMeta,
        ),
      );
    }
    if (data.containsKey('default_tax_rate_bps')) {
      context.handle(
        _defaultTaxRateBpsMeta,
        defaultTaxRateBps.isAcceptableOrUnknown(
          data['default_tax_rate_bps']!,
          _defaultTaxRateBpsMeta,
        ),
      );
    }
    if (data.containsKey('tax_inclusive')) {
      context.handle(
        _taxInclusiveMeta,
        taxInclusive.isAcceptableOrUnknown(
          data['tax_inclusive']!,
          _taxInclusiveMeta,
        ),
      );
    }
    if (data.containsKey('receipt_header')) {
      context.handle(
        _receiptHeaderMeta,
        receiptHeader.isAcceptableOrUnknown(
          data['receipt_header']!,
          _receiptHeaderMeta,
        ),
      );
    }
    if (data.containsKey('receipt_footer')) {
      context.handle(
        _receiptFooterMeta,
        receiptFooter.isAcceptableOrUnknown(
          data['receipt_footer']!,
          _receiptFooterMeta,
        ),
      );
    }
    if (data.containsKey('low_stock_default_threshold')) {
      context.handle(
        _lowStockDefaultThresholdMeta,
        lowStockDefaultThreshold.isAcceptableOrUnknown(
          data['low_stock_default_threshold']!,
          _lowStockDefaultThresholdMeta,
        ),
      );
    }
    if (data.containsKey('sku_prefix')) {
      context.handle(
        _skuPrefixMeta,
        skuPrefix.isAcceptableOrUnknown(data['sku_prefix']!, _skuPrefixMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orgId};
  @override
  OrgSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrgSettingsRow(
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      currencySymbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_symbol'],
      )!,
      defaultTaxRateBps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_tax_rate_bps'],
      )!,
      taxInclusive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tax_inclusive'],
      )!,
      receiptHeader: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_header'],
      )!,
      receiptFooter: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_footer'],
      )!,
      lowStockDefaultThreshold: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}low_stock_default_threshold'],
      )!,
      skuPrefix: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku_prefix'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $OrgSettingsTableTable createAlias(String alias) {
    return $OrgSettingsTableTable(attachedDatabase, alias);
  }
}

class OrgSettingsRow extends DataClass implements Insertable<OrgSettingsRow> {
  final String orgId;
  final String currencyCode;
  final String currencySymbol;
  final int defaultTaxRateBps;
  final bool taxInclusive;
  final String receiptHeader;
  final String receiptFooter;
  final int lowStockDefaultThreshold;
  final String skuPrefix;
  final DateTime? updatedAt;
  final int syncSeq;
  const OrgSettingsRow({
    required this.orgId,
    required this.currencyCode,
    required this.currencySymbol,
    required this.defaultTaxRateBps,
    required this.taxInclusive,
    required this.receiptHeader,
    required this.receiptFooter,
    required this.lowStockDefaultThreshold,
    required this.skuPrefix,
    this.updatedAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['org_id'] = Variable<String>(orgId);
    map['currency_code'] = Variable<String>(currencyCode);
    map['currency_symbol'] = Variable<String>(currencySymbol);
    map['default_tax_rate_bps'] = Variable<int>(defaultTaxRateBps);
    map['tax_inclusive'] = Variable<bool>(taxInclusive);
    map['receipt_header'] = Variable<String>(receiptHeader);
    map['receipt_footer'] = Variable<String>(receiptFooter);
    map['low_stock_default_threshold'] = Variable<int>(
      lowStockDefaultThreshold,
    );
    map['sku_prefix'] = Variable<String>(skuPrefix);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  OrgSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return OrgSettingsTableCompanion(
      orgId: Value(orgId),
      currencyCode: Value(currencyCode),
      currencySymbol: Value(currencySymbol),
      defaultTaxRateBps: Value(defaultTaxRateBps),
      taxInclusive: Value(taxInclusive),
      receiptHeader: Value(receiptHeader),
      receiptFooter: Value(receiptFooter),
      lowStockDefaultThreshold: Value(lowStockDefaultThreshold),
      skuPrefix: Value(skuPrefix),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory OrgSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrgSettingsRow(
      orgId: serializer.fromJson<String>(json['orgId']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      currencySymbol: serializer.fromJson<String>(json['currencySymbol']),
      defaultTaxRateBps: serializer.fromJson<int>(json['defaultTaxRateBps']),
      taxInclusive: serializer.fromJson<bool>(json['taxInclusive']),
      receiptHeader: serializer.fromJson<String>(json['receiptHeader']),
      receiptFooter: serializer.fromJson<String>(json['receiptFooter']),
      lowStockDefaultThreshold: serializer.fromJson<int>(
        json['lowStockDefaultThreshold'],
      ),
      skuPrefix: serializer.fromJson<String>(json['skuPrefix']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orgId': serializer.toJson<String>(orgId),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'currencySymbol': serializer.toJson<String>(currencySymbol),
      'defaultTaxRateBps': serializer.toJson<int>(defaultTaxRateBps),
      'taxInclusive': serializer.toJson<bool>(taxInclusive),
      'receiptHeader': serializer.toJson<String>(receiptHeader),
      'receiptFooter': serializer.toJson<String>(receiptFooter),
      'lowStockDefaultThreshold': serializer.toJson<int>(
        lowStockDefaultThreshold,
      ),
      'skuPrefix': serializer.toJson<String>(skuPrefix),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  OrgSettingsRow copyWith({
    String? orgId,
    String? currencyCode,
    String? currencySymbol,
    int? defaultTaxRateBps,
    bool? taxInclusive,
    String? receiptHeader,
    String? receiptFooter,
    int? lowStockDefaultThreshold,
    String? skuPrefix,
    Value<DateTime?> updatedAt = const Value.absent(),
    int? syncSeq,
  }) => OrgSettingsRow(
    orgId: orgId ?? this.orgId,
    currencyCode: currencyCode ?? this.currencyCode,
    currencySymbol: currencySymbol ?? this.currencySymbol,
    defaultTaxRateBps: defaultTaxRateBps ?? this.defaultTaxRateBps,
    taxInclusive: taxInclusive ?? this.taxInclusive,
    receiptHeader: receiptHeader ?? this.receiptHeader,
    receiptFooter: receiptFooter ?? this.receiptFooter,
    lowStockDefaultThreshold:
        lowStockDefaultThreshold ?? this.lowStockDefaultThreshold,
    skuPrefix: skuPrefix ?? this.skuPrefix,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  OrgSettingsRow copyWithCompanion(OrgSettingsTableCompanion data) {
    return OrgSettingsRow(
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      currencySymbol: data.currencySymbol.present
          ? data.currencySymbol.value
          : this.currencySymbol,
      defaultTaxRateBps: data.defaultTaxRateBps.present
          ? data.defaultTaxRateBps.value
          : this.defaultTaxRateBps,
      taxInclusive: data.taxInclusive.present
          ? data.taxInclusive.value
          : this.taxInclusive,
      receiptHeader: data.receiptHeader.present
          ? data.receiptHeader.value
          : this.receiptHeader,
      receiptFooter: data.receiptFooter.present
          ? data.receiptFooter.value
          : this.receiptFooter,
      lowStockDefaultThreshold: data.lowStockDefaultThreshold.present
          ? data.lowStockDefaultThreshold.value
          : this.lowStockDefaultThreshold,
      skuPrefix: data.skuPrefix.present ? data.skuPrefix.value : this.skuPrefix,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrgSettingsRow(')
          ..write('orgId: $orgId, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencySymbol: $currencySymbol, ')
          ..write('defaultTaxRateBps: $defaultTaxRateBps, ')
          ..write('taxInclusive: $taxInclusive, ')
          ..write('receiptHeader: $receiptHeader, ')
          ..write('receiptFooter: $receiptFooter, ')
          ..write('lowStockDefaultThreshold: $lowStockDefaultThreshold, ')
          ..write('skuPrefix: $skuPrefix, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    orgId,
    currencyCode,
    currencySymbol,
    defaultTaxRateBps,
    taxInclusive,
    receiptHeader,
    receiptFooter,
    lowStockDefaultThreshold,
    skuPrefix,
    updatedAt,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrgSettingsRow &&
          other.orgId == this.orgId &&
          other.currencyCode == this.currencyCode &&
          other.currencySymbol == this.currencySymbol &&
          other.defaultTaxRateBps == this.defaultTaxRateBps &&
          other.taxInclusive == this.taxInclusive &&
          other.receiptHeader == this.receiptHeader &&
          other.receiptFooter == this.receiptFooter &&
          other.lowStockDefaultThreshold == this.lowStockDefaultThreshold &&
          other.skuPrefix == this.skuPrefix &&
          other.updatedAt == this.updatedAt &&
          other.syncSeq == this.syncSeq);
}

class OrgSettingsTableCompanion extends UpdateCompanion<OrgSettingsRow> {
  final Value<String> orgId;
  final Value<String> currencyCode;
  final Value<String> currencySymbol;
  final Value<int> defaultTaxRateBps;
  final Value<bool> taxInclusive;
  final Value<String> receiptHeader;
  final Value<String> receiptFooter;
  final Value<int> lowStockDefaultThreshold;
  final Value<String> skuPrefix;
  final Value<DateTime?> updatedAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const OrgSettingsTableCompanion({
    this.orgId = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencySymbol = const Value.absent(),
    this.defaultTaxRateBps = const Value.absent(),
    this.taxInclusive = const Value.absent(),
    this.receiptHeader = const Value.absent(),
    this.receiptFooter = const Value.absent(),
    this.lowStockDefaultThreshold = const Value.absent(),
    this.skuPrefix = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrgSettingsTableCompanion.insert({
    required String orgId,
    this.currencyCode = const Value.absent(),
    this.currencySymbol = const Value.absent(),
    this.defaultTaxRateBps = const Value.absent(),
    this.taxInclusive = const Value.absent(),
    this.receiptHeader = const Value.absent(),
    this.receiptFooter = const Value.absent(),
    this.lowStockDefaultThreshold = const Value.absent(),
    this.skuPrefix = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : orgId = Value(orgId);
  static Insertable<OrgSettingsRow> custom({
    Expression<String>? orgId,
    Expression<String>? currencyCode,
    Expression<String>? currencySymbol,
    Expression<int>? defaultTaxRateBps,
    Expression<bool>? taxInclusive,
    Expression<String>? receiptHeader,
    Expression<String>? receiptFooter,
    Expression<int>? lowStockDefaultThreshold,
    Expression<String>? skuPrefix,
    Expression<DateTime>? updatedAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orgId != null) 'org_id': orgId,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (currencySymbol != null) 'currency_symbol': currencySymbol,
      if (defaultTaxRateBps != null) 'default_tax_rate_bps': defaultTaxRateBps,
      if (taxInclusive != null) 'tax_inclusive': taxInclusive,
      if (receiptHeader != null) 'receipt_header': receiptHeader,
      if (receiptFooter != null) 'receipt_footer': receiptFooter,
      if (lowStockDefaultThreshold != null)
        'low_stock_default_threshold': lowStockDefaultThreshold,
      if (skuPrefix != null) 'sku_prefix': skuPrefix,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrgSettingsTableCompanion copyWith({
    Value<String>? orgId,
    Value<String>? currencyCode,
    Value<String>? currencySymbol,
    Value<int>? defaultTaxRateBps,
    Value<bool>? taxInclusive,
    Value<String>? receiptHeader,
    Value<String>? receiptFooter,
    Value<int>? lowStockDefaultThreshold,
    Value<String>? skuPrefix,
    Value<DateTime?>? updatedAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return OrgSettingsTableCompanion(
      orgId: orgId ?? this.orgId,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      defaultTaxRateBps: defaultTaxRateBps ?? this.defaultTaxRateBps,
      taxInclusive: taxInclusive ?? this.taxInclusive,
      receiptHeader: receiptHeader ?? this.receiptHeader,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      lowStockDefaultThreshold:
          lowStockDefaultThreshold ?? this.lowStockDefaultThreshold,
      skuPrefix: skuPrefix ?? this.skuPrefix,
      updatedAt: updatedAt ?? this.updatedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (currencySymbol.present) {
      map['currency_symbol'] = Variable<String>(currencySymbol.value);
    }
    if (defaultTaxRateBps.present) {
      map['default_tax_rate_bps'] = Variable<int>(defaultTaxRateBps.value);
    }
    if (taxInclusive.present) {
      map['tax_inclusive'] = Variable<bool>(taxInclusive.value);
    }
    if (receiptHeader.present) {
      map['receipt_header'] = Variable<String>(receiptHeader.value);
    }
    if (receiptFooter.present) {
      map['receipt_footer'] = Variable<String>(receiptFooter.value);
    }
    if (lowStockDefaultThreshold.present) {
      map['low_stock_default_threshold'] = Variable<int>(
        lowStockDefaultThreshold.value,
      );
    }
    if (skuPrefix.present) {
      map['sku_prefix'] = Variable<String>(skuPrefix.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrgSettingsTableCompanion(')
          ..write('orgId: $orgId, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencySymbol: $currencySymbol, ')
          ..write('defaultTaxRateBps: $defaultTaxRateBps, ')
          ..write('taxInclusive: $taxInclusive, ')
          ..write('receiptHeader: $receiptHeader, ')
          ..write('receiptFooter: $receiptFooter, ')
          ..write('lowStockDefaultThreshold: $lowStockDefaultThreshold, ')
          ..write('skuPrefix: $skuPrefix, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductCategoriesTableTable extends ProductCategoriesTable
    with TableInfo<$ProductCategoriesTableTable, ProductCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductCategoriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'color_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('#1D4ED8'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    code,
    name,
    colorHex,
    isActive,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductCategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color_hex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductCategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_hex'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $ProductCategoriesTableTable createAlias(String alias) {
    return $ProductCategoriesTableTable(attachedDatabase, alias);
  }
}

class ProductCategoryRow extends DataClass
    implements Insertable<ProductCategoryRow> {
  final String id;
  final String orgId;
  final String code;
  final String name;
  final String colorHex;
  final bool isActive;
  final int syncSeq;
  const ProductCategoryRow({
    required this.id,
    required this.orgId,
    required this.code,
    required this.name,
    required this.colorHex,
    required this.isActive,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['color_hex'] = Variable<String>(colorHex);
    map['is_active'] = Variable<bool>(isActive);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  ProductCategoriesTableCompanion toCompanion(bool nullToAbsent) {
    return ProductCategoriesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      code: Value(code),
      name: Value(name),
      colorHex: Value(colorHex),
      isActive: Value(isActive),
      syncSeq: Value(syncSeq),
    );
  }

  factory ProductCategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductCategoryRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'colorHex': serializer.toJson<String>(colorHex),
      'isActive': serializer.toJson<bool>(isActive),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  ProductCategoryRow copyWith({
    String? id,
    String? orgId,
    String? code,
    String? name,
    String? colorHex,
    bool? isActive,
    int? syncSeq,
  }) => ProductCategoryRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    code: code ?? this.code,
    name: name ?? this.name,
    colorHex: colorHex ?? this.colorHex,
    isActive: isActive ?? this.isActive,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  ProductCategoryRow copyWithCompanion(ProductCategoriesTableCompanion data) {
    return ProductCategoryRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductCategoryRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('colorHex: $colorHex, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, orgId, code, name, colorHex, isActive, syncSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductCategoryRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.code == this.code &&
          other.name == this.name &&
          other.colorHex == this.colorHex &&
          other.isActive == this.isActive &&
          other.syncSeq == this.syncSeq);
}

class ProductCategoriesTableCompanion
    extends UpdateCompanion<ProductCategoryRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> code;
  final Value<String> name;
  final Value<String> colorHex;
  final Value<bool> isActive;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const ProductCategoriesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductCategoriesTableCompanion.insert({
    required String id,
    required String orgId,
    required String code,
    required String name,
    this.colorHex = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       code = Value(code),
       name = Value(name);
  static Insertable<ProductCategoryRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? colorHex,
    Expression<bool>? isActive,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (colorHex != null) 'color_hex': colorHex,
      if (isActive != null) 'is_active': isActive,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductCategoriesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? code,
    Value<String>? name,
    Value<String>? colorHex,
    Value<bool>? isActive,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return ProductCategoriesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      code: code ?? this.code,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      isActive: isActive ?? this.isActive,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductCategoriesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('colorHex: $colorHex, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockNodesTableTable extends StockNodesTable
    with TableInfo<$StockNodesTableTable, StockNodeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockNodesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nodeTypeMeta = const VerificationMeta(
    'nodeType',
  );
  @override
  late final GeneratedColumn<String> nodeType = GeneratedColumn<String>(
    'node_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isSystemMeta = const VerificationMeta(
    'isSystem',
  );
  @override
  late final GeneratedColumn<bool> isSystem = GeneratedColumn<bool>(
    'is_system',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_system" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _allowNegativeStockMeta =
      const VerificationMeta('allowNegativeStock');
  @override
  late final GeneratedColumn<bool> allowNegativeStock = GeneratedColumn<bool>(
    'allow_negative_stock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_negative_stock" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    parentId,
    nodeType,
    code,
    name,
    isSystem,
    allowNegativeStock,
    isActive,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_nodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockNodeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('node_type')) {
      context.handle(
        _nodeTypeMeta,
        nodeType.isAcceptableOrUnknown(data['node_type']!, _nodeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeTypeMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_system')) {
      context.handle(
        _isSystemMeta,
        isSystem.isAcceptableOrUnknown(data['is_system']!, _isSystemMeta),
      );
    }
    if (data.containsKey('allow_negative_stock')) {
      context.handle(
        _allowNegativeStockMeta,
        allowNegativeStock.isAcceptableOrUnknown(
          data['allow_negative_stock']!,
          _allowNegativeStockMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockNodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockNodeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      nodeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_type'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_system'],
      )!,
      allowNegativeStock: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_negative_stock'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StockNodesTableTable createAlias(String alias) {
    return $StockNodesTableTable(attachedDatabase, alias);
  }
}

class StockNodeRow extends DataClass implements Insertable<StockNodeRow> {
  final String id;
  final String orgId;
  final String? parentId;
  final String nodeType;
  final String code;
  final String name;
  final bool isSystem;
  final bool allowNegativeStock;
  final bool isActive;
  final int syncSeq;
  const StockNodeRow({
    required this.id,
    required this.orgId,
    this.parentId,
    required this.nodeType,
    required this.code,
    required this.name,
    required this.isSystem,
    required this.allowNegativeStock,
    required this.isActive,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['node_type'] = Variable<String>(nodeType);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['is_system'] = Variable<bool>(isSystem);
    map['allow_negative_stock'] = Variable<bool>(allowNegativeStock);
    map['is_active'] = Variable<bool>(isActive);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StockNodesTableCompanion toCompanion(bool nullToAbsent) {
    return StockNodesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      nodeType: Value(nodeType),
      code: Value(code),
      name: Value(name),
      isSystem: Value(isSystem),
      allowNegativeStock: Value(allowNegativeStock),
      isActive: Value(isActive),
      syncSeq: Value(syncSeq),
    );
  }

  factory StockNodeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockNodeRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      nodeType: serializer.fromJson<String>(json['nodeType']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      isSystem: serializer.fromJson<bool>(json['isSystem']),
      allowNegativeStock: serializer.fromJson<bool>(json['allowNegativeStock']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'parentId': serializer.toJson<String?>(parentId),
      'nodeType': serializer.toJson<String>(nodeType),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'isSystem': serializer.toJson<bool>(isSystem),
      'allowNegativeStock': serializer.toJson<bool>(allowNegativeStock),
      'isActive': serializer.toJson<bool>(isActive),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StockNodeRow copyWith({
    String? id,
    String? orgId,
    Value<String?> parentId = const Value.absent(),
    String? nodeType,
    String? code,
    String? name,
    bool? isSystem,
    bool? allowNegativeStock,
    bool? isActive,
    int? syncSeq,
  }) => StockNodeRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    parentId: parentId.present ? parentId.value : this.parentId,
    nodeType: nodeType ?? this.nodeType,
    code: code ?? this.code,
    name: name ?? this.name,
    isSystem: isSystem ?? this.isSystem,
    allowNegativeStock: allowNegativeStock ?? this.allowNegativeStock,
    isActive: isActive ?? this.isActive,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StockNodeRow copyWithCompanion(StockNodesTableCompanion data) {
    return StockNodeRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      nodeType: data.nodeType.present ? data.nodeType.value : this.nodeType,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      isSystem: data.isSystem.present ? data.isSystem.value : this.isSystem,
      allowNegativeStock: data.allowNegativeStock.present
          ? data.allowNegativeStock.value
          : this.allowNegativeStock,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockNodeRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('parentId: $parentId, ')
          ..write('nodeType: $nodeType, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('isSystem: $isSystem, ')
          ..write('allowNegativeStock: $allowNegativeStock, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    parentId,
    nodeType,
    code,
    name,
    isSystem,
    allowNegativeStock,
    isActive,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockNodeRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.parentId == this.parentId &&
          other.nodeType == this.nodeType &&
          other.code == this.code &&
          other.name == this.name &&
          other.isSystem == this.isSystem &&
          other.allowNegativeStock == this.allowNegativeStock &&
          other.isActive == this.isActive &&
          other.syncSeq == this.syncSeq);
}

class StockNodesTableCompanion extends UpdateCompanion<StockNodeRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String?> parentId;
  final Value<String> nodeType;
  final Value<String> code;
  final Value<String> name;
  final Value<bool> isSystem;
  final Value<bool> allowNegativeStock;
  final Value<bool> isActive;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StockNodesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.nodeType = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.allowNegativeStock = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockNodesTableCompanion.insert({
    required String id,
    required String orgId,
    this.parentId = const Value.absent(),
    required String nodeType,
    required String code,
    required String name,
    this.isSystem = const Value.absent(),
    this.allowNegativeStock = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       nodeType = Value(nodeType),
       code = Value(code),
       name = Value(name);
  static Insertable<StockNodeRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? parentId,
    Expression<String>? nodeType,
    Expression<String>? code,
    Expression<String>? name,
    Expression<bool>? isSystem,
    Expression<bool>? allowNegativeStock,
    Expression<bool>? isActive,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (parentId != null) 'parent_id': parentId,
      if (nodeType != null) 'node_type': nodeType,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (isSystem != null) 'is_system': isSystem,
      if (allowNegativeStock != null)
        'allow_negative_stock': allowNegativeStock,
      if (isActive != null) 'is_active': isActive,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockNodesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String?>? parentId,
    Value<String>? nodeType,
    Value<String>? code,
    Value<String>? name,
    Value<bool>? isSystem,
    Value<bool>? allowNegativeStock,
    Value<bool>? isActive,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StockNodesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      parentId: parentId ?? this.parentId,
      nodeType: nodeType ?? this.nodeType,
      code: code ?? this.code,
      name: name ?? this.name,
      isSystem: isSystem ?? this.isSystem,
      allowNegativeStock: allowNegativeStock ?? this.allowNegativeStock,
      isActive: isActive ?? this.isActive,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (nodeType.present) {
      map['node_type'] = Variable<String>(nodeType.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isSystem.present) {
      map['is_system'] = Variable<bool>(isSystem.value);
    }
    if (allowNegativeStock.present) {
      map['allow_negative_stock'] = Variable<bool>(allowNegativeStock.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockNodesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('parentId: $parentId, ')
          ..write('nodeType: $nodeType, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('isSystem: $isSystem, ')
          ..write('allowNegativeStock: $allowNegativeStock, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PosTerminalsTableTable extends PosTerminalsTable
    with TableInfo<$PosTerminalsTableTable, PosTerminalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PosTerminalsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationNodeIdMeta = const VerificationMeta(
    'locationNodeId',
  );
  @override
  late final GeneratedColumn<String> locationNodeId = GeneratedColumn<String>(
    'location_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockNodeIdMeta = const VerificationMeta(
    'stockNodeId',
  );
  @override
  late final GeneratedColumn<String> stockNodeId = GeneratedColumn<String>(
    'stock_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    locationNodeId,
    stockNodeId,
    code,
    name,
    isActive,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pos_terminals';
  @override
  VerificationContext validateIntegrity(
    Insertable<PosTerminalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('location_node_id')) {
      context.handle(
        _locationNodeIdMeta,
        locationNodeId.isAcceptableOrUnknown(
          data['location_node_id']!,
          _locationNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_locationNodeIdMeta);
    }
    if (data.containsKey('stock_node_id')) {
      context.handle(
        _stockNodeIdMeta,
        stockNodeId.isAcceptableOrUnknown(
          data['stock_node_id']!,
          _stockNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stockNodeIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PosTerminalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PosTerminalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      locationNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_node_id'],
      )!,
      stockNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_node_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $PosTerminalsTableTable createAlias(String alias) {
    return $PosTerminalsTableTable(attachedDatabase, alias);
  }
}

class PosTerminalRow extends DataClass implements Insertable<PosTerminalRow> {
  final String id;
  final String orgId;
  final String locationNodeId;
  final String stockNodeId;
  final String code;
  final String name;
  final bool isActive;
  final int syncSeq;
  const PosTerminalRow({
    required this.id,
    required this.orgId,
    required this.locationNodeId,
    required this.stockNodeId,
    required this.code,
    required this.name,
    required this.isActive,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['location_node_id'] = Variable<String>(locationNodeId);
    map['stock_node_id'] = Variable<String>(stockNodeId);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['is_active'] = Variable<bool>(isActive);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  PosTerminalsTableCompanion toCompanion(bool nullToAbsent) {
    return PosTerminalsTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      locationNodeId: Value(locationNodeId),
      stockNodeId: Value(stockNodeId),
      code: Value(code),
      name: Value(name),
      isActive: Value(isActive),
      syncSeq: Value(syncSeq),
    );
  }

  factory PosTerminalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PosTerminalRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      locationNodeId: serializer.fromJson<String>(json['locationNodeId']),
      stockNodeId: serializer.fromJson<String>(json['stockNodeId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'locationNodeId': serializer.toJson<String>(locationNodeId),
      'stockNodeId': serializer.toJson<String>(stockNodeId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'isActive': serializer.toJson<bool>(isActive),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  PosTerminalRow copyWith({
    String? id,
    String? orgId,
    String? locationNodeId,
    String? stockNodeId,
    String? code,
    String? name,
    bool? isActive,
    int? syncSeq,
  }) => PosTerminalRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    locationNodeId: locationNodeId ?? this.locationNodeId,
    stockNodeId: stockNodeId ?? this.stockNodeId,
    code: code ?? this.code,
    name: name ?? this.name,
    isActive: isActive ?? this.isActive,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  PosTerminalRow copyWithCompanion(PosTerminalsTableCompanion data) {
    return PosTerminalRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      locationNodeId: data.locationNodeId.present
          ? data.locationNodeId.value
          : this.locationNodeId,
      stockNodeId: data.stockNodeId.present
          ? data.stockNodeId.value
          : this.stockNodeId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PosTerminalRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('locationNodeId: $locationNodeId, ')
          ..write('stockNodeId: $stockNodeId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    locationNodeId,
    stockNodeId,
    code,
    name,
    isActive,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PosTerminalRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.locationNodeId == this.locationNodeId &&
          other.stockNodeId == this.stockNodeId &&
          other.code == this.code &&
          other.name == this.name &&
          other.isActive == this.isActive &&
          other.syncSeq == this.syncSeq);
}

class PosTerminalsTableCompanion extends UpdateCompanion<PosTerminalRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> locationNodeId;
  final Value<String> stockNodeId;
  final Value<String> code;
  final Value<String> name;
  final Value<bool> isActive;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const PosTerminalsTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.locationNodeId = const Value.absent(),
    this.stockNodeId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PosTerminalsTableCompanion.insert({
    required String id,
    required String orgId,
    required String locationNodeId,
    required String stockNodeId,
    required String code,
    required String name,
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       locationNodeId = Value(locationNodeId),
       stockNodeId = Value(stockNodeId),
       code = Value(code),
       name = Value(name);
  static Insertable<PosTerminalRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? locationNodeId,
    Expression<String>? stockNodeId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<bool>? isActive,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (locationNodeId != null) 'location_node_id': locationNodeId,
      if (stockNodeId != null) 'stock_node_id': stockNodeId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (isActive != null) 'is_active': isActive,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PosTerminalsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? locationNodeId,
    Value<String>? stockNodeId,
    Value<String>? code,
    Value<String>? name,
    Value<bool>? isActive,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return PosTerminalsTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      locationNodeId: locationNodeId ?? this.locationNodeId,
      stockNodeId: stockNodeId ?? this.stockNodeId,
      code: code ?? this.code,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (locationNodeId.present) {
      map['location_node_id'] = Variable<String>(locationNodeId.value);
    }
    if (stockNodeId.present) {
      map['stock_node_id'] = Variable<String>(stockNodeId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PosTerminalsTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('locationNodeId: $locationNodeId, ')
          ..write('stockNodeId: $stockNodeId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductsTableTable extends ProductsTable
    with TableInfo<$ProductsTableTable, ProductRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUomMeta = const VerificationMeta(
    'baseUom',
  );
  @override
  late final GeneratedColumn<String> baseUom = GeneratedColumn<String>(
    'base_uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pcs'),
  );
  static const VerificationMeta _costMinorMeta = const VerificationMeta(
    'costMinor',
  );
  @override
  late final GeneratedColumn<int> costMinor = GeneratedColumn<int>(
    'cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _priceMinorMeta = const VerificationMeta(
    'priceMinor',
  );
  @override
  late final GeneratedColumn<int> priceMinor = GeneratedColumn<int>(
    'price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxRateBpsMeta = const VerificationMeta(
    'taxRateBps',
  );
  @override
  late final GeneratedColumn<int> taxRateBps = GeneratedColumn<int>(
    'tax_rate_bps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackLotsMeta = const VerificationMeta(
    'trackLots',
  );
  @override
  late final GeneratedColumn<bool> trackLots = GeneratedColumn<bool>(
    'track_lots',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("track_lots" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reorderPointBaseMeta = const VerificationMeta(
    'reorderPointBase',
  );
  @override
  late final GeneratedColumn<int> reorderPointBase = GeneratedColumn<int>(
    'reorder_point_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reorderQtyBaseMeta = const VerificationMeta(
    'reorderQtyBase',
  );
  @override
  late final GeneratedColumn<int> reorderQtyBase = GeneratedColumn<int>(
    'reorder_qty_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    sku,
    name,
    baseUom,
    costMinor,
    priceMinor,
    isActive,
    syncSeq,
    categoryId,
    taxRateBps,
    trackLots,
    reorderPointBase,
    reorderQtyBase,
    description,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'products';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('base_uom')) {
      context.handle(
        _baseUomMeta,
        baseUom.isAcceptableOrUnknown(data['base_uom']!, _baseUomMeta),
      );
    }
    if (data.containsKey('cost_minor')) {
      context.handle(
        _costMinorMeta,
        costMinor.isAcceptableOrUnknown(data['cost_minor']!, _costMinorMeta),
      );
    }
    if (data.containsKey('price_minor')) {
      context.handle(
        _priceMinorMeta,
        priceMinor.isAcceptableOrUnknown(data['price_minor']!, _priceMinorMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('tax_rate_bps')) {
      context.handle(
        _taxRateBpsMeta,
        taxRateBps.isAcceptableOrUnknown(
          data['tax_rate_bps']!,
          _taxRateBpsMeta,
        ),
      );
    }
    if (data.containsKey('track_lots')) {
      context.handle(
        _trackLotsMeta,
        trackLots.isAcceptableOrUnknown(data['track_lots']!, _trackLotsMeta),
      );
    }
    if (data.containsKey('reorder_point_base')) {
      context.handle(
        _reorderPointBaseMeta,
        reorderPointBase.isAcceptableOrUnknown(
          data['reorder_point_base']!,
          _reorderPointBaseMeta,
        ),
      );
    }
    if (data.containsKey('reorder_qty_base')) {
      context.handle(
        _reorderQtyBaseMeta,
        reorderQtyBase.isAcceptableOrUnknown(
          data['reorder_qty_base']!,
          _reorderQtyBaseMeta,
        ),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      baseUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_uom'],
      )!,
      costMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cost_minor'],
      )!,
      priceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_minor'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      taxRateBps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_rate_bps'],
      ),
      trackLots: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}track_lots'],
      )!,
      reorderPointBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reorder_point_base'],
      )!,
      reorderQtyBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reorder_qty_base'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
    );
  }

  @override
  $ProductsTableTable createAlias(String alias) {
    return $ProductsTableTable(attachedDatabase, alias);
  }
}

class ProductRow extends DataClass implements Insertable<ProductRow> {
  final String id;
  final String orgId;
  final String sku;
  final String name;
  final String baseUom;
  final int costMinor;
  final int priceMinor;
  final bool isActive;
  final int syncSeq;
  final String? categoryId;
  final int? taxRateBps;
  final bool trackLots;
  final int reorderPointBase;
  final int reorderQtyBase;
  final String description;
  const ProductRow({
    required this.id,
    required this.orgId,
    required this.sku,
    required this.name,
    required this.baseUom,
    required this.costMinor,
    required this.priceMinor,
    required this.isActive,
    required this.syncSeq,
    this.categoryId,
    this.taxRateBps,
    required this.trackLots,
    required this.reorderPointBase,
    required this.reorderQtyBase,
    required this.description,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['sku'] = Variable<String>(sku);
    map['name'] = Variable<String>(name);
    map['base_uom'] = Variable<String>(baseUom);
    map['cost_minor'] = Variable<int>(costMinor);
    map['price_minor'] = Variable<int>(priceMinor);
    map['is_active'] = Variable<bool>(isActive);
    map['sync_seq'] = Variable<int>(syncSeq);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || taxRateBps != null) {
      map['tax_rate_bps'] = Variable<int>(taxRateBps);
    }
    map['track_lots'] = Variable<bool>(trackLots);
    map['reorder_point_base'] = Variable<int>(reorderPointBase);
    map['reorder_qty_base'] = Variable<int>(reorderQtyBase);
    map['description'] = Variable<String>(description);
    return map;
  }

  ProductsTableCompanion toCompanion(bool nullToAbsent) {
    return ProductsTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      sku: Value(sku),
      name: Value(name),
      baseUom: Value(baseUom),
      costMinor: Value(costMinor),
      priceMinor: Value(priceMinor),
      isActive: Value(isActive),
      syncSeq: Value(syncSeq),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      taxRateBps: taxRateBps == null && nullToAbsent
          ? const Value.absent()
          : Value(taxRateBps),
      trackLots: Value(trackLots),
      reorderPointBase: Value(reorderPointBase),
      reorderQtyBase: Value(reorderQtyBase),
      description: Value(description),
    );
  }

  factory ProductRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      sku: serializer.fromJson<String>(json['sku']),
      name: serializer.fromJson<String>(json['name']),
      baseUom: serializer.fromJson<String>(json['baseUom']),
      costMinor: serializer.fromJson<int>(json['costMinor']),
      priceMinor: serializer.fromJson<int>(json['priceMinor']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      taxRateBps: serializer.fromJson<int?>(json['taxRateBps']),
      trackLots: serializer.fromJson<bool>(json['trackLots']),
      reorderPointBase: serializer.fromJson<int>(json['reorderPointBase']),
      reorderQtyBase: serializer.fromJson<int>(json['reorderQtyBase']),
      description: serializer.fromJson<String>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'sku': serializer.toJson<String>(sku),
      'name': serializer.toJson<String>(name),
      'baseUom': serializer.toJson<String>(baseUom),
      'costMinor': serializer.toJson<int>(costMinor),
      'priceMinor': serializer.toJson<int>(priceMinor),
      'isActive': serializer.toJson<bool>(isActive),
      'syncSeq': serializer.toJson<int>(syncSeq),
      'categoryId': serializer.toJson<String?>(categoryId),
      'taxRateBps': serializer.toJson<int?>(taxRateBps),
      'trackLots': serializer.toJson<bool>(trackLots),
      'reorderPointBase': serializer.toJson<int>(reorderPointBase),
      'reorderQtyBase': serializer.toJson<int>(reorderQtyBase),
      'description': serializer.toJson<String>(description),
    };
  }

  ProductRow copyWith({
    String? id,
    String? orgId,
    String? sku,
    String? name,
    String? baseUom,
    int? costMinor,
    int? priceMinor,
    bool? isActive,
    int? syncSeq,
    Value<String?> categoryId = const Value.absent(),
    Value<int?> taxRateBps = const Value.absent(),
    bool? trackLots,
    int? reorderPointBase,
    int? reorderQtyBase,
    String? description,
  }) => ProductRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    sku: sku ?? this.sku,
    name: name ?? this.name,
    baseUom: baseUom ?? this.baseUom,
    costMinor: costMinor ?? this.costMinor,
    priceMinor: priceMinor ?? this.priceMinor,
    isActive: isActive ?? this.isActive,
    syncSeq: syncSeq ?? this.syncSeq,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    taxRateBps: taxRateBps.present ? taxRateBps.value : this.taxRateBps,
    trackLots: trackLots ?? this.trackLots,
    reorderPointBase: reorderPointBase ?? this.reorderPointBase,
    reorderQtyBase: reorderQtyBase ?? this.reorderQtyBase,
    description: description ?? this.description,
  );
  ProductRow copyWithCompanion(ProductsTableCompanion data) {
    return ProductRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      sku: data.sku.present ? data.sku.value : this.sku,
      name: data.name.present ? data.name.value : this.name,
      baseUom: data.baseUom.present ? data.baseUom.value : this.baseUom,
      costMinor: data.costMinor.present ? data.costMinor.value : this.costMinor,
      priceMinor: data.priceMinor.present
          ? data.priceMinor.value
          : this.priceMinor,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      taxRateBps: data.taxRateBps.present
          ? data.taxRateBps.value
          : this.taxRateBps,
      trackLots: data.trackLots.present ? data.trackLots.value : this.trackLots,
      reorderPointBase: data.reorderPointBase.present
          ? data.reorderPointBase.value
          : this.reorderPointBase,
      reorderQtyBase: data.reorderQtyBase.present
          ? data.reorderQtyBase.value
          : this.reorderQtyBase,
      description: data.description.present
          ? data.description.value
          : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('baseUom: $baseUom, ')
          ..write('costMinor: $costMinor, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('categoryId: $categoryId, ')
          ..write('taxRateBps: $taxRateBps, ')
          ..write('trackLots: $trackLots, ')
          ..write('reorderPointBase: $reorderPointBase, ')
          ..write('reorderQtyBase: $reorderQtyBase, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    sku,
    name,
    baseUom,
    costMinor,
    priceMinor,
    isActive,
    syncSeq,
    categoryId,
    taxRateBps,
    trackLots,
    reorderPointBase,
    reorderQtyBase,
    description,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.sku == this.sku &&
          other.name == this.name &&
          other.baseUom == this.baseUom &&
          other.costMinor == this.costMinor &&
          other.priceMinor == this.priceMinor &&
          other.isActive == this.isActive &&
          other.syncSeq == this.syncSeq &&
          other.categoryId == this.categoryId &&
          other.taxRateBps == this.taxRateBps &&
          other.trackLots == this.trackLots &&
          other.reorderPointBase == this.reorderPointBase &&
          other.reorderQtyBase == this.reorderQtyBase &&
          other.description == this.description);
}

class ProductsTableCompanion extends UpdateCompanion<ProductRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> sku;
  final Value<String> name;
  final Value<String> baseUom;
  final Value<int> costMinor;
  final Value<int> priceMinor;
  final Value<bool> isActive;
  final Value<int> syncSeq;
  final Value<String?> categoryId;
  final Value<int?> taxRateBps;
  final Value<bool> trackLots;
  final Value<int> reorderPointBase;
  final Value<int> reorderQtyBase;
  final Value<String> description;
  final Value<int> rowid;
  const ProductsTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.sku = const Value.absent(),
    this.name = const Value.absent(),
    this.baseUom = const Value.absent(),
    this.costMinor = const Value.absent(),
    this.priceMinor = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.taxRateBps = const Value.absent(),
    this.trackLots = const Value.absent(),
    this.reorderPointBase = const Value.absent(),
    this.reorderQtyBase = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductsTableCompanion.insert({
    required String id,
    required String orgId,
    required String sku,
    required String name,
    this.baseUom = const Value.absent(),
    this.costMinor = const Value.absent(),
    this.priceMinor = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.taxRateBps = const Value.absent(),
    this.trackLots = const Value.absent(),
    this.reorderPointBase = const Value.absent(),
    this.reorderQtyBase = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       sku = Value(sku),
       name = Value(name);
  static Insertable<ProductRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? sku,
    Expression<String>? name,
    Expression<String>? baseUom,
    Expression<int>? costMinor,
    Expression<int>? priceMinor,
    Expression<bool>? isActive,
    Expression<int>? syncSeq,
    Expression<String>? categoryId,
    Expression<int>? taxRateBps,
    Expression<bool>? trackLots,
    Expression<int>? reorderPointBase,
    Expression<int>? reorderQtyBase,
    Expression<String>? description,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (sku != null) 'sku': sku,
      if (name != null) 'name': name,
      if (baseUom != null) 'base_uom': baseUom,
      if (costMinor != null) 'cost_minor': costMinor,
      if (priceMinor != null) 'price_minor': priceMinor,
      if (isActive != null) 'is_active': isActive,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (categoryId != null) 'category_id': categoryId,
      if (taxRateBps != null) 'tax_rate_bps': taxRateBps,
      if (trackLots != null) 'track_lots': trackLots,
      if (reorderPointBase != null) 'reorder_point_base': reorderPointBase,
      if (reorderQtyBase != null) 'reorder_qty_base': reorderQtyBase,
      if (description != null) 'description': description,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? sku,
    Value<String>? name,
    Value<String>? baseUom,
    Value<int>? costMinor,
    Value<int>? priceMinor,
    Value<bool>? isActive,
    Value<int>? syncSeq,
    Value<String?>? categoryId,
    Value<int?>? taxRateBps,
    Value<bool>? trackLots,
    Value<int>? reorderPointBase,
    Value<int>? reorderQtyBase,
    Value<String>? description,
    Value<int>? rowid,
  }) {
    return ProductsTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      baseUom: baseUom ?? this.baseUom,
      costMinor: costMinor ?? this.costMinor,
      priceMinor: priceMinor ?? this.priceMinor,
      isActive: isActive ?? this.isActive,
      syncSeq: syncSeq ?? this.syncSeq,
      categoryId: categoryId ?? this.categoryId,
      taxRateBps: taxRateBps ?? this.taxRateBps,
      trackLots: trackLots ?? this.trackLots,
      reorderPointBase: reorderPointBase ?? this.reorderPointBase,
      reorderQtyBase: reorderQtyBase ?? this.reorderQtyBase,
      description: description ?? this.description,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (baseUom.present) {
      map['base_uom'] = Variable<String>(baseUom.value);
    }
    if (costMinor.present) {
      map['cost_minor'] = Variable<int>(costMinor.value);
    }
    if (priceMinor.present) {
      map['price_minor'] = Variable<int>(priceMinor.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (taxRateBps.present) {
      map['tax_rate_bps'] = Variable<int>(taxRateBps.value);
    }
    if (trackLots.present) {
      map['track_lots'] = Variable<bool>(trackLots.value);
    }
    if (reorderPointBase.present) {
      map['reorder_point_base'] = Variable<int>(reorderPointBase.value);
    }
    if (reorderQtyBase.present) {
      map['reorder_qty_base'] = Variable<int>(reorderQtyBase.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('baseUom: $baseUom, ')
          ..write('costMinor: $costMinor, ')
          ..write('priceMinor: $priceMinor, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('categoryId: $categoryId, ')
          ..write('taxRateBps: $taxRateBps, ')
          ..write('trackLots: $trackLots, ')
          ..write('reorderPointBase: $reorderPointBase, ')
          ..write('reorderQtyBase: $reorderQtyBase, ')
          ..write('description: $description, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductUomsTableTable extends ProductUomsTable
    with TableInfo<$ProductUomsTableTable, ProductUomRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductUomsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uomCodeMeta = const VerificationMeta(
    'uomCode',
  );
  @override
  late final GeneratedColumn<String> uomCode = GeneratedColumn<String>(
    'uom_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _multiplierToBaseMeta = const VerificationMeta(
    'multiplierToBase',
  );
  @override
  late final GeneratedColumn<int> multiplierToBase = GeneratedColumn<int>(
    'multiplier_to_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sellPriceMinorMeta = const VerificationMeta(
    'sellPriceMinor',
  );
  @override
  late final GeneratedColumn<int> sellPriceMinor = GeneratedColumn<int>(
    'sell_price_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDefaultReceiveMeta = const VerificationMeta(
    'isDefaultReceive',
  );
  @override
  late final GeneratedColumn<bool> isDefaultReceive = GeneratedColumn<bool>(
    'is_default_receive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default_receive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDefaultSellMeta = const VerificationMeta(
    'isDefaultSell',
  );
  @override
  late final GeneratedColumn<bool> isDefaultSell = GeneratedColumn<bool>(
    'is_default_sell',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default_sell" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    productId,
    uomCode,
    name,
    multiplierToBase,
    sellPriceMinor,
    isDefaultReceive,
    isDefaultSell,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_uoms';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductUomRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('uom_code')) {
      context.handle(
        _uomCodeMeta,
        uomCode.isAcceptableOrUnknown(data['uom_code']!, _uomCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_uomCodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('multiplier_to_base')) {
      context.handle(
        _multiplierToBaseMeta,
        multiplierToBase.isAcceptableOrUnknown(
          data['multiplier_to_base']!,
          _multiplierToBaseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_multiplierToBaseMeta);
    }
    if (data.containsKey('sell_price_minor')) {
      context.handle(
        _sellPriceMinorMeta,
        sellPriceMinor.isAcceptableOrUnknown(
          data['sell_price_minor']!,
          _sellPriceMinorMeta,
        ),
      );
    }
    if (data.containsKey('is_default_receive')) {
      context.handle(
        _isDefaultReceiveMeta,
        isDefaultReceive.isAcceptableOrUnknown(
          data['is_default_receive']!,
          _isDefaultReceiveMeta,
        ),
      );
    }
    if (data.containsKey('is_default_sell')) {
      context.handle(
        _isDefaultSellMeta,
        isDefaultSell.isAcceptableOrUnknown(
          data['is_default_sell']!,
          _isDefaultSellMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductUomRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductUomRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      uomCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uom_code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      multiplierToBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}multiplier_to_base'],
      )!,
      sellPriceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sell_price_minor'],
      ),
      isDefaultReceive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default_receive'],
      )!,
      isDefaultSell: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default_sell'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $ProductUomsTableTable createAlias(String alias) {
    return $ProductUomsTableTable(attachedDatabase, alias);
  }
}

class ProductUomRow extends DataClass implements Insertable<ProductUomRow> {
  final String id;
  final String orgId;
  final String productId;
  final String uomCode;
  final String name;
  final int multiplierToBase;
  final int? sellPriceMinor;
  final bool isDefaultReceive;
  final bool isDefaultSell;
  final int syncSeq;
  const ProductUomRow({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.uomCode,
    required this.name,
    required this.multiplierToBase,
    this.sellPriceMinor,
    required this.isDefaultReceive,
    required this.isDefaultSell,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['product_id'] = Variable<String>(productId);
    map['uom_code'] = Variable<String>(uomCode);
    map['name'] = Variable<String>(name);
    map['multiplier_to_base'] = Variable<int>(multiplierToBase);
    if (!nullToAbsent || sellPriceMinor != null) {
      map['sell_price_minor'] = Variable<int>(sellPriceMinor);
    }
    map['is_default_receive'] = Variable<bool>(isDefaultReceive);
    map['is_default_sell'] = Variable<bool>(isDefaultSell);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  ProductUomsTableCompanion toCompanion(bool nullToAbsent) {
    return ProductUomsTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      productId: Value(productId),
      uomCode: Value(uomCode),
      name: Value(name),
      multiplierToBase: Value(multiplierToBase),
      sellPriceMinor: sellPriceMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(sellPriceMinor),
      isDefaultReceive: Value(isDefaultReceive),
      isDefaultSell: Value(isDefaultSell),
      syncSeq: Value(syncSeq),
    );
  }

  factory ProductUomRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductUomRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      productId: serializer.fromJson<String>(json['productId']),
      uomCode: serializer.fromJson<String>(json['uomCode']),
      name: serializer.fromJson<String>(json['name']),
      multiplierToBase: serializer.fromJson<int>(json['multiplierToBase']),
      sellPriceMinor: serializer.fromJson<int?>(json['sellPriceMinor']),
      isDefaultReceive: serializer.fromJson<bool>(json['isDefaultReceive']),
      isDefaultSell: serializer.fromJson<bool>(json['isDefaultSell']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'productId': serializer.toJson<String>(productId),
      'uomCode': serializer.toJson<String>(uomCode),
      'name': serializer.toJson<String>(name),
      'multiplierToBase': serializer.toJson<int>(multiplierToBase),
      'sellPriceMinor': serializer.toJson<int?>(sellPriceMinor),
      'isDefaultReceive': serializer.toJson<bool>(isDefaultReceive),
      'isDefaultSell': serializer.toJson<bool>(isDefaultSell),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  ProductUomRow copyWith({
    String? id,
    String? orgId,
    String? productId,
    String? uomCode,
    String? name,
    int? multiplierToBase,
    Value<int?> sellPriceMinor = const Value.absent(),
    bool? isDefaultReceive,
    bool? isDefaultSell,
    int? syncSeq,
  }) => ProductUomRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    productId: productId ?? this.productId,
    uomCode: uomCode ?? this.uomCode,
    name: name ?? this.name,
    multiplierToBase: multiplierToBase ?? this.multiplierToBase,
    sellPriceMinor: sellPriceMinor.present
        ? sellPriceMinor.value
        : this.sellPriceMinor,
    isDefaultReceive: isDefaultReceive ?? this.isDefaultReceive,
    isDefaultSell: isDefaultSell ?? this.isDefaultSell,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  ProductUomRow copyWithCompanion(ProductUomsTableCompanion data) {
    return ProductUomRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      productId: data.productId.present ? data.productId.value : this.productId,
      uomCode: data.uomCode.present ? data.uomCode.value : this.uomCode,
      name: data.name.present ? data.name.value : this.name,
      multiplierToBase: data.multiplierToBase.present
          ? data.multiplierToBase.value
          : this.multiplierToBase,
      sellPriceMinor: data.sellPriceMinor.present
          ? data.sellPriceMinor.value
          : this.sellPriceMinor,
      isDefaultReceive: data.isDefaultReceive.present
          ? data.isDefaultReceive.value
          : this.isDefaultReceive,
      isDefaultSell: data.isDefaultSell.present
          ? data.isDefaultSell.value
          : this.isDefaultSell,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductUomRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('productId: $productId, ')
          ..write('uomCode: $uomCode, ')
          ..write('name: $name, ')
          ..write('multiplierToBase: $multiplierToBase, ')
          ..write('sellPriceMinor: $sellPriceMinor, ')
          ..write('isDefaultReceive: $isDefaultReceive, ')
          ..write('isDefaultSell: $isDefaultSell, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    productId,
    uomCode,
    name,
    multiplierToBase,
    sellPriceMinor,
    isDefaultReceive,
    isDefaultSell,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductUomRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.productId == this.productId &&
          other.uomCode == this.uomCode &&
          other.name == this.name &&
          other.multiplierToBase == this.multiplierToBase &&
          other.sellPriceMinor == this.sellPriceMinor &&
          other.isDefaultReceive == this.isDefaultReceive &&
          other.isDefaultSell == this.isDefaultSell &&
          other.syncSeq == this.syncSeq);
}

class ProductUomsTableCompanion extends UpdateCompanion<ProductUomRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> productId;
  final Value<String> uomCode;
  final Value<String> name;
  final Value<int> multiplierToBase;
  final Value<int?> sellPriceMinor;
  final Value<bool> isDefaultReceive;
  final Value<bool> isDefaultSell;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const ProductUomsTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.productId = const Value.absent(),
    this.uomCode = const Value.absent(),
    this.name = const Value.absent(),
    this.multiplierToBase = const Value.absent(),
    this.sellPriceMinor = const Value.absent(),
    this.isDefaultReceive = const Value.absent(),
    this.isDefaultSell = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductUomsTableCompanion.insert({
    required String id,
    required String orgId,
    required String productId,
    required String uomCode,
    required String name,
    required int multiplierToBase,
    this.sellPriceMinor = const Value.absent(),
    this.isDefaultReceive = const Value.absent(),
    this.isDefaultSell = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       productId = Value(productId),
       uomCode = Value(uomCode),
       name = Value(name),
       multiplierToBase = Value(multiplierToBase);
  static Insertable<ProductUomRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? productId,
    Expression<String>? uomCode,
    Expression<String>? name,
    Expression<int>? multiplierToBase,
    Expression<int>? sellPriceMinor,
    Expression<bool>? isDefaultReceive,
    Expression<bool>? isDefaultSell,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (productId != null) 'product_id': productId,
      if (uomCode != null) 'uom_code': uomCode,
      if (name != null) 'name': name,
      if (multiplierToBase != null) 'multiplier_to_base': multiplierToBase,
      if (sellPriceMinor != null) 'sell_price_minor': sellPriceMinor,
      if (isDefaultReceive != null) 'is_default_receive': isDefaultReceive,
      if (isDefaultSell != null) 'is_default_sell': isDefaultSell,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductUomsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? productId,
    Value<String>? uomCode,
    Value<String>? name,
    Value<int>? multiplierToBase,
    Value<int?>? sellPriceMinor,
    Value<bool>? isDefaultReceive,
    Value<bool>? isDefaultSell,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return ProductUomsTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      productId: productId ?? this.productId,
      uomCode: uomCode ?? this.uomCode,
      name: name ?? this.name,
      multiplierToBase: multiplierToBase ?? this.multiplierToBase,
      sellPriceMinor: sellPriceMinor ?? this.sellPriceMinor,
      isDefaultReceive: isDefaultReceive ?? this.isDefaultReceive,
      isDefaultSell: isDefaultSell ?? this.isDefaultSell,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (uomCode.present) {
      map['uom_code'] = Variable<String>(uomCode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (multiplierToBase.present) {
      map['multiplier_to_base'] = Variable<int>(multiplierToBase.value);
    }
    if (sellPriceMinor.present) {
      map['sell_price_minor'] = Variable<int>(sellPriceMinor.value);
    }
    if (isDefaultReceive.present) {
      map['is_default_receive'] = Variable<bool>(isDefaultReceive.value);
    }
    if (isDefaultSell.present) {
      map['is_default_sell'] = Variable<bool>(isDefaultSell.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductUomsTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('productId: $productId, ')
          ..write('uomCode: $uomCode, ')
          ..write('name: $name, ')
          ..write('multiplierToBase: $multiplierToBase, ')
          ..write('sellPriceMinor: $sellPriceMinor, ')
          ..write('isDefaultReceive: $isDefaultReceive, ')
          ..write('isDefaultSell: $isDefaultSell, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductBarcodesTableTable extends ProductBarcodesTable
    with TableInfo<$ProductBarcodesTableTable, ProductBarcodeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductBarcodesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productUomIdMeta = const VerificationMeta(
    'productUomId',
  );
  @override
  late final GeneratedColumn<String> productUomId = GeneratedColumn<String>(
    'product_uom_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    productId,
    productUomId,
    barcode,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_barcodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductBarcodeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('product_uom_id')) {
      context.handle(
        _productUomIdMeta,
        productUomId.isAcceptableOrUnknown(
          data['product_uom_id']!,
          _productUomIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_productUomIdMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    } else if (isInserting) {
      context.missing(_barcodeMeta);
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductBarcodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductBarcodeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      productUomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_uom_id'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $ProductBarcodesTableTable createAlias(String alias) {
    return $ProductBarcodesTableTable(attachedDatabase, alias);
  }
}

class ProductBarcodeRow extends DataClass
    implements Insertable<ProductBarcodeRow> {
  final String id;
  final String orgId;
  final String productId;
  final String productUomId;
  final String barcode;
  final int syncSeq;
  const ProductBarcodeRow({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.productUomId,
    required this.barcode,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['product_id'] = Variable<String>(productId);
    map['product_uom_id'] = Variable<String>(productUomId);
    map['barcode'] = Variable<String>(barcode);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  ProductBarcodesTableCompanion toCompanion(bool nullToAbsent) {
    return ProductBarcodesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      productId: Value(productId),
      productUomId: Value(productUomId),
      barcode: Value(barcode),
      syncSeq: Value(syncSeq),
    );
  }

  factory ProductBarcodeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductBarcodeRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      productId: serializer.fromJson<String>(json['productId']),
      productUomId: serializer.fromJson<String>(json['productUomId']),
      barcode: serializer.fromJson<String>(json['barcode']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'productId': serializer.toJson<String>(productId),
      'productUomId': serializer.toJson<String>(productUomId),
      'barcode': serializer.toJson<String>(barcode),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  ProductBarcodeRow copyWith({
    String? id,
    String? orgId,
    String? productId,
    String? productUomId,
    String? barcode,
    int? syncSeq,
  }) => ProductBarcodeRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    productId: productId ?? this.productId,
    productUomId: productUomId ?? this.productUomId,
    barcode: barcode ?? this.barcode,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  ProductBarcodeRow copyWithCompanion(ProductBarcodesTableCompanion data) {
    return ProductBarcodeRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      productId: data.productId.present ? data.productId.value : this.productId,
      productUomId: data.productUomId.present
          ? data.productUomId.value
          : this.productUomId,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductBarcodeRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('productId: $productId, ')
          ..write('productUomId: $productUomId, ')
          ..write('barcode: $barcode, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, orgId, productId, productUomId, barcode, syncSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductBarcodeRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.productId == this.productId &&
          other.productUomId == this.productUomId &&
          other.barcode == this.barcode &&
          other.syncSeq == this.syncSeq);
}

class ProductBarcodesTableCompanion extends UpdateCompanion<ProductBarcodeRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> productId;
  final Value<String> productUomId;
  final Value<String> barcode;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const ProductBarcodesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.productId = const Value.absent(),
    this.productUomId = const Value.absent(),
    this.barcode = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductBarcodesTableCompanion.insert({
    required String id,
    required String orgId,
    required String productId,
    required String productUomId,
    required String barcode,
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       productId = Value(productId),
       productUomId = Value(productUomId),
       barcode = Value(barcode);
  static Insertable<ProductBarcodeRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? productId,
    Expression<String>? productUomId,
    Expression<String>? barcode,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (productId != null) 'product_id': productId,
      if (productUomId != null) 'product_uom_id': productUomId,
      if (barcode != null) 'barcode': barcode,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductBarcodesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? productId,
    Value<String>? productUomId,
    Value<String>? barcode,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return ProductBarcodesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      productId: productId ?? this.productId,
      productUomId: productUomId ?? this.productUomId,
      barcode: barcode ?? this.barcode,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (productUomId.present) {
      map['product_uom_id'] = Variable<String>(productUomId.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductBarcodesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('productId: $productId, ')
          ..write('productUomId: $productUomId, ')
          ..write('barcode: $barcode, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockBalancesTableTable extends StockBalancesTable
    with TableInfo<$StockBalancesTableTable, StockBalanceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockBalancesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _onHandBaseMeta = const VerificationMeta(
    'onHandBase',
  );
  @override
  late final GeneratedColumn<int> onHandBase = GeneratedColumn<int>(
    'on_hand_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    orgId,
    nodeId,
    productId,
    onHandBase,
    updatedAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockBalanceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('on_hand_base')) {
      context.handle(
        _onHandBaseMeta,
        onHandBase.isAcceptableOrUnknown(
          data['on_hand_base']!,
          _onHandBaseMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orgId, nodeId, productId};
  @override
  StockBalanceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockBalanceRow(
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      onHandBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}on_hand_base'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StockBalancesTableTable createAlias(String alias) {
    return $StockBalancesTableTable(attachedDatabase, alias);
  }
}

class StockBalanceRow extends DataClass implements Insertable<StockBalanceRow> {
  final String orgId;
  final String nodeId;
  final String productId;
  final int onHandBase;
  final DateTime? updatedAt;
  final int syncSeq;
  const StockBalanceRow({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.onHandBase,
    this.updatedAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['product_id'] = Variable<String>(productId);
    map['on_hand_base'] = Variable<int>(onHandBase);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StockBalancesTableCompanion toCompanion(bool nullToAbsent) {
    return StockBalancesTableCompanion(
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      productId: Value(productId),
      onHandBase: Value(onHandBase),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory StockBalanceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockBalanceRow(
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      productId: serializer.fromJson<String>(json['productId']),
      onHandBase: serializer.fromJson<int>(json['onHandBase']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'productId': serializer.toJson<String>(productId),
      'onHandBase': serializer.toJson<int>(onHandBase),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StockBalanceRow copyWith({
    String? orgId,
    String? nodeId,
    String? productId,
    int? onHandBase,
    Value<DateTime?> updatedAt = const Value.absent(),
    int? syncSeq,
  }) => StockBalanceRow(
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    productId: productId ?? this.productId,
    onHandBase: onHandBase ?? this.onHandBase,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StockBalanceRow copyWithCompanion(StockBalancesTableCompanion data) {
    return StockBalanceRow(
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      productId: data.productId.present ? data.productId.value : this.productId,
      onHandBase: data.onHandBase.present
          ? data.onHandBase.value
          : this.onHandBase,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockBalanceRow(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('onHandBase: $onHandBase, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(orgId, nodeId, productId, onHandBase, updatedAt, syncSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockBalanceRow &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.productId == this.productId &&
          other.onHandBase == this.onHandBase &&
          other.updatedAt == this.updatedAt &&
          other.syncSeq == this.syncSeq);
}

class StockBalancesTableCompanion extends UpdateCompanion<StockBalanceRow> {
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> productId;
  final Value<int> onHandBase;
  final Value<DateTime?> updatedAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StockBalancesTableCompanion({
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.productId = const Value.absent(),
    this.onHandBase = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockBalancesTableCompanion.insert({
    required String orgId,
    required String nodeId,
    required String productId,
    this.onHandBase = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : orgId = Value(orgId),
       nodeId = Value(nodeId),
       productId = Value(productId);
  static Insertable<StockBalanceRow> custom({
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? productId,
    Expression<int>? onHandBase,
    Expression<DateTime>? updatedAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (productId != null) 'product_id': productId,
      if (onHandBase != null) 'on_hand_base': onHandBase,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockBalancesTableCompanion copyWith({
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? productId,
    Value<int>? onHandBase,
    Value<DateTime?>? updatedAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StockBalancesTableCompanion(
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      productId: productId ?? this.productId,
      onHandBase: onHandBase ?? this.onHandBase,
      updatedAt: updatedAt ?? this.updatedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (onHandBase.present) {
      map['on_hand_base'] = Variable<int>(onHandBase.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockBalancesTableCompanion(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('onHandBase: $onHandBase, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockValuationsTableTable extends StockValuationsTable
    with TableInfo<$StockValuationsTableTable, StockValuationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockValuationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _avgUnitCostMinorMeta = const VerificationMeta(
    'avgUnitCostMinor',
  );
  @override
  late final GeneratedColumn<int> avgUnitCostMinor = GeneratedColumn<int>(
    'avg_unit_cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalValueMinorMeta = const VerificationMeta(
    'totalValueMinor',
  );
  @override
  late final GeneratedColumn<int> totalValueMinor = GeneratedColumn<int>(
    'total_value_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    orgId,
    nodeId,
    productId,
    avgUnitCostMinor,
    totalValueMinor,
    updatedAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_valuations';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockValuationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('avg_unit_cost_minor')) {
      context.handle(
        _avgUnitCostMinorMeta,
        avgUnitCostMinor.isAcceptableOrUnknown(
          data['avg_unit_cost_minor']!,
          _avgUnitCostMinorMeta,
        ),
      );
    }
    if (data.containsKey('total_value_minor')) {
      context.handle(
        _totalValueMinorMeta,
        totalValueMinor.isAcceptableOrUnknown(
          data['total_value_minor']!,
          _totalValueMinorMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orgId, nodeId, productId};
  @override
  StockValuationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockValuationRow(
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      avgUnitCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}avg_unit_cost_minor'],
      )!,
      totalValueMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_value_minor'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StockValuationsTableTable createAlias(String alias) {
    return $StockValuationsTableTable(attachedDatabase, alias);
  }
}

class StockValuationRow extends DataClass
    implements Insertable<StockValuationRow> {
  final String orgId;
  final String nodeId;
  final String productId;
  final int avgUnitCostMinor;
  final int totalValueMinor;
  final DateTime? updatedAt;
  final int syncSeq;
  const StockValuationRow({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.avgUnitCostMinor,
    required this.totalValueMinor,
    this.updatedAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['product_id'] = Variable<String>(productId);
    map['avg_unit_cost_minor'] = Variable<int>(avgUnitCostMinor);
    map['total_value_minor'] = Variable<int>(totalValueMinor);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StockValuationsTableCompanion toCompanion(bool nullToAbsent) {
    return StockValuationsTableCompanion(
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      productId: Value(productId),
      avgUnitCostMinor: Value(avgUnitCostMinor),
      totalValueMinor: Value(totalValueMinor),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory StockValuationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockValuationRow(
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      productId: serializer.fromJson<String>(json['productId']),
      avgUnitCostMinor: serializer.fromJson<int>(json['avgUnitCostMinor']),
      totalValueMinor: serializer.fromJson<int>(json['totalValueMinor']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'productId': serializer.toJson<String>(productId),
      'avgUnitCostMinor': serializer.toJson<int>(avgUnitCostMinor),
      'totalValueMinor': serializer.toJson<int>(totalValueMinor),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StockValuationRow copyWith({
    String? orgId,
    String? nodeId,
    String? productId,
    int? avgUnitCostMinor,
    int? totalValueMinor,
    Value<DateTime?> updatedAt = const Value.absent(),
    int? syncSeq,
  }) => StockValuationRow(
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    productId: productId ?? this.productId,
    avgUnitCostMinor: avgUnitCostMinor ?? this.avgUnitCostMinor,
    totalValueMinor: totalValueMinor ?? this.totalValueMinor,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StockValuationRow copyWithCompanion(StockValuationsTableCompanion data) {
    return StockValuationRow(
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      productId: data.productId.present ? data.productId.value : this.productId,
      avgUnitCostMinor: data.avgUnitCostMinor.present
          ? data.avgUnitCostMinor.value
          : this.avgUnitCostMinor,
      totalValueMinor: data.totalValueMinor.present
          ? data.totalValueMinor.value
          : this.totalValueMinor,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockValuationRow(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('avgUnitCostMinor: $avgUnitCostMinor, ')
          ..write('totalValueMinor: $totalValueMinor, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    orgId,
    nodeId,
    productId,
    avgUnitCostMinor,
    totalValueMinor,
    updatedAt,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockValuationRow &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.productId == this.productId &&
          other.avgUnitCostMinor == this.avgUnitCostMinor &&
          other.totalValueMinor == this.totalValueMinor &&
          other.updatedAt == this.updatedAt &&
          other.syncSeq == this.syncSeq);
}

class StockValuationsTableCompanion extends UpdateCompanion<StockValuationRow> {
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> productId;
  final Value<int> avgUnitCostMinor;
  final Value<int> totalValueMinor;
  final Value<DateTime?> updatedAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StockValuationsTableCompanion({
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.productId = const Value.absent(),
    this.avgUnitCostMinor = const Value.absent(),
    this.totalValueMinor = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockValuationsTableCompanion.insert({
    required String orgId,
    required String nodeId,
    required String productId,
    this.avgUnitCostMinor = const Value.absent(),
    this.totalValueMinor = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : orgId = Value(orgId),
       nodeId = Value(nodeId),
       productId = Value(productId);
  static Insertable<StockValuationRow> custom({
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? productId,
    Expression<int>? avgUnitCostMinor,
    Expression<int>? totalValueMinor,
    Expression<DateTime>? updatedAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (productId != null) 'product_id': productId,
      if (avgUnitCostMinor != null) 'avg_unit_cost_minor': avgUnitCostMinor,
      if (totalValueMinor != null) 'total_value_minor': totalValueMinor,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockValuationsTableCompanion copyWith({
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? productId,
    Value<int>? avgUnitCostMinor,
    Value<int>? totalValueMinor,
    Value<DateTime?>? updatedAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StockValuationsTableCompanion(
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      productId: productId ?? this.productId,
      avgUnitCostMinor: avgUnitCostMinor ?? this.avgUnitCostMinor,
      totalValueMinor: totalValueMinor ?? this.totalValueMinor,
      updatedAt: updatedAt ?? this.updatedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (avgUnitCostMinor.present) {
      map['avg_unit_cost_minor'] = Variable<int>(avgUnitCostMinor.value);
    }
    if (totalValueMinor.present) {
      map['total_value_minor'] = Variable<int>(totalValueMinor.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockValuationsTableCompanion(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('avgUnitCostMinor: $avgUnitCostMinor, ')
          ..write('totalValueMinor: $totalValueMinor, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockDiscrepanciesTableTable extends StockDiscrepanciesTable
    with TableInfo<$StockDiscrepanciesTableTable, StockDiscrepancyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockDiscrepanciesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discrepancyTypeMeta = const VerificationMeta(
    'discrepancyType',
  );
  @override
  late final GeneratedColumn<String> discrepancyType = GeneratedColumn<String>(
    'discrepancy_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedBaseMeta = const VerificationMeta(
    'expectedBase',
  );
  @override
  late final GeneratedColumn<int> expectedBase = GeneratedColumn<int>(
    'expected_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualBaseMeta = const VerificationMeta(
    'actualBase',
  );
  @override
  late final GeneratedColumn<int> actualBase = GeneratedColumn<int>(
    'actual_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _varianceBaseMeta = const VerificationMeta(
    'varianceBase',
  );
  @override
  late final GeneratedColumn<int> varianceBase = GeneratedColumn<int>(
    'variance_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceTypeMeta = const VerificationMeta(
    'referenceType',
  );
  @override
  late final GeneratedColumn<String> referenceType = GeneratedColumn<String>(
    'reference_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceIdMeta = const VerificationMeta(
    'referenceId',
  );
  @override
  late final GeneratedColumn<String> referenceId = GeneratedColumn<String>(
    'reference_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _resolutionNoteMeta = const VerificationMeta(
    'resolutionNote',
  );
  @override
  late final GeneratedColumn<String> resolutionNote = GeneratedColumn<String>(
    'resolution_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    nodeId,
    productId,
    discrepancyType,
    expectedBase,
    actualBase,
    varianceBase,
    referenceType,
    referenceId,
    status,
    resolutionNote,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_discrepancies';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockDiscrepancyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('discrepancy_type')) {
      context.handle(
        _discrepancyTypeMeta,
        discrepancyType.isAcceptableOrUnknown(
          data['discrepancy_type']!,
          _discrepancyTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discrepancyTypeMeta);
    }
    if (data.containsKey('expected_base')) {
      context.handle(
        _expectedBaseMeta,
        expectedBase.isAcceptableOrUnknown(
          data['expected_base']!,
          _expectedBaseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedBaseMeta);
    }
    if (data.containsKey('actual_base')) {
      context.handle(
        _actualBaseMeta,
        actualBase.isAcceptableOrUnknown(data['actual_base']!, _actualBaseMeta),
      );
    } else if (isInserting) {
      context.missing(_actualBaseMeta);
    }
    if (data.containsKey('variance_base')) {
      context.handle(
        _varianceBaseMeta,
        varianceBase.isAcceptableOrUnknown(
          data['variance_base']!,
          _varianceBaseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_varianceBaseMeta);
    }
    if (data.containsKey('reference_type')) {
      context.handle(
        _referenceTypeMeta,
        referenceType.isAcceptableOrUnknown(
          data['reference_type']!,
          _referenceTypeMeta,
        ),
      );
    }
    if (data.containsKey('reference_id')) {
      context.handle(
        _referenceIdMeta,
        referenceId.isAcceptableOrUnknown(
          data['reference_id']!,
          _referenceIdMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('resolution_note')) {
      context.handle(
        _resolutionNoteMeta,
        resolutionNote.isAcceptableOrUnknown(
          data['resolution_note']!,
          _resolutionNoteMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockDiscrepancyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockDiscrepancyRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      discrepancyType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}discrepancy_type'],
      )!,
      expectedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_base'],
      )!,
      actualBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_base'],
      )!,
      varianceBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}variance_base'],
      )!,
      referenceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_type'],
      ),
      referenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      resolutionNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolution_note'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StockDiscrepanciesTableTable createAlias(String alias) {
    return $StockDiscrepanciesTableTable(attachedDatabase, alias);
  }
}

class StockDiscrepancyRow extends DataClass
    implements Insertable<StockDiscrepancyRow> {
  final String id;
  final String orgId;
  final String nodeId;
  final String productId;
  final String discrepancyType;
  final int expectedBase;
  final int actualBase;
  final int varianceBase;
  final String? referenceType;
  final String? referenceId;
  final String status;
  final String? resolutionNote;
  final int syncSeq;
  const StockDiscrepancyRow({
    required this.id,
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.discrepancyType,
    required this.expectedBase,
    required this.actualBase,
    required this.varianceBase,
    this.referenceType,
    this.referenceId,
    required this.status,
    this.resolutionNote,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['product_id'] = Variable<String>(productId);
    map['discrepancy_type'] = Variable<String>(discrepancyType);
    map['expected_base'] = Variable<int>(expectedBase);
    map['actual_base'] = Variable<int>(actualBase);
    map['variance_base'] = Variable<int>(varianceBase);
    if (!nullToAbsent || referenceType != null) {
      map['reference_type'] = Variable<String>(referenceType);
    }
    if (!nullToAbsent || referenceId != null) {
      map['reference_id'] = Variable<String>(referenceId);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || resolutionNote != null) {
      map['resolution_note'] = Variable<String>(resolutionNote);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StockDiscrepanciesTableCompanion toCompanion(bool nullToAbsent) {
    return StockDiscrepanciesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      productId: Value(productId),
      discrepancyType: Value(discrepancyType),
      expectedBase: Value(expectedBase),
      actualBase: Value(actualBase),
      varianceBase: Value(varianceBase),
      referenceType: referenceType == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceType),
      referenceId: referenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceId),
      status: Value(status),
      resolutionNote: resolutionNote == null && nullToAbsent
          ? const Value.absent()
          : Value(resolutionNote),
      syncSeq: Value(syncSeq),
    );
  }

  factory StockDiscrepancyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockDiscrepancyRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      productId: serializer.fromJson<String>(json['productId']),
      discrepancyType: serializer.fromJson<String>(json['discrepancyType']),
      expectedBase: serializer.fromJson<int>(json['expectedBase']),
      actualBase: serializer.fromJson<int>(json['actualBase']),
      varianceBase: serializer.fromJson<int>(json['varianceBase']),
      referenceType: serializer.fromJson<String?>(json['referenceType']),
      referenceId: serializer.fromJson<String?>(json['referenceId']),
      status: serializer.fromJson<String>(json['status']),
      resolutionNote: serializer.fromJson<String?>(json['resolutionNote']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'productId': serializer.toJson<String>(productId),
      'discrepancyType': serializer.toJson<String>(discrepancyType),
      'expectedBase': serializer.toJson<int>(expectedBase),
      'actualBase': serializer.toJson<int>(actualBase),
      'varianceBase': serializer.toJson<int>(varianceBase),
      'referenceType': serializer.toJson<String?>(referenceType),
      'referenceId': serializer.toJson<String?>(referenceId),
      'status': serializer.toJson<String>(status),
      'resolutionNote': serializer.toJson<String?>(resolutionNote),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StockDiscrepancyRow copyWith({
    String? id,
    String? orgId,
    String? nodeId,
    String? productId,
    String? discrepancyType,
    int? expectedBase,
    int? actualBase,
    int? varianceBase,
    Value<String?> referenceType = const Value.absent(),
    Value<String?> referenceId = const Value.absent(),
    String? status,
    Value<String?> resolutionNote = const Value.absent(),
    int? syncSeq,
  }) => StockDiscrepancyRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    productId: productId ?? this.productId,
    discrepancyType: discrepancyType ?? this.discrepancyType,
    expectedBase: expectedBase ?? this.expectedBase,
    actualBase: actualBase ?? this.actualBase,
    varianceBase: varianceBase ?? this.varianceBase,
    referenceType: referenceType.present
        ? referenceType.value
        : this.referenceType,
    referenceId: referenceId.present ? referenceId.value : this.referenceId,
    status: status ?? this.status,
    resolutionNote: resolutionNote.present
        ? resolutionNote.value
        : this.resolutionNote,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StockDiscrepancyRow copyWithCompanion(StockDiscrepanciesTableCompanion data) {
    return StockDiscrepancyRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      productId: data.productId.present ? data.productId.value : this.productId,
      discrepancyType: data.discrepancyType.present
          ? data.discrepancyType.value
          : this.discrepancyType,
      expectedBase: data.expectedBase.present
          ? data.expectedBase.value
          : this.expectedBase,
      actualBase: data.actualBase.present
          ? data.actualBase.value
          : this.actualBase,
      varianceBase: data.varianceBase.present
          ? data.varianceBase.value
          : this.varianceBase,
      referenceType: data.referenceType.present
          ? data.referenceType.value
          : this.referenceType,
      referenceId: data.referenceId.present
          ? data.referenceId.value
          : this.referenceId,
      status: data.status.present ? data.status.value : this.status,
      resolutionNote: data.resolutionNote.present
          ? data.resolutionNote.value
          : this.resolutionNote,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockDiscrepancyRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('discrepancyType: $discrepancyType, ')
          ..write('expectedBase: $expectedBase, ')
          ..write('actualBase: $actualBase, ')
          ..write('varianceBase: $varianceBase, ')
          ..write('referenceType: $referenceType, ')
          ..write('referenceId: $referenceId, ')
          ..write('status: $status, ')
          ..write('resolutionNote: $resolutionNote, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    nodeId,
    productId,
    discrepancyType,
    expectedBase,
    actualBase,
    varianceBase,
    referenceType,
    referenceId,
    status,
    resolutionNote,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockDiscrepancyRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.productId == this.productId &&
          other.discrepancyType == this.discrepancyType &&
          other.expectedBase == this.expectedBase &&
          other.actualBase == this.actualBase &&
          other.varianceBase == this.varianceBase &&
          other.referenceType == this.referenceType &&
          other.referenceId == this.referenceId &&
          other.status == this.status &&
          other.resolutionNote == this.resolutionNote &&
          other.syncSeq == this.syncSeq);
}

class StockDiscrepanciesTableCompanion
    extends UpdateCompanion<StockDiscrepancyRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> productId;
  final Value<String> discrepancyType;
  final Value<int> expectedBase;
  final Value<int> actualBase;
  final Value<int> varianceBase;
  final Value<String?> referenceType;
  final Value<String?> referenceId;
  final Value<String> status;
  final Value<String?> resolutionNote;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StockDiscrepanciesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.productId = const Value.absent(),
    this.discrepancyType = const Value.absent(),
    this.expectedBase = const Value.absent(),
    this.actualBase = const Value.absent(),
    this.varianceBase = const Value.absent(),
    this.referenceType = const Value.absent(),
    this.referenceId = const Value.absent(),
    this.status = const Value.absent(),
    this.resolutionNote = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockDiscrepanciesTableCompanion.insert({
    required String id,
    required String orgId,
    required String nodeId,
    required String productId,
    required String discrepancyType,
    required int expectedBase,
    required int actualBase,
    required int varianceBase,
    this.referenceType = const Value.absent(),
    this.referenceId = const Value.absent(),
    this.status = const Value.absent(),
    this.resolutionNote = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       nodeId = Value(nodeId),
       productId = Value(productId),
       discrepancyType = Value(discrepancyType),
       expectedBase = Value(expectedBase),
       actualBase = Value(actualBase),
       varianceBase = Value(varianceBase);
  static Insertable<StockDiscrepancyRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? productId,
    Expression<String>? discrepancyType,
    Expression<int>? expectedBase,
    Expression<int>? actualBase,
    Expression<int>? varianceBase,
    Expression<String>? referenceType,
    Expression<String>? referenceId,
    Expression<String>? status,
    Expression<String>? resolutionNote,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (productId != null) 'product_id': productId,
      if (discrepancyType != null) 'discrepancy_type': discrepancyType,
      if (expectedBase != null) 'expected_base': expectedBase,
      if (actualBase != null) 'actual_base': actualBase,
      if (varianceBase != null) 'variance_base': varianceBase,
      if (referenceType != null) 'reference_type': referenceType,
      if (referenceId != null) 'reference_id': referenceId,
      if (status != null) 'status': status,
      if (resolutionNote != null) 'resolution_note': resolutionNote,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockDiscrepanciesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? productId,
    Value<String>? discrepancyType,
    Value<int>? expectedBase,
    Value<int>? actualBase,
    Value<int>? varianceBase,
    Value<String?>? referenceType,
    Value<String?>? referenceId,
    Value<String>? status,
    Value<String?>? resolutionNote,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StockDiscrepanciesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      productId: productId ?? this.productId,
      discrepancyType: discrepancyType ?? this.discrepancyType,
      expectedBase: expectedBase ?? this.expectedBase,
      actualBase: actualBase ?? this.actualBase,
      varianceBase: varianceBase ?? this.varianceBase,
      referenceType: referenceType ?? this.referenceType,
      referenceId: referenceId ?? this.referenceId,
      status: status ?? this.status,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (discrepancyType.present) {
      map['discrepancy_type'] = Variable<String>(discrepancyType.value);
    }
    if (expectedBase.present) {
      map['expected_base'] = Variable<int>(expectedBase.value);
    }
    if (actualBase.present) {
      map['actual_base'] = Variable<int>(actualBase.value);
    }
    if (varianceBase.present) {
      map['variance_base'] = Variable<int>(varianceBase.value);
    }
    if (referenceType.present) {
      map['reference_type'] = Variable<String>(referenceType.value);
    }
    if (referenceId.present) {
      map['reference_id'] = Variable<String>(referenceId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (resolutionNote.present) {
      map['resolution_note'] = Variable<String>(resolutionNote.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockDiscrepanciesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('discrepancyType: $discrepancyType, ')
          ..write('expectedBase: $expectedBase, ')
          ..write('actualBase: $actualBase, ')
          ..write('varianceBase: $varianceBase, ')
          ..write('referenceType: $referenceType, ')
          ..write('referenceId: $referenceId, ')
          ..write('status: $status, ')
          ..write('resolutionNote: $resolutionNote, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockTransfersTableTable extends StockTransfersTable
    with TableInfo<$StockTransfersTableTable, StockTransferRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockTransfersTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transferNoMeta = const VerificationMeta(
    'transferNo',
  );
  @override
  late final GeneratedColumn<String> transferNo = GeneratedColumn<String>(
    'transfer_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromNodeIdMeta = const VerificationMeta(
    'fromNodeId',
  );
  @override
  late final GeneratedColumn<String> fromNodeId = GeneratedColumn<String>(
    'from_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toNodeIdMeta = const VerificationMeta(
    'toNodeId',
  );
  @override
  late final GeneratedColumn<String> toNodeId = GeneratedColumn<String>(
    'to_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dispatchedAtMeta = const VerificationMeta(
    'dispatchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> dispatchedAt = GeneratedColumn<DateTime>(
    'dispatched_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pendingOutboxKeyMeta = const VerificationMeta(
    'pendingOutboxKey',
  );
  @override
  late final GeneratedColumn<String> pendingOutboxKey = GeneratedColumn<String>(
    'pending_outbox_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    transferNo,
    fromNodeId,
    toNodeId,
    status,
    notes,
    dispatchedAt,
    receivedAt,
    syncSeq,
    pendingOutboxKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_transfers';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockTransferRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('transfer_no')) {
      context.handle(
        _transferNoMeta,
        transferNo.isAcceptableOrUnknown(data['transfer_no']!, _transferNoMeta),
      );
    } else if (isInserting) {
      context.missing(_transferNoMeta);
    }
    if (data.containsKey('from_node_id')) {
      context.handle(
        _fromNodeIdMeta,
        fromNodeId.isAcceptableOrUnknown(
          data['from_node_id']!,
          _fromNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromNodeIdMeta);
    }
    if (data.containsKey('to_node_id')) {
      context.handle(
        _toNodeIdMeta,
        toNodeId.isAcceptableOrUnknown(data['to_node_id']!, _toNodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_toNodeIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('dispatched_at')) {
      context.handle(
        _dispatchedAtMeta,
        dispatchedAt.isAcceptableOrUnknown(
          data['dispatched_at']!,
          _dispatchedAtMeta,
        ),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    if (data.containsKey('pending_outbox_key')) {
      context.handle(
        _pendingOutboxKeyMeta,
        pendingOutboxKey.isAcceptableOrUnknown(
          data['pending_outbox_key']!,
          _pendingOutboxKeyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockTransferRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockTransferRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      transferNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_no'],
      )!,
      fromNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_node_id'],
      )!,
      toNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_node_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      dispatchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dispatched_at'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
      pendingOutboxKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pending_outbox_key'],
      ),
    );
  }

  @override
  $StockTransfersTableTable createAlias(String alias) {
    return $StockTransfersTableTable(attachedDatabase, alias);
  }
}

class StockTransferRow extends DataClass
    implements Insertable<StockTransferRow> {
  final String id;
  final String orgId;
  final String transferNo;
  final String fromNodeId;
  final String toNodeId;
  final String status;
  final String? notes;
  final DateTime? dispatchedAt;
  final DateTime? receivedAt;
  final int syncSeq;
  final String? pendingOutboxKey;
  const StockTransferRow({
    required this.id,
    required this.orgId,
    required this.transferNo,
    required this.fromNodeId,
    required this.toNodeId,
    required this.status,
    this.notes,
    this.dispatchedAt,
    this.receivedAt,
    required this.syncSeq,
    this.pendingOutboxKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['transfer_no'] = Variable<String>(transferNo);
    map['from_node_id'] = Variable<String>(fromNodeId);
    map['to_node_id'] = Variable<String>(toNodeId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || dispatchedAt != null) {
      map['dispatched_at'] = Variable<DateTime>(dispatchedAt);
    }
    if (!nullToAbsent || receivedAt != null) {
      map['received_at'] = Variable<DateTime>(receivedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    if (!nullToAbsent || pendingOutboxKey != null) {
      map['pending_outbox_key'] = Variable<String>(pendingOutboxKey);
    }
    return map;
  }

  StockTransfersTableCompanion toCompanion(bool nullToAbsent) {
    return StockTransfersTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      transferNo: Value(transferNo),
      fromNodeId: Value(fromNodeId),
      toNodeId: Value(toNodeId),
      status: Value(status),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      dispatchedAt: dispatchedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dispatchedAt),
      receivedAt: receivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAt),
      syncSeq: Value(syncSeq),
      pendingOutboxKey: pendingOutboxKey == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingOutboxKey),
    );
  }

  factory StockTransferRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockTransferRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      transferNo: serializer.fromJson<String>(json['transferNo']),
      fromNodeId: serializer.fromJson<String>(json['fromNodeId']),
      toNodeId: serializer.fromJson<String>(json['toNodeId']),
      status: serializer.fromJson<String>(json['status']),
      notes: serializer.fromJson<String?>(json['notes']),
      dispatchedAt: serializer.fromJson<DateTime?>(json['dispatchedAt']),
      receivedAt: serializer.fromJson<DateTime?>(json['receivedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
      pendingOutboxKey: serializer.fromJson<String?>(json['pendingOutboxKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'transferNo': serializer.toJson<String>(transferNo),
      'fromNodeId': serializer.toJson<String>(fromNodeId),
      'toNodeId': serializer.toJson<String>(toNodeId),
      'status': serializer.toJson<String>(status),
      'notes': serializer.toJson<String?>(notes),
      'dispatchedAt': serializer.toJson<DateTime?>(dispatchedAt),
      'receivedAt': serializer.toJson<DateTime?>(receivedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
      'pendingOutboxKey': serializer.toJson<String?>(pendingOutboxKey),
    };
  }

  StockTransferRow copyWith({
    String? id,
    String? orgId,
    String? transferNo,
    String? fromNodeId,
    String? toNodeId,
    String? status,
    Value<String?> notes = const Value.absent(),
    Value<DateTime?> dispatchedAt = const Value.absent(),
    Value<DateTime?> receivedAt = const Value.absent(),
    int? syncSeq,
    Value<String?> pendingOutboxKey = const Value.absent(),
  }) => StockTransferRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    transferNo: transferNo ?? this.transferNo,
    fromNodeId: fromNodeId ?? this.fromNodeId,
    toNodeId: toNodeId ?? this.toNodeId,
    status: status ?? this.status,
    notes: notes.present ? notes.value : this.notes,
    dispatchedAt: dispatchedAt.present ? dispatchedAt.value : this.dispatchedAt,
    receivedAt: receivedAt.present ? receivedAt.value : this.receivedAt,
    syncSeq: syncSeq ?? this.syncSeq,
    pendingOutboxKey: pendingOutboxKey.present
        ? pendingOutboxKey.value
        : this.pendingOutboxKey,
  );
  StockTransferRow copyWithCompanion(StockTransfersTableCompanion data) {
    return StockTransferRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      transferNo: data.transferNo.present
          ? data.transferNo.value
          : this.transferNo,
      fromNodeId: data.fromNodeId.present
          ? data.fromNodeId.value
          : this.fromNodeId,
      toNodeId: data.toNodeId.present ? data.toNodeId.value : this.toNodeId,
      status: data.status.present ? data.status.value : this.status,
      notes: data.notes.present ? data.notes.value : this.notes,
      dispatchedAt: data.dispatchedAt.present
          ? data.dispatchedAt.value
          : this.dispatchedAt,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
      pendingOutboxKey: data.pendingOutboxKey.present
          ? data.pendingOutboxKey.value
          : this.pendingOutboxKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockTransferRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('transferNo: $transferNo, ')
          ..write('fromNodeId: $fromNodeId, ')
          ..write('toNodeId: $toNodeId, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('dispatchedAt: $dispatchedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('pendingOutboxKey: $pendingOutboxKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    transferNo,
    fromNodeId,
    toNodeId,
    status,
    notes,
    dispatchedAt,
    receivedAt,
    syncSeq,
    pendingOutboxKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockTransferRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.transferNo == this.transferNo &&
          other.fromNodeId == this.fromNodeId &&
          other.toNodeId == this.toNodeId &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.dispatchedAt == this.dispatchedAt &&
          other.receivedAt == this.receivedAt &&
          other.syncSeq == this.syncSeq &&
          other.pendingOutboxKey == this.pendingOutboxKey);
}

class StockTransfersTableCompanion extends UpdateCompanion<StockTransferRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> transferNo;
  final Value<String> fromNodeId;
  final Value<String> toNodeId;
  final Value<String> status;
  final Value<String?> notes;
  final Value<DateTime?> dispatchedAt;
  final Value<DateTime?> receivedAt;
  final Value<int> syncSeq;
  final Value<String?> pendingOutboxKey;
  final Value<int> rowid;
  const StockTransfersTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.transferNo = const Value.absent(),
    this.fromNodeId = const Value.absent(),
    this.toNodeId = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.dispatchedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.pendingOutboxKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockTransfersTableCompanion.insert({
    required String id,
    required String orgId,
    required String transferNo,
    required String fromNodeId,
    required String toNodeId,
    required String status,
    this.notes = const Value.absent(),
    this.dispatchedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.pendingOutboxKey = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       transferNo = Value(transferNo),
       fromNodeId = Value(fromNodeId),
       toNodeId = Value(toNodeId),
       status = Value(status);
  static Insertable<StockTransferRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? transferNo,
    Expression<String>? fromNodeId,
    Expression<String>? toNodeId,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<DateTime>? dispatchedAt,
    Expression<DateTime>? receivedAt,
    Expression<int>? syncSeq,
    Expression<String>? pendingOutboxKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (transferNo != null) 'transfer_no': transferNo,
      if (fromNodeId != null) 'from_node_id': fromNodeId,
      if (toNodeId != null) 'to_node_id': toNodeId,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (dispatchedAt != null) 'dispatched_at': dispatchedAt,
      if (receivedAt != null) 'received_at': receivedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (pendingOutboxKey != null) 'pending_outbox_key': pendingOutboxKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockTransfersTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? transferNo,
    Value<String>? fromNodeId,
    Value<String>? toNodeId,
    Value<String>? status,
    Value<String?>? notes,
    Value<DateTime?>? dispatchedAt,
    Value<DateTime?>? receivedAt,
    Value<int>? syncSeq,
    Value<String?>? pendingOutboxKey,
    Value<int>? rowid,
  }) {
    return StockTransfersTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      transferNo: transferNo ?? this.transferNo,
      fromNodeId: fromNodeId ?? this.fromNodeId,
      toNodeId: toNodeId ?? this.toNodeId,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      dispatchedAt: dispatchedAt ?? this.dispatchedAt,
      receivedAt: receivedAt ?? this.receivedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      pendingOutboxKey: pendingOutboxKey ?? this.pendingOutboxKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (transferNo.present) {
      map['transfer_no'] = Variable<String>(transferNo.value);
    }
    if (fromNodeId.present) {
      map['from_node_id'] = Variable<String>(fromNodeId.value);
    }
    if (toNodeId.present) {
      map['to_node_id'] = Variable<String>(toNodeId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (dispatchedAt.present) {
      map['dispatched_at'] = Variable<DateTime>(dispatchedAt.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (pendingOutboxKey.present) {
      map['pending_outbox_key'] = Variable<String>(pendingOutboxKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockTransfersTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('transferNo: $transferNo, ')
          ..write('fromNodeId: $fromNodeId, ')
          ..write('toNodeId: $toNodeId, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('dispatchedAt: $dispatchedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('pendingOutboxKey: $pendingOutboxKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockTransferLinesTableTable extends StockTransferLinesTable
    with TableInfo<$StockTransferLinesTableTable, StockTransferLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockTransferLinesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transferIdMeta = const VerificationMeta(
    'transferId',
  );
  @override
  late final GeneratedColumn<String> transferId = GeneratedColumn<String>(
    'transfer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputUomIdMeta = const VerificationMeta(
    'inputUomId',
  );
  @override
  late final GeneratedColumn<String> inputUomId = GeneratedColumn<String>(
    'input_uom_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _requestedBaseMeta = const VerificationMeta(
    'requestedBase',
  );
  @override
  late final GeneratedColumn<int> requestedBase = GeneratedColumn<int>(
    'requested_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _dispatchedBaseMeta = const VerificationMeta(
    'dispatchedBase',
  );
  @override
  late final GeneratedColumn<int> dispatchedBase = GeneratedColumn<int>(
    'dispatched_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _receivedBaseMeta = const VerificationMeta(
    'receivedBase',
  );
  @override
  late final GeneratedColumn<int> receivedBase = GeneratedColumn<int>(
    'received_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _damagedBaseMeta = const VerificationMeta(
    'damagedBase',
  );
  @override
  late final GeneratedColumn<int> damagedBase = GeneratedColumn<int>(
    'damaged_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    transferId,
    productId,
    inputUomId,
    requestedBase,
    dispatchedBase,
    receivedBase,
    damagedBase,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_transfer_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockTransferLineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('transfer_id')) {
      context.handle(
        _transferIdMeta,
        transferId.isAcceptableOrUnknown(data['transfer_id']!, _transferIdMeta),
      );
    } else if (isInserting) {
      context.missing(_transferIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('input_uom_id')) {
      context.handle(
        _inputUomIdMeta,
        inputUomId.isAcceptableOrUnknown(
          data['input_uom_id']!,
          _inputUomIdMeta,
        ),
      );
    }
    if (data.containsKey('requested_base')) {
      context.handle(
        _requestedBaseMeta,
        requestedBase.isAcceptableOrUnknown(
          data['requested_base']!,
          _requestedBaseMeta,
        ),
      );
    }
    if (data.containsKey('dispatched_base')) {
      context.handle(
        _dispatchedBaseMeta,
        dispatchedBase.isAcceptableOrUnknown(
          data['dispatched_base']!,
          _dispatchedBaseMeta,
        ),
      );
    }
    if (data.containsKey('received_base')) {
      context.handle(
        _receivedBaseMeta,
        receivedBase.isAcceptableOrUnknown(
          data['received_base']!,
          _receivedBaseMeta,
        ),
      );
    }
    if (data.containsKey('damaged_base')) {
      context.handle(
        _damagedBaseMeta,
        damagedBase.isAcceptableOrUnknown(
          data['damaged_base']!,
          _damagedBaseMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockTransferLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockTransferLineRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      transferId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      inputUomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}input_uom_id'],
      ),
      requestedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}requested_base'],
      )!,
      dispatchedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dispatched_base'],
      )!,
      receivedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_base'],
      )!,
      damagedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}damaged_base'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StockTransferLinesTableTable createAlias(String alias) {
    return $StockTransferLinesTableTable(attachedDatabase, alias);
  }
}

class StockTransferLineRow extends DataClass
    implements Insertable<StockTransferLineRow> {
  final String id;
  final String orgId;
  final String transferId;
  final String productId;
  final String? inputUomId;
  final int requestedBase;
  final int dispatchedBase;
  final int receivedBase;
  final int damagedBase;
  final int syncSeq;
  const StockTransferLineRow({
    required this.id,
    required this.orgId,
    required this.transferId,
    required this.productId,
    this.inputUomId,
    required this.requestedBase,
    required this.dispatchedBase,
    required this.receivedBase,
    required this.damagedBase,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['transfer_id'] = Variable<String>(transferId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || inputUomId != null) {
      map['input_uom_id'] = Variable<String>(inputUomId);
    }
    map['requested_base'] = Variable<int>(requestedBase);
    map['dispatched_base'] = Variable<int>(dispatchedBase);
    map['received_base'] = Variable<int>(receivedBase);
    map['damaged_base'] = Variable<int>(damagedBase);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StockTransferLinesTableCompanion toCompanion(bool nullToAbsent) {
    return StockTransferLinesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      transferId: Value(transferId),
      productId: Value(productId),
      inputUomId: inputUomId == null && nullToAbsent
          ? const Value.absent()
          : Value(inputUomId),
      requestedBase: Value(requestedBase),
      dispatchedBase: Value(dispatchedBase),
      receivedBase: Value(receivedBase),
      damagedBase: Value(damagedBase),
      syncSeq: Value(syncSeq),
    );
  }

  factory StockTransferLineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockTransferLineRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      transferId: serializer.fromJson<String>(json['transferId']),
      productId: serializer.fromJson<String>(json['productId']),
      inputUomId: serializer.fromJson<String?>(json['inputUomId']),
      requestedBase: serializer.fromJson<int>(json['requestedBase']),
      dispatchedBase: serializer.fromJson<int>(json['dispatchedBase']),
      receivedBase: serializer.fromJson<int>(json['receivedBase']),
      damagedBase: serializer.fromJson<int>(json['damagedBase']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'transferId': serializer.toJson<String>(transferId),
      'productId': serializer.toJson<String>(productId),
      'inputUomId': serializer.toJson<String?>(inputUomId),
      'requestedBase': serializer.toJson<int>(requestedBase),
      'dispatchedBase': serializer.toJson<int>(dispatchedBase),
      'receivedBase': serializer.toJson<int>(receivedBase),
      'damagedBase': serializer.toJson<int>(damagedBase),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StockTransferLineRow copyWith({
    String? id,
    String? orgId,
    String? transferId,
    String? productId,
    Value<String?> inputUomId = const Value.absent(),
    int? requestedBase,
    int? dispatchedBase,
    int? receivedBase,
    int? damagedBase,
    int? syncSeq,
  }) => StockTransferLineRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    transferId: transferId ?? this.transferId,
    productId: productId ?? this.productId,
    inputUomId: inputUomId.present ? inputUomId.value : this.inputUomId,
    requestedBase: requestedBase ?? this.requestedBase,
    dispatchedBase: dispatchedBase ?? this.dispatchedBase,
    receivedBase: receivedBase ?? this.receivedBase,
    damagedBase: damagedBase ?? this.damagedBase,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StockTransferLineRow copyWithCompanion(
    StockTransferLinesTableCompanion data,
  ) {
    return StockTransferLineRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      transferId: data.transferId.present
          ? data.transferId.value
          : this.transferId,
      productId: data.productId.present ? data.productId.value : this.productId,
      inputUomId: data.inputUomId.present
          ? data.inputUomId.value
          : this.inputUomId,
      requestedBase: data.requestedBase.present
          ? data.requestedBase.value
          : this.requestedBase,
      dispatchedBase: data.dispatchedBase.present
          ? data.dispatchedBase.value
          : this.dispatchedBase,
      receivedBase: data.receivedBase.present
          ? data.receivedBase.value
          : this.receivedBase,
      damagedBase: data.damagedBase.present
          ? data.damagedBase.value
          : this.damagedBase,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockTransferLineRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('transferId: $transferId, ')
          ..write('productId: $productId, ')
          ..write('inputUomId: $inputUomId, ')
          ..write('requestedBase: $requestedBase, ')
          ..write('dispatchedBase: $dispatchedBase, ')
          ..write('receivedBase: $receivedBase, ')
          ..write('damagedBase: $damagedBase, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    transferId,
    productId,
    inputUomId,
    requestedBase,
    dispatchedBase,
    receivedBase,
    damagedBase,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockTransferLineRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.transferId == this.transferId &&
          other.productId == this.productId &&
          other.inputUomId == this.inputUomId &&
          other.requestedBase == this.requestedBase &&
          other.dispatchedBase == this.dispatchedBase &&
          other.receivedBase == this.receivedBase &&
          other.damagedBase == this.damagedBase &&
          other.syncSeq == this.syncSeq);
}

class StockTransferLinesTableCompanion
    extends UpdateCompanion<StockTransferLineRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> transferId;
  final Value<String> productId;
  final Value<String?> inputUomId;
  final Value<int> requestedBase;
  final Value<int> dispatchedBase;
  final Value<int> receivedBase;
  final Value<int> damagedBase;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StockTransferLinesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.transferId = const Value.absent(),
    this.productId = const Value.absent(),
    this.inputUomId = const Value.absent(),
    this.requestedBase = const Value.absent(),
    this.dispatchedBase = const Value.absent(),
    this.receivedBase = const Value.absent(),
    this.damagedBase = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockTransferLinesTableCompanion.insert({
    required String id,
    required String orgId,
    required String transferId,
    required String productId,
    this.inputUomId = const Value.absent(),
    this.requestedBase = const Value.absent(),
    this.dispatchedBase = const Value.absent(),
    this.receivedBase = const Value.absent(),
    this.damagedBase = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       transferId = Value(transferId),
       productId = Value(productId);
  static Insertable<StockTransferLineRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? transferId,
    Expression<String>? productId,
    Expression<String>? inputUomId,
    Expression<int>? requestedBase,
    Expression<int>? dispatchedBase,
    Expression<int>? receivedBase,
    Expression<int>? damagedBase,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (transferId != null) 'transfer_id': transferId,
      if (productId != null) 'product_id': productId,
      if (inputUomId != null) 'input_uom_id': inputUomId,
      if (requestedBase != null) 'requested_base': requestedBase,
      if (dispatchedBase != null) 'dispatched_base': dispatchedBase,
      if (receivedBase != null) 'received_base': receivedBase,
      if (damagedBase != null) 'damaged_base': damagedBase,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockTransferLinesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? transferId,
    Value<String>? productId,
    Value<String?>? inputUomId,
    Value<int>? requestedBase,
    Value<int>? dispatchedBase,
    Value<int>? receivedBase,
    Value<int>? damagedBase,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StockTransferLinesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      transferId: transferId ?? this.transferId,
      productId: productId ?? this.productId,
      inputUomId: inputUomId ?? this.inputUomId,
      requestedBase: requestedBase ?? this.requestedBase,
      dispatchedBase: dispatchedBase ?? this.dispatchedBase,
      receivedBase: receivedBase ?? this.receivedBase,
      damagedBase: damagedBase ?? this.damagedBase,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (transferId.present) {
      map['transfer_id'] = Variable<String>(transferId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (inputUomId.present) {
      map['input_uom_id'] = Variable<String>(inputUomId.value);
    }
    if (requestedBase.present) {
      map['requested_base'] = Variable<int>(requestedBase.value);
    }
    if (dispatchedBase.present) {
      map['dispatched_base'] = Variable<int>(dispatchedBase.value);
    }
    if (receivedBase.present) {
      map['received_base'] = Variable<int>(receivedBase.value);
    }
    if (damagedBase.present) {
      map['damaged_base'] = Variable<int>(damagedBase.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockTransferLinesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('transferId: $transferId, ')
          ..write('productId: $productId, ')
          ..write('inputUomId: $inputUomId, ')
          ..write('requestedBase: $requestedBase, ')
          ..write('dispatchedBase: $dispatchedBase, ')
          ..write('receivedBase: $receivedBase, ')
          ..write('damagedBase: $damagedBase, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPosSalesTableTable extends LocalPosSalesTable
    with TableInfo<$LocalPosSalesTableTable, LocalPosSaleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPosSalesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _posTerminalIdMeta = const VerificationMeta(
    'posTerminalId',
  );
  @override
  late final GeneratedColumn<String> posTerminalId = GeneratedColumn<String>(
    'pos_terminal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationNodeIdMeta = const VerificationMeta(
    'locationNodeId',
  );
  @override
  late final GeneratedColumn<String> locationNodeId = GeneratedColumn<String>(
    'location_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockNodeIdMeta = const VerificationMeta(
    'stockNodeId',
  );
  @override
  late final GeneratedColumn<String> stockNodeId = GeneratedColumn<String>(
    'stock_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receiptNoMeta = const VerificationMeta(
    'receiptNo',
  );
  @override
  late final GeneratedColumn<String> receiptNo = GeneratedColumn<String>(
    'receipt_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMinorMeta = const VerificationMeta(
    'totalMinor',
  );
  @override
  late final GeneratedColumn<int> totalMinor = GeneratedColumn<int>(
    'total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('completed'),
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soldAtMeta = const VerificationMeta('soldAt');
  @override
  late final GeneratedColumn<DateTime> soldAt = GeneratedColumn<DateTime>(
    'sold_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftIdMeta = const VerificationMeta(
    'shiftId',
  );
  @override
  late final GeneratedColumn<String> shiftId = GeneratedColumn<String>(
    'shift_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtotalMinorMeta = const VerificationMeta(
    'subtotalMinor',
  );
  @override
  late final GeneratedColumn<int> subtotalMinor = GeneratedColumn<int>(
    'subtotal_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _discountMinorMeta = const VerificationMeta(
    'discountMinor',
  );
  @override
  late final GeneratedColumn<int> discountMinor = GeneratedColumn<int>(
    'discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _taxMinorMeta = const VerificationMeta(
    'taxMinor',
  );
  @override
  late final GeneratedColumn<int> taxMinor = GeneratedColumn<int>(
    'tax_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _taxInclusiveMeta = const VerificationMeta(
    'taxInclusive',
  );
  @override
  late final GeneratedColumn<bool> taxInclusive = GeneratedColumn<bool>(
    'tax_inclusive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tax_inclusive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tenderedMinorMeta = const VerificationMeta(
    'tenderedMinor',
  );
  @override
  late final GeneratedColumn<int> tenderedMinor = GeneratedColumn<int>(
    'tendered_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _changeMinorMeta = const VerificationMeta(
    'changeMinor',
  );
  @override
  late final GeneratedColumn<int> changeMinor = GeneratedColumn<int>(
    'change_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentsJsonMeta = const VerificationMeta(
    'paymentsJson',
  );
  @override
  late final GeneratedColumn<String> paymentsJson = GeneratedColumn<String>(
    'payments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    posTerminalId,
    locationNodeId,
    stockNodeId,
    receiptNo,
    totalMinor,
    status,
    idempotencyKey,
    soldAt,
    shiftId,
    subtotalMinor,
    discountMinor,
    taxMinor,
    taxInclusive,
    tenderedMinor,
    changeMinor,
    customerName,
    notes,
    paymentsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_pos_sales';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPosSaleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('pos_terminal_id')) {
      context.handle(
        _posTerminalIdMeta,
        posTerminalId.isAcceptableOrUnknown(
          data['pos_terminal_id']!,
          _posTerminalIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_posTerminalIdMeta);
    }
    if (data.containsKey('location_node_id')) {
      context.handle(
        _locationNodeIdMeta,
        locationNodeId.isAcceptableOrUnknown(
          data['location_node_id']!,
          _locationNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_locationNodeIdMeta);
    }
    if (data.containsKey('stock_node_id')) {
      context.handle(
        _stockNodeIdMeta,
        stockNodeId.isAcceptableOrUnknown(
          data['stock_node_id']!,
          _stockNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stockNodeIdMeta);
    }
    if (data.containsKey('receipt_no')) {
      context.handle(
        _receiptNoMeta,
        receiptNo.isAcceptableOrUnknown(data['receipt_no']!, _receiptNoMeta),
      );
    } else if (isInserting) {
      context.missing(_receiptNoMeta);
    }
    if (data.containsKey('total_minor')) {
      context.handle(
        _totalMinorMeta,
        totalMinor.isAcceptableOrUnknown(data['total_minor']!, _totalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMinorMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('sold_at')) {
      context.handle(
        _soldAtMeta,
        soldAt.isAcceptableOrUnknown(data['sold_at']!, _soldAtMeta),
      );
    } else if (isInserting) {
      context.missing(_soldAtMeta);
    }
    if (data.containsKey('shift_id')) {
      context.handle(
        _shiftIdMeta,
        shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta),
      );
    }
    if (data.containsKey('subtotal_minor')) {
      context.handle(
        _subtotalMinorMeta,
        subtotalMinor.isAcceptableOrUnknown(
          data['subtotal_minor']!,
          _subtotalMinorMeta,
        ),
      );
    }
    if (data.containsKey('discount_minor')) {
      context.handle(
        _discountMinorMeta,
        discountMinor.isAcceptableOrUnknown(
          data['discount_minor']!,
          _discountMinorMeta,
        ),
      );
    }
    if (data.containsKey('tax_minor')) {
      context.handle(
        _taxMinorMeta,
        taxMinor.isAcceptableOrUnknown(data['tax_minor']!, _taxMinorMeta),
      );
    }
    if (data.containsKey('tax_inclusive')) {
      context.handle(
        _taxInclusiveMeta,
        taxInclusive.isAcceptableOrUnknown(
          data['tax_inclusive']!,
          _taxInclusiveMeta,
        ),
      );
    }
    if (data.containsKey('tendered_minor')) {
      context.handle(
        _tenderedMinorMeta,
        tenderedMinor.isAcceptableOrUnknown(
          data['tendered_minor']!,
          _tenderedMinorMeta,
        ),
      );
    }
    if (data.containsKey('change_minor')) {
      context.handle(
        _changeMinorMeta,
        changeMinor.isAcceptableOrUnknown(
          data['change_minor']!,
          _changeMinorMeta,
        ),
      );
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('payments_json')) {
      context.handle(
        _paymentsJsonMeta,
        paymentsJson.isAcceptableOrUnknown(
          data['payments_json']!,
          _paymentsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPosSaleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPosSaleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      posTerminalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pos_terminal_id'],
      )!,
      locationNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_node_id'],
      )!,
      stockNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_node_id'],
      )!,
      receiptNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_no'],
      )!,
      totalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_minor'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      soldAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sold_at'],
      )!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      ),
      subtotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtotal_minor'],
      )!,
      discountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_minor'],
      )!,
      taxMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_minor'],
      )!,
      taxInclusive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tax_inclusive'],
      )!,
      tenderedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tendered_minor'],
      )!,
      changeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}change_minor'],
      )!,
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      paymentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payments_json'],
      )!,
    );
  }

  @override
  $LocalPosSalesTableTable createAlias(String alias) {
    return $LocalPosSalesTableTable(attachedDatabase, alias);
  }
}

class LocalPosSaleRow extends DataClass implements Insertable<LocalPosSaleRow> {
  final String id;
  final String orgId;
  final String posTerminalId;
  final String locationNodeId;
  final String stockNodeId;
  final String receiptNo;
  final int totalMinor;
  final String status;
  final String idempotencyKey;
  final DateTime soldAt;
  final String? shiftId;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final bool taxInclusive;
  final int tenderedMinor;
  final int changeMinor;
  final String? customerName;
  final String? notes;
  final String paymentsJson;
  const LocalPosSaleRow({
    required this.id,
    required this.orgId,
    required this.posTerminalId,
    required this.locationNodeId,
    required this.stockNodeId,
    required this.receiptNo,
    required this.totalMinor,
    required this.status,
    required this.idempotencyKey,
    required this.soldAt,
    this.shiftId,
    required this.subtotalMinor,
    required this.discountMinor,
    required this.taxMinor,
    required this.taxInclusive,
    required this.tenderedMinor,
    required this.changeMinor,
    this.customerName,
    this.notes,
    required this.paymentsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['pos_terminal_id'] = Variable<String>(posTerminalId);
    map['location_node_id'] = Variable<String>(locationNodeId);
    map['stock_node_id'] = Variable<String>(stockNodeId);
    map['receipt_no'] = Variable<String>(receiptNo);
    map['total_minor'] = Variable<int>(totalMinor);
    map['status'] = Variable<String>(status);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['sold_at'] = Variable<DateTime>(soldAt);
    if (!nullToAbsent || shiftId != null) {
      map['shift_id'] = Variable<String>(shiftId);
    }
    map['subtotal_minor'] = Variable<int>(subtotalMinor);
    map['discount_minor'] = Variable<int>(discountMinor);
    map['tax_minor'] = Variable<int>(taxMinor);
    map['tax_inclusive'] = Variable<bool>(taxInclusive);
    map['tendered_minor'] = Variable<int>(tenderedMinor);
    map['change_minor'] = Variable<int>(changeMinor);
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['payments_json'] = Variable<String>(paymentsJson);
    return map;
  }

  LocalPosSalesTableCompanion toCompanion(bool nullToAbsent) {
    return LocalPosSalesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      posTerminalId: Value(posTerminalId),
      locationNodeId: Value(locationNodeId),
      stockNodeId: Value(stockNodeId),
      receiptNo: Value(receiptNo),
      totalMinor: Value(totalMinor),
      status: Value(status),
      idempotencyKey: Value(idempotencyKey),
      soldAt: Value(soldAt),
      shiftId: shiftId == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftId),
      subtotalMinor: Value(subtotalMinor),
      discountMinor: Value(discountMinor),
      taxMinor: Value(taxMinor),
      taxInclusive: Value(taxInclusive),
      tenderedMinor: Value(tenderedMinor),
      changeMinor: Value(changeMinor),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      paymentsJson: Value(paymentsJson),
    );
  }

  factory LocalPosSaleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPosSaleRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      posTerminalId: serializer.fromJson<String>(json['posTerminalId']),
      locationNodeId: serializer.fromJson<String>(json['locationNodeId']),
      stockNodeId: serializer.fromJson<String>(json['stockNodeId']),
      receiptNo: serializer.fromJson<String>(json['receiptNo']),
      totalMinor: serializer.fromJson<int>(json['totalMinor']),
      status: serializer.fromJson<String>(json['status']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      soldAt: serializer.fromJson<DateTime>(json['soldAt']),
      shiftId: serializer.fromJson<String?>(json['shiftId']),
      subtotalMinor: serializer.fromJson<int>(json['subtotalMinor']),
      discountMinor: serializer.fromJson<int>(json['discountMinor']),
      taxMinor: serializer.fromJson<int>(json['taxMinor']),
      taxInclusive: serializer.fromJson<bool>(json['taxInclusive']),
      tenderedMinor: serializer.fromJson<int>(json['tenderedMinor']),
      changeMinor: serializer.fromJson<int>(json['changeMinor']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      notes: serializer.fromJson<String?>(json['notes']),
      paymentsJson: serializer.fromJson<String>(json['paymentsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'posTerminalId': serializer.toJson<String>(posTerminalId),
      'locationNodeId': serializer.toJson<String>(locationNodeId),
      'stockNodeId': serializer.toJson<String>(stockNodeId),
      'receiptNo': serializer.toJson<String>(receiptNo),
      'totalMinor': serializer.toJson<int>(totalMinor),
      'status': serializer.toJson<String>(status),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'soldAt': serializer.toJson<DateTime>(soldAt),
      'shiftId': serializer.toJson<String?>(shiftId),
      'subtotalMinor': serializer.toJson<int>(subtotalMinor),
      'discountMinor': serializer.toJson<int>(discountMinor),
      'taxMinor': serializer.toJson<int>(taxMinor),
      'taxInclusive': serializer.toJson<bool>(taxInclusive),
      'tenderedMinor': serializer.toJson<int>(tenderedMinor),
      'changeMinor': serializer.toJson<int>(changeMinor),
      'customerName': serializer.toJson<String?>(customerName),
      'notes': serializer.toJson<String?>(notes),
      'paymentsJson': serializer.toJson<String>(paymentsJson),
    };
  }

  LocalPosSaleRow copyWith({
    String? id,
    String? orgId,
    String? posTerminalId,
    String? locationNodeId,
    String? stockNodeId,
    String? receiptNo,
    int? totalMinor,
    String? status,
    String? idempotencyKey,
    DateTime? soldAt,
    Value<String?> shiftId = const Value.absent(),
    int? subtotalMinor,
    int? discountMinor,
    int? taxMinor,
    bool? taxInclusive,
    int? tenderedMinor,
    int? changeMinor,
    Value<String?> customerName = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    String? paymentsJson,
  }) => LocalPosSaleRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    posTerminalId: posTerminalId ?? this.posTerminalId,
    locationNodeId: locationNodeId ?? this.locationNodeId,
    stockNodeId: stockNodeId ?? this.stockNodeId,
    receiptNo: receiptNo ?? this.receiptNo,
    totalMinor: totalMinor ?? this.totalMinor,
    status: status ?? this.status,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    soldAt: soldAt ?? this.soldAt,
    shiftId: shiftId.present ? shiftId.value : this.shiftId,
    subtotalMinor: subtotalMinor ?? this.subtotalMinor,
    discountMinor: discountMinor ?? this.discountMinor,
    taxMinor: taxMinor ?? this.taxMinor,
    taxInclusive: taxInclusive ?? this.taxInclusive,
    tenderedMinor: tenderedMinor ?? this.tenderedMinor,
    changeMinor: changeMinor ?? this.changeMinor,
    customerName: customerName.present ? customerName.value : this.customerName,
    notes: notes.present ? notes.value : this.notes,
    paymentsJson: paymentsJson ?? this.paymentsJson,
  );
  LocalPosSaleRow copyWithCompanion(LocalPosSalesTableCompanion data) {
    return LocalPosSaleRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      posTerminalId: data.posTerminalId.present
          ? data.posTerminalId.value
          : this.posTerminalId,
      locationNodeId: data.locationNodeId.present
          ? data.locationNodeId.value
          : this.locationNodeId,
      stockNodeId: data.stockNodeId.present
          ? data.stockNodeId.value
          : this.stockNodeId,
      receiptNo: data.receiptNo.present ? data.receiptNo.value : this.receiptNo,
      totalMinor: data.totalMinor.present
          ? data.totalMinor.value
          : this.totalMinor,
      status: data.status.present ? data.status.value : this.status,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      soldAt: data.soldAt.present ? data.soldAt.value : this.soldAt,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      subtotalMinor: data.subtotalMinor.present
          ? data.subtotalMinor.value
          : this.subtotalMinor,
      discountMinor: data.discountMinor.present
          ? data.discountMinor.value
          : this.discountMinor,
      taxMinor: data.taxMinor.present ? data.taxMinor.value : this.taxMinor,
      taxInclusive: data.taxInclusive.present
          ? data.taxInclusive.value
          : this.taxInclusive,
      tenderedMinor: data.tenderedMinor.present
          ? data.tenderedMinor.value
          : this.tenderedMinor,
      changeMinor: data.changeMinor.present
          ? data.changeMinor.value
          : this.changeMinor,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      notes: data.notes.present ? data.notes.value : this.notes,
      paymentsJson: data.paymentsJson.present
          ? data.paymentsJson.value
          : this.paymentsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPosSaleRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('posTerminalId: $posTerminalId, ')
          ..write('locationNodeId: $locationNodeId, ')
          ..write('stockNodeId: $stockNodeId, ')
          ..write('receiptNo: $receiptNo, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('status: $status, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('soldAt: $soldAt, ')
          ..write('shiftId: $shiftId, ')
          ..write('subtotalMinor: $subtotalMinor, ')
          ..write('discountMinor: $discountMinor, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('taxInclusive: $taxInclusive, ')
          ..write('tenderedMinor: $tenderedMinor, ')
          ..write('changeMinor: $changeMinor, ')
          ..write('customerName: $customerName, ')
          ..write('notes: $notes, ')
          ..write('paymentsJson: $paymentsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    posTerminalId,
    locationNodeId,
    stockNodeId,
    receiptNo,
    totalMinor,
    status,
    idempotencyKey,
    soldAt,
    shiftId,
    subtotalMinor,
    discountMinor,
    taxMinor,
    taxInclusive,
    tenderedMinor,
    changeMinor,
    customerName,
    notes,
    paymentsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPosSaleRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.posTerminalId == this.posTerminalId &&
          other.locationNodeId == this.locationNodeId &&
          other.stockNodeId == this.stockNodeId &&
          other.receiptNo == this.receiptNo &&
          other.totalMinor == this.totalMinor &&
          other.status == this.status &&
          other.idempotencyKey == this.idempotencyKey &&
          other.soldAt == this.soldAt &&
          other.shiftId == this.shiftId &&
          other.subtotalMinor == this.subtotalMinor &&
          other.discountMinor == this.discountMinor &&
          other.taxMinor == this.taxMinor &&
          other.taxInclusive == this.taxInclusive &&
          other.tenderedMinor == this.tenderedMinor &&
          other.changeMinor == this.changeMinor &&
          other.customerName == this.customerName &&
          other.notes == this.notes &&
          other.paymentsJson == this.paymentsJson);
}

class LocalPosSalesTableCompanion extends UpdateCompanion<LocalPosSaleRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> posTerminalId;
  final Value<String> locationNodeId;
  final Value<String> stockNodeId;
  final Value<String> receiptNo;
  final Value<int> totalMinor;
  final Value<String> status;
  final Value<String> idempotencyKey;
  final Value<DateTime> soldAt;
  final Value<String?> shiftId;
  final Value<int> subtotalMinor;
  final Value<int> discountMinor;
  final Value<int> taxMinor;
  final Value<bool> taxInclusive;
  final Value<int> tenderedMinor;
  final Value<int> changeMinor;
  final Value<String?> customerName;
  final Value<String?> notes;
  final Value<String> paymentsJson;
  final Value<int> rowid;
  const LocalPosSalesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.posTerminalId = const Value.absent(),
    this.locationNodeId = const Value.absent(),
    this.stockNodeId = const Value.absent(),
    this.receiptNo = const Value.absent(),
    this.totalMinor = const Value.absent(),
    this.status = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.soldAt = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.subtotalMinor = const Value.absent(),
    this.discountMinor = const Value.absent(),
    this.taxMinor = const Value.absent(),
    this.taxInclusive = const Value.absent(),
    this.tenderedMinor = const Value.absent(),
    this.changeMinor = const Value.absent(),
    this.customerName = const Value.absent(),
    this.notes = const Value.absent(),
    this.paymentsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPosSalesTableCompanion.insert({
    required String id,
    required String orgId,
    required String posTerminalId,
    required String locationNodeId,
    required String stockNodeId,
    required String receiptNo,
    required int totalMinor,
    this.status = const Value.absent(),
    required String idempotencyKey,
    required DateTime soldAt,
    this.shiftId = const Value.absent(),
    this.subtotalMinor = const Value.absent(),
    this.discountMinor = const Value.absent(),
    this.taxMinor = const Value.absent(),
    this.taxInclusive = const Value.absent(),
    this.tenderedMinor = const Value.absent(),
    this.changeMinor = const Value.absent(),
    this.customerName = const Value.absent(),
    this.notes = const Value.absent(),
    this.paymentsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       posTerminalId = Value(posTerminalId),
       locationNodeId = Value(locationNodeId),
       stockNodeId = Value(stockNodeId),
       receiptNo = Value(receiptNo),
       totalMinor = Value(totalMinor),
       idempotencyKey = Value(idempotencyKey),
       soldAt = Value(soldAt);
  static Insertable<LocalPosSaleRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? posTerminalId,
    Expression<String>? locationNodeId,
    Expression<String>? stockNodeId,
    Expression<String>? receiptNo,
    Expression<int>? totalMinor,
    Expression<String>? status,
    Expression<String>? idempotencyKey,
    Expression<DateTime>? soldAt,
    Expression<String>? shiftId,
    Expression<int>? subtotalMinor,
    Expression<int>? discountMinor,
    Expression<int>? taxMinor,
    Expression<bool>? taxInclusive,
    Expression<int>? tenderedMinor,
    Expression<int>? changeMinor,
    Expression<String>? customerName,
    Expression<String>? notes,
    Expression<String>? paymentsJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (posTerminalId != null) 'pos_terminal_id': posTerminalId,
      if (locationNodeId != null) 'location_node_id': locationNodeId,
      if (stockNodeId != null) 'stock_node_id': stockNodeId,
      if (receiptNo != null) 'receipt_no': receiptNo,
      if (totalMinor != null) 'total_minor': totalMinor,
      if (status != null) 'status': status,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (soldAt != null) 'sold_at': soldAt,
      if (shiftId != null) 'shift_id': shiftId,
      if (subtotalMinor != null) 'subtotal_minor': subtotalMinor,
      if (discountMinor != null) 'discount_minor': discountMinor,
      if (taxMinor != null) 'tax_minor': taxMinor,
      if (taxInclusive != null) 'tax_inclusive': taxInclusive,
      if (tenderedMinor != null) 'tendered_minor': tenderedMinor,
      if (changeMinor != null) 'change_minor': changeMinor,
      if (customerName != null) 'customer_name': customerName,
      if (notes != null) 'notes': notes,
      if (paymentsJson != null) 'payments_json': paymentsJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPosSalesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? posTerminalId,
    Value<String>? locationNodeId,
    Value<String>? stockNodeId,
    Value<String>? receiptNo,
    Value<int>? totalMinor,
    Value<String>? status,
    Value<String>? idempotencyKey,
    Value<DateTime>? soldAt,
    Value<String?>? shiftId,
    Value<int>? subtotalMinor,
    Value<int>? discountMinor,
    Value<int>? taxMinor,
    Value<bool>? taxInclusive,
    Value<int>? tenderedMinor,
    Value<int>? changeMinor,
    Value<String?>? customerName,
    Value<String?>? notes,
    Value<String>? paymentsJson,
    Value<int>? rowid,
  }) {
    return LocalPosSalesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      posTerminalId: posTerminalId ?? this.posTerminalId,
      locationNodeId: locationNodeId ?? this.locationNodeId,
      stockNodeId: stockNodeId ?? this.stockNodeId,
      receiptNo: receiptNo ?? this.receiptNo,
      totalMinor: totalMinor ?? this.totalMinor,
      status: status ?? this.status,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      soldAt: soldAt ?? this.soldAt,
      shiftId: shiftId ?? this.shiftId,
      subtotalMinor: subtotalMinor ?? this.subtotalMinor,
      discountMinor: discountMinor ?? this.discountMinor,
      taxMinor: taxMinor ?? this.taxMinor,
      taxInclusive: taxInclusive ?? this.taxInclusive,
      tenderedMinor: tenderedMinor ?? this.tenderedMinor,
      changeMinor: changeMinor ?? this.changeMinor,
      customerName: customerName ?? this.customerName,
      notes: notes ?? this.notes,
      paymentsJson: paymentsJson ?? this.paymentsJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (posTerminalId.present) {
      map['pos_terminal_id'] = Variable<String>(posTerminalId.value);
    }
    if (locationNodeId.present) {
      map['location_node_id'] = Variable<String>(locationNodeId.value);
    }
    if (stockNodeId.present) {
      map['stock_node_id'] = Variable<String>(stockNodeId.value);
    }
    if (receiptNo.present) {
      map['receipt_no'] = Variable<String>(receiptNo.value);
    }
    if (totalMinor.present) {
      map['total_minor'] = Variable<int>(totalMinor.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (soldAt.present) {
      map['sold_at'] = Variable<DateTime>(soldAt.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<String>(shiftId.value);
    }
    if (subtotalMinor.present) {
      map['subtotal_minor'] = Variable<int>(subtotalMinor.value);
    }
    if (discountMinor.present) {
      map['discount_minor'] = Variable<int>(discountMinor.value);
    }
    if (taxMinor.present) {
      map['tax_minor'] = Variable<int>(taxMinor.value);
    }
    if (taxInclusive.present) {
      map['tax_inclusive'] = Variable<bool>(taxInclusive.value);
    }
    if (tenderedMinor.present) {
      map['tendered_minor'] = Variable<int>(tenderedMinor.value);
    }
    if (changeMinor.present) {
      map['change_minor'] = Variable<int>(changeMinor.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (paymentsJson.present) {
      map['payments_json'] = Variable<String>(paymentsJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPosSalesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('posTerminalId: $posTerminalId, ')
          ..write('locationNodeId: $locationNodeId, ')
          ..write('stockNodeId: $stockNodeId, ')
          ..write('receiptNo: $receiptNo, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('status: $status, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('soldAt: $soldAt, ')
          ..write('shiftId: $shiftId, ')
          ..write('subtotalMinor: $subtotalMinor, ')
          ..write('discountMinor: $discountMinor, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('taxInclusive: $taxInclusive, ')
          ..write('tenderedMinor: $tenderedMinor, ')
          ..write('changeMinor: $changeMinor, ')
          ..write('customerName: $customerName, ')
          ..write('notes: $notes, ')
          ..write('paymentsJson: $paymentsJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPosSaleLinesTableTable extends LocalPosSaleLinesTable
    with TableInfo<$LocalPosSaleLinesTableTable, LocalPosSaleLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPosSaleLinesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productUomIdMeta = const VerificationMeta(
    'productUomId',
  );
  @override
  late final GeneratedColumn<String> productUomId = GeneratedColumn<String>(
    'product_uom_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inputQtyMeta = const VerificationMeta(
    'inputQty',
  );
  @override
  late final GeneratedColumn<int> inputQty = GeneratedColumn<int>(
    'input_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qtyBaseMeta = const VerificationMeta(
    'qtyBase',
  );
  @override
  late final GeneratedColumn<int> qtyBase = GeneratedColumn<int>(
    'qty_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitPriceMinorMeta = const VerificationMeta(
    'unitPriceMinor',
  );
  @override
  late final GeneratedColumn<int> unitPriceMinor = GeneratedColumn<int>(
    'unit_price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineTotalMinorMeta = const VerificationMeta(
    'lineTotalMinor',
  );
  @override
  late final GeneratedColumn<int> lineTotalMinor = GeneratedColumn<int>(
    'line_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discountMinorMeta = const VerificationMeta(
    'discountMinor',
  );
  @override
  late final GeneratedColumn<int> discountMinor = GeneratedColumn<int>(
    'discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _taxMinorMeta = const VerificationMeta(
    'taxMinor',
  );
  @override
  late final GeneratedColumn<int> taxMinor = GeneratedColumn<int>(
    'tax_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _unitCostMinorMeta = const VerificationMeta(
    'unitCostMinor',
  );
  @override
  late final GeneratedColumn<int> unitCostMinor = GeneratedColumn<int>(
    'unit_cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    saleId,
    productId,
    productUomId,
    inputQty,
    qtyBase,
    unitPriceMinor,
    lineTotalMinor,
    discountMinor,
    taxMinor,
    unitCostMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_pos_sale_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPosSaleLineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sale_id')) {
      context.handle(
        _saleIdMeta,
        saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('product_uom_id')) {
      context.handle(
        _productUomIdMeta,
        productUomId.isAcceptableOrUnknown(
          data['product_uom_id']!,
          _productUomIdMeta,
        ),
      );
    }
    if (data.containsKey('input_qty')) {
      context.handle(
        _inputQtyMeta,
        inputQty.isAcceptableOrUnknown(data['input_qty']!, _inputQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_inputQtyMeta);
    }
    if (data.containsKey('qty_base')) {
      context.handle(
        _qtyBaseMeta,
        qtyBase.isAcceptableOrUnknown(data['qty_base']!, _qtyBaseMeta),
      );
    } else if (isInserting) {
      context.missing(_qtyBaseMeta);
    }
    if (data.containsKey('unit_price_minor')) {
      context.handle(
        _unitPriceMinorMeta,
        unitPriceMinor.isAcceptableOrUnknown(
          data['unit_price_minor']!,
          _unitPriceMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_unitPriceMinorMeta);
    }
    if (data.containsKey('line_total_minor')) {
      context.handle(
        _lineTotalMinorMeta,
        lineTotalMinor.isAcceptableOrUnknown(
          data['line_total_minor']!,
          _lineTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lineTotalMinorMeta);
    }
    if (data.containsKey('discount_minor')) {
      context.handle(
        _discountMinorMeta,
        discountMinor.isAcceptableOrUnknown(
          data['discount_minor']!,
          _discountMinorMeta,
        ),
      );
    }
    if (data.containsKey('tax_minor')) {
      context.handle(
        _taxMinorMeta,
        taxMinor.isAcceptableOrUnknown(data['tax_minor']!, _taxMinorMeta),
      );
    }
    if (data.containsKey('unit_cost_minor')) {
      context.handle(
        _unitCostMinorMeta,
        unitCostMinor.isAcceptableOrUnknown(
          data['unit_cost_minor']!,
          _unitCostMinorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPosSaleLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPosSaleLineRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      saleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      productUomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_uom_id'],
      ),
      inputQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}input_qty'],
      )!,
      qtyBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty_base'],
      )!,
      unitPriceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_price_minor'],
      )!,
      lineTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_total_minor'],
      )!,
      discountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_minor'],
      )!,
      taxMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_minor'],
      )!,
      unitCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_cost_minor'],
      )!,
    );
  }

  @override
  $LocalPosSaleLinesTableTable createAlias(String alias) {
    return $LocalPosSaleLinesTableTable(attachedDatabase, alias);
  }
}

class LocalPosSaleLineRow extends DataClass
    implements Insertable<LocalPosSaleLineRow> {
  final int id;
  final String saleId;
  final String productId;
  final String? productUomId;
  final int inputQty;
  final int qtyBase;
  final int unitPriceMinor;
  final int lineTotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int unitCostMinor;
  const LocalPosSaleLineRow({
    required this.id,
    required this.saleId,
    required this.productId,
    this.productUomId,
    required this.inputQty,
    required this.qtyBase,
    required this.unitPriceMinor,
    required this.lineTotalMinor,
    required this.discountMinor,
    required this.taxMinor,
    required this.unitCostMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sale_id'] = Variable<String>(saleId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || productUomId != null) {
      map['product_uom_id'] = Variable<String>(productUomId);
    }
    map['input_qty'] = Variable<int>(inputQty);
    map['qty_base'] = Variable<int>(qtyBase);
    map['unit_price_minor'] = Variable<int>(unitPriceMinor);
    map['line_total_minor'] = Variable<int>(lineTotalMinor);
    map['discount_minor'] = Variable<int>(discountMinor);
    map['tax_minor'] = Variable<int>(taxMinor);
    map['unit_cost_minor'] = Variable<int>(unitCostMinor);
    return map;
  }

  LocalPosSaleLinesTableCompanion toCompanion(bool nullToAbsent) {
    return LocalPosSaleLinesTableCompanion(
      id: Value(id),
      saleId: Value(saleId),
      productId: Value(productId),
      productUomId: productUomId == null && nullToAbsent
          ? const Value.absent()
          : Value(productUomId),
      inputQty: Value(inputQty),
      qtyBase: Value(qtyBase),
      unitPriceMinor: Value(unitPriceMinor),
      lineTotalMinor: Value(lineTotalMinor),
      discountMinor: Value(discountMinor),
      taxMinor: Value(taxMinor),
      unitCostMinor: Value(unitCostMinor),
    );
  }

  factory LocalPosSaleLineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPosSaleLineRow(
      id: serializer.fromJson<int>(json['id']),
      saleId: serializer.fromJson<String>(json['saleId']),
      productId: serializer.fromJson<String>(json['productId']),
      productUomId: serializer.fromJson<String?>(json['productUomId']),
      inputQty: serializer.fromJson<int>(json['inputQty']),
      qtyBase: serializer.fromJson<int>(json['qtyBase']),
      unitPriceMinor: serializer.fromJson<int>(json['unitPriceMinor']),
      lineTotalMinor: serializer.fromJson<int>(json['lineTotalMinor']),
      discountMinor: serializer.fromJson<int>(json['discountMinor']),
      taxMinor: serializer.fromJson<int>(json['taxMinor']),
      unitCostMinor: serializer.fromJson<int>(json['unitCostMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'saleId': serializer.toJson<String>(saleId),
      'productId': serializer.toJson<String>(productId),
      'productUomId': serializer.toJson<String?>(productUomId),
      'inputQty': serializer.toJson<int>(inputQty),
      'qtyBase': serializer.toJson<int>(qtyBase),
      'unitPriceMinor': serializer.toJson<int>(unitPriceMinor),
      'lineTotalMinor': serializer.toJson<int>(lineTotalMinor),
      'discountMinor': serializer.toJson<int>(discountMinor),
      'taxMinor': serializer.toJson<int>(taxMinor),
      'unitCostMinor': serializer.toJson<int>(unitCostMinor),
    };
  }

  LocalPosSaleLineRow copyWith({
    int? id,
    String? saleId,
    String? productId,
    Value<String?> productUomId = const Value.absent(),
    int? inputQty,
    int? qtyBase,
    int? unitPriceMinor,
    int? lineTotalMinor,
    int? discountMinor,
    int? taxMinor,
    int? unitCostMinor,
  }) => LocalPosSaleLineRow(
    id: id ?? this.id,
    saleId: saleId ?? this.saleId,
    productId: productId ?? this.productId,
    productUomId: productUomId.present ? productUomId.value : this.productUomId,
    inputQty: inputQty ?? this.inputQty,
    qtyBase: qtyBase ?? this.qtyBase,
    unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
    lineTotalMinor: lineTotalMinor ?? this.lineTotalMinor,
    discountMinor: discountMinor ?? this.discountMinor,
    taxMinor: taxMinor ?? this.taxMinor,
    unitCostMinor: unitCostMinor ?? this.unitCostMinor,
  );
  LocalPosSaleLineRow copyWithCompanion(LocalPosSaleLinesTableCompanion data) {
    return LocalPosSaleLineRow(
      id: data.id.present ? data.id.value : this.id,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      productId: data.productId.present ? data.productId.value : this.productId,
      productUomId: data.productUomId.present
          ? data.productUomId.value
          : this.productUomId,
      inputQty: data.inputQty.present ? data.inputQty.value : this.inputQty,
      qtyBase: data.qtyBase.present ? data.qtyBase.value : this.qtyBase,
      unitPriceMinor: data.unitPriceMinor.present
          ? data.unitPriceMinor.value
          : this.unitPriceMinor,
      lineTotalMinor: data.lineTotalMinor.present
          ? data.lineTotalMinor.value
          : this.lineTotalMinor,
      discountMinor: data.discountMinor.present
          ? data.discountMinor.value
          : this.discountMinor,
      taxMinor: data.taxMinor.present ? data.taxMinor.value : this.taxMinor,
      unitCostMinor: data.unitCostMinor.present
          ? data.unitCostMinor.value
          : this.unitCostMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPosSaleLineRow(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('productId: $productId, ')
          ..write('productUomId: $productUomId, ')
          ..write('inputQty: $inputQty, ')
          ..write('qtyBase: $qtyBase, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('lineTotalMinor: $lineTotalMinor, ')
          ..write('discountMinor: $discountMinor, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('unitCostMinor: $unitCostMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    saleId,
    productId,
    productUomId,
    inputQty,
    qtyBase,
    unitPriceMinor,
    lineTotalMinor,
    discountMinor,
    taxMinor,
    unitCostMinor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPosSaleLineRow &&
          other.id == this.id &&
          other.saleId == this.saleId &&
          other.productId == this.productId &&
          other.productUomId == this.productUomId &&
          other.inputQty == this.inputQty &&
          other.qtyBase == this.qtyBase &&
          other.unitPriceMinor == this.unitPriceMinor &&
          other.lineTotalMinor == this.lineTotalMinor &&
          other.discountMinor == this.discountMinor &&
          other.taxMinor == this.taxMinor &&
          other.unitCostMinor == this.unitCostMinor);
}

class LocalPosSaleLinesTableCompanion
    extends UpdateCompanion<LocalPosSaleLineRow> {
  final Value<int> id;
  final Value<String> saleId;
  final Value<String> productId;
  final Value<String?> productUomId;
  final Value<int> inputQty;
  final Value<int> qtyBase;
  final Value<int> unitPriceMinor;
  final Value<int> lineTotalMinor;
  final Value<int> discountMinor;
  final Value<int> taxMinor;
  final Value<int> unitCostMinor;
  const LocalPosSaleLinesTableCompanion({
    this.id = const Value.absent(),
    this.saleId = const Value.absent(),
    this.productId = const Value.absent(),
    this.productUomId = const Value.absent(),
    this.inputQty = const Value.absent(),
    this.qtyBase = const Value.absent(),
    this.unitPriceMinor = const Value.absent(),
    this.lineTotalMinor = const Value.absent(),
    this.discountMinor = const Value.absent(),
    this.taxMinor = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
  });
  LocalPosSaleLinesTableCompanion.insert({
    this.id = const Value.absent(),
    required String saleId,
    required String productId,
    this.productUomId = const Value.absent(),
    required int inputQty,
    required int qtyBase,
    required int unitPriceMinor,
    required int lineTotalMinor,
    this.discountMinor = const Value.absent(),
    this.taxMinor = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
  }) : saleId = Value(saleId),
       productId = Value(productId),
       inputQty = Value(inputQty),
       qtyBase = Value(qtyBase),
       unitPriceMinor = Value(unitPriceMinor),
       lineTotalMinor = Value(lineTotalMinor);
  static Insertable<LocalPosSaleLineRow> custom({
    Expression<int>? id,
    Expression<String>? saleId,
    Expression<String>? productId,
    Expression<String>? productUomId,
    Expression<int>? inputQty,
    Expression<int>? qtyBase,
    Expression<int>? unitPriceMinor,
    Expression<int>? lineTotalMinor,
    Expression<int>? discountMinor,
    Expression<int>? taxMinor,
    Expression<int>? unitCostMinor,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (saleId != null) 'sale_id': saleId,
      if (productId != null) 'product_id': productId,
      if (productUomId != null) 'product_uom_id': productUomId,
      if (inputQty != null) 'input_qty': inputQty,
      if (qtyBase != null) 'qty_base': qtyBase,
      if (unitPriceMinor != null) 'unit_price_minor': unitPriceMinor,
      if (lineTotalMinor != null) 'line_total_minor': lineTotalMinor,
      if (discountMinor != null) 'discount_minor': discountMinor,
      if (taxMinor != null) 'tax_minor': taxMinor,
      if (unitCostMinor != null) 'unit_cost_minor': unitCostMinor,
    });
  }

  LocalPosSaleLinesTableCompanion copyWith({
    Value<int>? id,
    Value<String>? saleId,
    Value<String>? productId,
    Value<String?>? productUomId,
    Value<int>? inputQty,
    Value<int>? qtyBase,
    Value<int>? unitPriceMinor,
    Value<int>? lineTotalMinor,
    Value<int>? discountMinor,
    Value<int>? taxMinor,
    Value<int>? unitCostMinor,
  }) {
    return LocalPosSaleLinesTableCompanion(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      productUomId: productUomId ?? this.productUomId,
      inputQty: inputQty ?? this.inputQty,
      qtyBase: qtyBase ?? this.qtyBase,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      lineTotalMinor: lineTotalMinor ?? this.lineTotalMinor,
      discountMinor: discountMinor ?? this.discountMinor,
      taxMinor: taxMinor ?? this.taxMinor,
      unitCostMinor: unitCostMinor ?? this.unitCostMinor,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (productUomId.present) {
      map['product_uom_id'] = Variable<String>(productUomId.value);
    }
    if (inputQty.present) {
      map['input_qty'] = Variable<int>(inputQty.value);
    }
    if (qtyBase.present) {
      map['qty_base'] = Variable<int>(qtyBase.value);
    }
    if (unitPriceMinor.present) {
      map['unit_price_minor'] = Variable<int>(unitPriceMinor.value);
    }
    if (lineTotalMinor.present) {
      map['line_total_minor'] = Variable<int>(lineTotalMinor.value);
    }
    if (discountMinor.present) {
      map['discount_minor'] = Variable<int>(discountMinor.value);
    }
    if (taxMinor.present) {
      map['tax_minor'] = Variable<int>(taxMinor.value);
    }
    if (unitCostMinor.present) {
      map['unit_cost_minor'] = Variable<int>(unitCostMinor.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPosSaleLinesTableCompanion(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('productId: $productId, ')
          ..write('productUomId: $productUomId, ')
          ..write('inputQty: $inputQty, ')
          ..write('qtyBase: $qtyBase, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('lineTotalMinor: $lineTotalMinor, ')
          ..write('discountMinor: $discountMinor, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('unitCostMinor: $unitCostMinor')
          ..write(')'))
        .toString();
  }
}

class $LocalHeldCartsTableTable extends LocalHeldCartsTable
    with TableInfo<$LocalHeldCartsTableTable, LocalHeldCartRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalHeldCartsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _posTerminalIdMeta = const VerificationMeta(
    'posTerminalId',
  );
  @override
  late final GeneratedColumn<String> posTerminalId = GeneratedColumn<String>(
    'pos_terminal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCountMeta = const VerificationMeta(
    'itemCount',
  );
  @override
  late final GeneratedColumn<int> itemCount = GeneratedColumn<int>(
    'item_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalMinorMeta = const VerificationMeta(
    'totalMinor',
  );
  @override
  late final GeneratedColumn<int> totalMinor = GeneratedColumn<int>(
    'total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    posTerminalId,
    label,
    itemCount,
    totalMinor,
    payloadJson,
    savedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_held_carts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalHeldCartRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('pos_terminal_id')) {
      context.handle(
        _posTerminalIdMeta,
        posTerminalId.isAcceptableOrUnknown(
          data['pos_terminal_id']!,
          _posTerminalIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_posTerminalIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('item_count')) {
      context.handle(
        _itemCountMeta,
        itemCount.isAcceptableOrUnknown(data['item_count']!, _itemCountMeta),
      );
    }
    if (data.containsKey('total_minor')) {
      context.handle(
        _totalMinorMeta,
        totalMinor.isAcceptableOrUnknown(data['total_minor']!, _totalMinorMeta),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalHeldCartRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalHeldCartRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      posTerminalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pos_terminal_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      itemCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_count'],
      )!,
      totalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_minor'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
    );
  }

  @override
  $LocalHeldCartsTableTable createAlias(String alias) {
    return $LocalHeldCartsTableTable(attachedDatabase, alias);
  }
}

class LocalHeldCartRow extends DataClass
    implements Insertable<LocalHeldCartRow> {
  final String id;
  final String orgId;
  final String posTerminalId;
  final String label;
  final int itemCount;
  final int totalMinor;
  final String payloadJson;
  final DateTime savedAt;
  const LocalHeldCartRow({
    required this.id,
    required this.orgId,
    required this.posTerminalId,
    required this.label,
    required this.itemCount,
    required this.totalMinor,
    required this.payloadJson,
    required this.savedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['pos_terminal_id'] = Variable<String>(posTerminalId);
    map['label'] = Variable<String>(label);
    map['item_count'] = Variable<int>(itemCount);
    map['total_minor'] = Variable<int>(totalMinor);
    map['payload_json'] = Variable<String>(payloadJson);
    map['saved_at'] = Variable<DateTime>(savedAt);
    return map;
  }

  LocalHeldCartsTableCompanion toCompanion(bool nullToAbsent) {
    return LocalHeldCartsTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      posTerminalId: Value(posTerminalId),
      label: Value(label),
      itemCount: Value(itemCount),
      totalMinor: Value(totalMinor),
      payloadJson: Value(payloadJson),
      savedAt: Value(savedAt),
    );
  }

  factory LocalHeldCartRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalHeldCartRow(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      posTerminalId: serializer.fromJson<String>(json['posTerminalId']),
      label: serializer.fromJson<String>(json['label']),
      itemCount: serializer.fromJson<int>(json['itemCount']),
      totalMinor: serializer.fromJson<int>(json['totalMinor']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'posTerminalId': serializer.toJson<String>(posTerminalId),
      'label': serializer.toJson<String>(label),
      'itemCount': serializer.toJson<int>(itemCount),
      'totalMinor': serializer.toJson<int>(totalMinor),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'savedAt': serializer.toJson<DateTime>(savedAt),
    };
  }

  LocalHeldCartRow copyWith({
    String? id,
    String? orgId,
    String? posTerminalId,
    String? label,
    int? itemCount,
    int? totalMinor,
    String? payloadJson,
    DateTime? savedAt,
  }) => LocalHeldCartRow(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    posTerminalId: posTerminalId ?? this.posTerminalId,
    label: label ?? this.label,
    itemCount: itemCount ?? this.itemCount,
    totalMinor: totalMinor ?? this.totalMinor,
    payloadJson: payloadJson ?? this.payloadJson,
    savedAt: savedAt ?? this.savedAt,
  );
  LocalHeldCartRow copyWithCompanion(LocalHeldCartsTableCompanion data) {
    return LocalHeldCartRow(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      posTerminalId: data.posTerminalId.present
          ? data.posTerminalId.value
          : this.posTerminalId,
      label: data.label.present ? data.label.value : this.label,
      itemCount: data.itemCount.present ? data.itemCount.value : this.itemCount,
      totalMinor: data.totalMinor.present
          ? data.totalMinor.value
          : this.totalMinor,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalHeldCartRow(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('posTerminalId: $posTerminalId, ')
          ..write('label: $label, ')
          ..write('itemCount: $itemCount, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    posTerminalId,
    label,
    itemCount,
    totalMinor,
    payloadJson,
    savedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalHeldCartRow &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.posTerminalId == this.posTerminalId &&
          other.label == this.label &&
          other.itemCount == this.itemCount &&
          other.totalMinor == this.totalMinor &&
          other.payloadJson == this.payloadJson &&
          other.savedAt == this.savedAt);
}

class LocalHeldCartsTableCompanion extends UpdateCompanion<LocalHeldCartRow> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> posTerminalId;
  final Value<String> label;
  final Value<int> itemCount;
  final Value<int> totalMinor;
  final Value<String> payloadJson;
  final Value<DateTime> savedAt;
  final Value<int> rowid;
  const LocalHeldCartsTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.posTerminalId = const Value.absent(),
    this.label = const Value.absent(),
    this.itemCount = const Value.absent(),
    this.totalMinor = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalHeldCartsTableCompanion.insert({
    required String id,
    required String orgId,
    required String posTerminalId,
    required String label,
    this.itemCount = const Value.absent(),
    this.totalMinor = const Value.absent(),
    required String payloadJson,
    required DateTime savedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       posTerminalId = Value(posTerminalId),
       label = Value(label),
       payloadJson = Value(payloadJson),
       savedAt = Value(savedAt);
  static Insertable<LocalHeldCartRow> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? posTerminalId,
    Expression<String>? label,
    Expression<int>? itemCount,
    Expression<int>? totalMinor,
    Expression<String>? payloadJson,
    Expression<DateTime>? savedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (posTerminalId != null) 'pos_terminal_id': posTerminalId,
      if (label != null) 'label': label,
      if (itemCount != null) 'item_count': itemCount,
      if (totalMinor != null) 'total_minor': totalMinor,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (savedAt != null) 'saved_at': savedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalHeldCartsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? posTerminalId,
    Value<String>? label,
    Value<int>? itemCount,
    Value<int>? totalMinor,
    Value<String>? payloadJson,
    Value<DateTime>? savedAt,
    Value<int>? rowid,
  }) {
    return LocalHeldCartsTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      posTerminalId: posTerminalId ?? this.posTerminalId,
      label: label ?? this.label,
      itemCount: itemCount ?? this.itemCount,
      totalMinor: totalMinor ?? this.totalMinor,
      payloadJson: payloadJson ?? this.payloadJson,
      savedAt: savedAt ?? this.savedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (posTerminalId.present) {
      map['pos_terminal_id'] = Variable<String>(posTerminalId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (itemCount.present) {
      map['item_count'] = Variable<int>(itemCount.value);
    }
    if (totalMinor.present) {
      map['total_minor'] = Variable<int>(totalMinor.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalHeldCartsTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('posTerminalId: $posTerminalId, ')
          ..write('label: $label, ')
          ..write('itemCount: $itemCount, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('savedAt: $savedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NodeReorderPoliciesTableTable extends NodeReorderPoliciesTable
    with
        TableInfo<
          $NodeReorderPoliciesTableTable,
          NodeReorderPoliciesTableData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NodeReorderPoliciesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minStockBaseMeta = const VerificationMeta(
    'minStockBase',
  );
  @override
  late final GeneratedColumn<int> minStockBase = GeneratedColumn<int>(
    'min_stock_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reorderQtyBaseMeta = const VerificationMeta(
    'reorderQtyBase',
  );
  @override
  late final GeneratedColumn<int> reorderQtyBase = GeneratedColumn<int>(
    'reorder_qty_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    orgId,
    nodeId,
    productId,
    minStockBase,
    reorderQtyBase,
    syncSeq,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'node_reorder_policies';
  @override
  VerificationContext validateIntegrity(
    Insertable<NodeReorderPoliciesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('min_stock_base')) {
      context.handle(
        _minStockBaseMeta,
        minStockBase.isAcceptableOrUnknown(
          data['min_stock_base']!,
          _minStockBaseMeta,
        ),
      );
    }
    if (data.containsKey('reorder_qty_base')) {
      context.handle(
        _reorderQtyBaseMeta,
        reorderQtyBase.isAcceptableOrUnknown(
          data['reorder_qty_base']!,
          _reorderQtyBaseMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orgId, nodeId, productId};
  @override
  NodeReorderPoliciesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NodeReorderPoliciesTableData(
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      minStockBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_stock_base'],
      )!,
      reorderQtyBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reorder_qty_base'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $NodeReorderPoliciesTableTable createAlias(String alias) {
    return $NodeReorderPoliciesTableTable(attachedDatabase, alias);
  }
}

class NodeReorderPoliciesTableData extends DataClass
    implements Insertable<NodeReorderPoliciesTableData> {
  final String orgId;
  final String nodeId;
  final String productId;
  final int minStockBase;
  final int reorderQtyBase;
  final int syncSeq;
  final DateTime? updatedAt;
  const NodeReorderPoliciesTableData({
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.minStockBase,
    required this.reorderQtyBase,
    required this.syncSeq,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['product_id'] = Variable<String>(productId);
    map['min_stock_base'] = Variable<int>(minStockBase);
    map['reorder_qty_base'] = Variable<int>(reorderQtyBase);
    map['sync_seq'] = Variable<int>(syncSeq);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  NodeReorderPoliciesTableCompanion toCompanion(bool nullToAbsent) {
    return NodeReorderPoliciesTableCompanion(
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      productId: Value(productId),
      minStockBase: Value(minStockBase),
      reorderQtyBase: Value(reorderQtyBase),
      syncSeq: Value(syncSeq),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory NodeReorderPoliciesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NodeReorderPoliciesTableData(
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      productId: serializer.fromJson<String>(json['productId']),
      minStockBase: serializer.fromJson<int>(json['minStockBase']),
      reorderQtyBase: serializer.fromJson<int>(json['reorderQtyBase']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'productId': serializer.toJson<String>(productId),
      'minStockBase': serializer.toJson<int>(minStockBase),
      'reorderQtyBase': serializer.toJson<int>(reorderQtyBase),
      'syncSeq': serializer.toJson<int>(syncSeq),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  NodeReorderPoliciesTableData copyWith({
    String? orgId,
    String? nodeId,
    String? productId,
    int? minStockBase,
    int? reorderQtyBase,
    int? syncSeq,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => NodeReorderPoliciesTableData(
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    productId: productId ?? this.productId,
    minStockBase: minStockBase ?? this.minStockBase,
    reorderQtyBase: reorderQtyBase ?? this.reorderQtyBase,
    syncSeq: syncSeq ?? this.syncSeq,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  NodeReorderPoliciesTableData copyWithCompanion(
    NodeReorderPoliciesTableCompanion data,
  ) {
    return NodeReorderPoliciesTableData(
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      productId: data.productId.present ? data.productId.value : this.productId,
      minStockBase: data.minStockBase.present
          ? data.minStockBase.value
          : this.minStockBase,
      reorderQtyBase: data.reorderQtyBase.present
          ? data.reorderQtyBase.value
          : this.reorderQtyBase,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NodeReorderPoliciesTableData(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('minStockBase: $minStockBase, ')
          ..write('reorderQtyBase: $reorderQtyBase, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    orgId,
    nodeId,
    productId,
    minStockBase,
    reorderQtyBase,
    syncSeq,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NodeReorderPoliciesTableData &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.productId == this.productId &&
          other.minStockBase == this.minStockBase &&
          other.reorderQtyBase == this.reorderQtyBase &&
          other.syncSeq == this.syncSeq &&
          other.updatedAt == this.updatedAt);
}

class NodeReorderPoliciesTableCompanion
    extends UpdateCompanion<NodeReorderPoliciesTableData> {
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> productId;
  final Value<int> minStockBase;
  final Value<int> reorderQtyBase;
  final Value<int> syncSeq;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const NodeReorderPoliciesTableCompanion({
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.productId = const Value.absent(),
    this.minStockBase = const Value.absent(),
    this.reorderQtyBase = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NodeReorderPoliciesTableCompanion.insert({
    required String orgId,
    required String nodeId,
    required String productId,
    this.minStockBase = const Value.absent(),
    this.reorderQtyBase = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : orgId = Value(orgId),
       nodeId = Value(nodeId),
       productId = Value(productId);
  static Insertable<NodeReorderPoliciesTableData> custom({
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? productId,
    Expression<int>? minStockBase,
    Expression<int>? reorderQtyBase,
    Expression<int>? syncSeq,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (productId != null) 'product_id': productId,
      if (minStockBase != null) 'min_stock_base': minStockBase,
      if (reorderQtyBase != null) 'reorder_qty_base': reorderQtyBase,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NodeReorderPoliciesTableCompanion copyWith({
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? productId,
    Value<int>? minStockBase,
    Value<int>? reorderQtyBase,
    Value<int>? syncSeq,
    Value<DateTime?>? updatedAt,
    Value<int>? rowid,
  }) {
    return NodeReorderPoliciesTableCompanion(
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      productId: productId ?? this.productId,
      minStockBase: minStockBase ?? this.minStockBase,
      reorderQtyBase: reorderQtyBase ?? this.reorderQtyBase,
      syncSeq: syncSeq ?? this.syncSeq,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (minStockBase.present) {
      map['min_stock_base'] = Variable<int>(minStockBase.value);
    }
    if (reorderQtyBase.present) {
      map['reorder_qty_base'] = Variable<int>(reorderQtyBase.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NodeReorderPoliciesTableCompanion(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('minStockBase: $minStockBase, ')
          ..write('reorderQtyBase: $reorderQtyBase, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StocktakeSessionsTableTable extends StocktakeSessionsTable
    with TableInfo<$StocktakeSessionsTableTable, StocktakeSessionsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StocktakeSessionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionNoMeta = const VerificationMeta(
    'sessionNo',
  );
  @override
  late final GeneratedColumn<String> sessionNo = GeneratedColumn<String>(
    'session_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('committed'),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _committedAtMeta = const VerificationMeta(
    'committedAt',
  );
  @override
  late final GeneratedColumn<DateTime> committedAt = GeneratedColumn<DateTime>(
    'committed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    nodeId,
    sessionNo,
    status,
    notes,
    startedAt,
    committedAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stocktake_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<StocktakeSessionsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('session_no')) {
      context.handle(
        _sessionNoMeta,
        sessionNo.isAcceptableOrUnknown(data['session_no']!, _sessionNoMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionNoMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('committed_at')) {
      context.handle(
        _committedAtMeta,
        committedAt.isAcceptableOrUnknown(
          data['committed_at']!,
          _committedAtMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StocktakeSessionsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StocktakeSessionsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      sessionNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_no'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      committedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}committed_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StocktakeSessionsTableTable createAlias(String alias) {
    return $StocktakeSessionsTableTable(attachedDatabase, alias);
  }
}

class StocktakeSessionsTableData extends DataClass
    implements Insertable<StocktakeSessionsTableData> {
  final String id;
  final String orgId;
  final String nodeId;
  final String sessionNo;
  final String status;
  final String notes;
  final DateTime startedAt;
  final DateTime? committedAt;
  final int syncSeq;
  const StocktakeSessionsTableData({
    required this.id,
    required this.orgId,
    required this.nodeId,
    required this.sessionNo,
    required this.status,
    required this.notes,
    required this.startedAt,
    this.committedAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['session_no'] = Variable<String>(sessionNo);
    map['status'] = Variable<String>(status);
    map['notes'] = Variable<String>(notes);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || committedAt != null) {
      map['committed_at'] = Variable<DateTime>(committedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StocktakeSessionsTableCompanion toCompanion(bool nullToAbsent) {
    return StocktakeSessionsTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      sessionNo: Value(sessionNo),
      status: Value(status),
      notes: Value(notes),
      startedAt: Value(startedAt),
      committedAt: committedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(committedAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory StocktakeSessionsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StocktakeSessionsTableData(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      sessionNo: serializer.fromJson<String>(json['sessionNo']),
      status: serializer.fromJson<String>(json['status']),
      notes: serializer.fromJson<String>(json['notes']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      committedAt: serializer.fromJson<DateTime?>(json['committedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'sessionNo': serializer.toJson<String>(sessionNo),
      'status': serializer.toJson<String>(status),
      'notes': serializer.toJson<String>(notes),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'committedAt': serializer.toJson<DateTime?>(committedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StocktakeSessionsTableData copyWith({
    String? id,
    String? orgId,
    String? nodeId,
    String? sessionNo,
    String? status,
    String? notes,
    DateTime? startedAt,
    Value<DateTime?> committedAt = const Value.absent(),
    int? syncSeq,
  }) => StocktakeSessionsTableData(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    sessionNo: sessionNo ?? this.sessionNo,
    status: status ?? this.status,
    notes: notes ?? this.notes,
    startedAt: startedAt ?? this.startedAt,
    committedAt: committedAt.present ? committedAt.value : this.committedAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StocktakeSessionsTableData copyWithCompanion(
    StocktakeSessionsTableCompanion data,
  ) {
    return StocktakeSessionsTableData(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      sessionNo: data.sessionNo.present ? data.sessionNo.value : this.sessionNo,
      status: data.status.present ? data.status.value : this.status,
      notes: data.notes.present ? data.notes.value : this.notes,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      committedAt: data.committedAt.present
          ? data.committedAt.value
          : this.committedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StocktakeSessionsTableData(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('sessionNo: $sessionNo, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('startedAt: $startedAt, ')
          ..write('committedAt: $committedAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    nodeId,
    sessionNo,
    status,
    notes,
    startedAt,
    committedAt,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StocktakeSessionsTableData &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.sessionNo == this.sessionNo &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.startedAt == this.startedAt &&
          other.committedAt == this.committedAt &&
          other.syncSeq == this.syncSeq);
}

class StocktakeSessionsTableCompanion
    extends UpdateCompanion<StocktakeSessionsTableData> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> sessionNo;
  final Value<String> status;
  final Value<String> notes;
  final Value<DateTime> startedAt;
  final Value<DateTime?> committedAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StocktakeSessionsTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.sessionNo = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.committedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StocktakeSessionsTableCompanion.insert({
    required String id,
    required String orgId,
    required String nodeId,
    required String sessionNo,
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime startedAt,
    this.committedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       nodeId = Value(nodeId),
       sessionNo = Value(sessionNo),
       startedAt = Value(startedAt);
  static Insertable<StocktakeSessionsTableData> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? sessionNo,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? committedAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (sessionNo != null) 'session_no': sessionNo,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (startedAt != null) 'started_at': startedAt,
      if (committedAt != null) 'committed_at': committedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StocktakeSessionsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? sessionNo,
    Value<String>? status,
    Value<String>? notes,
    Value<DateTime>? startedAt,
    Value<DateTime?>? committedAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StocktakeSessionsTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      sessionNo: sessionNo ?? this.sessionNo,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      startedAt: startedAt ?? this.startedAt,
      committedAt: committedAt ?? this.committedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (sessionNo.present) {
      map['session_no'] = Variable<String>(sessionNo.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (committedAt.present) {
      map['committed_at'] = Variable<DateTime>(committedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StocktakeSessionsTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('sessionNo: $sessionNo, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('startedAt: $startedAt, ')
          ..write('committedAt: $committedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StocktakeLinesTableTable extends StocktakeLinesTable
    with TableInfo<$StocktakeLinesTableTable, StocktakeLinesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StocktakeLinesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedBaseMeta = const VerificationMeta(
    'expectedBase',
  );
  @override
  late final GeneratedColumn<int> expectedBase = GeneratedColumn<int>(
    'expected_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _countedBaseMeta = const VerificationMeta(
    'countedBase',
  );
  @override
  late final GeneratedColumn<int> countedBase = GeneratedColumn<int>(
    'counted_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _varianceBaseMeta = const VerificationMeta(
    'varianceBase',
  );
  @override
  late final GeneratedColumn<int> varianceBase = GeneratedColumn<int>(
    'variance_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _unitCostMinorMeta = const VerificationMeta(
    'unitCostMinor',
  );
  @override
  late final GeneratedColumn<int> unitCostMinor = GeneratedColumn<int>(
    'unit_cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    sessionId,
    productId,
    expectedBase,
    countedBase,
    varianceBase,
    unitCostMinor,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stocktake_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<StocktakeLinesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('expected_base')) {
      context.handle(
        _expectedBaseMeta,
        expectedBase.isAcceptableOrUnknown(
          data['expected_base']!,
          _expectedBaseMeta,
        ),
      );
    }
    if (data.containsKey('counted_base')) {
      context.handle(
        _countedBaseMeta,
        countedBase.isAcceptableOrUnknown(
          data['counted_base']!,
          _countedBaseMeta,
        ),
      );
    }
    if (data.containsKey('variance_base')) {
      context.handle(
        _varianceBaseMeta,
        varianceBase.isAcceptableOrUnknown(
          data['variance_base']!,
          _varianceBaseMeta,
        ),
      );
    }
    if (data.containsKey('unit_cost_minor')) {
      context.handle(
        _unitCostMinorMeta,
        unitCostMinor.isAcceptableOrUnknown(
          data['unit_cost_minor']!,
          _unitCostMinorMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StocktakeLinesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StocktakeLinesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      expectedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_base'],
      )!,
      countedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counted_base'],
      )!,
      varianceBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}variance_base'],
      )!,
      unitCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_cost_minor'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $StocktakeLinesTableTable createAlias(String alias) {
    return $StocktakeLinesTableTable(attachedDatabase, alias);
  }
}

class StocktakeLinesTableData extends DataClass
    implements Insertable<StocktakeLinesTableData> {
  final String id;
  final String orgId;
  final String sessionId;
  final String productId;
  final int expectedBase;
  final int countedBase;
  final int varianceBase;
  final int unitCostMinor;
  final int syncSeq;
  const StocktakeLinesTableData({
    required this.id,
    required this.orgId,
    required this.sessionId,
    required this.productId,
    required this.expectedBase,
    required this.countedBase,
    required this.varianceBase,
    required this.unitCostMinor,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['session_id'] = Variable<String>(sessionId);
    map['product_id'] = Variable<String>(productId);
    map['expected_base'] = Variable<int>(expectedBase);
    map['counted_base'] = Variable<int>(countedBase);
    map['variance_base'] = Variable<int>(varianceBase);
    map['unit_cost_minor'] = Variable<int>(unitCostMinor);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  StocktakeLinesTableCompanion toCompanion(bool nullToAbsent) {
    return StocktakeLinesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      sessionId: Value(sessionId),
      productId: Value(productId),
      expectedBase: Value(expectedBase),
      countedBase: Value(countedBase),
      varianceBase: Value(varianceBase),
      unitCostMinor: Value(unitCostMinor),
      syncSeq: Value(syncSeq),
    );
  }

  factory StocktakeLinesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StocktakeLinesTableData(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      productId: serializer.fromJson<String>(json['productId']),
      expectedBase: serializer.fromJson<int>(json['expectedBase']),
      countedBase: serializer.fromJson<int>(json['countedBase']),
      varianceBase: serializer.fromJson<int>(json['varianceBase']),
      unitCostMinor: serializer.fromJson<int>(json['unitCostMinor']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'sessionId': serializer.toJson<String>(sessionId),
      'productId': serializer.toJson<String>(productId),
      'expectedBase': serializer.toJson<int>(expectedBase),
      'countedBase': serializer.toJson<int>(countedBase),
      'varianceBase': serializer.toJson<int>(varianceBase),
      'unitCostMinor': serializer.toJson<int>(unitCostMinor),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  StocktakeLinesTableData copyWith({
    String? id,
    String? orgId,
    String? sessionId,
    String? productId,
    int? expectedBase,
    int? countedBase,
    int? varianceBase,
    int? unitCostMinor,
    int? syncSeq,
  }) => StocktakeLinesTableData(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    sessionId: sessionId ?? this.sessionId,
    productId: productId ?? this.productId,
    expectedBase: expectedBase ?? this.expectedBase,
    countedBase: countedBase ?? this.countedBase,
    varianceBase: varianceBase ?? this.varianceBase,
    unitCostMinor: unitCostMinor ?? this.unitCostMinor,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  StocktakeLinesTableData copyWithCompanion(StocktakeLinesTableCompanion data) {
    return StocktakeLinesTableData(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      productId: data.productId.present ? data.productId.value : this.productId,
      expectedBase: data.expectedBase.present
          ? data.expectedBase.value
          : this.expectedBase,
      countedBase: data.countedBase.present
          ? data.countedBase.value
          : this.countedBase,
      varianceBase: data.varianceBase.present
          ? data.varianceBase.value
          : this.varianceBase,
      unitCostMinor: data.unitCostMinor.present
          ? data.unitCostMinor.value
          : this.unitCostMinor,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StocktakeLinesTableData(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('sessionId: $sessionId, ')
          ..write('productId: $productId, ')
          ..write('expectedBase: $expectedBase, ')
          ..write('countedBase: $countedBase, ')
          ..write('varianceBase: $varianceBase, ')
          ..write('unitCostMinor: $unitCostMinor, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    sessionId,
    productId,
    expectedBase,
    countedBase,
    varianceBase,
    unitCostMinor,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StocktakeLinesTableData &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.sessionId == this.sessionId &&
          other.productId == this.productId &&
          other.expectedBase == this.expectedBase &&
          other.countedBase == this.countedBase &&
          other.varianceBase == this.varianceBase &&
          other.unitCostMinor == this.unitCostMinor &&
          other.syncSeq == this.syncSeq);
}

class StocktakeLinesTableCompanion
    extends UpdateCompanion<StocktakeLinesTableData> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> sessionId;
  final Value<String> productId;
  final Value<int> expectedBase;
  final Value<int> countedBase;
  final Value<int> varianceBase;
  final Value<int> unitCostMinor;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const StocktakeLinesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.productId = const Value.absent(),
    this.expectedBase = const Value.absent(),
    this.countedBase = const Value.absent(),
    this.varianceBase = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StocktakeLinesTableCompanion.insert({
    required String id,
    required String orgId,
    required String sessionId,
    required String productId,
    this.expectedBase = const Value.absent(),
    this.countedBase = const Value.absent(),
    this.varianceBase = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       sessionId = Value(sessionId),
       productId = Value(productId);
  static Insertable<StocktakeLinesTableData> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? sessionId,
    Expression<String>? productId,
    Expression<int>? expectedBase,
    Expression<int>? countedBase,
    Expression<int>? varianceBase,
    Expression<int>? unitCostMinor,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (sessionId != null) 'session_id': sessionId,
      if (productId != null) 'product_id': productId,
      if (expectedBase != null) 'expected_base': expectedBase,
      if (countedBase != null) 'counted_base': countedBase,
      if (varianceBase != null) 'variance_base': varianceBase,
      if (unitCostMinor != null) 'unit_cost_minor': unitCostMinor,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StocktakeLinesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? sessionId,
    Value<String>? productId,
    Value<int>? expectedBase,
    Value<int>? countedBase,
    Value<int>? varianceBase,
    Value<int>? unitCostMinor,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return StocktakeLinesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      sessionId: sessionId ?? this.sessionId,
      productId: productId ?? this.productId,
      expectedBase: expectedBase ?? this.expectedBase,
      countedBase: countedBase ?? this.countedBase,
      varianceBase: varianceBase ?? this.varianceBase,
      unitCostMinor: unitCostMinor ?? this.unitCostMinor,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (expectedBase.present) {
      map['expected_base'] = Variable<int>(expectedBase.value);
    }
    if (countedBase.present) {
      map['counted_base'] = Variable<int>(countedBase.value);
    }
    if (varianceBase.present) {
      map['variance_base'] = Variable<int>(varianceBase.value);
    }
    if (unitCostMinor.present) {
      map['unit_cost_minor'] = Variable<int>(unitCostMinor.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StocktakeLinesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('sessionId: $sessionId, ')
          ..write('productId: $productId, ')
          ..write('expectedBase: $expectedBase, ')
          ..write('countedBase: $countedBase, ')
          ..write('varianceBase: $varianceBase, ')
          ..write('unitCostMinor: $unitCostMinor, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SuppliersTableTable extends SuppliersTable
    with TableInfo<$SuppliersTableTable, SuppliersTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SuppliersTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contactNameMeta = const VerificationMeta(
    'contactName',
  );
  @override
  late final GeneratedColumn<String> contactName = GeneratedColumn<String>(
    'contact_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _leadTimeDaysMeta = const VerificationMeta(
    'leadTimeDays',
  );
  @override
  late final GeneratedColumn<int> leadTimeDays = GeneratedColumn<int>(
    'lead_time_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(3),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    code,
    name,
    contactName,
    email,
    phone,
    address,
    leadTimeDays,
    isActive,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suppliers';
  @override
  VerificationContext validateIntegrity(
    Insertable<SuppliersTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('contact_name')) {
      context.handle(
        _contactNameMeta,
        contactName.isAcceptableOrUnknown(
          data['contact_name']!,
          _contactNameMeta,
        ),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('lead_time_days')) {
      context.handle(
        _leadTimeDaysMeta,
        leadTimeDays.isAcceptableOrUnknown(
          data['lead_time_days']!,
          _leadTimeDaysMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SuppliersTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SuppliersTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      contactName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_name'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      leadTimeDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lead_time_days'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $SuppliersTableTable createAlias(String alias) {
    return $SuppliersTableTable(attachedDatabase, alias);
  }
}

class SuppliersTableData extends DataClass
    implements Insertable<SuppliersTableData> {
  final String id;
  final String orgId;
  final String code;
  final String name;
  final String contactName;
  final String email;
  final String phone;
  final String address;
  final int leadTimeDays;
  final bool isActive;
  final int syncSeq;
  const SuppliersTableData({
    required this.id,
    required this.orgId,
    required this.code,
    required this.name,
    required this.contactName,
    required this.email,
    required this.phone,
    required this.address,
    required this.leadTimeDays,
    required this.isActive,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['contact_name'] = Variable<String>(contactName);
    map['email'] = Variable<String>(email);
    map['phone'] = Variable<String>(phone);
    map['address'] = Variable<String>(address);
    map['lead_time_days'] = Variable<int>(leadTimeDays);
    map['is_active'] = Variable<bool>(isActive);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  SuppliersTableCompanion toCompanion(bool nullToAbsent) {
    return SuppliersTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      code: Value(code),
      name: Value(name),
      contactName: Value(contactName),
      email: Value(email),
      phone: Value(phone),
      address: Value(address),
      leadTimeDays: Value(leadTimeDays),
      isActive: Value(isActive),
      syncSeq: Value(syncSeq),
    );
  }

  factory SuppliersTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SuppliersTableData(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      contactName: serializer.fromJson<String>(json['contactName']),
      email: serializer.fromJson<String>(json['email']),
      phone: serializer.fromJson<String>(json['phone']),
      address: serializer.fromJson<String>(json['address']),
      leadTimeDays: serializer.fromJson<int>(json['leadTimeDays']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'contactName': serializer.toJson<String>(contactName),
      'email': serializer.toJson<String>(email),
      'phone': serializer.toJson<String>(phone),
      'address': serializer.toJson<String>(address),
      'leadTimeDays': serializer.toJson<int>(leadTimeDays),
      'isActive': serializer.toJson<bool>(isActive),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  SuppliersTableData copyWith({
    String? id,
    String? orgId,
    String? code,
    String? name,
    String? contactName,
    String? email,
    String? phone,
    String? address,
    int? leadTimeDays,
    bool? isActive,
    int? syncSeq,
  }) => SuppliersTableData(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    code: code ?? this.code,
    name: name ?? this.name,
    contactName: contactName ?? this.contactName,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    address: address ?? this.address,
    leadTimeDays: leadTimeDays ?? this.leadTimeDays,
    isActive: isActive ?? this.isActive,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  SuppliersTableData copyWithCompanion(SuppliersTableCompanion data) {
    return SuppliersTableData(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      contactName: data.contactName.present
          ? data.contactName.value
          : this.contactName,
      email: data.email.present ? data.email.value : this.email,
      phone: data.phone.present ? data.phone.value : this.phone,
      address: data.address.present ? data.address.value : this.address,
      leadTimeDays: data.leadTimeDays.present
          ? data.leadTimeDays.value
          : this.leadTimeDays,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SuppliersTableData(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('contactName: $contactName, ')
          ..write('email: $email, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('leadTimeDays: $leadTimeDays, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    code,
    name,
    contactName,
    email,
    phone,
    address,
    leadTimeDays,
    isActive,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SuppliersTableData &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.code == this.code &&
          other.name == this.name &&
          other.contactName == this.contactName &&
          other.email == this.email &&
          other.phone == this.phone &&
          other.address == this.address &&
          other.leadTimeDays == this.leadTimeDays &&
          other.isActive == this.isActive &&
          other.syncSeq == this.syncSeq);
}

class SuppliersTableCompanion extends UpdateCompanion<SuppliersTableData> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> code;
  final Value<String> name;
  final Value<String> contactName;
  final Value<String> email;
  final Value<String> phone;
  final Value<String> address;
  final Value<int> leadTimeDays;
  final Value<bool> isActive;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const SuppliersTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.contactName = const Value.absent(),
    this.email = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    this.leadTimeDays = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SuppliersTableCompanion.insert({
    required String id,
    required String orgId,
    required String code,
    required String name,
    this.contactName = const Value.absent(),
    this.email = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    this.leadTimeDays = const Value.absent(),
    this.isActive = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       code = Value(code),
       name = Value(name);
  static Insertable<SuppliersTableData> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? contactName,
    Expression<String>? email,
    Expression<String>? phone,
    Expression<String>? address,
    Expression<int>? leadTimeDays,
    Expression<bool>? isActive,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (contactName != null) 'contact_name': contactName,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
      if (leadTimeDays != null) 'lead_time_days': leadTimeDays,
      if (isActive != null) 'is_active': isActive,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SuppliersTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? code,
    Value<String>? name,
    Value<String>? contactName,
    Value<String>? email,
    Value<String>? phone,
    Value<String>? address,
    Value<int>? leadTimeDays,
    Value<bool>? isActive,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return SuppliersTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      code: code ?? this.code,
      name: name ?? this.name,
      contactName: contactName ?? this.contactName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      leadTimeDays: leadTimeDays ?? this.leadTimeDays,
      isActive: isActive ?? this.isActive,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (contactName.present) {
      map['contact_name'] = Variable<String>(contactName.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (leadTimeDays.present) {
      map['lead_time_days'] = Variable<int>(leadTimeDays.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuppliersTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('contactName: $contactName, ')
          ..write('email: $email, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('leadTimeDays: $leadTimeDays, ')
          ..write('isActive: $isActive, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PurchaseOrdersTableTable extends PurchaseOrdersTable
    with TableInfo<$PurchaseOrdersTableTable, PurchaseOrdersTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseOrdersTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _supplierIdMeta = const VerificationMeta(
    'supplierId',
  );
  @override
  late final GeneratedColumn<String> supplierId = GeneratedColumn<String>(
    'supplier_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetNodeIdMeta = const VerificationMeta(
    'targetNodeId',
  );
  @override
  late final GeneratedColumn<String> targetNodeId = GeneratedColumn<String>(
    'target_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _poNoMeta = const VerificationMeta('poNo');
  @override
  late final GeneratedColumn<String> poNo = GeneratedColumn<String>(
    'po_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('draft'),
  );
  static const VerificationMeta _expectedAtMeta = const VerificationMeta(
    'expectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> expectedAt = GeneratedColumn<DateTime>(
    'expected_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shippingCostMinorMeta = const VerificationMeta(
    'shippingCostMinor',
  );
  @override
  late final GeneratedColumn<int> shippingCostMinor = GeneratedColumn<int>(
    'shipping_cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _otherCostMinorMeta = const VerificationMeta(
    'otherCostMinor',
  );
  @override
  late final GeneratedColumn<int> otherCostMinor = GeneratedColumn<int>(
    'other_cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderedAtMeta = const VerificationMeta(
    'orderedAt',
  );
  @override
  late final GeneratedColumn<DateTime> orderedAt = GeneratedColumn<DateTime>(
    'ordered_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    supplierId,
    targetNodeId,
    poNo,
    status,
    expectedAt,
    shippingCostMinor,
    otherCostMinor,
    notes,
    createdAt,
    orderedAt,
    receivedAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_orders';
  @override
  VerificationContext validateIntegrity(
    Insertable<PurchaseOrdersTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('supplier_id')) {
      context.handle(
        _supplierIdMeta,
        supplierId.isAcceptableOrUnknown(data['supplier_id']!, _supplierIdMeta),
      );
    } else if (isInserting) {
      context.missing(_supplierIdMeta);
    }
    if (data.containsKey('target_node_id')) {
      context.handle(
        _targetNodeIdMeta,
        targetNodeId.isAcceptableOrUnknown(
          data['target_node_id']!,
          _targetNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetNodeIdMeta);
    }
    if (data.containsKey('po_no')) {
      context.handle(
        _poNoMeta,
        poNo.isAcceptableOrUnknown(data['po_no']!, _poNoMeta),
      );
    } else if (isInserting) {
      context.missing(_poNoMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('expected_at')) {
      context.handle(
        _expectedAtMeta,
        expectedAt.isAcceptableOrUnknown(data['expected_at']!, _expectedAtMeta),
      );
    }
    if (data.containsKey('shipping_cost_minor')) {
      context.handle(
        _shippingCostMinorMeta,
        shippingCostMinor.isAcceptableOrUnknown(
          data['shipping_cost_minor']!,
          _shippingCostMinorMeta,
        ),
      );
    }
    if (data.containsKey('other_cost_minor')) {
      context.handle(
        _otherCostMinorMeta,
        otherCostMinor.isAcceptableOrUnknown(
          data['other_cost_minor']!,
          _otherCostMinorMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('ordered_at')) {
      context.handle(
        _orderedAtMeta,
        orderedAt.isAcceptableOrUnknown(data['ordered_at']!, _orderedAtMeta),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseOrdersTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseOrdersTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      supplierId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supplier_id'],
      )!,
      targetNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_node_id'],
      )!,
      poNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}po_no'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      expectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expected_at'],
      ),
      shippingCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shipping_cost_minor'],
      )!,
      otherCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}other_cost_minor'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      orderedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ordered_at'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $PurchaseOrdersTableTable createAlias(String alias) {
    return $PurchaseOrdersTableTable(attachedDatabase, alias);
  }
}

class PurchaseOrdersTableData extends DataClass
    implements Insertable<PurchaseOrdersTableData> {
  final String id;
  final String orgId;
  final String supplierId;
  final String targetNodeId;
  final String poNo;
  final String status;
  final DateTime? expectedAt;
  final int shippingCostMinor;
  final int otherCostMinor;
  final String notes;
  final DateTime createdAt;
  final DateTime? orderedAt;
  final DateTime? receivedAt;
  final int syncSeq;
  const PurchaseOrdersTableData({
    required this.id,
    required this.orgId,
    required this.supplierId,
    required this.targetNodeId,
    required this.poNo,
    required this.status,
    this.expectedAt,
    required this.shippingCostMinor,
    required this.otherCostMinor,
    required this.notes,
    required this.createdAt,
    this.orderedAt,
    this.receivedAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['supplier_id'] = Variable<String>(supplierId);
    map['target_node_id'] = Variable<String>(targetNodeId);
    map['po_no'] = Variable<String>(poNo);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || expectedAt != null) {
      map['expected_at'] = Variable<DateTime>(expectedAt);
    }
    map['shipping_cost_minor'] = Variable<int>(shippingCostMinor);
    map['other_cost_minor'] = Variable<int>(otherCostMinor);
    map['notes'] = Variable<String>(notes);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || orderedAt != null) {
      map['ordered_at'] = Variable<DateTime>(orderedAt);
    }
    if (!nullToAbsent || receivedAt != null) {
      map['received_at'] = Variable<DateTime>(receivedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  PurchaseOrdersTableCompanion toCompanion(bool nullToAbsent) {
    return PurchaseOrdersTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      supplierId: Value(supplierId),
      targetNodeId: Value(targetNodeId),
      poNo: Value(poNo),
      status: Value(status),
      expectedAt: expectedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedAt),
      shippingCostMinor: Value(shippingCostMinor),
      otherCostMinor: Value(otherCostMinor),
      notes: Value(notes),
      createdAt: Value(createdAt),
      orderedAt: orderedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(orderedAt),
      receivedAt: receivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory PurchaseOrdersTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseOrdersTableData(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      supplierId: serializer.fromJson<String>(json['supplierId']),
      targetNodeId: serializer.fromJson<String>(json['targetNodeId']),
      poNo: serializer.fromJson<String>(json['poNo']),
      status: serializer.fromJson<String>(json['status']),
      expectedAt: serializer.fromJson<DateTime?>(json['expectedAt']),
      shippingCostMinor: serializer.fromJson<int>(json['shippingCostMinor']),
      otherCostMinor: serializer.fromJson<int>(json['otherCostMinor']),
      notes: serializer.fromJson<String>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      orderedAt: serializer.fromJson<DateTime?>(json['orderedAt']),
      receivedAt: serializer.fromJson<DateTime?>(json['receivedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'supplierId': serializer.toJson<String>(supplierId),
      'targetNodeId': serializer.toJson<String>(targetNodeId),
      'poNo': serializer.toJson<String>(poNo),
      'status': serializer.toJson<String>(status),
      'expectedAt': serializer.toJson<DateTime?>(expectedAt),
      'shippingCostMinor': serializer.toJson<int>(shippingCostMinor),
      'otherCostMinor': serializer.toJson<int>(otherCostMinor),
      'notes': serializer.toJson<String>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'orderedAt': serializer.toJson<DateTime?>(orderedAt),
      'receivedAt': serializer.toJson<DateTime?>(receivedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  PurchaseOrdersTableData copyWith({
    String? id,
    String? orgId,
    String? supplierId,
    String? targetNodeId,
    String? poNo,
    String? status,
    Value<DateTime?> expectedAt = const Value.absent(),
    int? shippingCostMinor,
    int? otherCostMinor,
    String? notes,
    DateTime? createdAt,
    Value<DateTime?> orderedAt = const Value.absent(),
    Value<DateTime?> receivedAt = const Value.absent(),
    int? syncSeq,
  }) => PurchaseOrdersTableData(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    supplierId: supplierId ?? this.supplierId,
    targetNodeId: targetNodeId ?? this.targetNodeId,
    poNo: poNo ?? this.poNo,
    status: status ?? this.status,
    expectedAt: expectedAt.present ? expectedAt.value : this.expectedAt,
    shippingCostMinor: shippingCostMinor ?? this.shippingCostMinor,
    otherCostMinor: otherCostMinor ?? this.otherCostMinor,
    notes: notes ?? this.notes,
    createdAt: createdAt ?? this.createdAt,
    orderedAt: orderedAt.present ? orderedAt.value : this.orderedAt,
    receivedAt: receivedAt.present ? receivedAt.value : this.receivedAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  PurchaseOrdersTableData copyWithCompanion(PurchaseOrdersTableCompanion data) {
    return PurchaseOrdersTableData(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      supplierId: data.supplierId.present
          ? data.supplierId.value
          : this.supplierId,
      targetNodeId: data.targetNodeId.present
          ? data.targetNodeId.value
          : this.targetNodeId,
      poNo: data.poNo.present ? data.poNo.value : this.poNo,
      status: data.status.present ? data.status.value : this.status,
      expectedAt: data.expectedAt.present
          ? data.expectedAt.value
          : this.expectedAt,
      shippingCostMinor: data.shippingCostMinor.present
          ? data.shippingCostMinor.value
          : this.shippingCostMinor,
      otherCostMinor: data.otherCostMinor.present
          ? data.otherCostMinor.value
          : this.otherCostMinor,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      orderedAt: data.orderedAt.present ? data.orderedAt.value : this.orderedAt,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseOrdersTableData(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('supplierId: $supplierId, ')
          ..write('targetNodeId: $targetNodeId, ')
          ..write('poNo: $poNo, ')
          ..write('status: $status, ')
          ..write('expectedAt: $expectedAt, ')
          ..write('shippingCostMinor: $shippingCostMinor, ')
          ..write('otherCostMinor: $otherCostMinor, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('orderedAt: $orderedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    supplierId,
    targetNodeId,
    poNo,
    status,
    expectedAt,
    shippingCostMinor,
    otherCostMinor,
    notes,
    createdAt,
    orderedAt,
    receivedAt,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseOrdersTableData &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.supplierId == this.supplierId &&
          other.targetNodeId == this.targetNodeId &&
          other.poNo == this.poNo &&
          other.status == this.status &&
          other.expectedAt == this.expectedAt &&
          other.shippingCostMinor == this.shippingCostMinor &&
          other.otherCostMinor == this.otherCostMinor &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.orderedAt == this.orderedAt &&
          other.receivedAt == this.receivedAt &&
          other.syncSeq == this.syncSeq);
}

class PurchaseOrdersTableCompanion
    extends UpdateCompanion<PurchaseOrdersTableData> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> supplierId;
  final Value<String> targetNodeId;
  final Value<String> poNo;
  final Value<String> status;
  final Value<DateTime?> expectedAt;
  final Value<int> shippingCostMinor;
  final Value<int> otherCostMinor;
  final Value<String> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime?> orderedAt;
  final Value<DateTime?> receivedAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const PurchaseOrdersTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.targetNodeId = const Value.absent(),
    this.poNo = const Value.absent(),
    this.status = const Value.absent(),
    this.expectedAt = const Value.absent(),
    this.shippingCostMinor = const Value.absent(),
    this.otherCostMinor = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.orderedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PurchaseOrdersTableCompanion.insert({
    required String id,
    required String orgId,
    required String supplierId,
    required String targetNodeId,
    required String poNo,
    this.status = const Value.absent(),
    this.expectedAt = const Value.absent(),
    this.shippingCostMinor = const Value.absent(),
    this.otherCostMinor = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime createdAt,
    this.orderedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       supplierId = Value(supplierId),
       targetNodeId = Value(targetNodeId),
       poNo = Value(poNo),
       createdAt = Value(createdAt);
  static Insertable<PurchaseOrdersTableData> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? supplierId,
    Expression<String>? targetNodeId,
    Expression<String>? poNo,
    Expression<String>? status,
    Expression<DateTime>? expectedAt,
    Expression<int>? shippingCostMinor,
    Expression<int>? otherCostMinor,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? orderedAt,
    Expression<DateTime>? receivedAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (supplierId != null) 'supplier_id': supplierId,
      if (targetNodeId != null) 'target_node_id': targetNodeId,
      if (poNo != null) 'po_no': poNo,
      if (status != null) 'status': status,
      if (expectedAt != null) 'expected_at': expectedAt,
      if (shippingCostMinor != null) 'shipping_cost_minor': shippingCostMinor,
      if (otherCostMinor != null) 'other_cost_minor': otherCostMinor,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (orderedAt != null) 'ordered_at': orderedAt,
      if (receivedAt != null) 'received_at': receivedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PurchaseOrdersTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? supplierId,
    Value<String>? targetNodeId,
    Value<String>? poNo,
    Value<String>? status,
    Value<DateTime?>? expectedAt,
    Value<int>? shippingCostMinor,
    Value<int>? otherCostMinor,
    Value<String>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime?>? orderedAt,
    Value<DateTime?>? receivedAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return PurchaseOrdersTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      supplierId: supplierId ?? this.supplierId,
      targetNodeId: targetNodeId ?? this.targetNodeId,
      poNo: poNo ?? this.poNo,
      status: status ?? this.status,
      expectedAt: expectedAt ?? this.expectedAt,
      shippingCostMinor: shippingCostMinor ?? this.shippingCostMinor,
      otherCostMinor: otherCostMinor ?? this.otherCostMinor,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      orderedAt: orderedAt ?? this.orderedAt,
      receivedAt: receivedAt ?? this.receivedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (supplierId.present) {
      map['supplier_id'] = Variable<String>(supplierId.value);
    }
    if (targetNodeId.present) {
      map['target_node_id'] = Variable<String>(targetNodeId.value);
    }
    if (poNo.present) {
      map['po_no'] = Variable<String>(poNo.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (expectedAt.present) {
      map['expected_at'] = Variable<DateTime>(expectedAt.value);
    }
    if (shippingCostMinor.present) {
      map['shipping_cost_minor'] = Variable<int>(shippingCostMinor.value);
    }
    if (otherCostMinor.present) {
      map['other_cost_minor'] = Variable<int>(otherCostMinor.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (orderedAt.present) {
      map['ordered_at'] = Variable<DateTime>(orderedAt.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseOrdersTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('supplierId: $supplierId, ')
          ..write('targetNodeId: $targetNodeId, ')
          ..write('poNo: $poNo, ')
          ..write('status: $status, ')
          ..write('expectedAt: $expectedAt, ')
          ..write('shippingCostMinor: $shippingCostMinor, ')
          ..write('otherCostMinor: $otherCostMinor, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('orderedAt: $orderedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PurchaseOrderLinesTableTable extends PurchaseOrderLinesTable
    with TableInfo<$PurchaseOrderLinesTableTable, PurchaseOrderLinesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseOrderLinesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _poIdMeta = const VerificationMeta('poId');
  @override
  late final GeneratedColumn<String> poId = GeneratedColumn<String>(
    'po_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputUomIdMeta = const VerificationMeta(
    'inputUomId',
  );
  @override
  late final GeneratedColumn<String> inputUomId = GeneratedColumn<String>(
    'input_uom_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _orderedBaseMeta = const VerificationMeta(
    'orderedBase',
  );
  @override
  late final GeneratedColumn<int> orderedBase = GeneratedColumn<int>(
    'ordered_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedBaseMeta = const VerificationMeta(
    'receivedBase',
  );
  @override
  late final GeneratedColumn<int> receivedBase = GeneratedColumn<int>(
    'received_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _unitCostMinorMeta = const VerificationMeta(
    'unitCostMinor',
  );
  @override
  late final GeneratedColumn<int> unitCostMinor = GeneratedColumn<int>(
    'unit_cost_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    poId,
    productId,
    inputUomId,
    orderedBase,
    receivedBase,
    unitCostMinor,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_order_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<PurchaseOrderLinesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('po_id')) {
      context.handle(
        _poIdMeta,
        poId.isAcceptableOrUnknown(data['po_id']!, _poIdMeta),
      );
    } else if (isInserting) {
      context.missing(_poIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('input_uom_id')) {
      context.handle(
        _inputUomIdMeta,
        inputUomId.isAcceptableOrUnknown(
          data['input_uom_id']!,
          _inputUomIdMeta,
        ),
      );
    }
    if (data.containsKey('ordered_base')) {
      context.handle(
        _orderedBaseMeta,
        orderedBase.isAcceptableOrUnknown(
          data['ordered_base']!,
          _orderedBaseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderedBaseMeta);
    }
    if (data.containsKey('received_base')) {
      context.handle(
        _receivedBaseMeta,
        receivedBase.isAcceptableOrUnknown(
          data['received_base']!,
          _receivedBaseMeta,
        ),
      );
    }
    if (data.containsKey('unit_cost_minor')) {
      context.handle(
        _unitCostMinorMeta,
        unitCostMinor.isAcceptableOrUnknown(
          data['unit_cost_minor']!,
          _unitCostMinorMeta,
        ),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseOrderLinesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseOrderLinesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      poId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}po_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      inputUomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}input_uom_id'],
      ),
      orderedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordered_base'],
      )!,
      receivedBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_base'],
      )!,
      unitCostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_cost_minor'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $PurchaseOrderLinesTableTable createAlias(String alias) {
    return $PurchaseOrderLinesTableTable(attachedDatabase, alias);
  }
}

class PurchaseOrderLinesTableData extends DataClass
    implements Insertable<PurchaseOrderLinesTableData> {
  final String id;
  final String orgId;
  final String poId;
  final String productId;
  final String? inputUomId;
  final int orderedBase;
  final int receivedBase;
  final int unitCostMinor;
  final int syncSeq;
  const PurchaseOrderLinesTableData({
    required this.id,
    required this.orgId,
    required this.poId,
    required this.productId,
    this.inputUomId,
    required this.orderedBase,
    required this.receivedBase,
    required this.unitCostMinor,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['po_id'] = Variable<String>(poId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || inputUomId != null) {
      map['input_uom_id'] = Variable<String>(inputUomId);
    }
    map['ordered_base'] = Variable<int>(orderedBase);
    map['received_base'] = Variable<int>(receivedBase);
    map['unit_cost_minor'] = Variable<int>(unitCostMinor);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  PurchaseOrderLinesTableCompanion toCompanion(bool nullToAbsent) {
    return PurchaseOrderLinesTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      poId: Value(poId),
      productId: Value(productId),
      inputUomId: inputUomId == null && nullToAbsent
          ? const Value.absent()
          : Value(inputUomId),
      orderedBase: Value(orderedBase),
      receivedBase: Value(receivedBase),
      unitCostMinor: Value(unitCostMinor),
      syncSeq: Value(syncSeq),
    );
  }

  factory PurchaseOrderLinesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseOrderLinesTableData(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      poId: serializer.fromJson<String>(json['poId']),
      productId: serializer.fromJson<String>(json['productId']),
      inputUomId: serializer.fromJson<String?>(json['inputUomId']),
      orderedBase: serializer.fromJson<int>(json['orderedBase']),
      receivedBase: serializer.fromJson<int>(json['receivedBase']),
      unitCostMinor: serializer.fromJson<int>(json['unitCostMinor']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'poId': serializer.toJson<String>(poId),
      'productId': serializer.toJson<String>(productId),
      'inputUomId': serializer.toJson<String?>(inputUomId),
      'orderedBase': serializer.toJson<int>(orderedBase),
      'receivedBase': serializer.toJson<int>(receivedBase),
      'unitCostMinor': serializer.toJson<int>(unitCostMinor),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  PurchaseOrderLinesTableData copyWith({
    String? id,
    String? orgId,
    String? poId,
    String? productId,
    Value<String?> inputUomId = const Value.absent(),
    int? orderedBase,
    int? receivedBase,
    int? unitCostMinor,
    int? syncSeq,
  }) => PurchaseOrderLinesTableData(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    poId: poId ?? this.poId,
    productId: productId ?? this.productId,
    inputUomId: inputUomId.present ? inputUomId.value : this.inputUomId,
    orderedBase: orderedBase ?? this.orderedBase,
    receivedBase: receivedBase ?? this.receivedBase,
    unitCostMinor: unitCostMinor ?? this.unitCostMinor,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  PurchaseOrderLinesTableData copyWithCompanion(
    PurchaseOrderLinesTableCompanion data,
  ) {
    return PurchaseOrderLinesTableData(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      poId: data.poId.present ? data.poId.value : this.poId,
      productId: data.productId.present ? data.productId.value : this.productId,
      inputUomId: data.inputUomId.present
          ? data.inputUomId.value
          : this.inputUomId,
      orderedBase: data.orderedBase.present
          ? data.orderedBase.value
          : this.orderedBase,
      receivedBase: data.receivedBase.present
          ? data.receivedBase.value
          : this.receivedBase,
      unitCostMinor: data.unitCostMinor.present
          ? data.unitCostMinor.value
          : this.unitCostMinor,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseOrderLinesTableData(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('poId: $poId, ')
          ..write('productId: $productId, ')
          ..write('inputUomId: $inputUomId, ')
          ..write('orderedBase: $orderedBase, ')
          ..write('receivedBase: $receivedBase, ')
          ..write('unitCostMinor: $unitCostMinor, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    poId,
    productId,
    inputUomId,
    orderedBase,
    receivedBase,
    unitCostMinor,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseOrderLinesTableData &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.poId == this.poId &&
          other.productId == this.productId &&
          other.inputUomId == this.inputUomId &&
          other.orderedBase == this.orderedBase &&
          other.receivedBase == this.receivedBase &&
          other.unitCostMinor == this.unitCostMinor &&
          other.syncSeq == this.syncSeq);
}

class PurchaseOrderLinesTableCompanion
    extends UpdateCompanion<PurchaseOrderLinesTableData> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> poId;
  final Value<String> productId;
  final Value<String?> inputUomId;
  final Value<int> orderedBase;
  final Value<int> receivedBase;
  final Value<int> unitCostMinor;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const PurchaseOrderLinesTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.poId = const Value.absent(),
    this.productId = const Value.absent(),
    this.inputUomId = const Value.absent(),
    this.orderedBase = const Value.absent(),
    this.receivedBase = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PurchaseOrderLinesTableCompanion.insert({
    required String id,
    required String orgId,
    required String poId,
    required String productId,
    this.inputUomId = const Value.absent(),
    required int orderedBase,
    this.receivedBase = const Value.absent(),
    this.unitCostMinor = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       poId = Value(poId),
       productId = Value(productId),
       orderedBase = Value(orderedBase);
  static Insertable<PurchaseOrderLinesTableData> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? poId,
    Expression<String>? productId,
    Expression<String>? inputUomId,
    Expression<int>? orderedBase,
    Expression<int>? receivedBase,
    Expression<int>? unitCostMinor,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (poId != null) 'po_id': poId,
      if (productId != null) 'product_id': productId,
      if (inputUomId != null) 'input_uom_id': inputUomId,
      if (orderedBase != null) 'ordered_base': orderedBase,
      if (receivedBase != null) 'received_base': receivedBase,
      if (unitCostMinor != null) 'unit_cost_minor': unitCostMinor,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PurchaseOrderLinesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? poId,
    Value<String>? productId,
    Value<String?>? inputUomId,
    Value<int>? orderedBase,
    Value<int>? receivedBase,
    Value<int>? unitCostMinor,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return PurchaseOrderLinesTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      poId: poId ?? this.poId,
      productId: productId ?? this.productId,
      inputUomId: inputUomId ?? this.inputUomId,
      orderedBase: orderedBase ?? this.orderedBase,
      receivedBase: receivedBase ?? this.receivedBase,
      unitCostMinor: unitCostMinor ?? this.unitCostMinor,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (poId.present) {
      map['po_id'] = Variable<String>(poId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (inputUomId.present) {
      map['input_uom_id'] = Variable<String>(inputUomId.value);
    }
    if (orderedBase.present) {
      map['ordered_base'] = Variable<int>(orderedBase.value);
    }
    if (receivedBase.present) {
      map['received_base'] = Variable<int>(receivedBase.value);
    }
    if (unitCostMinor.present) {
      map['unit_cost_minor'] = Variable<int>(unitCostMinor.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseOrderLinesTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('poId: $poId, ')
          ..write('productId: $productId, ')
          ..write('inputUomId: $inputUomId, ')
          ..write('orderedBase: $orderedBase, ')
          ..write('receivedBase: $receivedBase, ')
          ..write('unitCostMinor: $unitCostMinor, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoryLotsTableTable extends InventoryLotsTable
    with TableInfo<$InventoryLotsTableTable, InventoryLotsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryLotsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lotCodeMeta = const VerificationMeta(
    'lotCode',
  );
  @override
  late final GeneratedColumn<String> lotCode = GeneratedColumn<String>(
    'lot_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _manufacturedAtMeta = const VerificationMeta(
    'manufacturedAt',
  );
  @override
  late final GeneratedColumn<DateTime> manufacturedAt =
      GeneratedColumn<DateTime>(
        'manufactured_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _supplierIdMeta = const VerificationMeta(
    'supplierId',
  );
  @override
  late final GeneratedColumn<String> supplierId = GeneratedColumn<String>(
    'supplier_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isQuarantinedMeta = const VerificationMeta(
    'isQuarantined',
  );
  @override
  late final GeneratedColumn<bool> isQuarantined = GeneratedColumn<bool>(
    'is_quarantined',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_quarantined" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orgId,
    productId,
    lotCode,
    manufacturedAt,
    expiresAt,
    supplierId,
    notes,
    isQuarantined,
    createdAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_lots';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryLotsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('lot_code')) {
      context.handle(
        _lotCodeMeta,
        lotCode.isAcceptableOrUnknown(data['lot_code']!, _lotCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_lotCodeMeta);
    }
    if (data.containsKey('manufactured_at')) {
      context.handle(
        _manufacturedAtMeta,
        manufacturedAt.isAcceptableOrUnknown(
          data['manufactured_at']!,
          _manufacturedAtMeta,
        ),
      );
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('supplier_id')) {
      context.handle(
        _supplierIdMeta,
        supplierId.isAcceptableOrUnknown(data['supplier_id']!, _supplierIdMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('is_quarantined')) {
      context.handle(
        _isQuarantinedMeta,
        isQuarantined.isAcceptableOrUnknown(
          data['is_quarantined']!,
          _isQuarantinedMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InventoryLotsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryLotsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      lotCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lot_code'],
      )!,
      manufacturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}manufactured_at'],
      ),
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      supplierId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supplier_id'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      isQuarantined: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_quarantined'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $InventoryLotsTableTable createAlias(String alias) {
    return $InventoryLotsTableTable(attachedDatabase, alias);
  }
}

class InventoryLotsTableData extends DataClass
    implements Insertable<InventoryLotsTableData> {
  final String id;
  final String orgId;
  final String productId;
  final String lotCode;
  final DateTime? manufacturedAt;
  final DateTime? expiresAt;
  final String? supplierId;
  final String notes;
  final bool isQuarantined;
  final DateTime createdAt;
  final int syncSeq;
  const InventoryLotsTableData({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.lotCode,
    this.manufacturedAt,
    this.expiresAt,
    this.supplierId,
    required this.notes,
    required this.isQuarantined,
    required this.createdAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['org_id'] = Variable<String>(orgId);
    map['product_id'] = Variable<String>(productId);
    map['lot_code'] = Variable<String>(lotCode);
    if (!nullToAbsent || manufacturedAt != null) {
      map['manufactured_at'] = Variable<DateTime>(manufacturedAt);
    }
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    if (!nullToAbsent || supplierId != null) {
      map['supplier_id'] = Variable<String>(supplierId);
    }
    map['notes'] = Variable<String>(notes);
    map['is_quarantined'] = Variable<bool>(isQuarantined);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  InventoryLotsTableCompanion toCompanion(bool nullToAbsent) {
    return InventoryLotsTableCompanion(
      id: Value(id),
      orgId: Value(orgId),
      productId: Value(productId),
      lotCode: Value(lotCode),
      manufacturedAt: manufacturedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(manufacturedAt),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      supplierId: supplierId == null && nullToAbsent
          ? const Value.absent()
          : Value(supplierId),
      notes: Value(notes),
      isQuarantined: Value(isQuarantined),
      createdAt: Value(createdAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory InventoryLotsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryLotsTableData(
      id: serializer.fromJson<String>(json['id']),
      orgId: serializer.fromJson<String>(json['orgId']),
      productId: serializer.fromJson<String>(json['productId']),
      lotCode: serializer.fromJson<String>(json['lotCode']),
      manufacturedAt: serializer.fromJson<DateTime?>(json['manufacturedAt']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      supplierId: serializer.fromJson<String?>(json['supplierId']),
      notes: serializer.fromJson<String>(json['notes']),
      isQuarantined: serializer.fromJson<bool>(json['isQuarantined']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orgId': serializer.toJson<String>(orgId),
      'productId': serializer.toJson<String>(productId),
      'lotCode': serializer.toJson<String>(lotCode),
      'manufacturedAt': serializer.toJson<DateTime?>(manufacturedAt),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'supplierId': serializer.toJson<String?>(supplierId),
      'notes': serializer.toJson<String>(notes),
      'isQuarantined': serializer.toJson<bool>(isQuarantined),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  InventoryLotsTableData copyWith({
    String? id,
    String? orgId,
    String? productId,
    String? lotCode,
    Value<DateTime?> manufacturedAt = const Value.absent(),
    Value<DateTime?> expiresAt = const Value.absent(),
    Value<String?> supplierId = const Value.absent(),
    String? notes,
    bool? isQuarantined,
    DateTime? createdAt,
    int? syncSeq,
  }) => InventoryLotsTableData(
    id: id ?? this.id,
    orgId: orgId ?? this.orgId,
    productId: productId ?? this.productId,
    lotCode: lotCode ?? this.lotCode,
    manufacturedAt: manufacturedAt.present
        ? manufacturedAt.value
        : this.manufacturedAt,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    supplierId: supplierId.present ? supplierId.value : this.supplierId,
    notes: notes ?? this.notes,
    isQuarantined: isQuarantined ?? this.isQuarantined,
    createdAt: createdAt ?? this.createdAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  InventoryLotsTableData copyWithCompanion(InventoryLotsTableCompanion data) {
    return InventoryLotsTableData(
      id: data.id.present ? data.id.value : this.id,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      productId: data.productId.present ? data.productId.value : this.productId,
      lotCode: data.lotCode.present ? data.lotCode.value : this.lotCode,
      manufacturedAt: data.manufacturedAt.present
          ? data.manufacturedAt.value
          : this.manufacturedAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      supplierId: data.supplierId.present
          ? data.supplierId.value
          : this.supplierId,
      notes: data.notes.present ? data.notes.value : this.notes,
      isQuarantined: data.isQuarantined.present
          ? data.isQuarantined.value
          : this.isQuarantined,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryLotsTableData(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('productId: $productId, ')
          ..write('lotCode: $lotCode, ')
          ..write('manufacturedAt: $manufacturedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('supplierId: $supplierId, ')
          ..write('notes: $notes, ')
          ..write('isQuarantined: $isQuarantined, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orgId,
    productId,
    lotCode,
    manufacturedAt,
    expiresAt,
    supplierId,
    notes,
    isQuarantined,
    createdAt,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryLotsTableData &&
          other.id == this.id &&
          other.orgId == this.orgId &&
          other.productId == this.productId &&
          other.lotCode == this.lotCode &&
          other.manufacturedAt == this.manufacturedAt &&
          other.expiresAt == this.expiresAt &&
          other.supplierId == this.supplierId &&
          other.notes == this.notes &&
          other.isQuarantined == this.isQuarantined &&
          other.createdAt == this.createdAt &&
          other.syncSeq == this.syncSeq);
}

class InventoryLotsTableCompanion
    extends UpdateCompanion<InventoryLotsTableData> {
  final Value<String> id;
  final Value<String> orgId;
  final Value<String> productId;
  final Value<String> lotCode;
  final Value<DateTime?> manufacturedAt;
  final Value<DateTime?> expiresAt;
  final Value<String?> supplierId;
  final Value<String> notes;
  final Value<bool> isQuarantined;
  final Value<DateTime> createdAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const InventoryLotsTableCompanion({
    this.id = const Value.absent(),
    this.orgId = const Value.absent(),
    this.productId = const Value.absent(),
    this.lotCode = const Value.absent(),
    this.manufacturedAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.notes = const Value.absent(),
    this.isQuarantined = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryLotsTableCompanion.insert({
    required String id,
    required String orgId,
    required String productId,
    required String lotCode,
    this.manufacturedAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.notes = const Value.absent(),
    this.isQuarantined = const Value.absent(),
    required DateTime createdAt,
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orgId = Value(orgId),
       productId = Value(productId),
       lotCode = Value(lotCode),
       createdAt = Value(createdAt);
  static Insertable<InventoryLotsTableData> custom({
    Expression<String>? id,
    Expression<String>? orgId,
    Expression<String>? productId,
    Expression<String>? lotCode,
    Expression<DateTime>? manufacturedAt,
    Expression<DateTime>? expiresAt,
    Expression<String>? supplierId,
    Expression<String>? notes,
    Expression<bool>? isQuarantined,
    Expression<DateTime>? createdAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orgId != null) 'org_id': orgId,
      if (productId != null) 'product_id': productId,
      if (lotCode != null) 'lot_code': lotCode,
      if (manufacturedAt != null) 'manufactured_at': manufacturedAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (supplierId != null) 'supplier_id': supplierId,
      if (notes != null) 'notes': notes,
      if (isQuarantined != null) 'is_quarantined': isQuarantined,
      if (createdAt != null) 'created_at': createdAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryLotsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? orgId,
    Value<String>? productId,
    Value<String>? lotCode,
    Value<DateTime?>? manufacturedAt,
    Value<DateTime?>? expiresAt,
    Value<String?>? supplierId,
    Value<String>? notes,
    Value<bool>? isQuarantined,
    Value<DateTime>? createdAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return InventoryLotsTableCompanion(
      id: id ?? this.id,
      orgId: orgId ?? this.orgId,
      productId: productId ?? this.productId,
      lotCode: lotCode ?? this.lotCode,
      manufacturedAt: manufacturedAt ?? this.manufacturedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      supplierId: supplierId ?? this.supplierId,
      notes: notes ?? this.notes,
      isQuarantined: isQuarantined ?? this.isQuarantined,
      createdAt: createdAt ?? this.createdAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (lotCode.present) {
      map['lot_code'] = Variable<String>(lotCode.value);
    }
    if (manufacturedAt.present) {
      map['manufactured_at'] = Variable<DateTime>(manufacturedAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (supplierId.present) {
      map['supplier_id'] = Variable<String>(supplierId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (isQuarantined.present) {
      map['is_quarantined'] = Variable<bool>(isQuarantined.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryLotsTableCompanion(')
          ..write('id: $id, ')
          ..write('orgId: $orgId, ')
          ..write('productId: $productId, ')
          ..write('lotCode: $lotCode, ')
          ..write('manufacturedAt: $manufacturedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('supplierId: $supplierId, ')
          ..write('notes: $notes, ')
          ..write('isQuarantined: $isQuarantined, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LotBalancesTableTable extends LotBalancesTable
    with TableInfo<$LotBalancesTableTable, LotBalancesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LotBalancesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lotIdMeta = const VerificationMeta('lotId');
  @override
  late final GeneratedColumn<String> lotId = GeneratedColumn<String>(
    'lot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _onHandBaseMeta = const VerificationMeta(
    'onHandBase',
  );
  @override
  late final GeneratedColumn<int> onHandBase = GeneratedColumn<int>(
    'on_hand_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncSeqMeta = const VerificationMeta(
    'syncSeq',
  );
  @override
  late final GeneratedColumn<int> syncSeq = GeneratedColumn<int>(
    'sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    orgId,
    nodeId,
    lotId,
    productId,
    onHandBase,
    updatedAt,
    syncSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lot_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<LotBalancesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('lot_id')) {
      context.handle(
        _lotIdMeta,
        lotId.isAcceptableOrUnknown(data['lot_id']!, _lotIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lotIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('on_hand_base')) {
      context.handle(
        _onHandBaseMeta,
        onHandBase.isAcceptableOrUnknown(
          data['on_hand_base']!,
          _onHandBaseMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('sync_seq')) {
      context.handle(
        _syncSeqMeta,
        syncSeq.isAcceptableOrUnknown(data['sync_seq']!, _syncSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orgId, nodeId, lotId};
  @override
  LotBalancesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LotBalancesTableData(
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      lotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lot_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      onHandBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}on_hand_base'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      syncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_seq'],
      )!,
    );
  }

  @override
  $LotBalancesTableTable createAlias(String alias) {
    return $LotBalancesTableTable(attachedDatabase, alias);
  }
}

class LotBalancesTableData extends DataClass
    implements Insertable<LotBalancesTableData> {
  final String orgId;
  final String nodeId;
  final String lotId;
  final String productId;
  final int onHandBase;
  final DateTime? updatedAt;
  final int syncSeq;
  const LotBalancesTableData({
    required this.orgId,
    required this.nodeId,
    required this.lotId,
    required this.productId,
    required this.onHandBase,
    this.updatedAt,
    required this.syncSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['lot_id'] = Variable<String>(lotId);
    map['product_id'] = Variable<String>(productId);
    map['on_hand_base'] = Variable<int>(onHandBase);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['sync_seq'] = Variable<int>(syncSeq);
    return map;
  }

  LotBalancesTableCompanion toCompanion(bool nullToAbsent) {
    return LotBalancesTableCompanion(
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      lotId: Value(lotId),
      productId: Value(productId),
      onHandBase: Value(onHandBase),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      syncSeq: Value(syncSeq),
    );
  }

  factory LotBalancesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LotBalancesTableData(
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      lotId: serializer.fromJson<String>(json['lotId']),
      productId: serializer.fromJson<String>(json['productId']),
      onHandBase: serializer.fromJson<int>(json['onHandBase']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      syncSeq: serializer.fromJson<int>(json['syncSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'lotId': serializer.toJson<String>(lotId),
      'productId': serializer.toJson<String>(productId),
      'onHandBase': serializer.toJson<int>(onHandBase),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'syncSeq': serializer.toJson<int>(syncSeq),
    };
  }

  LotBalancesTableData copyWith({
    String? orgId,
    String? nodeId,
    String? lotId,
    String? productId,
    int? onHandBase,
    Value<DateTime?> updatedAt = const Value.absent(),
    int? syncSeq,
  }) => LotBalancesTableData(
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    lotId: lotId ?? this.lotId,
    productId: productId ?? this.productId,
    onHandBase: onHandBase ?? this.onHandBase,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    syncSeq: syncSeq ?? this.syncSeq,
  );
  LotBalancesTableData copyWithCompanion(LotBalancesTableCompanion data) {
    return LotBalancesTableData(
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      lotId: data.lotId.present ? data.lotId.value : this.lotId,
      productId: data.productId.present ? data.productId.value : this.productId,
      onHandBase: data.onHandBase.present
          ? data.onHandBase.value
          : this.onHandBase,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncSeq: data.syncSeq.present ? data.syncSeq.value : this.syncSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LotBalancesTableData(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('lotId: $lotId, ')
          ..write('productId: $productId, ')
          ..write('onHandBase: $onHandBase, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    orgId,
    nodeId,
    lotId,
    productId,
    onHandBase,
    updatedAt,
    syncSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LotBalancesTableData &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.lotId == this.lotId &&
          other.productId == this.productId &&
          other.onHandBase == this.onHandBase &&
          other.updatedAt == this.updatedAt &&
          other.syncSeq == this.syncSeq);
}

class LotBalancesTableCompanion extends UpdateCompanion<LotBalancesTableData> {
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> lotId;
  final Value<String> productId;
  final Value<int> onHandBase;
  final Value<DateTime?> updatedAt;
  final Value<int> syncSeq;
  final Value<int> rowid;
  const LotBalancesTableCompanion({
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.lotId = const Value.absent(),
    this.productId = const Value.absent(),
    this.onHandBase = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LotBalancesTableCompanion.insert({
    required String orgId,
    required String nodeId,
    required String lotId,
    required String productId,
    this.onHandBase = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : orgId = Value(orgId),
       nodeId = Value(nodeId),
       lotId = Value(lotId),
       productId = Value(productId);
  static Insertable<LotBalancesTableData> custom({
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? lotId,
    Expression<String>? productId,
    Expression<int>? onHandBase,
    Expression<DateTime>? updatedAt,
    Expression<int>? syncSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (lotId != null) 'lot_id': lotId,
      if (productId != null) 'product_id': productId,
      if (onHandBase != null) 'on_hand_base': onHandBase,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncSeq != null) 'sync_seq': syncSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LotBalancesTableCompanion copyWith({
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? lotId,
    Value<String>? productId,
    Value<int>? onHandBase,
    Value<DateTime?>? updatedAt,
    Value<int>? syncSeq,
    Value<int>? rowid,
  }) {
    return LotBalancesTableCompanion(
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      lotId: lotId ?? this.lotId,
      productId: productId ?? this.productId,
      onHandBase: onHandBase ?? this.onHandBase,
      updatedAt: updatedAt ?? this.updatedAt,
      syncSeq: syncSeq ?? this.syncSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (lotId.present) {
      map['lot_id'] = Variable<String>(lotId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (onHandBase.present) {
      map['on_hand_base'] = Variable<int>(onHandBase.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncSeq.present) {
      map['sync_seq'] = Variable<int>(syncSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LotBalancesTableCompanion(')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('lotId: $lotId, ')
          ..write('productId: $productId, ')
          ..write('onHandBase: $onHandBase, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncSeq: $syncSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTableTable extends SyncOutboxTable
    with TableInfo<$SyncOutboxTableTable, SyncOutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    idempotencyKey,
    orgId,
    deviceId,
    eventType,
    payloadJson,
    status,
    retryCount,
    nextRetryAt,
    errorMessage,
    occurredAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idempotencyKey};
  @override
  SyncOutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxRow(
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncOutboxTableTable createAlias(String alias) {
    return $SyncOutboxTableTable(attachedDatabase, alias);
  }
}

class SyncOutboxRow extends DataClass implements Insertable<SyncOutboxRow> {
  final String idempotencyKey;
  final String orgId;
  final String deviceId;
  final String eventType;
  final String payloadJson;
  final String status;
  final int retryCount;
  final DateTime? nextRetryAt;
  final String? errorMessage;
  final DateTime occurredAt;
  final DateTime createdAt;
  const SyncOutboxRow({
    required this.idempotencyKey,
    required this.orgId,
    required this.deviceId,
    required this.eventType,
    required this.payloadJson,
    required this.status,
    required this.retryCount,
    this.nextRetryAt,
    this.errorMessage,
    required this.occurredAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['org_id'] = Variable<String>(orgId);
    map['device_id'] = Variable<String>(deviceId);
    map['event_type'] = Variable<String>(eventType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['status'] = Variable<String>(status);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncOutboxTableCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxTableCompanion(
      idempotencyKey: Value(idempotencyKey),
      orgId: Value(orgId),
      deviceId: Value(deviceId),
      eventType: Value(eventType),
      payloadJson: Value(payloadJson),
      status: Value(status),
      retryCount: Value(retryCount),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      occurredAt: Value(occurredAt),
      createdAt: Value(createdAt),
    );
  }

  factory SyncOutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxRow(
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      orgId: serializer.fromJson<String>(json['orgId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      eventType: serializer.fromJson<String>(json['eventType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      status: serializer.fromJson<String>(json['status']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'orgId': serializer.toJson<String>(orgId),
      'deviceId': serializer.toJson<String>(deviceId),
      'eventType': serializer.toJson<String>(eventType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'status': serializer.toJson<String>(status),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncOutboxRow copyWith({
    String? idempotencyKey,
    String? orgId,
    String? deviceId,
    String? eventType,
    String? payloadJson,
    String? status,
    int? retryCount,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    Value<String?> errorMessage = const Value.absent(),
    DateTime? occurredAt,
    DateTime? createdAt,
  }) => SyncOutboxRow(
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    orgId: orgId ?? this.orgId,
    deviceId: deviceId ?? this.deviceId,
    eventType: eventType ?? this.eventType,
    payloadJson: payloadJson ?? this.payloadJson,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    occurredAt: occurredAt ?? this.occurredAt,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncOutboxRow copyWithCompanion(SyncOutboxTableCompanion data) {
    return SyncOutboxRow(
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      status: data.status.present ? data.status.value : this.status,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxRow(')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('orgId: $orgId, ')
          ..write('deviceId: $deviceId, ')
          ..write('eventType: $eventType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idempotencyKey,
    orgId,
    deviceId,
    eventType,
    payloadJson,
    status,
    retryCount,
    nextRetryAt,
    errorMessage,
    occurredAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxRow &&
          other.idempotencyKey == this.idempotencyKey &&
          other.orgId == this.orgId &&
          other.deviceId == this.deviceId &&
          other.eventType == this.eventType &&
          other.payloadJson == this.payloadJson &&
          other.status == this.status &&
          other.retryCount == this.retryCount &&
          other.nextRetryAt == this.nextRetryAt &&
          other.errorMessage == this.errorMessage &&
          other.occurredAt == this.occurredAt &&
          other.createdAt == this.createdAt);
}

class SyncOutboxTableCompanion extends UpdateCompanion<SyncOutboxRow> {
  final Value<String> idempotencyKey;
  final Value<String> orgId;
  final Value<String> deviceId;
  final Value<String> eventType;
  final Value<String> payloadJson;
  final Value<String> status;
  final Value<int> retryCount;
  final Value<DateTime?> nextRetryAt;
  final Value<String?> errorMessage;
  final Value<DateTime> occurredAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SyncOutboxTableCompanion({
    this.idempotencyKey = const Value.absent(),
    this.orgId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxTableCompanion.insert({
    required String idempotencyKey,
    required String orgId,
    required String deviceId,
    required String eventType,
    required String payloadJson,
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.errorMessage = const Value.absent(),
    required DateTime occurredAt,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : idempotencyKey = Value(idempotencyKey),
       orgId = Value(orgId),
       deviceId = Value(deviceId),
       eventType = Value(eventType),
       payloadJson = Value(payloadJson),
       occurredAt = Value(occurredAt),
       createdAt = Value(createdAt);
  static Insertable<SyncOutboxRow> custom({
    Expression<String>? idempotencyKey,
    Expression<String>? orgId,
    Expression<String>? deviceId,
    Expression<String>? eventType,
    Expression<String>? payloadJson,
    Expression<String>? status,
    Expression<int>? retryCount,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? errorMessage,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (orgId != null) 'org_id': orgId,
      if (deviceId != null) 'device_id': deviceId,
      if (eventType != null) 'event_type': eventType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (status != null) 'status': status,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (errorMessage != null) 'error_message': errorMessage,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxTableCompanion copyWith({
    Value<String>? idempotencyKey,
    Value<String>? orgId,
    Value<String>? deviceId,
    Value<String>? eventType,
    Value<String>? payloadJson,
    Value<String>? status,
    Value<int>? retryCount,
    Value<DateTime?>? nextRetryAt,
    Value<String?>? errorMessage,
    Value<DateTime>? occurredAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SyncOutboxTableCompanion(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      orgId: orgId ?? this.orgId,
      deviceId: deviceId ?? this.deviceId,
      eventType: eventType ?? this.eventType,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      errorMessage: errorMessage ?? this.errorMessage,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxTableCompanion(')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('orgId: $orgId, ')
          ..write('deviceId: $deviceId, ')
          ..write('eventType: $eventType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPendingDeltasTableTable extends LocalPendingDeltasTable
    with TableInfo<$LocalPendingDeltasTableTable, LocalPendingDeltaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPendingDeltasTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deltaBaseMeta = const VerificationMeta(
    'deltaBase',
  );
  @override
  late final GeneratedColumn<int> deltaBase = GeneratedColumn<int>(
    'delta_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    idempotencyKey,
    orgId,
    nodeId,
    productId,
    deltaBase,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_pending_deltas';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPendingDeltaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('delta_base')) {
      context.handle(
        _deltaBaseMeta,
        deltaBase.isAcceptableOrUnknown(data['delta_base']!, _deltaBaseMeta),
      );
    } else if (isInserting) {
      context.missing(_deltaBaseMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPendingDeltaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPendingDeltaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      deltaBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delta_base'],
      )!,
    );
  }

  @override
  $LocalPendingDeltasTableTable createAlias(String alias) {
    return $LocalPendingDeltasTableTable(attachedDatabase, alias);
  }
}

class LocalPendingDeltaRow extends DataClass
    implements Insertable<LocalPendingDeltaRow> {
  final int id;
  final String idempotencyKey;
  final String orgId;
  final String nodeId;
  final String productId;
  final int deltaBase;
  const LocalPendingDeltaRow({
    required this.id,
    required this.idempotencyKey,
    required this.orgId,
    required this.nodeId,
    required this.productId,
    required this.deltaBase,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['org_id'] = Variable<String>(orgId);
    map['node_id'] = Variable<String>(nodeId);
    map['product_id'] = Variable<String>(productId);
    map['delta_base'] = Variable<int>(deltaBase);
    return map;
  }

  LocalPendingDeltasTableCompanion toCompanion(bool nullToAbsent) {
    return LocalPendingDeltasTableCompanion(
      id: Value(id),
      idempotencyKey: Value(idempotencyKey),
      orgId: Value(orgId),
      nodeId: Value(nodeId),
      productId: Value(productId),
      deltaBase: Value(deltaBase),
    );
  }

  factory LocalPendingDeltaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPendingDeltaRow(
      id: serializer.fromJson<int>(json['id']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      orgId: serializer.fromJson<String>(json['orgId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      productId: serializer.fromJson<String>(json['productId']),
      deltaBase: serializer.fromJson<int>(json['deltaBase']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'orgId': serializer.toJson<String>(orgId),
      'nodeId': serializer.toJson<String>(nodeId),
      'productId': serializer.toJson<String>(productId),
      'deltaBase': serializer.toJson<int>(deltaBase),
    };
  }

  LocalPendingDeltaRow copyWith({
    int? id,
    String? idempotencyKey,
    String? orgId,
    String? nodeId,
    String? productId,
    int? deltaBase,
  }) => LocalPendingDeltaRow(
    id: id ?? this.id,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    orgId: orgId ?? this.orgId,
    nodeId: nodeId ?? this.nodeId,
    productId: productId ?? this.productId,
    deltaBase: deltaBase ?? this.deltaBase,
  );
  LocalPendingDeltaRow copyWithCompanion(
    LocalPendingDeltasTableCompanion data,
  ) {
    return LocalPendingDeltaRow(
      id: data.id.present ? data.id.value : this.id,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      productId: data.productId.present ? data.productId.value : this.productId,
      deltaBase: data.deltaBase.present ? data.deltaBase.value : this.deltaBase,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPendingDeltaRow(')
          ..write('id: $id, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('deltaBase: $deltaBase')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, idempotencyKey, orgId, nodeId, productId, deltaBase);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPendingDeltaRow &&
          other.id == this.id &&
          other.idempotencyKey == this.idempotencyKey &&
          other.orgId == this.orgId &&
          other.nodeId == this.nodeId &&
          other.productId == this.productId &&
          other.deltaBase == this.deltaBase);
}

class LocalPendingDeltasTableCompanion
    extends UpdateCompanion<LocalPendingDeltaRow> {
  final Value<int> id;
  final Value<String> idempotencyKey;
  final Value<String> orgId;
  final Value<String> nodeId;
  final Value<String> productId;
  final Value<int> deltaBase;
  const LocalPendingDeltasTableCompanion({
    this.id = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.orgId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.productId = const Value.absent(),
    this.deltaBase = const Value.absent(),
  });
  LocalPendingDeltasTableCompanion.insert({
    this.id = const Value.absent(),
    required String idempotencyKey,
    required String orgId,
    required String nodeId,
    required String productId,
    required int deltaBase,
  }) : idempotencyKey = Value(idempotencyKey),
       orgId = Value(orgId),
       nodeId = Value(nodeId),
       productId = Value(productId),
       deltaBase = Value(deltaBase);
  static Insertable<LocalPendingDeltaRow> custom({
    Expression<int>? id,
    Expression<String>? idempotencyKey,
    Expression<String>? orgId,
    Expression<String>? nodeId,
    Expression<String>? productId,
    Expression<int>? deltaBase,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (orgId != null) 'org_id': orgId,
      if (nodeId != null) 'node_id': nodeId,
      if (productId != null) 'product_id': productId,
      if (deltaBase != null) 'delta_base': deltaBase,
    });
  }

  LocalPendingDeltasTableCompanion copyWith({
    Value<int>? id,
    Value<String>? idempotencyKey,
    Value<String>? orgId,
    Value<String>? nodeId,
    Value<String>? productId,
    Value<int>? deltaBase,
  }) {
    return LocalPendingDeltasTableCompanion(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      orgId: orgId ?? this.orgId,
      nodeId: nodeId ?? this.nodeId,
      productId: productId ?? this.productId,
      deltaBase: deltaBase ?? this.deltaBase,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (deltaBase.present) {
      map['delta_base'] = Variable<int>(deltaBase.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPendingDeltasTableCompanion(')
          ..write('id: $id, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('orgId: $orgId, ')
          ..write('nodeId: $nodeId, ')
          ..write('productId: $productId, ')
          ..write('deltaBase: $deltaBase')
          ..write(')'))
        .toString();
  }
}

class $SyncCursorsTableTable extends SyncCursorsTable
    with TableInfo<$SyncCursorsTableTable, SyncCursorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCursorsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orgIdMeta = const VerificationMeta('orgId');
  @override
  late final GeneratedColumn<String> orgId = GeneratedColumn<String>(
    'org_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeKeyMeta = const VerificationMeta(
    'scopeKey',
  );
  @override
  late final GeneratedColumn<String> scopeKey = GeneratedColumn<String>(
    'scope_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSyncSeqMeta = const VerificationMeta(
    'lastSyncSeq',
  );
  @override
  late final GeneratedColumn<int> lastSyncSeq = GeneratedColumn<int>(
    'last_sync_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    orgId,
    scopeKey,
    lastSyncSeq,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_cursors';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncCursorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('org_id')) {
      context.handle(
        _orgIdMeta,
        orgId.isAcceptableOrUnknown(data['org_id']!, _orgIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orgIdMeta);
    }
    if (data.containsKey('scope_key')) {
      context.handle(
        _scopeKeyMeta,
        scopeKey.isAcceptableOrUnknown(data['scope_key']!, _scopeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeKeyMeta);
    }
    if (data.containsKey('last_sync_seq')) {
      context.handle(
        _lastSyncSeqMeta,
        lastSyncSeq.isAcceptableOrUnknown(
          data['last_sync_seq']!,
          _lastSyncSeqMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orgId, scopeKey};
  @override
  SyncCursorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCursorRow(
      orgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}org_id'],
      )!,
      scopeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_key'],
      )!,
      lastSyncSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_sync_seq'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncCursorsTableTable createAlias(String alias) {
    return $SyncCursorsTableTable(attachedDatabase, alias);
  }
}

class SyncCursorRow extends DataClass implements Insertable<SyncCursorRow> {
  final String orgId;
  final String scopeKey;
  final int lastSyncSeq;
  final DateTime updatedAt;
  const SyncCursorRow({
    required this.orgId,
    required this.scopeKey,
    required this.lastSyncSeq,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['org_id'] = Variable<String>(orgId);
    map['scope_key'] = Variable<String>(scopeKey);
    map['last_sync_seq'] = Variable<int>(lastSyncSeq);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncCursorsTableCompanion toCompanion(bool nullToAbsent) {
    return SyncCursorsTableCompanion(
      orgId: Value(orgId),
      scopeKey: Value(scopeKey),
      lastSyncSeq: Value(lastSyncSeq),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncCursorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCursorRow(
      orgId: serializer.fromJson<String>(json['orgId']),
      scopeKey: serializer.fromJson<String>(json['scopeKey']),
      lastSyncSeq: serializer.fromJson<int>(json['lastSyncSeq']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orgId': serializer.toJson<String>(orgId),
      'scopeKey': serializer.toJson<String>(scopeKey),
      'lastSyncSeq': serializer.toJson<int>(lastSyncSeq),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncCursorRow copyWith({
    String? orgId,
    String? scopeKey,
    int? lastSyncSeq,
    DateTime? updatedAt,
  }) => SyncCursorRow(
    orgId: orgId ?? this.orgId,
    scopeKey: scopeKey ?? this.scopeKey,
    lastSyncSeq: lastSyncSeq ?? this.lastSyncSeq,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncCursorRow copyWithCompanion(SyncCursorsTableCompanion data) {
    return SyncCursorRow(
      orgId: data.orgId.present ? data.orgId.value : this.orgId,
      scopeKey: data.scopeKey.present ? data.scopeKey.value : this.scopeKey,
      lastSyncSeq: data.lastSyncSeq.present
          ? data.lastSyncSeq.value
          : this.lastSyncSeq,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorRow(')
          ..write('orgId: $orgId, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('lastSyncSeq: $lastSyncSeq, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(orgId, scopeKey, lastSyncSeq, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCursorRow &&
          other.orgId == this.orgId &&
          other.scopeKey == this.scopeKey &&
          other.lastSyncSeq == this.lastSyncSeq &&
          other.updatedAt == this.updatedAt);
}

class SyncCursorsTableCompanion extends UpdateCompanion<SyncCursorRow> {
  final Value<String> orgId;
  final Value<String> scopeKey;
  final Value<int> lastSyncSeq;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncCursorsTableCompanion({
    this.orgId = const Value.absent(),
    this.scopeKey = const Value.absent(),
    this.lastSyncSeq = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCursorsTableCompanion.insert({
    required String orgId,
    required String scopeKey,
    this.lastSyncSeq = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : orgId = Value(orgId),
       scopeKey = Value(scopeKey),
       updatedAt = Value(updatedAt);
  static Insertable<SyncCursorRow> custom({
    Expression<String>? orgId,
    Expression<String>? scopeKey,
    Expression<int>? lastSyncSeq,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orgId != null) 'org_id': orgId,
      if (scopeKey != null) 'scope_key': scopeKey,
      if (lastSyncSeq != null) 'last_sync_seq': lastSyncSeq,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCursorsTableCompanion copyWith({
    Value<String>? orgId,
    Value<String>? scopeKey,
    Value<int>? lastSyncSeq,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncCursorsTableCompanion(
      orgId: orgId ?? this.orgId,
      scopeKey: scopeKey ?? this.scopeKey,
      lastSyncSeq: lastSyncSeq ?? this.lastSyncSeq,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orgId.present) {
      map['org_id'] = Variable<String>(orgId.value);
    }
    if (scopeKey.present) {
      map['scope_key'] = Variable<String>(scopeKey.value);
    }
    if (lastSyncSeq.present) {
      map['last_sync_seq'] = Variable<int>(lastSyncSeq.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorsTableCompanion(')
          ..write('orgId: $orgId, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('lastSyncSeq: $lastSyncSeq, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTableTable extends AppSettingsTable
    with TableInfo<$AppSettingsTableTable, AppSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AppSettingsTableTable createAlias(String alias) {
    return $AppSettingsTableTable(attachedDatabase, alias);
  }
}

class AppSettingRow extends DataClass implements Insertable<AppSettingRow> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const AppSettingRow({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsTableCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppSettingRow copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppSettingRow(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSettingRow copyWithCompanion(AppSettingsTableCompanion data) {
    return AppSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsTableCompanion extends UpdateCompanion<AppSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppSettingsTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsTableCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<AppSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $OrgSettingsTableTable orgSettingsTable = $OrgSettingsTableTable(
    this,
  );
  late final $ProductCategoriesTableTable productCategoriesTable =
      $ProductCategoriesTableTable(this);
  late final $StockNodesTableTable stockNodesTable = $StockNodesTableTable(
    this,
  );
  late final $PosTerminalsTableTable posTerminalsTable =
      $PosTerminalsTableTable(this);
  late final $ProductsTableTable productsTable = $ProductsTableTable(this);
  late final $ProductUomsTableTable productUomsTable = $ProductUomsTableTable(
    this,
  );
  late final $ProductBarcodesTableTable productBarcodesTable =
      $ProductBarcodesTableTable(this);
  late final $StockBalancesTableTable stockBalancesTable =
      $StockBalancesTableTable(this);
  late final $StockValuationsTableTable stockValuationsTable =
      $StockValuationsTableTable(this);
  late final $StockDiscrepanciesTableTable stockDiscrepanciesTable =
      $StockDiscrepanciesTableTable(this);
  late final $StockTransfersTableTable stockTransfersTable =
      $StockTransfersTableTable(this);
  late final $StockTransferLinesTableTable stockTransferLinesTable =
      $StockTransferLinesTableTable(this);
  late final $LocalPosSalesTableTable localPosSalesTable =
      $LocalPosSalesTableTable(this);
  late final $LocalPosSaleLinesTableTable localPosSaleLinesTable =
      $LocalPosSaleLinesTableTable(this);
  late final $LocalHeldCartsTableTable localHeldCartsTable =
      $LocalHeldCartsTableTable(this);
  late final $NodeReorderPoliciesTableTable nodeReorderPoliciesTable =
      $NodeReorderPoliciesTableTable(this);
  late final $StocktakeSessionsTableTable stocktakeSessionsTable =
      $StocktakeSessionsTableTable(this);
  late final $StocktakeLinesTableTable stocktakeLinesTable =
      $StocktakeLinesTableTable(this);
  late final $SuppliersTableTable suppliersTable = $SuppliersTableTable(this);
  late final $PurchaseOrdersTableTable purchaseOrdersTable =
      $PurchaseOrdersTableTable(this);
  late final $PurchaseOrderLinesTableTable purchaseOrderLinesTable =
      $PurchaseOrderLinesTableTable(this);
  late final $InventoryLotsTableTable inventoryLotsTable =
      $InventoryLotsTableTable(this);
  late final $LotBalancesTableTable lotBalancesTable = $LotBalancesTableTable(
    this,
  );
  late final $SyncOutboxTableTable syncOutboxTable = $SyncOutboxTableTable(
    this,
  );
  late final $LocalPendingDeltasTableTable localPendingDeltasTable =
      $LocalPendingDeltasTableTable(this);
  late final $SyncCursorsTableTable syncCursorsTable = $SyncCursorsTableTable(
    this,
  );
  late final $AppSettingsTableTable appSettingsTable = $AppSettingsTableTable(
    this,
  );
  late final CatalogDao catalogDao = CatalogDao(this as AppDatabase);
  late final InventoryDao inventoryDao = InventoryDao(this as AppDatabase);
  late final TransferDao transferDao = TransferDao(this as AppDatabase);
  late final WarehouseOpsDao warehouseOpsDao = WarehouseOpsDao(
    this as AppDatabase,
  );
  late final SyncOutboxDao syncOutboxDao = SyncOutboxDao(this as AppDatabase);
  late final SettingsDao settingsDao = SettingsDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    orgSettingsTable,
    productCategoriesTable,
    stockNodesTable,
    posTerminalsTable,
    productsTable,
    productUomsTable,
    productBarcodesTable,
    stockBalancesTable,
    stockValuationsTable,
    stockDiscrepanciesTable,
    stockTransfersTable,
    stockTransferLinesTable,
    localPosSalesTable,
    localPosSaleLinesTable,
    localHeldCartsTable,
    nodeReorderPoliciesTable,
    stocktakeSessionsTable,
    stocktakeLinesTable,
    suppliersTable,
    purchaseOrdersTable,
    purchaseOrderLinesTable,
    inventoryLotsTable,
    lotBalancesTable,
    syncOutboxTable,
    localPendingDeltasTable,
    syncCursorsTable,
    appSettingsTable,
  ];
}

typedef $$OrgSettingsTableTableCreateCompanionBuilder =
    OrgSettingsTableCompanion Function({
      required String orgId,
      Value<String> currencyCode,
      Value<String> currencySymbol,
      Value<int> defaultTaxRateBps,
      Value<bool> taxInclusive,
      Value<String> receiptHeader,
      Value<String> receiptFooter,
      Value<int> lowStockDefaultThreshold,
      Value<String> skuPrefix,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$OrgSettingsTableTableUpdateCompanionBuilder =
    OrgSettingsTableCompanion Function({
      Value<String> orgId,
      Value<String> currencyCode,
      Value<String> currencySymbol,
      Value<int> defaultTaxRateBps,
      Value<bool> taxInclusive,
      Value<String> receiptHeader,
      Value<String> receiptFooter,
      Value<int> lowStockDefaultThreshold,
      Value<String> skuPrefix,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$OrgSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $OrgSettingsTableTable> {
  $$OrgSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencySymbol => $composableBuilder(
    column: $table.currencySymbol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultTaxRateBps => $composableBuilder(
    column: $table.defaultTaxRateBps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get taxInclusive => $composableBuilder(
    column: $table.taxInclusive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptHeader => $composableBuilder(
    column: $table.receiptHeader,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptFooter => $composableBuilder(
    column: $table.receiptFooter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lowStockDefaultThreshold => $composableBuilder(
    column: $table.lowStockDefaultThreshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get skuPrefix => $composableBuilder(
    column: $table.skuPrefix,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OrgSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $OrgSettingsTableTable> {
  $$OrgSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencySymbol => $composableBuilder(
    column: $table.currencySymbol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultTaxRateBps => $composableBuilder(
    column: $table.defaultTaxRateBps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get taxInclusive => $composableBuilder(
    column: $table.taxInclusive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptHeader => $composableBuilder(
    column: $table.receiptHeader,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptFooter => $composableBuilder(
    column: $table.receiptFooter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lowStockDefaultThreshold => $composableBuilder(
    column: $table.lowStockDefaultThreshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get skuPrefix => $composableBuilder(
    column: $table.skuPrefix,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OrgSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $OrgSettingsTableTable> {
  $$OrgSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currencySymbol => $composableBuilder(
    column: $table.currencySymbol,
    builder: (column) => column,
  );

  GeneratedColumn<int> get defaultTaxRateBps => $composableBuilder(
    column: $table.defaultTaxRateBps,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get taxInclusive => $composableBuilder(
    column: $table.taxInclusive,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptHeader => $composableBuilder(
    column: $table.receiptHeader,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptFooter => $composableBuilder(
    column: $table.receiptFooter,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lowStockDefaultThreshold => $composableBuilder(
    column: $table.lowStockDefaultThreshold,
    builder: (column) => column,
  );

  GeneratedColumn<String> get skuPrefix =>
      $composableBuilder(column: $table.skuPrefix, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$OrgSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OrgSettingsTableTable,
          OrgSettingsRow,
          $$OrgSettingsTableTableFilterComposer,
          $$OrgSettingsTableTableOrderingComposer,
          $$OrgSettingsTableTableAnnotationComposer,
          $$OrgSettingsTableTableCreateCompanionBuilder,
          $$OrgSettingsTableTableUpdateCompanionBuilder,
          (
            OrgSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $OrgSettingsTableTable,
              OrgSettingsRow
            >,
          ),
          OrgSettingsRow,
          PrefetchHooks Function()
        > {
  $$OrgSettingsTableTableTableManager(
    _$AppDatabase db,
    $OrgSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrgSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrgSettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrgSettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> orgId = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> currencySymbol = const Value.absent(),
                Value<int> defaultTaxRateBps = const Value.absent(),
                Value<bool> taxInclusive = const Value.absent(),
                Value<String> receiptHeader = const Value.absent(),
                Value<String> receiptFooter = const Value.absent(),
                Value<int> lowStockDefaultThreshold = const Value.absent(),
                Value<String> skuPrefix = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrgSettingsTableCompanion(
                orgId: orgId,
                currencyCode: currencyCode,
                currencySymbol: currencySymbol,
                defaultTaxRateBps: defaultTaxRateBps,
                taxInclusive: taxInclusive,
                receiptHeader: receiptHeader,
                receiptFooter: receiptFooter,
                lowStockDefaultThreshold: lowStockDefaultThreshold,
                skuPrefix: skuPrefix,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orgId,
                Value<String> currencyCode = const Value.absent(),
                Value<String> currencySymbol = const Value.absent(),
                Value<int> defaultTaxRateBps = const Value.absent(),
                Value<bool> taxInclusive = const Value.absent(),
                Value<String> receiptHeader = const Value.absent(),
                Value<String> receiptFooter = const Value.absent(),
                Value<int> lowStockDefaultThreshold = const Value.absent(),
                Value<String> skuPrefix = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrgSettingsTableCompanion.insert(
                orgId: orgId,
                currencyCode: currencyCode,
                currencySymbol: currencySymbol,
                defaultTaxRateBps: defaultTaxRateBps,
                taxInclusive: taxInclusive,
                receiptHeader: receiptHeader,
                receiptFooter: receiptFooter,
                lowStockDefaultThreshold: lowStockDefaultThreshold,
                skuPrefix: skuPrefix,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrgSettingsTableTable, OrgSettingsRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OrgSettingsTableTable,
                    OrgSettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OrgSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OrgSettingsTableTable,
      OrgSettingsRow,
      $$OrgSettingsTableTableFilterComposer,
      $$OrgSettingsTableTableOrderingComposer,
      $$OrgSettingsTableTableAnnotationComposer,
      $$OrgSettingsTableTableCreateCompanionBuilder,
      $$OrgSettingsTableTableUpdateCompanionBuilder,
      (
        OrgSettingsRow,
        BaseReferences<_$AppDatabase, $OrgSettingsTableTable, OrgSettingsRow>,
      ),
      OrgSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$ProductCategoriesTableTableCreateCompanionBuilder =
    ProductCategoriesTableCompanion Function({
      required String id,
      required String orgId,
      required String code,
      required String name,
      Value<String> colorHex,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$ProductCategoriesTableTableUpdateCompanionBuilder =
    ProductCategoriesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> code,
      Value<String> name,
      Value<String> colorHex,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$ProductCategoriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $ProductCategoriesTableTable> {
  $$ProductCategoriesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProductCategoriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductCategoriesTableTable> {
  $$ProductCategoriesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductCategoriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductCategoriesTableTable> {
  $$ProductCategoriesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$ProductCategoriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductCategoriesTableTable,
          ProductCategoryRow,
          $$ProductCategoriesTableTableFilterComposer,
          $$ProductCategoriesTableTableOrderingComposer,
          $$ProductCategoriesTableTableAnnotationComposer,
          $$ProductCategoriesTableTableCreateCompanionBuilder,
          $$ProductCategoriesTableTableUpdateCompanionBuilder,
          (
            ProductCategoryRow,
            BaseReferences<
              _$AppDatabase,
              $ProductCategoriesTableTable,
              ProductCategoryRow
            >,
          ),
          ProductCategoryRow,
          PrefetchHooks Function()
        > {
  $$ProductCategoriesTableTableTableManager(
    _$AppDatabase db,
    $ProductCategoriesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductCategoriesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ProductCategoriesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProductCategoriesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> colorHex = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductCategoriesTableCompanion(
                id: id,
                orgId: orgId,
                code: code,
                name: name,
                colorHex: colorHex,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String code,
                required String name,
                Value<String> colorHex = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductCategoriesTableCompanion.insert(
                id: id,
                orgId: orgId,
                code: code,
                name: name,
                colorHex: colorHex,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductCategoriesTableTable, ProductCategoryRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ProductCategoriesTableTable,
                    ProductCategoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProductCategoriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductCategoriesTableTable,
      ProductCategoryRow,
      $$ProductCategoriesTableTableFilterComposer,
      $$ProductCategoriesTableTableOrderingComposer,
      $$ProductCategoriesTableTableAnnotationComposer,
      $$ProductCategoriesTableTableCreateCompanionBuilder,
      $$ProductCategoriesTableTableUpdateCompanionBuilder,
      (
        ProductCategoryRow,
        BaseReferences<
          _$AppDatabase,
          $ProductCategoriesTableTable,
          ProductCategoryRow
        >,
      ),
      ProductCategoryRow,
      PrefetchHooks Function()
    >;
typedef $$StockNodesTableTableCreateCompanionBuilder =
    StockNodesTableCompanion Function({
      required String id,
      required String orgId,
      Value<String?> parentId,
      required String nodeType,
      required String code,
      required String name,
      Value<bool> isSystem,
      Value<bool> allowNegativeStock,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StockNodesTableTableUpdateCompanionBuilder =
    StockNodesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String?> parentId,
      Value<String> nodeType,
      Value<String> code,
      Value<String> name,
      Value<bool> isSystem,
      Value<bool> allowNegativeStock,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StockNodesTableTableFilterComposer
    extends Composer<_$AppDatabase, $StockNodesTableTable> {
  $$StockNodesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeType => $composableBuilder(
    column: $table.nodeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSystem => $composableBuilder(
    column: $table.isSystem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowNegativeStock => $composableBuilder(
    column: $table.allowNegativeStock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockNodesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StockNodesTableTable> {
  $$StockNodesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeType => $composableBuilder(
    column: $table.nodeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSystem => $composableBuilder(
    column: $table.isSystem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowNegativeStock => $composableBuilder(
    column: $table.allowNegativeStock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockNodesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockNodesTableTable> {
  $$StockNodesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get nodeType =>
      $composableBuilder(column: $table.nodeType, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => column);

  GeneratedColumn<bool> get allowNegativeStock => $composableBuilder(
    column: $table.allowNegativeStock,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StockNodesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockNodesTableTable,
          StockNodeRow,
          $$StockNodesTableTableFilterComposer,
          $$StockNodesTableTableOrderingComposer,
          $$StockNodesTableTableAnnotationComposer,
          $$StockNodesTableTableCreateCompanionBuilder,
          $$StockNodesTableTableUpdateCompanionBuilder,
          (
            StockNodeRow,
            BaseReferences<_$AppDatabase, $StockNodesTableTable, StockNodeRow>,
          ),
          StockNodeRow,
          PrefetchHooks Function()
        > {
  $$StockNodesTableTableTableManager(
    _$AppDatabase db,
    $StockNodesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockNodesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockNodesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StockNodesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> nodeType = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> allowNegativeStock = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockNodesTableCompanion(
                id: id,
                orgId: orgId,
                parentId: parentId,
                nodeType: nodeType,
                code: code,
                name: name,
                isSystem: isSystem,
                allowNegativeStock: allowNegativeStock,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                Value<String?> parentId = const Value.absent(),
                required String nodeType,
                required String code,
                required String name,
                Value<bool> isSystem = const Value.absent(),
                Value<bool> allowNegativeStock = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockNodesTableCompanion.insert(
                id: id,
                orgId: orgId,
                parentId: parentId,
                nodeType: nodeType,
                code: code,
                name: name,
                isSystem: isSystem,
                allowNegativeStock: allowNegativeStock,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockNodesTableTable, StockNodeRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StockNodesTableTable,
                    StockNodeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockNodesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockNodesTableTable,
      StockNodeRow,
      $$StockNodesTableTableFilterComposer,
      $$StockNodesTableTableOrderingComposer,
      $$StockNodesTableTableAnnotationComposer,
      $$StockNodesTableTableCreateCompanionBuilder,
      $$StockNodesTableTableUpdateCompanionBuilder,
      (
        StockNodeRow,
        BaseReferences<_$AppDatabase, $StockNodesTableTable, StockNodeRow>,
      ),
      StockNodeRow,
      PrefetchHooks Function()
    >;
typedef $$PosTerminalsTableTableCreateCompanionBuilder =
    PosTerminalsTableCompanion Function({
      required String id,
      required String orgId,
      required String locationNodeId,
      required String stockNodeId,
      required String code,
      required String name,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$PosTerminalsTableTableUpdateCompanionBuilder =
    PosTerminalsTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> locationNodeId,
      Value<String> stockNodeId,
      Value<String> code,
      Value<String> name,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$PosTerminalsTableTableFilterComposer
    extends Composer<_$AppDatabase, $PosTerminalsTableTable> {
  $$PosTerminalsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationNodeId => $composableBuilder(
    column: $table.locationNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockNodeId => $composableBuilder(
    column: $table.stockNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PosTerminalsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PosTerminalsTableTable> {
  $$PosTerminalsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationNodeId => $composableBuilder(
    column: $table.locationNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockNodeId => $composableBuilder(
    column: $table.stockNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PosTerminalsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PosTerminalsTableTable> {
  $$PosTerminalsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get locationNodeId => $composableBuilder(
    column: $table.locationNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stockNodeId => $composableBuilder(
    column: $table.stockNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$PosTerminalsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PosTerminalsTableTable,
          PosTerminalRow,
          $$PosTerminalsTableTableFilterComposer,
          $$PosTerminalsTableTableOrderingComposer,
          $$PosTerminalsTableTableAnnotationComposer,
          $$PosTerminalsTableTableCreateCompanionBuilder,
          $$PosTerminalsTableTableUpdateCompanionBuilder,
          (
            PosTerminalRow,
            BaseReferences<
              _$AppDatabase,
              $PosTerminalsTableTable,
              PosTerminalRow
            >,
          ),
          PosTerminalRow,
          PrefetchHooks Function()
        > {
  $$PosTerminalsTableTableTableManager(
    _$AppDatabase db,
    $PosTerminalsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PosTerminalsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PosTerminalsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PosTerminalsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> locationNodeId = const Value.absent(),
                Value<String> stockNodeId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosTerminalsTableCompanion(
                id: id,
                orgId: orgId,
                locationNodeId: locationNodeId,
                stockNodeId: stockNodeId,
                code: code,
                name: name,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String locationNodeId,
                required String stockNodeId,
                required String code,
                required String name,
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosTerminalsTableCompanion.insert(
                id: id,
                orgId: orgId,
                locationNodeId: locationNodeId,
                stockNodeId: stockNodeId,
                code: code,
                name: name,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PosTerminalsTableTable, PosTerminalRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PosTerminalsTableTable,
                    PosTerminalRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PosTerminalsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PosTerminalsTableTable,
      PosTerminalRow,
      $$PosTerminalsTableTableFilterComposer,
      $$PosTerminalsTableTableOrderingComposer,
      $$PosTerminalsTableTableAnnotationComposer,
      $$PosTerminalsTableTableCreateCompanionBuilder,
      $$PosTerminalsTableTableUpdateCompanionBuilder,
      (
        PosTerminalRow,
        BaseReferences<_$AppDatabase, $PosTerminalsTableTable, PosTerminalRow>,
      ),
      PosTerminalRow,
      PrefetchHooks Function()
    >;
typedef $$ProductsTableTableCreateCompanionBuilder =
    ProductsTableCompanion Function({
      required String id,
      required String orgId,
      required String sku,
      required String name,
      Value<String> baseUom,
      Value<int> costMinor,
      Value<int> priceMinor,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<String?> categoryId,
      Value<int?> taxRateBps,
      Value<bool> trackLots,
      Value<int> reorderPointBase,
      Value<int> reorderQtyBase,
      Value<String> description,
      Value<int> rowid,
    });
typedef $$ProductsTableTableUpdateCompanionBuilder =
    ProductsTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> sku,
      Value<String> name,
      Value<String> baseUom,
      Value<int> costMinor,
      Value<int> priceMinor,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<String?> categoryId,
      Value<int?> taxRateBps,
      Value<bool> trackLots,
      Value<int> reorderPointBase,
      Value<int> reorderQtyBase,
      Value<String> description,
      Value<int> rowid,
    });

class $$ProductsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ProductsTableTable> {
  $$ProductsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUom => $composableBuilder(
    column: $table.baseUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get costMinor => $composableBuilder(
    column: $table.costMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxRateBps => $composableBuilder(
    column: $table.taxRateBps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get trackLots => $composableBuilder(
    column: $table.trackLots,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reorderPointBase => $composableBuilder(
    column: $table.reorderPointBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reorderQtyBase => $composableBuilder(
    column: $table.reorderQtyBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProductsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductsTableTable> {
  $$ProductsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUom => $composableBuilder(
    column: $table.baseUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get costMinor => $composableBuilder(
    column: $table.costMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxRateBps => $composableBuilder(
    column: $table.taxRateBps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get trackLots => $composableBuilder(
    column: $table.trackLots,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reorderPointBase => $composableBuilder(
    column: $table.reorderPointBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reorderQtyBase => $composableBuilder(
    column: $table.reorderQtyBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductsTableTable> {
  $$ProductsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get baseUom =>
      $composableBuilder(column: $table.baseUom, builder: (column) => column);

  GeneratedColumn<int> get costMinor =>
      $composableBuilder(column: $table.costMinor, builder: (column) => column);

  GeneratedColumn<int> get priceMinor => $composableBuilder(
    column: $table.priceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxRateBps => $composableBuilder(
    column: $table.taxRateBps,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get trackLots =>
      $composableBuilder(column: $table.trackLots, builder: (column) => column);

  GeneratedColumn<int> get reorderPointBase => $composableBuilder(
    column: $table.reorderPointBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reorderQtyBase => $composableBuilder(
    column: $table.reorderQtyBase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );
}

class $$ProductsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductsTableTable,
          ProductRow,
          $$ProductsTableTableFilterComposer,
          $$ProductsTableTableOrderingComposer,
          $$ProductsTableTableAnnotationComposer,
          $$ProductsTableTableCreateCompanionBuilder,
          $$ProductsTableTableUpdateCompanionBuilder,
          (
            ProductRow,
            BaseReferences<_$AppDatabase, $ProductsTableTable, ProductRow>,
          ),
          ProductRow,
          PrefetchHooks Function()
        > {
  $$ProductsTableTableTableManager(_$AppDatabase db, $ProductsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> sku = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> baseUom = const Value.absent(),
                Value<int> costMinor = const Value.absent(),
                Value<int> priceMinor = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int?> taxRateBps = const Value.absent(),
                Value<bool> trackLots = const Value.absent(),
                Value<int> reorderPointBase = const Value.absent(),
                Value<int> reorderQtyBase = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsTableCompanion(
                id: id,
                orgId: orgId,
                sku: sku,
                name: name,
                baseUom: baseUom,
                costMinor: costMinor,
                priceMinor: priceMinor,
                isActive: isActive,
                syncSeq: syncSeq,
                categoryId: categoryId,
                taxRateBps: taxRateBps,
                trackLots: trackLots,
                reorderPointBase: reorderPointBase,
                reorderQtyBase: reorderQtyBase,
                description: description,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String sku,
                required String name,
                Value<String> baseUom = const Value.absent(),
                Value<int> costMinor = const Value.absent(),
                Value<int> priceMinor = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<int?> taxRateBps = const Value.absent(),
                Value<bool> trackLots = const Value.absent(),
                Value<int> reorderPointBase = const Value.absent(),
                Value<int> reorderQtyBase = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsTableCompanion.insert(
                id: id,
                orgId: orgId,
                sku: sku,
                name: name,
                baseUom: baseUom,
                costMinor: costMinor,
                priceMinor: priceMinor,
                isActive: isActive,
                syncSeq: syncSeq,
                categoryId: categoryId,
                taxRateBps: taxRateBps,
                trackLots: trackLots,
                reorderPointBase: reorderPointBase,
                reorderQtyBase: reorderQtyBase,
                description: description,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductsTableTable, ProductRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ProductsTableTable,
                    ProductRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProductsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductsTableTable,
      ProductRow,
      $$ProductsTableTableFilterComposer,
      $$ProductsTableTableOrderingComposer,
      $$ProductsTableTableAnnotationComposer,
      $$ProductsTableTableCreateCompanionBuilder,
      $$ProductsTableTableUpdateCompanionBuilder,
      (
        ProductRow,
        BaseReferences<_$AppDatabase, $ProductsTableTable, ProductRow>,
      ),
      ProductRow,
      PrefetchHooks Function()
    >;
typedef $$ProductUomsTableTableCreateCompanionBuilder =
    ProductUomsTableCompanion Function({
      required String id,
      required String orgId,
      required String productId,
      required String uomCode,
      required String name,
      required int multiplierToBase,
      Value<int?> sellPriceMinor,
      Value<bool> isDefaultReceive,
      Value<bool> isDefaultSell,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$ProductUomsTableTableUpdateCompanionBuilder =
    ProductUomsTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> productId,
      Value<String> uomCode,
      Value<String> name,
      Value<int> multiplierToBase,
      Value<int?> sellPriceMinor,
      Value<bool> isDefaultReceive,
      Value<bool> isDefaultSell,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$ProductUomsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ProductUomsTableTable> {
  $$ProductUomsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uomCode => $composableBuilder(
    column: $table.uomCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get multiplierToBase => $composableBuilder(
    column: $table.multiplierToBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sellPriceMinor => $composableBuilder(
    column: $table.sellPriceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefaultReceive => $composableBuilder(
    column: $table.isDefaultReceive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefaultSell => $composableBuilder(
    column: $table.isDefaultSell,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProductUomsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductUomsTableTable> {
  $$ProductUomsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uomCode => $composableBuilder(
    column: $table.uomCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get multiplierToBase => $composableBuilder(
    column: $table.multiplierToBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sellPriceMinor => $composableBuilder(
    column: $table.sellPriceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefaultReceive => $composableBuilder(
    column: $table.isDefaultReceive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefaultSell => $composableBuilder(
    column: $table.isDefaultSell,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductUomsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductUomsTableTable> {
  $$ProductUomsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get uomCode =>
      $composableBuilder(column: $table.uomCode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get multiplierToBase => $composableBuilder(
    column: $table.multiplierToBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sellPriceMinor => $composableBuilder(
    column: $table.sellPriceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefaultReceive => $composableBuilder(
    column: $table.isDefaultReceive,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefaultSell => $composableBuilder(
    column: $table.isDefaultSell,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$ProductUomsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductUomsTableTable,
          ProductUomRow,
          $$ProductUomsTableTableFilterComposer,
          $$ProductUomsTableTableOrderingComposer,
          $$ProductUomsTableTableAnnotationComposer,
          $$ProductUomsTableTableCreateCompanionBuilder,
          $$ProductUomsTableTableUpdateCompanionBuilder,
          (
            ProductUomRow,
            BaseReferences<
              _$AppDatabase,
              $ProductUomsTableTable,
              ProductUomRow
            >,
          ),
          ProductUomRow,
          PrefetchHooks Function()
        > {
  $$ProductUomsTableTableTableManager(
    _$AppDatabase db,
    $ProductUomsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductUomsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductUomsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductUomsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> uomCode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> multiplierToBase = const Value.absent(),
                Value<int?> sellPriceMinor = const Value.absent(),
                Value<bool> isDefaultReceive = const Value.absent(),
                Value<bool> isDefaultSell = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductUomsTableCompanion(
                id: id,
                orgId: orgId,
                productId: productId,
                uomCode: uomCode,
                name: name,
                multiplierToBase: multiplierToBase,
                sellPriceMinor: sellPriceMinor,
                isDefaultReceive: isDefaultReceive,
                isDefaultSell: isDefaultSell,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String productId,
                required String uomCode,
                required String name,
                required int multiplierToBase,
                Value<int?> sellPriceMinor = const Value.absent(),
                Value<bool> isDefaultReceive = const Value.absent(),
                Value<bool> isDefaultSell = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductUomsTableCompanion.insert(
                id: id,
                orgId: orgId,
                productId: productId,
                uomCode: uomCode,
                name: name,
                multiplierToBase: multiplierToBase,
                sellPriceMinor: sellPriceMinor,
                isDefaultReceive: isDefaultReceive,
                isDefaultSell: isDefaultSell,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductUomsTableTable, ProductUomRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ProductUomsTableTable,
                    ProductUomRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProductUomsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductUomsTableTable,
      ProductUomRow,
      $$ProductUomsTableTableFilterComposer,
      $$ProductUomsTableTableOrderingComposer,
      $$ProductUomsTableTableAnnotationComposer,
      $$ProductUomsTableTableCreateCompanionBuilder,
      $$ProductUomsTableTableUpdateCompanionBuilder,
      (
        ProductUomRow,
        BaseReferences<_$AppDatabase, $ProductUomsTableTable, ProductUomRow>,
      ),
      ProductUomRow,
      PrefetchHooks Function()
    >;
typedef $$ProductBarcodesTableTableCreateCompanionBuilder =
    ProductBarcodesTableCompanion Function({
      required String id,
      required String orgId,
      required String productId,
      required String productUomId,
      required String barcode,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$ProductBarcodesTableTableUpdateCompanionBuilder =
    ProductBarcodesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> productId,
      Value<String> productUomId,
      Value<String> barcode,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$ProductBarcodesTableTableFilterComposer
    extends Composer<_$AppDatabase, $ProductBarcodesTableTable> {
  $$ProductBarcodesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productUomId => $composableBuilder(
    column: $table.productUomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProductBarcodesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductBarcodesTableTable> {
  $$ProductBarcodesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productUomId => $composableBuilder(
    column: $table.productUomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductBarcodesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductBarcodesTableTable> {
  $$ProductBarcodesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get productUomId => $composableBuilder(
    column: $table.productUomId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$ProductBarcodesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductBarcodesTableTable,
          ProductBarcodeRow,
          $$ProductBarcodesTableTableFilterComposer,
          $$ProductBarcodesTableTableOrderingComposer,
          $$ProductBarcodesTableTableAnnotationComposer,
          $$ProductBarcodesTableTableCreateCompanionBuilder,
          $$ProductBarcodesTableTableUpdateCompanionBuilder,
          (
            ProductBarcodeRow,
            BaseReferences<
              _$AppDatabase,
              $ProductBarcodesTableTable,
              ProductBarcodeRow
            >,
          ),
          ProductBarcodeRow,
          PrefetchHooks Function()
        > {
  $$ProductBarcodesTableTableTableManager(
    _$AppDatabase db,
    $ProductBarcodesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductBarcodesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductBarcodesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProductBarcodesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> productUomId = const Value.absent(),
                Value<String> barcode = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductBarcodesTableCompanion(
                id: id,
                orgId: orgId,
                productId: productId,
                productUomId: productUomId,
                barcode: barcode,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String productId,
                required String productUomId,
                required String barcode,
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductBarcodesTableCompanion.insert(
                id: id,
                orgId: orgId,
                productId: productId,
                productUomId: productUomId,
                barcode: barcode,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductBarcodesTableTable, ProductBarcodeRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ProductBarcodesTableTable,
                    ProductBarcodeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProductBarcodesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductBarcodesTableTable,
      ProductBarcodeRow,
      $$ProductBarcodesTableTableFilterComposer,
      $$ProductBarcodesTableTableOrderingComposer,
      $$ProductBarcodesTableTableAnnotationComposer,
      $$ProductBarcodesTableTableCreateCompanionBuilder,
      $$ProductBarcodesTableTableUpdateCompanionBuilder,
      (
        ProductBarcodeRow,
        BaseReferences<
          _$AppDatabase,
          $ProductBarcodesTableTable,
          ProductBarcodeRow
        >,
      ),
      ProductBarcodeRow,
      PrefetchHooks Function()
    >;
typedef $$StockBalancesTableTableCreateCompanionBuilder =
    StockBalancesTableCompanion Function({
      required String orgId,
      required String nodeId,
      required String productId,
      Value<int> onHandBase,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StockBalancesTableTableUpdateCompanionBuilder =
    StockBalancesTableCompanion Function({
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> productId,
      Value<int> onHandBase,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StockBalancesTableTableFilterComposer
    extends Composer<_$AppDatabase, $StockBalancesTableTable> {
  $$StockBalancesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get onHandBase => $composableBuilder(
    column: $table.onHandBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockBalancesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StockBalancesTableTable> {
  $$StockBalancesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get onHandBase => $composableBuilder(
    column: $table.onHandBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockBalancesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockBalancesTableTable> {
  $$StockBalancesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get onHandBase => $composableBuilder(
    column: $table.onHandBase,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StockBalancesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockBalancesTableTable,
          StockBalanceRow,
          $$StockBalancesTableTableFilterComposer,
          $$StockBalancesTableTableOrderingComposer,
          $$StockBalancesTableTableAnnotationComposer,
          $$StockBalancesTableTableCreateCompanionBuilder,
          $$StockBalancesTableTableUpdateCompanionBuilder,
          (
            StockBalanceRow,
            BaseReferences<
              _$AppDatabase,
              $StockBalancesTableTable,
              StockBalanceRow
            >,
          ),
          StockBalanceRow,
          PrefetchHooks Function()
        > {
  $$StockBalancesTableTableTableManager(
    _$AppDatabase db,
    $StockBalancesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockBalancesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockBalancesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StockBalancesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> onHandBase = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockBalancesTableCompanion(
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                onHandBase: onHandBase,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orgId,
                required String nodeId,
                required String productId,
                Value<int> onHandBase = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockBalancesTableCompanion.insert(
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                onHandBase: onHandBase,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockBalancesTableTable, StockBalanceRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StockBalancesTableTable,
                    StockBalanceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockBalancesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockBalancesTableTable,
      StockBalanceRow,
      $$StockBalancesTableTableFilterComposer,
      $$StockBalancesTableTableOrderingComposer,
      $$StockBalancesTableTableAnnotationComposer,
      $$StockBalancesTableTableCreateCompanionBuilder,
      $$StockBalancesTableTableUpdateCompanionBuilder,
      (
        StockBalanceRow,
        BaseReferences<
          _$AppDatabase,
          $StockBalancesTableTable,
          StockBalanceRow
        >,
      ),
      StockBalanceRow,
      PrefetchHooks Function()
    >;
typedef $$StockValuationsTableTableCreateCompanionBuilder =
    StockValuationsTableCompanion Function({
      required String orgId,
      required String nodeId,
      required String productId,
      Value<int> avgUnitCostMinor,
      Value<int> totalValueMinor,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StockValuationsTableTableUpdateCompanionBuilder =
    StockValuationsTableCompanion Function({
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> productId,
      Value<int> avgUnitCostMinor,
      Value<int> totalValueMinor,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StockValuationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $StockValuationsTableTable> {
  $$StockValuationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get avgUnitCostMinor => $composableBuilder(
    column: $table.avgUnitCostMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalValueMinor => $composableBuilder(
    column: $table.totalValueMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockValuationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StockValuationsTableTable> {
  $$StockValuationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get avgUnitCostMinor => $composableBuilder(
    column: $table.avgUnitCostMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalValueMinor => $composableBuilder(
    column: $table.totalValueMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockValuationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockValuationsTableTable> {
  $$StockValuationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get avgUnitCostMinor => $composableBuilder(
    column: $table.avgUnitCostMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalValueMinor => $composableBuilder(
    column: $table.totalValueMinor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StockValuationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockValuationsTableTable,
          StockValuationRow,
          $$StockValuationsTableTableFilterComposer,
          $$StockValuationsTableTableOrderingComposer,
          $$StockValuationsTableTableAnnotationComposer,
          $$StockValuationsTableTableCreateCompanionBuilder,
          $$StockValuationsTableTableUpdateCompanionBuilder,
          (
            StockValuationRow,
            BaseReferences<
              _$AppDatabase,
              $StockValuationsTableTable,
              StockValuationRow
            >,
          ),
          StockValuationRow,
          PrefetchHooks Function()
        > {
  $$StockValuationsTableTableTableManager(
    _$AppDatabase db,
    $StockValuationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockValuationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockValuationsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StockValuationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> avgUnitCostMinor = const Value.absent(),
                Value<int> totalValueMinor = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockValuationsTableCompanion(
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                avgUnitCostMinor: avgUnitCostMinor,
                totalValueMinor: totalValueMinor,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orgId,
                required String nodeId,
                required String productId,
                Value<int> avgUnitCostMinor = const Value.absent(),
                Value<int> totalValueMinor = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockValuationsTableCompanion.insert(
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                avgUnitCostMinor: avgUnitCostMinor,
                totalValueMinor: totalValueMinor,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockValuationsTableTable, StockValuationRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $StockValuationsTableTable,
                    StockValuationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockValuationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockValuationsTableTable,
      StockValuationRow,
      $$StockValuationsTableTableFilterComposer,
      $$StockValuationsTableTableOrderingComposer,
      $$StockValuationsTableTableAnnotationComposer,
      $$StockValuationsTableTableCreateCompanionBuilder,
      $$StockValuationsTableTableUpdateCompanionBuilder,
      (
        StockValuationRow,
        BaseReferences<
          _$AppDatabase,
          $StockValuationsTableTable,
          StockValuationRow
        >,
      ),
      StockValuationRow,
      PrefetchHooks Function()
    >;
typedef $$StockDiscrepanciesTableTableCreateCompanionBuilder =
    StockDiscrepanciesTableCompanion Function({
      required String id,
      required String orgId,
      required String nodeId,
      required String productId,
      required String discrepancyType,
      required int expectedBase,
      required int actualBase,
      required int varianceBase,
      Value<String?> referenceType,
      Value<String?> referenceId,
      Value<String> status,
      Value<String?> resolutionNote,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StockDiscrepanciesTableTableUpdateCompanionBuilder =
    StockDiscrepanciesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> productId,
      Value<String> discrepancyType,
      Value<int> expectedBase,
      Value<int> actualBase,
      Value<int> varianceBase,
      Value<String?> referenceType,
      Value<String?> referenceId,
      Value<String> status,
      Value<String?> resolutionNote,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StockDiscrepanciesTableTableFilterComposer
    extends Composer<_$AppDatabase, $StockDiscrepanciesTableTable> {
  $$StockDiscrepanciesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get discrepancyType => $composableBuilder(
    column: $table.discrepancyType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedBase => $composableBuilder(
    column: $table.expectedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualBase => $composableBuilder(
    column: $table.actualBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get varianceBase => $composableBuilder(
    column: $table.varianceBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referenceType => $composableBuilder(
    column: $table.referenceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referenceId => $composableBuilder(
    column: $table.referenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolutionNote => $composableBuilder(
    column: $table.resolutionNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockDiscrepanciesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StockDiscrepanciesTableTable> {
  $$StockDiscrepanciesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get discrepancyType => $composableBuilder(
    column: $table.discrepancyType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedBase => $composableBuilder(
    column: $table.expectedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualBase => $composableBuilder(
    column: $table.actualBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get varianceBase => $composableBuilder(
    column: $table.varianceBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referenceType => $composableBuilder(
    column: $table.referenceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referenceId => $composableBuilder(
    column: $table.referenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolutionNote => $composableBuilder(
    column: $table.resolutionNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockDiscrepanciesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockDiscrepanciesTableTable> {
  $$StockDiscrepanciesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get discrepancyType => $composableBuilder(
    column: $table.discrepancyType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedBase => $composableBuilder(
    column: $table.expectedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actualBase => $composableBuilder(
    column: $table.actualBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get varianceBase => $composableBuilder(
    column: $table.varianceBase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get referenceType => $composableBuilder(
    column: $table.referenceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get referenceId => $composableBuilder(
    column: $table.referenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get resolutionNote => $composableBuilder(
    column: $table.resolutionNote,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StockDiscrepanciesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockDiscrepanciesTableTable,
          StockDiscrepancyRow,
          $$StockDiscrepanciesTableTableFilterComposer,
          $$StockDiscrepanciesTableTableOrderingComposer,
          $$StockDiscrepanciesTableTableAnnotationComposer,
          $$StockDiscrepanciesTableTableCreateCompanionBuilder,
          $$StockDiscrepanciesTableTableUpdateCompanionBuilder,
          (
            StockDiscrepancyRow,
            BaseReferences<
              _$AppDatabase,
              $StockDiscrepanciesTableTable,
              StockDiscrepancyRow
            >,
          ),
          StockDiscrepancyRow,
          PrefetchHooks Function()
        > {
  $$StockDiscrepanciesTableTableTableManager(
    _$AppDatabase db,
    $StockDiscrepanciesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockDiscrepanciesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StockDiscrepanciesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StockDiscrepanciesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> discrepancyType = const Value.absent(),
                Value<int> expectedBase = const Value.absent(),
                Value<int> actualBase = const Value.absent(),
                Value<int> varianceBase = const Value.absent(),
                Value<String?> referenceType = const Value.absent(),
                Value<String?> referenceId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> resolutionNote = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockDiscrepanciesTableCompanion(
                id: id,
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                discrepancyType: discrepancyType,
                expectedBase: expectedBase,
                actualBase: actualBase,
                varianceBase: varianceBase,
                referenceType: referenceType,
                referenceId: referenceId,
                status: status,
                resolutionNote: resolutionNote,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String nodeId,
                required String productId,
                required String discrepancyType,
                required int expectedBase,
                required int actualBase,
                required int varianceBase,
                Value<String?> referenceType = const Value.absent(),
                Value<String?> referenceId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> resolutionNote = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockDiscrepanciesTableCompanion.insert(
                id: id,
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                discrepancyType: discrepancyType,
                expectedBase: expectedBase,
                actualBase: actualBase,
                varianceBase: varianceBase,
                referenceType: referenceType,
                referenceId: referenceId,
                status: status,
                resolutionNote: resolutionNote,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StockDiscrepanciesTableTable,
                    StockDiscrepancyRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StockDiscrepanciesTableTable,
                    StockDiscrepancyRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockDiscrepanciesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockDiscrepanciesTableTable,
      StockDiscrepancyRow,
      $$StockDiscrepanciesTableTableFilterComposer,
      $$StockDiscrepanciesTableTableOrderingComposer,
      $$StockDiscrepanciesTableTableAnnotationComposer,
      $$StockDiscrepanciesTableTableCreateCompanionBuilder,
      $$StockDiscrepanciesTableTableUpdateCompanionBuilder,
      (
        StockDiscrepancyRow,
        BaseReferences<
          _$AppDatabase,
          $StockDiscrepanciesTableTable,
          StockDiscrepancyRow
        >,
      ),
      StockDiscrepancyRow,
      PrefetchHooks Function()
    >;
typedef $$StockTransfersTableTableCreateCompanionBuilder =
    StockTransfersTableCompanion Function({
      required String id,
      required String orgId,
      required String transferNo,
      required String fromNodeId,
      required String toNodeId,
      required String status,
      Value<String?> notes,
      Value<DateTime?> dispatchedAt,
      Value<DateTime?> receivedAt,
      Value<int> syncSeq,
      Value<String?> pendingOutboxKey,
      Value<int> rowid,
    });
typedef $$StockTransfersTableTableUpdateCompanionBuilder =
    StockTransfersTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> transferNo,
      Value<String> fromNodeId,
      Value<String> toNodeId,
      Value<String> status,
      Value<String?> notes,
      Value<DateTime?> dispatchedAt,
      Value<DateTime?> receivedAt,
      Value<int> syncSeq,
      Value<String?> pendingOutboxKey,
      Value<int> rowid,
    });

class $$StockTransfersTableTableFilterComposer
    extends Composer<_$AppDatabase, $StockTransfersTableTable> {
  $$StockTransfersTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferNo => $composableBuilder(
    column: $table.transferNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromNodeId => $composableBuilder(
    column: $table.fromNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toNodeId => $composableBuilder(
    column: $table.toNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dispatchedAt => $composableBuilder(
    column: $table.dispatchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pendingOutboxKey => $composableBuilder(
    column: $table.pendingOutboxKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockTransfersTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StockTransfersTableTable> {
  $$StockTransfersTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferNo => $composableBuilder(
    column: $table.transferNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromNodeId => $composableBuilder(
    column: $table.fromNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toNodeId => $composableBuilder(
    column: $table.toNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dispatchedAt => $composableBuilder(
    column: $table.dispatchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pendingOutboxKey => $composableBuilder(
    column: $table.pendingOutboxKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockTransfersTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockTransfersTableTable> {
  $$StockTransfersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get transferNo => $composableBuilder(
    column: $table.transferNo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fromNodeId => $composableBuilder(
    column: $table.fromNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toNodeId =>
      $composableBuilder(column: $table.toNodeId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get dispatchedAt => $composableBuilder(
    column: $table.dispatchedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);

  GeneratedColumn<String> get pendingOutboxKey => $composableBuilder(
    column: $table.pendingOutboxKey,
    builder: (column) => column,
  );
}

class $$StockTransfersTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockTransfersTableTable,
          StockTransferRow,
          $$StockTransfersTableTableFilterComposer,
          $$StockTransfersTableTableOrderingComposer,
          $$StockTransfersTableTableAnnotationComposer,
          $$StockTransfersTableTableCreateCompanionBuilder,
          $$StockTransfersTableTableUpdateCompanionBuilder,
          (
            StockTransferRow,
            BaseReferences<
              _$AppDatabase,
              $StockTransfersTableTable,
              StockTransferRow
            >,
          ),
          StockTransferRow,
          PrefetchHooks Function()
        > {
  $$StockTransfersTableTableTableManager(
    _$AppDatabase db,
    $StockTransfersTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockTransfersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockTransfersTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StockTransfersTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> transferNo = const Value.absent(),
                Value<String> fromNodeId = const Value.absent(),
                Value<String> toNodeId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime?> dispatchedAt = const Value.absent(),
                Value<DateTime?> receivedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<String?> pendingOutboxKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockTransfersTableCompanion(
                id: id,
                orgId: orgId,
                transferNo: transferNo,
                fromNodeId: fromNodeId,
                toNodeId: toNodeId,
                status: status,
                notes: notes,
                dispatchedAt: dispatchedAt,
                receivedAt: receivedAt,
                syncSeq: syncSeq,
                pendingOutboxKey: pendingOutboxKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String transferNo,
                required String fromNodeId,
                required String toNodeId,
                required String status,
                Value<String?> notes = const Value.absent(),
                Value<DateTime?> dispatchedAt = const Value.absent(),
                Value<DateTime?> receivedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<String?> pendingOutboxKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockTransfersTableCompanion.insert(
                id: id,
                orgId: orgId,
                transferNo: transferNo,
                fromNodeId: fromNodeId,
                toNodeId: toNodeId,
                status: status,
                notes: notes,
                dispatchedAt: dispatchedAt,
                receivedAt: receivedAt,
                syncSeq: syncSeq,
                pendingOutboxKey: pendingOutboxKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockTransfersTableTable, StockTransferRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $StockTransfersTableTable,
                    StockTransferRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockTransfersTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockTransfersTableTable,
      StockTransferRow,
      $$StockTransfersTableTableFilterComposer,
      $$StockTransfersTableTableOrderingComposer,
      $$StockTransfersTableTableAnnotationComposer,
      $$StockTransfersTableTableCreateCompanionBuilder,
      $$StockTransfersTableTableUpdateCompanionBuilder,
      (
        StockTransferRow,
        BaseReferences<
          _$AppDatabase,
          $StockTransfersTableTable,
          StockTransferRow
        >,
      ),
      StockTransferRow,
      PrefetchHooks Function()
    >;
typedef $$StockTransferLinesTableTableCreateCompanionBuilder =
    StockTransferLinesTableCompanion Function({
      required String id,
      required String orgId,
      required String transferId,
      required String productId,
      Value<String?> inputUomId,
      Value<int> requestedBase,
      Value<int> dispatchedBase,
      Value<int> receivedBase,
      Value<int> damagedBase,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StockTransferLinesTableTableUpdateCompanionBuilder =
    StockTransferLinesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> transferId,
      Value<String> productId,
      Value<String?> inputUomId,
      Value<int> requestedBase,
      Value<int> dispatchedBase,
      Value<int> receivedBase,
      Value<int> damagedBase,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StockTransferLinesTableTableFilterComposer
    extends Composer<_$AppDatabase, $StockTransferLinesTableTable> {
  $$StockTransferLinesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inputUomId => $composableBuilder(
    column: $table.inputUomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requestedBase => $composableBuilder(
    column: $table.requestedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dispatchedBase => $composableBuilder(
    column: $table.dispatchedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedBase => $composableBuilder(
    column: $table.receivedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get damagedBase => $composableBuilder(
    column: $table.damagedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockTransferLinesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StockTransferLinesTableTable> {
  $$StockTransferLinesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inputUomId => $composableBuilder(
    column: $table.inputUomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requestedBase => $composableBuilder(
    column: $table.requestedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dispatchedBase => $composableBuilder(
    column: $table.dispatchedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedBase => $composableBuilder(
    column: $table.receivedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get damagedBase => $composableBuilder(
    column: $table.damagedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockTransferLinesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockTransferLinesTableTable> {
  $$StockTransferLinesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get inputUomId => $composableBuilder(
    column: $table.inputUomId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get requestedBase => $composableBuilder(
    column: $table.requestedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dispatchedBase => $composableBuilder(
    column: $table.dispatchedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedBase => $composableBuilder(
    column: $table.receivedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get damagedBase => $composableBuilder(
    column: $table.damagedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StockTransferLinesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockTransferLinesTableTable,
          StockTransferLineRow,
          $$StockTransferLinesTableTableFilterComposer,
          $$StockTransferLinesTableTableOrderingComposer,
          $$StockTransferLinesTableTableAnnotationComposer,
          $$StockTransferLinesTableTableCreateCompanionBuilder,
          $$StockTransferLinesTableTableUpdateCompanionBuilder,
          (
            StockTransferLineRow,
            BaseReferences<
              _$AppDatabase,
              $StockTransferLinesTableTable,
              StockTransferLineRow
            >,
          ),
          StockTransferLineRow,
          PrefetchHooks Function()
        > {
  $$StockTransferLinesTableTableTableManager(
    _$AppDatabase db,
    $StockTransferLinesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockTransferLinesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StockTransferLinesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StockTransferLinesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> transferId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> inputUomId = const Value.absent(),
                Value<int> requestedBase = const Value.absent(),
                Value<int> dispatchedBase = const Value.absent(),
                Value<int> receivedBase = const Value.absent(),
                Value<int> damagedBase = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockTransferLinesTableCompanion(
                id: id,
                orgId: orgId,
                transferId: transferId,
                productId: productId,
                inputUomId: inputUomId,
                requestedBase: requestedBase,
                dispatchedBase: dispatchedBase,
                receivedBase: receivedBase,
                damagedBase: damagedBase,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String transferId,
                required String productId,
                Value<String?> inputUomId = const Value.absent(),
                Value<int> requestedBase = const Value.absent(),
                Value<int> dispatchedBase = const Value.absent(),
                Value<int> receivedBase = const Value.absent(),
                Value<int> damagedBase = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockTransferLinesTableCompanion.insert(
                id: id,
                orgId: orgId,
                transferId: transferId,
                productId: productId,
                inputUomId: inputUomId,
                requestedBase: requestedBase,
                dispatchedBase: dispatchedBase,
                receivedBase: receivedBase,
                damagedBase: damagedBase,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StockTransferLinesTableTable,
                    StockTransferLineRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StockTransferLinesTableTable,
                    StockTransferLineRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockTransferLinesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockTransferLinesTableTable,
      StockTransferLineRow,
      $$StockTransferLinesTableTableFilterComposer,
      $$StockTransferLinesTableTableOrderingComposer,
      $$StockTransferLinesTableTableAnnotationComposer,
      $$StockTransferLinesTableTableCreateCompanionBuilder,
      $$StockTransferLinesTableTableUpdateCompanionBuilder,
      (
        StockTransferLineRow,
        BaseReferences<
          _$AppDatabase,
          $StockTransferLinesTableTable,
          StockTransferLineRow
        >,
      ),
      StockTransferLineRow,
      PrefetchHooks Function()
    >;
typedef $$LocalPosSalesTableTableCreateCompanionBuilder =
    LocalPosSalesTableCompanion Function({
      required String id,
      required String orgId,
      required String posTerminalId,
      required String locationNodeId,
      required String stockNodeId,
      required String receiptNo,
      required int totalMinor,
      Value<String> status,
      required String idempotencyKey,
      required DateTime soldAt,
      Value<String?> shiftId,
      Value<int> subtotalMinor,
      Value<int> discountMinor,
      Value<int> taxMinor,
      Value<bool> taxInclusive,
      Value<int> tenderedMinor,
      Value<int> changeMinor,
      Value<String?> customerName,
      Value<String?> notes,
      Value<String> paymentsJson,
      Value<int> rowid,
    });
typedef $$LocalPosSalesTableTableUpdateCompanionBuilder =
    LocalPosSalesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> posTerminalId,
      Value<String> locationNodeId,
      Value<String> stockNodeId,
      Value<String> receiptNo,
      Value<int> totalMinor,
      Value<String> status,
      Value<String> idempotencyKey,
      Value<DateTime> soldAt,
      Value<String?> shiftId,
      Value<int> subtotalMinor,
      Value<int> discountMinor,
      Value<int> taxMinor,
      Value<bool> taxInclusive,
      Value<int> tenderedMinor,
      Value<int> changeMinor,
      Value<String?> customerName,
      Value<String?> notes,
      Value<String> paymentsJson,
      Value<int> rowid,
    });

class $$LocalPosSalesTableTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPosSalesTableTable> {
  $$LocalPosSalesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posTerminalId => $composableBuilder(
    column: $table.posTerminalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationNodeId => $composableBuilder(
    column: $table.locationNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockNodeId => $composableBuilder(
    column: $table.stockNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptNo => $composableBuilder(
    column: $table.receiptNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get soldAt => $composableBuilder(
    column: $table.soldAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shiftId => $composableBuilder(
    column: $table.shiftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxMinor => $composableBuilder(
    column: $table.taxMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get taxInclusive => $composableBuilder(
    column: $table.taxInclusive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tenderedMinor => $composableBuilder(
    column: $table.tenderedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get changeMinor => $composableBuilder(
    column: $table.changeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentsJson => $composableBuilder(
    column: $table.paymentsJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPosSalesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPosSalesTableTable> {
  $$LocalPosSalesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posTerminalId => $composableBuilder(
    column: $table.posTerminalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationNodeId => $composableBuilder(
    column: $table.locationNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockNodeId => $composableBuilder(
    column: $table.stockNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptNo => $composableBuilder(
    column: $table.receiptNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get soldAt => $composableBuilder(
    column: $table.soldAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shiftId => $composableBuilder(
    column: $table.shiftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxMinor => $composableBuilder(
    column: $table.taxMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get taxInclusive => $composableBuilder(
    column: $table.taxInclusive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tenderedMinor => $composableBuilder(
    column: $table.tenderedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get changeMinor => $composableBuilder(
    column: $table.changeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentsJson => $composableBuilder(
    column: $table.paymentsJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPosSalesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPosSalesTableTable> {
  $$LocalPosSalesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get posTerminalId => $composableBuilder(
    column: $table.posTerminalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get locationNodeId => $composableBuilder(
    column: $table.locationNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stockNodeId => $composableBuilder(
    column: $table.stockNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptNo =>
      $composableBuilder(column: $table.receiptNo, builder: (column) => column);

  GeneratedColumn<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get soldAt =>
      $composableBuilder(column: $table.soldAt, builder: (column) => column);

  GeneratedColumn<String> get shiftId =>
      $composableBuilder(column: $table.shiftId, builder: (column) => column);

  GeneratedColumn<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxMinor =>
      $composableBuilder(column: $table.taxMinor, builder: (column) => column);

  GeneratedColumn<bool> get taxInclusive => $composableBuilder(
    column: $table.taxInclusive,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tenderedMinor => $composableBuilder(
    column: $table.tenderedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get changeMinor => $composableBuilder(
    column: $table.changeMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get paymentsJson => $composableBuilder(
    column: $table.paymentsJson,
    builder: (column) => column,
  );
}

class $$LocalPosSalesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPosSalesTableTable,
          LocalPosSaleRow,
          $$LocalPosSalesTableTableFilterComposer,
          $$LocalPosSalesTableTableOrderingComposer,
          $$LocalPosSalesTableTableAnnotationComposer,
          $$LocalPosSalesTableTableCreateCompanionBuilder,
          $$LocalPosSalesTableTableUpdateCompanionBuilder,
          (
            LocalPosSaleRow,
            BaseReferences<
              _$AppDatabase,
              $LocalPosSalesTableTable,
              LocalPosSaleRow
            >,
          ),
          LocalPosSaleRow,
          PrefetchHooks Function()
        > {
  $$LocalPosSalesTableTableTableManager(
    _$AppDatabase db,
    $LocalPosSalesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPosSalesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPosSalesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPosSalesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> posTerminalId = const Value.absent(),
                Value<String> locationNodeId = const Value.absent(),
                Value<String> stockNodeId = const Value.absent(),
                Value<String> receiptNo = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<DateTime> soldAt = const Value.absent(),
                Value<String?> shiftId = const Value.absent(),
                Value<int> subtotalMinor = const Value.absent(),
                Value<int> discountMinor = const Value.absent(),
                Value<int> taxMinor = const Value.absent(),
                Value<bool> taxInclusive = const Value.absent(),
                Value<int> tenderedMinor = const Value.absent(),
                Value<int> changeMinor = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String> paymentsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPosSalesTableCompanion(
                id: id,
                orgId: orgId,
                posTerminalId: posTerminalId,
                locationNodeId: locationNodeId,
                stockNodeId: stockNodeId,
                receiptNo: receiptNo,
                totalMinor: totalMinor,
                status: status,
                idempotencyKey: idempotencyKey,
                soldAt: soldAt,
                shiftId: shiftId,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                taxInclusive: taxInclusive,
                tenderedMinor: tenderedMinor,
                changeMinor: changeMinor,
                customerName: customerName,
                notes: notes,
                paymentsJson: paymentsJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String posTerminalId,
                required String locationNodeId,
                required String stockNodeId,
                required String receiptNo,
                required int totalMinor,
                Value<String> status = const Value.absent(),
                required String idempotencyKey,
                required DateTime soldAt,
                Value<String?> shiftId = const Value.absent(),
                Value<int> subtotalMinor = const Value.absent(),
                Value<int> discountMinor = const Value.absent(),
                Value<int> taxMinor = const Value.absent(),
                Value<bool> taxInclusive = const Value.absent(),
                Value<int> tenderedMinor = const Value.absent(),
                Value<int> changeMinor = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String> paymentsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPosSalesTableCompanion.insert(
                id: id,
                orgId: orgId,
                posTerminalId: posTerminalId,
                locationNodeId: locationNodeId,
                stockNodeId: stockNodeId,
                receiptNo: receiptNo,
                totalMinor: totalMinor,
                status: status,
                idempotencyKey: idempotencyKey,
                soldAt: soldAt,
                shiftId: shiftId,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                taxInclusive: taxInclusive,
                tenderedMinor: tenderedMinor,
                changeMinor: changeMinor,
                customerName: customerName,
                notes: notes,
                paymentsJson: paymentsJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPosSalesTableTable, LocalPosSaleRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalPosSalesTableTable,
                    LocalPosSaleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPosSalesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPosSalesTableTable,
      LocalPosSaleRow,
      $$LocalPosSalesTableTableFilterComposer,
      $$LocalPosSalesTableTableOrderingComposer,
      $$LocalPosSalesTableTableAnnotationComposer,
      $$LocalPosSalesTableTableCreateCompanionBuilder,
      $$LocalPosSalesTableTableUpdateCompanionBuilder,
      (
        LocalPosSaleRow,
        BaseReferences<
          _$AppDatabase,
          $LocalPosSalesTableTable,
          LocalPosSaleRow
        >,
      ),
      LocalPosSaleRow,
      PrefetchHooks Function()
    >;
typedef $$LocalPosSaleLinesTableTableCreateCompanionBuilder =
    LocalPosSaleLinesTableCompanion Function({
      Value<int> id,
      required String saleId,
      required String productId,
      Value<String?> productUomId,
      required int inputQty,
      required int qtyBase,
      required int unitPriceMinor,
      required int lineTotalMinor,
      Value<int> discountMinor,
      Value<int> taxMinor,
      Value<int> unitCostMinor,
    });
typedef $$LocalPosSaleLinesTableTableUpdateCompanionBuilder =
    LocalPosSaleLinesTableCompanion Function({
      Value<int> id,
      Value<String> saleId,
      Value<String> productId,
      Value<String?> productUomId,
      Value<int> inputQty,
      Value<int> qtyBase,
      Value<int> unitPriceMinor,
      Value<int> lineTotalMinor,
      Value<int> discountMinor,
      Value<int> taxMinor,
      Value<int> unitCostMinor,
    });

class $$LocalPosSaleLinesTableTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPosSaleLinesTableTable> {
  $$LocalPosSaleLinesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleId => $composableBuilder(
    column: $table.saleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productUomId => $composableBuilder(
    column: $table.productUomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inputQty => $composableBuilder(
    column: $table.inputQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qtyBase => $composableBuilder(
    column: $table.qtyBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineTotalMinor => $composableBuilder(
    column: $table.lineTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxMinor => $composableBuilder(
    column: $table.taxMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPosSaleLinesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPosSaleLinesTableTable> {
  $$LocalPosSaleLinesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleId => $composableBuilder(
    column: $table.saleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productUomId => $composableBuilder(
    column: $table.productUomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inputQty => $composableBuilder(
    column: $table.inputQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qtyBase => $composableBuilder(
    column: $table.qtyBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineTotalMinor => $composableBuilder(
    column: $table.lineTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxMinor => $composableBuilder(
    column: $table.taxMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPosSaleLinesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPosSaleLinesTableTable> {
  $$LocalPosSaleLinesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get saleId =>
      $composableBuilder(column: $table.saleId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get productUomId => $composableBuilder(
    column: $table.productUomId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get inputQty =>
      $composableBuilder(column: $table.inputQty, builder: (column) => column);

  GeneratedColumn<int> get qtyBase =>
      $composableBuilder(column: $table.qtyBase, builder: (column) => column);

  GeneratedColumn<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lineTotalMinor => $composableBuilder(
    column: $table.lineTotalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxMinor =>
      $composableBuilder(column: $table.taxMinor, builder: (column) => column);

  GeneratedColumn<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => column,
  );
}

class $$LocalPosSaleLinesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPosSaleLinesTableTable,
          LocalPosSaleLineRow,
          $$LocalPosSaleLinesTableTableFilterComposer,
          $$LocalPosSaleLinesTableTableOrderingComposer,
          $$LocalPosSaleLinesTableTableAnnotationComposer,
          $$LocalPosSaleLinesTableTableCreateCompanionBuilder,
          $$LocalPosSaleLinesTableTableUpdateCompanionBuilder,
          (
            LocalPosSaleLineRow,
            BaseReferences<
              _$AppDatabase,
              $LocalPosSaleLinesTableTable,
              LocalPosSaleLineRow
            >,
          ),
          LocalPosSaleLineRow,
          PrefetchHooks Function()
        > {
  $$LocalPosSaleLinesTableTableTableManager(
    _$AppDatabase db,
    $LocalPosSaleLinesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPosSaleLinesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalPosSaleLinesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalPosSaleLinesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> saleId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> productUomId = const Value.absent(),
                Value<int> inputQty = const Value.absent(),
                Value<int> qtyBase = const Value.absent(),
                Value<int> unitPriceMinor = const Value.absent(),
                Value<int> lineTotalMinor = const Value.absent(),
                Value<int> discountMinor = const Value.absent(),
                Value<int> taxMinor = const Value.absent(),
                Value<int> unitCostMinor = const Value.absent(),
              }) => LocalPosSaleLinesTableCompanion(
                id: id,
                saleId: saleId,
                productId: productId,
                productUomId: productUomId,
                inputQty: inputQty,
                qtyBase: qtyBase,
                unitPriceMinor: unitPriceMinor,
                lineTotalMinor: lineTotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                unitCostMinor: unitCostMinor,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String saleId,
                required String productId,
                Value<String?> productUomId = const Value.absent(),
                required int inputQty,
                required int qtyBase,
                required int unitPriceMinor,
                required int lineTotalMinor,
                Value<int> discountMinor = const Value.absent(),
                Value<int> taxMinor = const Value.absent(),
                Value<int> unitCostMinor = const Value.absent(),
              }) => LocalPosSaleLinesTableCompanion.insert(
                id: id,
                saleId: saleId,
                productId: productId,
                productUomId: productUomId,
                inputQty: inputQty,
                qtyBase: qtyBase,
                unitPriceMinor: unitPriceMinor,
                lineTotalMinor: lineTotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                unitCostMinor: unitCostMinor,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LocalPosSaleLinesTableTable,
                    LocalPosSaleLineRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalPosSaleLinesTableTable,
                    LocalPosSaleLineRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPosSaleLinesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPosSaleLinesTableTable,
      LocalPosSaleLineRow,
      $$LocalPosSaleLinesTableTableFilterComposer,
      $$LocalPosSaleLinesTableTableOrderingComposer,
      $$LocalPosSaleLinesTableTableAnnotationComposer,
      $$LocalPosSaleLinesTableTableCreateCompanionBuilder,
      $$LocalPosSaleLinesTableTableUpdateCompanionBuilder,
      (
        LocalPosSaleLineRow,
        BaseReferences<
          _$AppDatabase,
          $LocalPosSaleLinesTableTable,
          LocalPosSaleLineRow
        >,
      ),
      LocalPosSaleLineRow,
      PrefetchHooks Function()
    >;
typedef $$LocalHeldCartsTableTableCreateCompanionBuilder =
    LocalHeldCartsTableCompanion Function({
      required String id,
      required String orgId,
      required String posTerminalId,
      required String label,
      Value<int> itemCount,
      Value<int> totalMinor,
      required String payloadJson,
      required DateTime savedAt,
      Value<int> rowid,
    });
typedef $$LocalHeldCartsTableTableUpdateCompanionBuilder =
    LocalHeldCartsTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> posTerminalId,
      Value<String> label,
      Value<int> itemCount,
      Value<int> totalMinor,
      Value<String> payloadJson,
      Value<DateTime> savedAt,
      Value<int> rowid,
    });

class $$LocalHeldCartsTableTableFilterComposer
    extends Composer<_$AppDatabase, $LocalHeldCartsTableTable> {
  $$LocalHeldCartsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posTerminalId => $composableBuilder(
    column: $table.posTerminalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itemCount => $composableBuilder(
    column: $table.itemCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalHeldCartsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalHeldCartsTableTable> {
  $$LocalHeldCartsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posTerminalId => $composableBuilder(
    column: $table.posTerminalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itemCount => $composableBuilder(
    column: $table.itemCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalHeldCartsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalHeldCartsTableTable> {
  $$LocalHeldCartsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get posTerminalId => $composableBuilder(
    column: $table.posTerminalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get itemCount =>
      $composableBuilder(column: $table.itemCount, builder: (column) => column);

  GeneratedColumn<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);
}

class $$LocalHeldCartsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalHeldCartsTableTable,
          LocalHeldCartRow,
          $$LocalHeldCartsTableTableFilterComposer,
          $$LocalHeldCartsTableTableOrderingComposer,
          $$LocalHeldCartsTableTableAnnotationComposer,
          $$LocalHeldCartsTableTableCreateCompanionBuilder,
          $$LocalHeldCartsTableTableUpdateCompanionBuilder,
          (
            LocalHeldCartRow,
            BaseReferences<
              _$AppDatabase,
              $LocalHeldCartsTableTable,
              LocalHeldCartRow
            >,
          ),
          LocalHeldCartRow,
          PrefetchHooks Function()
        > {
  $$LocalHeldCartsTableTableTableManager(
    _$AppDatabase db,
    $LocalHeldCartsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalHeldCartsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalHeldCartsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalHeldCartsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> posTerminalId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> itemCount = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalHeldCartsTableCompanion(
                id: id,
                orgId: orgId,
                posTerminalId: posTerminalId,
                label: label,
                itemCount: itemCount,
                totalMinor: totalMinor,
                payloadJson: payloadJson,
                savedAt: savedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String posTerminalId,
                required String label,
                Value<int> itemCount = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                required String payloadJson,
                required DateTime savedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalHeldCartsTableCompanion.insert(
                id: id,
                orgId: orgId,
                posTerminalId: posTerminalId,
                label: label,
                itemCount: itemCount,
                totalMinor: totalMinor,
                payloadJson: payloadJson,
                savedAt: savedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalHeldCartsTableTable, LocalHeldCartRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalHeldCartsTableTable,
                    LocalHeldCartRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalHeldCartsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalHeldCartsTableTable,
      LocalHeldCartRow,
      $$LocalHeldCartsTableTableFilterComposer,
      $$LocalHeldCartsTableTableOrderingComposer,
      $$LocalHeldCartsTableTableAnnotationComposer,
      $$LocalHeldCartsTableTableCreateCompanionBuilder,
      $$LocalHeldCartsTableTableUpdateCompanionBuilder,
      (
        LocalHeldCartRow,
        BaseReferences<
          _$AppDatabase,
          $LocalHeldCartsTableTable,
          LocalHeldCartRow
        >,
      ),
      LocalHeldCartRow,
      PrefetchHooks Function()
    >;
typedef $$NodeReorderPoliciesTableTableCreateCompanionBuilder =
    NodeReorderPoliciesTableCompanion Function({
      required String orgId,
      required String nodeId,
      required String productId,
      Value<int> minStockBase,
      Value<int> reorderQtyBase,
      Value<int> syncSeq,
      Value<DateTime?> updatedAt,
      Value<int> rowid,
    });
typedef $$NodeReorderPoliciesTableTableUpdateCompanionBuilder =
    NodeReorderPoliciesTableCompanion Function({
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> productId,
      Value<int> minStockBase,
      Value<int> reorderQtyBase,
      Value<int> syncSeq,
      Value<DateTime?> updatedAt,
      Value<int> rowid,
    });

class $$NodeReorderPoliciesTableTableFilterComposer
    extends Composer<_$AppDatabase, $NodeReorderPoliciesTableTable> {
  $$NodeReorderPoliciesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minStockBase => $composableBuilder(
    column: $table.minStockBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reorderQtyBase => $composableBuilder(
    column: $table.reorderQtyBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NodeReorderPoliciesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $NodeReorderPoliciesTableTable> {
  $$NodeReorderPoliciesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minStockBase => $composableBuilder(
    column: $table.minStockBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reorderQtyBase => $composableBuilder(
    column: $table.reorderQtyBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NodeReorderPoliciesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $NodeReorderPoliciesTableTable> {
  $$NodeReorderPoliciesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get minStockBase => $composableBuilder(
    column: $table.minStockBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reorderQtyBase => $composableBuilder(
    column: $table.reorderQtyBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$NodeReorderPoliciesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NodeReorderPoliciesTableTable,
          NodeReorderPoliciesTableData,
          $$NodeReorderPoliciesTableTableFilterComposer,
          $$NodeReorderPoliciesTableTableOrderingComposer,
          $$NodeReorderPoliciesTableTableAnnotationComposer,
          $$NodeReorderPoliciesTableTableCreateCompanionBuilder,
          $$NodeReorderPoliciesTableTableUpdateCompanionBuilder,
          (
            NodeReorderPoliciesTableData,
            BaseReferences<
              _$AppDatabase,
              $NodeReorderPoliciesTableTable,
              NodeReorderPoliciesTableData
            >,
          ),
          NodeReorderPoliciesTableData,
          PrefetchHooks Function()
        > {
  $$NodeReorderPoliciesTableTableTableManager(
    _$AppDatabase db,
    $NodeReorderPoliciesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NodeReorderPoliciesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$NodeReorderPoliciesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NodeReorderPoliciesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> minStockBase = const Value.absent(),
                Value<int> reorderQtyBase = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NodeReorderPoliciesTableCompanion(
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                minStockBase: minStockBase,
                reorderQtyBase: reorderQtyBase,
                syncSeq: syncSeq,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orgId,
                required String nodeId,
                required String productId,
                Value<int> minStockBase = const Value.absent(),
                Value<int> reorderQtyBase = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NodeReorderPoliciesTableCompanion.insert(
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                minStockBase: minStockBase,
                reorderQtyBase: reorderQtyBase,
                syncSeq: syncSeq,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $NodeReorderPoliciesTableTable,
                    NodeReorderPoliciesTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $NodeReorderPoliciesTableTable,
                    NodeReorderPoliciesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NodeReorderPoliciesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NodeReorderPoliciesTableTable,
      NodeReorderPoliciesTableData,
      $$NodeReorderPoliciesTableTableFilterComposer,
      $$NodeReorderPoliciesTableTableOrderingComposer,
      $$NodeReorderPoliciesTableTableAnnotationComposer,
      $$NodeReorderPoliciesTableTableCreateCompanionBuilder,
      $$NodeReorderPoliciesTableTableUpdateCompanionBuilder,
      (
        NodeReorderPoliciesTableData,
        BaseReferences<
          _$AppDatabase,
          $NodeReorderPoliciesTableTable,
          NodeReorderPoliciesTableData
        >,
      ),
      NodeReorderPoliciesTableData,
      PrefetchHooks Function()
    >;
typedef $$StocktakeSessionsTableTableCreateCompanionBuilder =
    StocktakeSessionsTableCompanion Function({
      required String id,
      required String orgId,
      required String nodeId,
      required String sessionNo,
      Value<String> status,
      Value<String> notes,
      required DateTime startedAt,
      Value<DateTime?> committedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StocktakeSessionsTableTableUpdateCompanionBuilder =
    StocktakeSessionsTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> sessionNo,
      Value<String> status,
      Value<String> notes,
      Value<DateTime> startedAt,
      Value<DateTime?> committedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StocktakeSessionsTableTableFilterComposer
    extends Composer<_$AppDatabase, $StocktakeSessionsTableTable> {
  $$StocktakeSessionsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionNo => $composableBuilder(
    column: $table.sessionNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get committedAt => $composableBuilder(
    column: $table.committedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StocktakeSessionsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StocktakeSessionsTableTable> {
  $$StocktakeSessionsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionNo => $composableBuilder(
    column: $table.sessionNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get committedAt => $composableBuilder(
    column: $table.committedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StocktakeSessionsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StocktakeSessionsTableTable> {
  $$StocktakeSessionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get sessionNo =>
      $composableBuilder(column: $table.sessionNo, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get committedAt => $composableBuilder(
    column: $table.committedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StocktakeSessionsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StocktakeSessionsTableTable,
          StocktakeSessionsTableData,
          $$StocktakeSessionsTableTableFilterComposer,
          $$StocktakeSessionsTableTableOrderingComposer,
          $$StocktakeSessionsTableTableAnnotationComposer,
          $$StocktakeSessionsTableTableCreateCompanionBuilder,
          $$StocktakeSessionsTableTableUpdateCompanionBuilder,
          (
            StocktakeSessionsTableData,
            BaseReferences<
              _$AppDatabase,
              $StocktakeSessionsTableTable,
              StocktakeSessionsTableData
            >,
          ),
          StocktakeSessionsTableData,
          PrefetchHooks Function()
        > {
  $$StocktakeSessionsTableTableTableManager(
    _$AppDatabase db,
    $StocktakeSessionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StocktakeSessionsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StocktakeSessionsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StocktakeSessionsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> sessionNo = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> committedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StocktakeSessionsTableCompanion(
                id: id,
                orgId: orgId,
                nodeId: nodeId,
                sessionNo: sessionNo,
                status: status,
                notes: notes,
                startedAt: startedAt,
                committedAt: committedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String nodeId,
                required String sessionNo,
                Value<String> status = const Value.absent(),
                Value<String> notes = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> committedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StocktakeSessionsTableCompanion.insert(
                id: id,
                orgId: orgId,
                nodeId: nodeId,
                sessionNo: sessionNo,
                status: status,
                notes: notes,
                startedAt: startedAt,
                committedAt: committedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StocktakeSessionsTableTable,
                    StocktakeSessionsTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StocktakeSessionsTableTable,
                    StocktakeSessionsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StocktakeSessionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StocktakeSessionsTableTable,
      StocktakeSessionsTableData,
      $$StocktakeSessionsTableTableFilterComposer,
      $$StocktakeSessionsTableTableOrderingComposer,
      $$StocktakeSessionsTableTableAnnotationComposer,
      $$StocktakeSessionsTableTableCreateCompanionBuilder,
      $$StocktakeSessionsTableTableUpdateCompanionBuilder,
      (
        StocktakeSessionsTableData,
        BaseReferences<
          _$AppDatabase,
          $StocktakeSessionsTableTable,
          StocktakeSessionsTableData
        >,
      ),
      StocktakeSessionsTableData,
      PrefetchHooks Function()
    >;
typedef $$StocktakeLinesTableTableCreateCompanionBuilder =
    StocktakeLinesTableCompanion Function({
      required String id,
      required String orgId,
      required String sessionId,
      required String productId,
      Value<int> expectedBase,
      Value<int> countedBase,
      Value<int> varianceBase,
      Value<int> unitCostMinor,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$StocktakeLinesTableTableUpdateCompanionBuilder =
    StocktakeLinesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> sessionId,
      Value<String> productId,
      Value<int> expectedBase,
      Value<int> countedBase,
      Value<int> varianceBase,
      Value<int> unitCostMinor,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$StocktakeLinesTableTableFilterComposer
    extends Composer<_$AppDatabase, $StocktakeLinesTableTable> {
  $$StocktakeLinesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedBase => $composableBuilder(
    column: $table.expectedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get countedBase => $composableBuilder(
    column: $table.countedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get varianceBase => $composableBuilder(
    column: $table.varianceBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StocktakeLinesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StocktakeLinesTableTable> {
  $$StocktakeLinesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedBase => $composableBuilder(
    column: $table.expectedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get countedBase => $composableBuilder(
    column: $table.countedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get varianceBase => $composableBuilder(
    column: $table.varianceBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StocktakeLinesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StocktakeLinesTableTable> {
  $$StocktakeLinesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get expectedBase => $composableBuilder(
    column: $table.expectedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get countedBase => $composableBuilder(
    column: $table.countedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get varianceBase => $composableBuilder(
    column: $table.varianceBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$StocktakeLinesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StocktakeLinesTableTable,
          StocktakeLinesTableData,
          $$StocktakeLinesTableTableFilterComposer,
          $$StocktakeLinesTableTableOrderingComposer,
          $$StocktakeLinesTableTableAnnotationComposer,
          $$StocktakeLinesTableTableCreateCompanionBuilder,
          $$StocktakeLinesTableTableUpdateCompanionBuilder,
          (
            StocktakeLinesTableData,
            BaseReferences<
              _$AppDatabase,
              $StocktakeLinesTableTable,
              StocktakeLinesTableData
            >,
          ),
          StocktakeLinesTableData,
          PrefetchHooks Function()
        > {
  $$StocktakeLinesTableTableTableManager(
    _$AppDatabase db,
    $StocktakeLinesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StocktakeLinesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StocktakeLinesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StocktakeLinesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> expectedBase = const Value.absent(),
                Value<int> countedBase = const Value.absent(),
                Value<int> varianceBase = const Value.absent(),
                Value<int> unitCostMinor = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StocktakeLinesTableCompanion(
                id: id,
                orgId: orgId,
                sessionId: sessionId,
                productId: productId,
                expectedBase: expectedBase,
                countedBase: countedBase,
                varianceBase: varianceBase,
                unitCostMinor: unitCostMinor,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String sessionId,
                required String productId,
                Value<int> expectedBase = const Value.absent(),
                Value<int> countedBase = const Value.absent(),
                Value<int> varianceBase = const Value.absent(),
                Value<int> unitCostMinor = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StocktakeLinesTableCompanion.insert(
                id: id,
                orgId: orgId,
                sessionId: sessionId,
                productId: productId,
                expectedBase: expectedBase,
                countedBase: countedBase,
                varianceBase: varianceBase,
                unitCostMinor: unitCostMinor,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StocktakeLinesTableTable,
                    StocktakeLinesTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StocktakeLinesTableTable,
                    StocktakeLinesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StocktakeLinesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StocktakeLinesTableTable,
      StocktakeLinesTableData,
      $$StocktakeLinesTableTableFilterComposer,
      $$StocktakeLinesTableTableOrderingComposer,
      $$StocktakeLinesTableTableAnnotationComposer,
      $$StocktakeLinesTableTableCreateCompanionBuilder,
      $$StocktakeLinesTableTableUpdateCompanionBuilder,
      (
        StocktakeLinesTableData,
        BaseReferences<
          _$AppDatabase,
          $StocktakeLinesTableTable,
          StocktakeLinesTableData
        >,
      ),
      StocktakeLinesTableData,
      PrefetchHooks Function()
    >;
typedef $$SuppliersTableTableCreateCompanionBuilder =
    SuppliersTableCompanion Function({
      required String id,
      required String orgId,
      required String code,
      required String name,
      Value<String> contactName,
      Value<String> email,
      Value<String> phone,
      Value<String> address,
      Value<int> leadTimeDays,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$SuppliersTableTableUpdateCompanionBuilder =
    SuppliersTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> code,
      Value<String> name,
      Value<String> contactName,
      Value<String> email,
      Value<String> phone,
      Value<String> address,
      Value<int> leadTimeDays,
      Value<bool> isActive,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$SuppliersTableTableFilterComposer
    extends Composer<_$AppDatabase, $SuppliersTableTable> {
  $$SuppliersTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contactName => $composableBuilder(
    column: $table.contactName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leadTimeDays => $composableBuilder(
    column: $table.leadTimeDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SuppliersTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SuppliersTableTable> {
  $$SuppliersTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contactName => $composableBuilder(
    column: $table.contactName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leadTimeDays => $composableBuilder(
    column: $table.leadTimeDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SuppliersTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SuppliersTableTable> {
  $$SuppliersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get contactName => $composableBuilder(
    column: $table.contactName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get leadTimeDays => $composableBuilder(
    column: $table.leadTimeDays,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$SuppliersTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SuppliersTableTable,
          SuppliersTableData,
          $$SuppliersTableTableFilterComposer,
          $$SuppliersTableTableOrderingComposer,
          $$SuppliersTableTableAnnotationComposer,
          $$SuppliersTableTableCreateCompanionBuilder,
          $$SuppliersTableTableUpdateCompanionBuilder,
          (
            SuppliersTableData,
            BaseReferences<
              _$AppDatabase,
              $SuppliersTableTable,
              SuppliersTableData
            >,
          ),
          SuppliersTableData,
          PrefetchHooks Function()
        > {
  $$SuppliersTableTableTableManager(
    _$AppDatabase db,
    $SuppliersTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SuppliersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SuppliersTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SuppliersTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> contactName = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> leadTimeDays = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuppliersTableCompanion(
                id: id,
                orgId: orgId,
                code: code,
                name: name,
                contactName: contactName,
                email: email,
                phone: phone,
                address: address,
                leadTimeDays: leadTimeDays,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String code,
                required String name,
                Value<String> contactName = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> leadTimeDays = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuppliersTableCompanion.insert(
                id: id,
                orgId: orgId,
                code: code,
                name: name,
                contactName: contactName,
                email: email,
                phone: phone,
                address: address,
                leadTimeDays: leadTimeDays,
                isActive: isActive,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SuppliersTableTable, SuppliersTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SuppliersTableTable,
                    SuppliersTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SuppliersTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SuppliersTableTable,
      SuppliersTableData,
      $$SuppliersTableTableFilterComposer,
      $$SuppliersTableTableOrderingComposer,
      $$SuppliersTableTableAnnotationComposer,
      $$SuppliersTableTableCreateCompanionBuilder,
      $$SuppliersTableTableUpdateCompanionBuilder,
      (
        SuppliersTableData,
        BaseReferences<_$AppDatabase, $SuppliersTableTable, SuppliersTableData>,
      ),
      SuppliersTableData,
      PrefetchHooks Function()
    >;
typedef $$PurchaseOrdersTableTableCreateCompanionBuilder =
    PurchaseOrdersTableCompanion Function({
      required String id,
      required String orgId,
      required String supplierId,
      required String targetNodeId,
      required String poNo,
      Value<String> status,
      Value<DateTime?> expectedAt,
      Value<int> shippingCostMinor,
      Value<int> otherCostMinor,
      Value<String> notes,
      required DateTime createdAt,
      Value<DateTime?> orderedAt,
      Value<DateTime?> receivedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$PurchaseOrdersTableTableUpdateCompanionBuilder =
    PurchaseOrdersTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> supplierId,
      Value<String> targetNodeId,
      Value<String> poNo,
      Value<String> status,
      Value<DateTime?> expectedAt,
      Value<int> shippingCostMinor,
      Value<int> otherCostMinor,
      Value<String> notes,
      Value<DateTime> createdAt,
      Value<DateTime?> orderedAt,
      Value<DateTime?> receivedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$PurchaseOrdersTableTableFilterComposer
    extends Composer<_$AppDatabase, $PurchaseOrdersTableTable> {
  $$PurchaseOrdersTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supplierId => $composableBuilder(
    column: $table.supplierId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetNodeId => $composableBuilder(
    column: $table.targetNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get poNo => $composableBuilder(
    column: $table.poNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expectedAt => $composableBuilder(
    column: $table.expectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shippingCostMinor => $composableBuilder(
    column: $table.shippingCostMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get otherCostMinor => $composableBuilder(
    column: $table.otherCostMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get orderedAt => $composableBuilder(
    column: $table.orderedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PurchaseOrdersTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PurchaseOrdersTableTable> {
  $$PurchaseOrdersTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supplierId => $composableBuilder(
    column: $table.supplierId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetNodeId => $composableBuilder(
    column: $table.targetNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get poNo => $composableBuilder(
    column: $table.poNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expectedAt => $composableBuilder(
    column: $table.expectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shippingCostMinor => $composableBuilder(
    column: $table.shippingCostMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get otherCostMinor => $composableBuilder(
    column: $table.otherCostMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get orderedAt => $composableBuilder(
    column: $table.orderedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PurchaseOrdersTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PurchaseOrdersTableTable> {
  $$PurchaseOrdersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get supplierId => $composableBuilder(
    column: $table.supplierId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetNodeId => $composableBuilder(
    column: $table.targetNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get poNo =>
      $composableBuilder(column: $table.poNo, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get expectedAt => $composableBuilder(
    column: $table.expectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get shippingCostMinor => $composableBuilder(
    column: $table.shippingCostMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get otherCostMinor => $composableBuilder(
    column: $table.otherCostMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get orderedAt =>
      $composableBuilder(column: $table.orderedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$PurchaseOrdersTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchaseOrdersTableTable,
          PurchaseOrdersTableData,
          $$PurchaseOrdersTableTableFilterComposer,
          $$PurchaseOrdersTableTableOrderingComposer,
          $$PurchaseOrdersTableTableAnnotationComposer,
          $$PurchaseOrdersTableTableCreateCompanionBuilder,
          $$PurchaseOrdersTableTableUpdateCompanionBuilder,
          (
            PurchaseOrdersTableData,
            BaseReferences<
              _$AppDatabase,
              $PurchaseOrdersTableTable,
              PurchaseOrdersTableData
            >,
          ),
          PurchaseOrdersTableData,
          PrefetchHooks Function()
        > {
  $$PurchaseOrdersTableTableTableManager(
    _$AppDatabase db,
    $PurchaseOrdersTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PurchaseOrdersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PurchaseOrdersTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PurchaseOrdersTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> supplierId = const Value.absent(),
                Value<String> targetNodeId = const Value.absent(),
                Value<String> poNo = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> expectedAt = const Value.absent(),
                Value<int> shippingCostMinor = const Value.absent(),
                Value<int> otherCostMinor = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> orderedAt = const Value.absent(),
                Value<DateTime?> receivedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PurchaseOrdersTableCompanion(
                id: id,
                orgId: orgId,
                supplierId: supplierId,
                targetNodeId: targetNodeId,
                poNo: poNo,
                status: status,
                expectedAt: expectedAt,
                shippingCostMinor: shippingCostMinor,
                otherCostMinor: otherCostMinor,
                notes: notes,
                createdAt: createdAt,
                orderedAt: orderedAt,
                receivedAt: receivedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String supplierId,
                required String targetNodeId,
                required String poNo,
                Value<String> status = const Value.absent(),
                Value<DateTime?> expectedAt = const Value.absent(),
                Value<int> shippingCostMinor = const Value.absent(),
                Value<int> otherCostMinor = const Value.absent(),
                Value<String> notes = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> orderedAt = const Value.absent(),
                Value<DateTime?> receivedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PurchaseOrdersTableCompanion.insert(
                id: id,
                orgId: orgId,
                supplierId: supplierId,
                targetNodeId: targetNodeId,
                poNo: poNo,
                status: status,
                expectedAt: expectedAt,
                shippingCostMinor: shippingCostMinor,
                otherCostMinor: otherCostMinor,
                notes: notes,
                createdAt: createdAt,
                orderedAt: orderedAt,
                receivedAt: receivedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $PurchaseOrdersTableTable,
                    PurchaseOrdersTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PurchaseOrdersTableTable,
                    PurchaseOrdersTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PurchaseOrdersTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchaseOrdersTableTable,
      PurchaseOrdersTableData,
      $$PurchaseOrdersTableTableFilterComposer,
      $$PurchaseOrdersTableTableOrderingComposer,
      $$PurchaseOrdersTableTableAnnotationComposer,
      $$PurchaseOrdersTableTableCreateCompanionBuilder,
      $$PurchaseOrdersTableTableUpdateCompanionBuilder,
      (
        PurchaseOrdersTableData,
        BaseReferences<
          _$AppDatabase,
          $PurchaseOrdersTableTable,
          PurchaseOrdersTableData
        >,
      ),
      PurchaseOrdersTableData,
      PrefetchHooks Function()
    >;
typedef $$PurchaseOrderLinesTableTableCreateCompanionBuilder =
    PurchaseOrderLinesTableCompanion Function({
      required String id,
      required String orgId,
      required String poId,
      required String productId,
      Value<String?> inputUomId,
      required int orderedBase,
      Value<int> receivedBase,
      Value<int> unitCostMinor,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$PurchaseOrderLinesTableTableUpdateCompanionBuilder =
    PurchaseOrderLinesTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> poId,
      Value<String> productId,
      Value<String?> inputUomId,
      Value<int> orderedBase,
      Value<int> receivedBase,
      Value<int> unitCostMinor,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$PurchaseOrderLinesTableTableFilterComposer
    extends Composer<_$AppDatabase, $PurchaseOrderLinesTableTable> {
  $$PurchaseOrderLinesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get poId => $composableBuilder(
    column: $table.poId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inputUomId => $composableBuilder(
    column: $table.inputUomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderedBase => $composableBuilder(
    column: $table.orderedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedBase => $composableBuilder(
    column: $table.receivedBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PurchaseOrderLinesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PurchaseOrderLinesTableTable> {
  $$PurchaseOrderLinesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get poId => $composableBuilder(
    column: $table.poId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inputUomId => $composableBuilder(
    column: $table.inputUomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderedBase => $composableBuilder(
    column: $table.orderedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedBase => $composableBuilder(
    column: $table.receivedBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PurchaseOrderLinesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PurchaseOrderLinesTableTable> {
  $$PurchaseOrderLinesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get poId =>
      $composableBuilder(column: $table.poId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get inputUomId => $composableBuilder(
    column: $table.inputUomId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get orderedBase => $composableBuilder(
    column: $table.orderedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedBase => $composableBuilder(
    column: $table.receivedBase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitCostMinor => $composableBuilder(
    column: $table.unitCostMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$PurchaseOrderLinesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchaseOrderLinesTableTable,
          PurchaseOrderLinesTableData,
          $$PurchaseOrderLinesTableTableFilterComposer,
          $$PurchaseOrderLinesTableTableOrderingComposer,
          $$PurchaseOrderLinesTableTableAnnotationComposer,
          $$PurchaseOrderLinesTableTableCreateCompanionBuilder,
          $$PurchaseOrderLinesTableTableUpdateCompanionBuilder,
          (
            PurchaseOrderLinesTableData,
            BaseReferences<
              _$AppDatabase,
              $PurchaseOrderLinesTableTable,
              PurchaseOrderLinesTableData
            >,
          ),
          PurchaseOrderLinesTableData,
          PrefetchHooks Function()
        > {
  $$PurchaseOrderLinesTableTableTableManager(
    _$AppDatabase db,
    $PurchaseOrderLinesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PurchaseOrderLinesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PurchaseOrderLinesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PurchaseOrderLinesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> poId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> inputUomId = const Value.absent(),
                Value<int> orderedBase = const Value.absent(),
                Value<int> receivedBase = const Value.absent(),
                Value<int> unitCostMinor = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PurchaseOrderLinesTableCompanion(
                id: id,
                orgId: orgId,
                poId: poId,
                productId: productId,
                inputUomId: inputUomId,
                orderedBase: orderedBase,
                receivedBase: receivedBase,
                unitCostMinor: unitCostMinor,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String poId,
                required String productId,
                Value<String?> inputUomId = const Value.absent(),
                required int orderedBase,
                Value<int> receivedBase = const Value.absent(),
                Value<int> unitCostMinor = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PurchaseOrderLinesTableCompanion.insert(
                id: id,
                orgId: orgId,
                poId: poId,
                productId: productId,
                inputUomId: inputUomId,
                orderedBase: orderedBase,
                receivedBase: receivedBase,
                unitCostMinor: unitCostMinor,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $PurchaseOrderLinesTableTable,
                    PurchaseOrderLinesTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PurchaseOrderLinesTableTable,
                    PurchaseOrderLinesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PurchaseOrderLinesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchaseOrderLinesTableTable,
      PurchaseOrderLinesTableData,
      $$PurchaseOrderLinesTableTableFilterComposer,
      $$PurchaseOrderLinesTableTableOrderingComposer,
      $$PurchaseOrderLinesTableTableAnnotationComposer,
      $$PurchaseOrderLinesTableTableCreateCompanionBuilder,
      $$PurchaseOrderLinesTableTableUpdateCompanionBuilder,
      (
        PurchaseOrderLinesTableData,
        BaseReferences<
          _$AppDatabase,
          $PurchaseOrderLinesTableTable,
          PurchaseOrderLinesTableData
        >,
      ),
      PurchaseOrderLinesTableData,
      PrefetchHooks Function()
    >;
typedef $$InventoryLotsTableTableCreateCompanionBuilder =
    InventoryLotsTableCompanion Function({
      required String id,
      required String orgId,
      required String productId,
      required String lotCode,
      Value<DateTime?> manufacturedAt,
      Value<DateTime?> expiresAt,
      Value<String?> supplierId,
      Value<String> notes,
      Value<bool> isQuarantined,
      required DateTime createdAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$InventoryLotsTableTableUpdateCompanionBuilder =
    InventoryLotsTableCompanion Function({
      Value<String> id,
      Value<String> orgId,
      Value<String> productId,
      Value<String> lotCode,
      Value<DateTime?> manufacturedAt,
      Value<DateTime?> expiresAt,
      Value<String?> supplierId,
      Value<String> notes,
      Value<bool> isQuarantined,
      Value<DateTime> createdAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$InventoryLotsTableTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryLotsTableTable> {
  $$InventoryLotsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lotCode => $composableBuilder(
    column: $table.lotCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get manufacturedAt => $composableBuilder(
    column: $table.manufacturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supplierId => $composableBuilder(
    column: $table.supplierId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isQuarantined => $composableBuilder(
    column: $table.isQuarantined,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InventoryLotsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryLotsTableTable> {
  $$InventoryLotsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lotCode => $composableBuilder(
    column: $table.lotCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get manufacturedAt => $composableBuilder(
    column: $table.manufacturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supplierId => $composableBuilder(
    column: $table.supplierId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isQuarantined => $composableBuilder(
    column: $table.isQuarantined,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InventoryLotsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryLotsTableTable> {
  $$InventoryLotsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get lotCode =>
      $composableBuilder(column: $table.lotCode, builder: (column) => column);

  GeneratedColumn<DateTime> get manufacturedAt => $composableBuilder(
    column: $table.manufacturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get supplierId => $composableBuilder(
    column: $table.supplierId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get isQuarantined => $composableBuilder(
    column: $table.isQuarantined,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$InventoryLotsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventoryLotsTableTable,
          InventoryLotsTableData,
          $$InventoryLotsTableTableFilterComposer,
          $$InventoryLotsTableTableOrderingComposer,
          $$InventoryLotsTableTableAnnotationComposer,
          $$InventoryLotsTableTableCreateCompanionBuilder,
          $$InventoryLotsTableTableUpdateCompanionBuilder,
          (
            InventoryLotsTableData,
            BaseReferences<
              _$AppDatabase,
              $InventoryLotsTableTable,
              InventoryLotsTableData
            >,
          ),
          InventoryLotsTableData,
          PrefetchHooks Function()
        > {
  $$InventoryLotsTableTableTableManager(
    _$AppDatabase db,
    $InventoryLotsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryLotsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoryLotsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoryLotsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> lotCode = const Value.absent(),
                Value<DateTime?> manufacturedAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String?> supplierId = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> isQuarantined = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryLotsTableCompanion(
                id: id,
                orgId: orgId,
                productId: productId,
                lotCode: lotCode,
                manufacturedAt: manufacturedAt,
                expiresAt: expiresAt,
                supplierId: supplierId,
                notes: notes,
                isQuarantined: isQuarantined,
                createdAt: createdAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orgId,
                required String productId,
                required String lotCode,
                Value<DateTime?> manufacturedAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String?> supplierId = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> isQuarantined = const Value.absent(),
                required DateTime createdAt,
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryLotsTableCompanion.insert(
                id: id,
                orgId: orgId,
                productId: productId,
                lotCode: lotCode,
                manufacturedAt: manufacturedAt,
                expiresAt: expiresAt,
                supplierId: supplierId,
                notes: notes,
                isQuarantined: isQuarantined,
                createdAt: createdAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InventoryLotsTableTable, InventoryLotsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $InventoryLotsTableTable,
                    InventoryLotsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InventoryLotsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventoryLotsTableTable,
      InventoryLotsTableData,
      $$InventoryLotsTableTableFilterComposer,
      $$InventoryLotsTableTableOrderingComposer,
      $$InventoryLotsTableTableAnnotationComposer,
      $$InventoryLotsTableTableCreateCompanionBuilder,
      $$InventoryLotsTableTableUpdateCompanionBuilder,
      (
        InventoryLotsTableData,
        BaseReferences<
          _$AppDatabase,
          $InventoryLotsTableTable,
          InventoryLotsTableData
        >,
      ),
      InventoryLotsTableData,
      PrefetchHooks Function()
    >;
typedef $$LotBalancesTableTableCreateCompanionBuilder =
    LotBalancesTableCompanion Function({
      required String orgId,
      required String nodeId,
      required String lotId,
      required String productId,
      Value<int> onHandBase,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });
typedef $$LotBalancesTableTableUpdateCompanionBuilder =
    LotBalancesTableCompanion Function({
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> lotId,
      Value<String> productId,
      Value<int> onHandBase,
      Value<DateTime?> updatedAt,
      Value<int> syncSeq,
      Value<int> rowid,
    });

class $$LotBalancesTableTableFilterComposer
    extends Composer<_$AppDatabase, $LotBalancesTableTable> {
  $$LotBalancesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lotId => $composableBuilder(
    column: $table.lotId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get onHandBase => $composableBuilder(
    column: $table.onHandBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LotBalancesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LotBalancesTableTable> {
  $$LotBalancesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lotId => $composableBuilder(
    column: $table.lotId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get onHandBase => $composableBuilder(
    column: $table.onHandBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncSeq => $composableBuilder(
    column: $table.syncSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LotBalancesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LotBalancesTableTable> {
  $$LotBalancesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get onHandBase => $composableBuilder(
    column: $table.onHandBase,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get syncSeq =>
      $composableBuilder(column: $table.syncSeq, builder: (column) => column);
}

class $$LotBalancesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LotBalancesTableTable,
          LotBalancesTableData,
          $$LotBalancesTableTableFilterComposer,
          $$LotBalancesTableTableOrderingComposer,
          $$LotBalancesTableTableAnnotationComposer,
          $$LotBalancesTableTableCreateCompanionBuilder,
          $$LotBalancesTableTableUpdateCompanionBuilder,
          (
            LotBalancesTableData,
            BaseReferences<
              _$AppDatabase,
              $LotBalancesTableTable,
              LotBalancesTableData
            >,
          ),
          LotBalancesTableData,
          PrefetchHooks Function()
        > {
  $$LotBalancesTableTableTableManager(
    _$AppDatabase db,
    $LotBalancesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LotBalancesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LotBalancesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LotBalancesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> lotId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> onHandBase = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LotBalancesTableCompanion(
                orgId: orgId,
                nodeId: nodeId,
                lotId: lotId,
                productId: productId,
                onHandBase: onHandBase,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orgId,
                required String nodeId,
                required String lotId,
                required String productId,
                Value<int> onHandBase = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> syncSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LotBalancesTableCompanion.insert(
                orgId: orgId,
                nodeId: nodeId,
                lotId: lotId,
                productId: productId,
                onHandBase: onHandBase,
                updatedAt: updatedAt,
                syncSeq: syncSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LotBalancesTableTable, LotBalancesTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $LotBalancesTableTable,
                    LotBalancesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LotBalancesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LotBalancesTableTable,
      LotBalancesTableData,
      $$LotBalancesTableTableFilterComposer,
      $$LotBalancesTableTableOrderingComposer,
      $$LotBalancesTableTableAnnotationComposer,
      $$LotBalancesTableTableCreateCompanionBuilder,
      $$LotBalancesTableTableUpdateCompanionBuilder,
      (
        LotBalancesTableData,
        BaseReferences<
          _$AppDatabase,
          $LotBalancesTableTable,
          LotBalancesTableData
        >,
      ),
      LotBalancesTableData,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxTableTableCreateCompanionBuilder =
    SyncOutboxTableCompanion Function({
      required String idempotencyKey,
      required String orgId,
      required String deviceId,
      required String eventType,
      required String payloadJson,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime?> nextRetryAt,
      Value<String?> errorMessage,
      required DateTime occurredAt,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$SyncOutboxTableTableUpdateCompanionBuilder =
    SyncOutboxTableCompanion Function({
      Value<String> idempotencyKey,
      Value<String> orgId,
      Value<String> deviceId,
      Value<String> eventType,
      Value<String> payloadJson,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime?> nextRetryAt,
      Value<String?> errorMessage,
      Value<DateTime> occurredAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$SyncOutboxTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTableTable> {
  $$SyncOutboxTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTableTable> {
  $$SyncOutboxTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTableTable> {
  $$SyncOutboxTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncOutboxTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTableTable,
          SyncOutboxRow,
          $$SyncOutboxTableTableFilterComposer,
          $$SyncOutboxTableTableOrderingComposer,
          $$SyncOutboxTableTableAnnotationComposer,
          $$SyncOutboxTableTableCreateCompanionBuilder,
          $$SyncOutboxTableTableUpdateCompanionBuilder,
          (
            SyncOutboxRow,
            BaseReferences<_$AppDatabase, $SyncOutboxTableTable, SyncOutboxRow>,
          ),
          SyncOutboxRow,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableTableManager(
    _$AppDatabase db,
    $SyncOutboxTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxTableCompanion(
                idempotencyKey: idempotencyKey,
                orgId: orgId,
                deviceId: deviceId,
                eventType: eventType,
                payloadJson: payloadJson,
                status: status,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                errorMessage: errorMessage,
                occurredAt: occurredAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String idempotencyKey,
                required String orgId,
                required String deviceId,
                required String eventType,
                required String payloadJson,
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                required DateTime occurredAt,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxTableCompanion.insert(
                idempotencyKey: idempotencyKey,
                orgId: orgId,
                deviceId: deviceId,
                eventType: eventType,
                payloadJson: payloadJson,
                status: status,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                errorMessage: errorMessage,
                occurredAt: occurredAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxTableTable, SyncOutboxRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncOutboxTableTable,
                    SyncOutboxRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTableTable,
      SyncOutboxRow,
      $$SyncOutboxTableTableFilterComposer,
      $$SyncOutboxTableTableOrderingComposer,
      $$SyncOutboxTableTableAnnotationComposer,
      $$SyncOutboxTableTableCreateCompanionBuilder,
      $$SyncOutboxTableTableUpdateCompanionBuilder,
      (
        SyncOutboxRow,
        BaseReferences<_$AppDatabase, $SyncOutboxTableTable, SyncOutboxRow>,
      ),
      SyncOutboxRow,
      PrefetchHooks Function()
    >;
typedef $$LocalPendingDeltasTableTableCreateCompanionBuilder =
    LocalPendingDeltasTableCompanion Function({
      Value<int> id,
      required String idempotencyKey,
      required String orgId,
      required String nodeId,
      required String productId,
      required int deltaBase,
    });
typedef $$LocalPendingDeltasTableTableUpdateCompanionBuilder =
    LocalPendingDeltasTableCompanion Function({
      Value<int> id,
      Value<String> idempotencyKey,
      Value<String> orgId,
      Value<String> nodeId,
      Value<String> productId,
      Value<int> deltaBase,
    });

class $$LocalPendingDeltasTableTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPendingDeltasTableTable> {
  $$LocalPendingDeltasTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deltaBase => $composableBuilder(
    column: $table.deltaBase,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPendingDeltasTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPendingDeltasTableTable> {
  $$LocalPendingDeltasTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deltaBase => $composableBuilder(
    column: $table.deltaBase,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPendingDeltasTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPendingDeltasTableTable> {
  $$LocalPendingDeltasTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get deltaBase =>
      $composableBuilder(column: $table.deltaBase, builder: (column) => column);
}

class $$LocalPendingDeltasTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPendingDeltasTableTable,
          LocalPendingDeltaRow,
          $$LocalPendingDeltasTableTableFilterComposer,
          $$LocalPendingDeltasTableTableOrderingComposer,
          $$LocalPendingDeltasTableTableAnnotationComposer,
          $$LocalPendingDeltasTableTableCreateCompanionBuilder,
          $$LocalPendingDeltasTableTableUpdateCompanionBuilder,
          (
            LocalPendingDeltaRow,
            BaseReferences<
              _$AppDatabase,
              $LocalPendingDeltasTableTable,
              LocalPendingDeltaRow
            >,
          ),
          LocalPendingDeltaRow,
          PrefetchHooks Function()
        > {
  $$LocalPendingDeltasTableTableTableManager(
    _$AppDatabase db,
    $LocalPendingDeltasTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPendingDeltasTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalPendingDeltasTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalPendingDeltasTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> orgId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> deltaBase = const Value.absent(),
              }) => LocalPendingDeltasTableCompanion(
                id: id,
                idempotencyKey: idempotencyKey,
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                deltaBase: deltaBase,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String idempotencyKey,
                required String orgId,
                required String nodeId,
                required String productId,
                required int deltaBase,
              }) => LocalPendingDeltasTableCompanion.insert(
                id: id,
                idempotencyKey: idempotencyKey,
                orgId: orgId,
                nodeId: nodeId,
                productId: productId,
                deltaBase: deltaBase,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LocalPendingDeltasTableTable,
                    LocalPendingDeltaRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalPendingDeltasTableTable,
                    LocalPendingDeltaRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPendingDeltasTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPendingDeltasTableTable,
      LocalPendingDeltaRow,
      $$LocalPendingDeltasTableTableFilterComposer,
      $$LocalPendingDeltasTableTableOrderingComposer,
      $$LocalPendingDeltasTableTableAnnotationComposer,
      $$LocalPendingDeltasTableTableCreateCompanionBuilder,
      $$LocalPendingDeltasTableTableUpdateCompanionBuilder,
      (
        LocalPendingDeltaRow,
        BaseReferences<
          _$AppDatabase,
          $LocalPendingDeltasTableTable,
          LocalPendingDeltaRow
        >,
      ),
      LocalPendingDeltaRow,
      PrefetchHooks Function()
    >;
typedef $$SyncCursorsTableTableCreateCompanionBuilder =
    SyncCursorsTableCompanion Function({
      required String orgId,
      required String scopeKey,
      Value<int> lastSyncSeq,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SyncCursorsTableTableUpdateCompanionBuilder =
    SyncCursorsTableCompanion Function({
      Value<String> orgId,
      Value<String> scopeKey,
      Value<int> lastSyncSeq,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SyncCursorsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncCursorsTableTable> {
  $$SyncCursorsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSyncSeq => $composableBuilder(
    column: $table.lastSyncSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCursorsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncCursorsTableTable> {
  $$SyncCursorsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orgId => $composableBuilder(
    column: $table.orgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSyncSeq => $composableBuilder(
    column: $table.lastSyncSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCursorsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncCursorsTableTable> {
  $$SyncCursorsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orgId =>
      $composableBuilder(column: $table.orgId, builder: (column) => column);

  GeneratedColumn<String> get scopeKey =>
      $composableBuilder(column: $table.scopeKey, builder: (column) => column);

  GeneratedColumn<int> get lastSyncSeq => $composableBuilder(
    column: $table.lastSyncSeq,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncCursorsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncCursorsTableTable,
          SyncCursorRow,
          $$SyncCursorsTableTableFilterComposer,
          $$SyncCursorsTableTableOrderingComposer,
          $$SyncCursorsTableTableAnnotationComposer,
          $$SyncCursorsTableTableCreateCompanionBuilder,
          $$SyncCursorsTableTableUpdateCompanionBuilder,
          (
            SyncCursorRow,
            BaseReferences<
              _$AppDatabase,
              $SyncCursorsTableTable,
              SyncCursorRow
            >,
          ),
          SyncCursorRow,
          PrefetchHooks Function()
        > {
  $$SyncCursorsTableTableTableManager(
    _$AppDatabase db,
    $SyncCursorsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCursorsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCursorsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCursorsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> orgId = const Value.absent(),
                Value<String> scopeKey = const Value.absent(),
                Value<int> lastSyncSeq = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsTableCompanion(
                orgId: orgId,
                scopeKey: scopeKey,
                lastSyncSeq: lastSyncSeq,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orgId,
                required String scopeKey,
                Value<int> lastSyncSeq = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsTableCompanion.insert(
                orgId: orgId,
                scopeKey: scopeKey,
                lastSyncSeq: lastSyncSeq,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncCursorsTableTable, SyncCursorRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncCursorsTableTable,
                    SyncCursorRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCursorsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncCursorsTableTable,
      SyncCursorRow,
      $$SyncCursorsTableTableFilterComposer,
      $$SyncCursorsTableTableOrderingComposer,
      $$SyncCursorsTableTableAnnotationComposer,
      $$SyncCursorsTableTableCreateCompanionBuilder,
      $$SyncCursorsTableTableUpdateCompanionBuilder,
      (
        SyncCursorRow,
        BaseReferences<_$AppDatabase, $SyncCursorsTableTable, SyncCursorRow>,
      ),
      SyncCursorRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableTableCreateCompanionBuilder =
    AppSettingsTableCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$AppSettingsTableTableUpdateCompanionBuilder =
    AppSettingsTableCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$AppSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTableTable,
          AppSettingRow,
          $$AppSettingsTableTableFilterComposer,
          $$AppSettingsTableTableOrderingComposer,
          $$AppSettingsTableTableAnnotationComposer,
          $$AppSettingsTableTableCreateCompanionBuilder,
          $$AppSettingsTableTableUpdateCompanionBuilder,
          (
            AppSettingRow,
            BaseReferences<
              _$AppDatabase,
              $AppSettingsTableTable,
              AppSettingRow
            >,
          ),
          AppSettingRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableTableManager(
    _$AppDatabase db,
    $AppSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsTableCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsTableCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTableTable, AppSettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppSettingsTableTable,
                    AppSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTableTable,
      AppSettingRow,
      $$AppSettingsTableTableFilterComposer,
      $$AppSettingsTableTableOrderingComposer,
      $$AppSettingsTableTableAnnotationComposer,
      $$AppSettingsTableTableCreateCompanionBuilder,
      $$AppSettingsTableTableUpdateCompanionBuilder,
      (
        AppSettingRow,
        BaseReferences<_$AppDatabase, $AppSettingsTableTable, AppSettingRow>,
      ),
      AppSettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$OrgSettingsTableTableTableManager get orgSettingsTable =>
      $$OrgSettingsTableTableTableManager(_db, _db.orgSettingsTable);
  $$ProductCategoriesTableTableTableManager get productCategoriesTable =>
      $$ProductCategoriesTableTableTableManager(
        _db,
        _db.productCategoriesTable,
      );
  $$StockNodesTableTableTableManager get stockNodesTable =>
      $$StockNodesTableTableTableManager(_db, _db.stockNodesTable);
  $$PosTerminalsTableTableTableManager get posTerminalsTable =>
      $$PosTerminalsTableTableTableManager(_db, _db.posTerminalsTable);
  $$ProductsTableTableTableManager get productsTable =>
      $$ProductsTableTableTableManager(_db, _db.productsTable);
  $$ProductUomsTableTableTableManager get productUomsTable =>
      $$ProductUomsTableTableTableManager(_db, _db.productUomsTable);
  $$ProductBarcodesTableTableTableManager get productBarcodesTable =>
      $$ProductBarcodesTableTableTableManager(_db, _db.productBarcodesTable);
  $$StockBalancesTableTableTableManager get stockBalancesTable =>
      $$StockBalancesTableTableTableManager(_db, _db.stockBalancesTable);
  $$StockValuationsTableTableTableManager get stockValuationsTable =>
      $$StockValuationsTableTableTableManager(_db, _db.stockValuationsTable);
  $$StockDiscrepanciesTableTableTableManager get stockDiscrepanciesTable =>
      $$StockDiscrepanciesTableTableTableManager(
        _db,
        _db.stockDiscrepanciesTable,
      );
  $$StockTransfersTableTableTableManager get stockTransfersTable =>
      $$StockTransfersTableTableTableManager(_db, _db.stockTransfersTable);
  $$StockTransferLinesTableTableTableManager get stockTransferLinesTable =>
      $$StockTransferLinesTableTableTableManager(
        _db,
        _db.stockTransferLinesTable,
      );
  $$LocalPosSalesTableTableTableManager get localPosSalesTable =>
      $$LocalPosSalesTableTableTableManager(_db, _db.localPosSalesTable);
  $$LocalPosSaleLinesTableTableTableManager get localPosSaleLinesTable =>
      $$LocalPosSaleLinesTableTableTableManager(
        _db,
        _db.localPosSaleLinesTable,
      );
  $$LocalHeldCartsTableTableTableManager get localHeldCartsTable =>
      $$LocalHeldCartsTableTableTableManager(_db, _db.localHeldCartsTable);
  $$NodeReorderPoliciesTableTableTableManager get nodeReorderPoliciesTable =>
      $$NodeReorderPoliciesTableTableTableManager(
        _db,
        _db.nodeReorderPoliciesTable,
      );
  $$StocktakeSessionsTableTableTableManager get stocktakeSessionsTable =>
      $$StocktakeSessionsTableTableTableManager(
        _db,
        _db.stocktakeSessionsTable,
      );
  $$StocktakeLinesTableTableTableManager get stocktakeLinesTable =>
      $$StocktakeLinesTableTableTableManager(_db, _db.stocktakeLinesTable);
  $$SuppliersTableTableTableManager get suppliersTable =>
      $$SuppliersTableTableTableManager(_db, _db.suppliersTable);
  $$PurchaseOrdersTableTableTableManager get purchaseOrdersTable =>
      $$PurchaseOrdersTableTableTableManager(_db, _db.purchaseOrdersTable);
  $$PurchaseOrderLinesTableTableTableManager get purchaseOrderLinesTable =>
      $$PurchaseOrderLinesTableTableTableManager(
        _db,
        _db.purchaseOrderLinesTable,
      );
  $$InventoryLotsTableTableTableManager get inventoryLotsTable =>
      $$InventoryLotsTableTableTableManager(_db, _db.inventoryLotsTable);
  $$LotBalancesTableTableTableManager get lotBalancesTable =>
      $$LotBalancesTableTableTableManager(_db, _db.lotBalancesTable);
  $$SyncOutboxTableTableTableManager get syncOutboxTable =>
      $$SyncOutboxTableTableTableManager(_db, _db.syncOutboxTable);
  $$LocalPendingDeltasTableTableTableManager get localPendingDeltasTable =>
      $$LocalPendingDeltasTableTableTableManager(
        _db,
        _db.localPendingDeltasTable,
      );
  $$SyncCursorsTableTableTableManager get syncCursorsTable =>
      $$SyncCursorsTableTableTableManager(_db, _db.syncCursorsTable);
  $$AppSettingsTableTableTableManager get appSettingsTable =>
      $$AppSettingsTableTableTableManager(_db, _db.appSettingsTable);
}
