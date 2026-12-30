// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $BrandsTable extends Brands with TableInfo<$BrandsTable, Brand> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BrandsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'brands';
  @override
  VerificationContext validateIntegrity(
    Insertable<Brand> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Brand map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Brand(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $BrandsTable createAlias(String alias) {
    return $BrandsTable(attachedDatabase, alias);
  }
}

class Brand extends DataClass implements Insertable<Brand> {
  final int id;
  final String name;
  const Brand({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  BrandsCompanion toCompanion(bool nullToAbsent) {
    return BrandsCompanion(id: Value(id), name: Value(name));
  }

  factory Brand.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Brand(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  Brand copyWith({int? id, String? name}) =>
      Brand(id: id ?? this.id, name: name ?? this.name);
  Brand copyWithCompanion(BrandsCompanion data) {
    return Brand(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Brand(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Brand && other.id == this.id && other.name == this.name);
}

class BrandsCompanion extends UpdateCompanion<Brand> {
  final Value<int> id;
  final Value<String> name;
  const BrandsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
  });
  BrandsCompanion.insert({this.id = const Value.absent(), required String name})
    : name = Value(name);
  static Insertable<Brand> custom({
    Expression<int>? id,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
    });
  }

  BrandsCompanion copyWith({Value<int>? id, Value<String>? name}) {
    return BrandsCompanion(id: id ?? this.id, name: name ?? this.name);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BrandsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $PaintsTable extends Paints with TableInfo<$PaintsTable, Paint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaintsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _brandIdMeta = const VerificationMeta(
    'brandId',
  );
  @override
  late final GeneratedColumn<int> brandId = GeneratedColumn<int>(
    'brand_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES brands (id)',
    ),
  );
  static const VerificationMeta _rangeMeta = const VerificationMeta('range');
  @override
  late final GeneratedColumn<String> range = GeneratedColumn<String>(
    'range',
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
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, brandId, range, code, name, color];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'paints';
  @override
  VerificationContext validateIntegrity(
    Insertable<Paint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('brand_id')) {
      context.handle(
        _brandIdMeta,
        brandId.isAcceptableOrUnknown(data['brand_id']!, _brandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_brandIdMeta);
    }
    if (data.containsKey('range')) {
      context.handle(
        _rangeMeta,
        range.isAcceptableOrUnknown(data['range']!, _rangeMeta),
      );
    } else if (isInserting) {
      context.missing(_rangeMeta);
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
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {brandId, range, code},
  ];
  @override
  Paint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Paint(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      brandId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}brand_id'],
      )!,
      range: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}range'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
    );
  }

  @override
  $PaintsTable createAlias(String alias) {
    return $PaintsTable(attachedDatabase, alias);
  }
}

class Paint extends DataClass implements Insertable<Paint> {
  final int id;
  final int brandId;

  /// Product line, e.g. "Model Color" or "Acrylic Mini".
  final String range;

  /// Reference printed on the pot, e.g. "XF-62" or "70.887".
  final String code;
  final String name;

  /// Preview colour as ARGB (0xFFRRGGBB).
  final int color;
  const Paint({
    required this.id,
    required this.brandId,
    required this.range,
    required this.code,
    required this.name,
    required this.color,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['brand_id'] = Variable<int>(brandId);
    map['range'] = Variable<String>(range);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<int>(color);
    return map;
  }

  PaintsCompanion toCompanion(bool nullToAbsent) {
    return PaintsCompanion(
      id: Value(id),
      brandId: Value(brandId),
      range: Value(range),
      code: Value(code),
      name: Value(name),
      color: Value(color),
    );
  }

  factory Paint.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Paint(
      id: serializer.fromJson<int>(json['id']),
      brandId: serializer.fromJson<int>(json['brandId']),
      range: serializer.fromJson<String>(json['range']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<int>(json['color']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'brandId': serializer.toJson<int>(brandId),
      'range': serializer.toJson<String>(range),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<int>(color),
    };
  }

  Paint copyWith({
    int? id,
    int? brandId,
    String? range,
    String? code,
    String? name,
    int? color,
  }) => Paint(
    id: id ?? this.id,
    brandId: brandId ?? this.brandId,
    range: range ?? this.range,
    code: code ?? this.code,
    name: name ?? this.name,
    color: color ?? this.color,
  );
  Paint copyWithCompanion(PaintsCompanion data) {
    return Paint(
      id: data.id.present ? data.id.value : this.id,
      brandId: data.brandId.present ? data.brandId.value : this.brandId,
      range: data.range.present ? data.range.value : this.range,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Paint(')
          ..write('id: $id, ')
          ..write('brandId: $brandId, ')
          ..write('range: $range, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('color: $color')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, brandId, range, code, name, color);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Paint &&
          other.id == this.id &&
          other.brandId == this.brandId &&
          other.range == this.range &&
          other.code == this.code &&
          other.name == this.name &&
          other.color == this.color);
}

class PaintsCompanion extends UpdateCompanion<Paint> {
  final Value<int> id;
  final Value<int> brandId;
  final Value<String> range;
  final Value<String> code;
  final Value<String> name;
  final Value<int> color;
  const PaintsCompanion({
    this.id = const Value.absent(),
    this.brandId = const Value.absent(),
    this.range = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
  });
  PaintsCompanion.insert({
    this.id = const Value.absent(),
    required int brandId,
    required String range,
    required String code,
    required String name,
    required int color,
  }) : brandId = Value(brandId),
       range = Value(range),
       code = Value(code),
       name = Value(name),
       color = Value(color);
  static Insertable<Paint> custom({
    Expression<int>? id,
    Expression<int>? brandId,
    Expression<String>? range,
    Expression<String>? code,
    Expression<String>? name,
    Expression<int>? color,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (brandId != null) 'brand_id': brandId,
      if (range != null) 'range': range,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
    });
  }

  PaintsCompanion copyWith({
    Value<int>? id,
    Value<int>? brandId,
    Value<String>? range,
    Value<String>? code,
    Value<String>? name,
    Value<int>? color,
  }) {
    return PaintsCompanion(
      id: id ?? this.id,
      brandId: brandId ?? this.brandId,
      range: range ?? this.range,
      code: code ?? this.code,
      name: name ?? this.name,
      color: color ?? this.color,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (brandId.present) {
      map['brand_id'] = Variable<int>(brandId.value);
    }
    if (range.present) {
      map['range'] = Variable<String>(range.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaintsCompanion(')
          ..write('id: $id, ')
          ..write('brandId: $brandId, ')
          ..write('range: $range, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('color: $color')
          ..write(')'))
        .toString();
  }
}

class $PaintMatchesTable extends PaintMatches
    with TableInfo<$PaintMatchesTable, PaintMatch> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaintMatchesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _paintAIdMeta = const VerificationMeta(
    'paintAId',
  );
  @override
  late final GeneratedColumn<int> paintAId = GeneratedColumn<int>(
    'paint_a_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _paintBIdMeta = const VerificationMeta(
    'paintBId',
  );
  @override
  late final GeneratedColumn<int> paintBId = GeneratedColumn<int>(
    'paint_b_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MatchConfidence, String>
  confidence = GeneratedColumn<String>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MatchConfidence>($PaintMatchesTable.$converterconfidence);
  @override
  late final GeneratedColumnWithTypeConverter<MatchSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MatchSource>($PaintMatchesTable.$convertersource);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    paintAId,
    paintBId,
    confidence,
    source,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'paint_matches';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaintMatch> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('paint_a_id')) {
      context.handle(
        _paintAIdMeta,
        paintAId.isAcceptableOrUnknown(data['paint_a_id']!, _paintAIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paintAIdMeta);
    }
    if (data.containsKey('paint_b_id')) {
      context.handle(
        _paintBIdMeta,
        paintBId.isAcceptableOrUnknown(data['paint_b_id']!, _paintBIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paintBIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {paintAId, paintBId, source},
  ];
  @override
  PaintMatch map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaintMatch(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      paintAId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_a_id'],
      )!,
      paintBId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_b_id'],
      )!,
      confidence: $PaintMatchesTable.$converterconfidence.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}confidence'],
        )!,
      ),
      source: $PaintMatchesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
    );
  }

  @override
  $PaintMatchesTable createAlias(String alias) {
    return $PaintMatchesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MatchConfidence, String, String>
  $converterconfidence = const EnumNameConverter<MatchConfidence>(
    MatchConfidence.values,
  );
  static JsonTypeConverter2<MatchSource, String, String> $convertersource =
      const EnumNameConverter<MatchSource>(MatchSource.values);
}

class PaintMatch extends DataClass implements Insertable<PaintMatch> {
  final int id;
  final int paintAId;
  final int paintBId;
  final MatchConfidence confidence;
  final MatchSource source;
  const PaintMatch({
    required this.id,
    required this.paintAId,
    required this.paintBId,
    required this.confidence,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['paint_a_id'] = Variable<int>(paintAId);
    map['paint_b_id'] = Variable<int>(paintBId);
    {
      map['confidence'] = Variable<String>(
        $PaintMatchesTable.$converterconfidence.toSql(confidence),
      );
    }
    {
      map['source'] = Variable<String>(
        $PaintMatchesTable.$convertersource.toSql(source),
      );
    }
    return map;
  }

  PaintMatchesCompanion toCompanion(bool nullToAbsent) {
    return PaintMatchesCompanion(
      id: Value(id),
      paintAId: Value(paintAId),
      paintBId: Value(paintBId),
      confidence: Value(confidence),
      source: Value(source),
    );
  }

  factory PaintMatch.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaintMatch(
      id: serializer.fromJson<int>(json['id']),
      paintAId: serializer.fromJson<int>(json['paintAId']),
      paintBId: serializer.fromJson<int>(json['paintBId']),
      confidence: $PaintMatchesTable.$converterconfidence.fromJson(
        serializer.fromJson<String>(json['confidence']),
      ),
      source: $PaintMatchesTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'paintAId': serializer.toJson<int>(paintAId),
      'paintBId': serializer.toJson<int>(paintBId),
      'confidence': serializer.toJson<String>(
        $PaintMatchesTable.$converterconfidence.toJson(confidence),
      ),
      'source': serializer.toJson<String>(
        $PaintMatchesTable.$convertersource.toJson(source),
      ),
    };
  }

  PaintMatch copyWith({
    int? id,
    int? paintAId,
    int? paintBId,
    MatchConfidence? confidence,
    MatchSource? source,
  }) => PaintMatch(
    id: id ?? this.id,
    paintAId: paintAId ?? this.paintAId,
    paintBId: paintBId ?? this.paintBId,
    confidence: confidence ?? this.confidence,
    source: source ?? this.source,
  );
  PaintMatch copyWithCompanion(PaintMatchesCompanion data) {
    return PaintMatch(
      id: data.id.present ? data.id.value : this.id,
      paintAId: data.paintAId.present ? data.paintAId.value : this.paintAId,
      paintBId: data.paintBId.present ? data.paintBId.value : this.paintBId,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaintMatch(')
          ..write('id: $id, ')
          ..write('paintAId: $paintAId, ')
          ..write('paintBId: $paintBId, ')
          ..write('confidence: $confidence, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, paintAId, paintBId, confidence, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaintMatch &&
          other.id == this.id &&
          other.paintAId == this.paintAId &&
          other.paintBId == this.paintBId &&
          other.confidence == this.confidence &&
          other.source == this.source);
}

class PaintMatchesCompanion extends UpdateCompanion<PaintMatch> {
  final Value<int> id;
  final Value<int> paintAId;
  final Value<int> paintBId;
  final Value<MatchConfidence> confidence;
  final Value<MatchSource> source;
  const PaintMatchesCompanion({
    this.id = const Value.absent(),
    this.paintAId = const Value.absent(),
    this.paintBId = const Value.absent(),
    this.confidence = const Value.absent(),
    this.source = const Value.absent(),
  });
  PaintMatchesCompanion.insert({
    this.id = const Value.absent(),
    required int paintAId,
    required int paintBId,
    required MatchConfidence confidence,
    required MatchSource source,
  }) : paintAId = Value(paintAId),
       paintBId = Value(paintBId),
       confidence = Value(confidence),
       source = Value(source);
  static Insertable<PaintMatch> custom({
    Expression<int>? id,
    Expression<int>? paintAId,
    Expression<int>? paintBId,
    Expression<String>? confidence,
    Expression<String>? source,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paintAId != null) 'paint_a_id': paintAId,
      if (paintBId != null) 'paint_b_id': paintBId,
      if (confidence != null) 'confidence': confidence,
      if (source != null) 'source': source,
    });
  }

  PaintMatchesCompanion copyWith({
    Value<int>? id,
    Value<int>? paintAId,
    Value<int>? paintBId,
    Value<MatchConfidence>? confidence,
    Value<MatchSource>? source,
  }) {
    return PaintMatchesCompanion(
      id: id ?? this.id,
      paintAId: paintAId ?? this.paintAId,
      paintBId: paintBId ?? this.paintBId,
      confidence: confidence ?? this.confidence,
      source: source ?? this.source,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (paintAId.present) {
      map['paint_a_id'] = Variable<int>(paintAId.value);
    }
    if (paintBId.present) {
      map['paint_b_id'] = Variable<int>(paintBId.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<String>(
        $PaintMatchesTable.$converterconfidence.toSql(confidence.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $PaintMatchesTable.$convertersource.toSql(source.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaintMatchesCompanion(')
          ..write('id: $id, ')
          ..write('paintAId: $paintAId, ')
          ..write('paintBId: $paintBId, ')
          ..write('confidence: $confidence, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }
}

class $StockItemsTable extends StockItems
    with TableInfo<$StockItemsTable, StockItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _paintIdMeta = const VerificationMeta(
    'paintId',
  );
  @override
  late final GeneratedColumn<int> paintId = GeneratedColumn<int>(
    'paint_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES paints (id)',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ConsumableKind, String>
  consumableKind = GeneratedColumn<String>(
    'consumable_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(ConsumableKind.none.name),
  ).withConverter<ConsumableKind>($StockItemsTable.$converterconsumableKind);
  static const VerificationMeta _closedCountMeta = const VerificationMeta(
    'closedCount',
  );
  @override
  late final GeneratedColumn<int> closedCount = GeneratedColumn<int>(
    'closed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _openedCountMeta = const VerificationMeta(
    'openedCount',
  );
  @override
  late final GeneratedColumn<int> openedCount = GeneratedColumn<int>(
    'opened_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    paintId,
    label,
    consumableKind,
    closedCount,
    openedCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('paint_id')) {
      context.handle(
        _paintIdMeta,
        paintId.isAcceptableOrUnknown(data['paint_id']!, _paintIdMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('closed_count')) {
      context.handle(
        _closedCountMeta,
        closedCount.isAcceptableOrUnknown(
          data['closed_count']!,
          _closedCountMeta,
        ),
      );
    }
    if (data.containsKey('opened_count')) {
      context.handle(
        _openedCountMeta,
        openedCount.isAcceptableOrUnknown(
          data['opened_count']!,
          _openedCountMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      paintId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_id'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      consumableKind: $StockItemsTable.$converterconsumableKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}consumable_kind'],
        )!,
      ),
      closedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closed_count'],
      )!,
      openedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_count'],
      )!,
    );
  }

  @override
  $StockItemsTable createAlias(String alias) {
    return $StockItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ConsumableKind, String, String>
  $converterconsumableKind = const EnumNameConverter<ConsumableKind>(
    ConsumableKind.values,
  );
}

class StockItem extends DataClass implements Insertable<StockItem> {
  final int id;

  /// The catalogue paint; null for a consumable.
  final int? paintId;

  /// Name of a consumable ("Apprêt gris Tamiya"); null for a paint.
  final String? label;

  /// Kind of a consumable (brick 10d): a decal need is met by any product
  /// of its kind in stock. Always [ConsumableKind.none] for a paint.
  final ConsumableKind consumableKind;

  /// New pots, not opened yet.
  final int closedCount;

  /// Pots in use.
  final int openedCount;
  const StockItem({
    required this.id,
    this.paintId,
    this.label,
    required this.consumableKind,
    required this.closedCount,
    required this.openedCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || paintId != null) {
      map['paint_id'] = Variable<int>(paintId);
    }
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    {
      map['consumable_kind'] = Variable<String>(
        $StockItemsTable.$converterconsumableKind.toSql(consumableKind),
      );
    }
    map['closed_count'] = Variable<int>(closedCount);
    map['opened_count'] = Variable<int>(openedCount);
    return map;
  }

  StockItemsCompanion toCompanion(bool nullToAbsent) {
    return StockItemsCompanion(
      id: Value(id),
      paintId: paintId == null && nullToAbsent
          ? const Value.absent()
          : Value(paintId),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      consumableKind: Value(consumableKind),
      closedCount: Value(closedCount),
      openedCount: Value(openedCount),
    );
  }

  factory StockItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockItem(
      id: serializer.fromJson<int>(json['id']),
      paintId: serializer.fromJson<int?>(json['paintId']),
      label: serializer.fromJson<String?>(json['label']),
      consumableKind: $StockItemsTable.$converterconsumableKind.fromJson(
        serializer.fromJson<String>(json['consumableKind']),
      ),
      closedCount: serializer.fromJson<int>(json['closedCount']),
      openedCount: serializer.fromJson<int>(json['openedCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'paintId': serializer.toJson<int?>(paintId),
      'label': serializer.toJson<String?>(label),
      'consumableKind': serializer.toJson<String>(
        $StockItemsTable.$converterconsumableKind.toJson(consumableKind),
      ),
      'closedCount': serializer.toJson<int>(closedCount),
      'openedCount': serializer.toJson<int>(openedCount),
    };
  }

  StockItem copyWith({
    int? id,
    Value<int?> paintId = const Value.absent(),
    Value<String?> label = const Value.absent(),
    ConsumableKind? consumableKind,
    int? closedCount,
    int? openedCount,
  }) => StockItem(
    id: id ?? this.id,
    paintId: paintId.present ? paintId.value : this.paintId,
    label: label.present ? label.value : this.label,
    consumableKind: consumableKind ?? this.consumableKind,
    closedCount: closedCount ?? this.closedCount,
    openedCount: openedCount ?? this.openedCount,
  );
  StockItem copyWithCompanion(StockItemsCompanion data) {
    return StockItem(
      id: data.id.present ? data.id.value : this.id,
      paintId: data.paintId.present ? data.paintId.value : this.paintId,
      label: data.label.present ? data.label.value : this.label,
      consumableKind: data.consumableKind.present
          ? data.consumableKind.value
          : this.consumableKind,
      closedCount: data.closedCount.present
          ? data.closedCount.value
          : this.closedCount,
      openedCount: data.openedCount.present
          ? data.openedCount.value
          : this.openedCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockItem(')
          ..write('id: $id, ')
          ..write('paintId: $paintId, ')
          ..write('label: $label, ')
          ..write('consumableKind: $consumableKind, ')
          ..write('closedCount: $closedCount, ')
          ..write('openedCount: $openedCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, paintId, label, consumableKind, closedCount, openedCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockItem &&
          other.id == this.id &&
          other.paintId == this.paintId &&
          other.label == this.label &&
          other.consumableKind == this.consumableKind &&
          other.closedCount == this.closedCount &&
          other.openedCount == this.openedCount);
}

class StockItemsCompanion extends UpdateCompanion<StockItem> {
  final Value<int> id;
  final Value<int?> paintId;
  final Value<String?> label;
  final Value<ConsumableKind> consumableKind;
  final Value<int> closedCount;
  final Value<int> openedCount;
  const StockItemsCompanion({
    this.id = const Value.absent(),
    this.paintId = const Value.absent(),
    this.label = const Value.absent(),
    this.consumableKind = const Value.absent(),
    this.closedCount = const Value.absent(),
    this.openedCount = const Value.absent(),
  });
  StockItemsCompanion.insert({
    this.id = const Value.absent(),
    this.paintId = const Value.absent(),
    this.label = const Value.absent(),
    this.consumableKind = const Value.absent(),
    this.closedCount = const Value.absent(),
    this.openedCount = const Value.absent(),
  });
  static Insertable<StockItem> custom({
    Expression<int>? id,
    Expression<int>? paintId,
    Expression<String>? label,
    Expression<String>? consumableKind,
    Expression<int>? closedCount,
    Expression<int>? openedCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paintId != null) 'paint_id': paintId,
      if (label != null) 'label': label,
      if (consumableKind != null) 'consumable_kind': consumableKind,
      if (closedCount != null) 'closed_count': closedCount,
      if (openedCount != null) 'opened_count': openedCount,
    });
  }

  StockItemsCompanion copyWith({
    Value<int>? id,
    Value<int?>? paintId,
    Value<String?>? label,
    Value<ConsumableKind>? consumableKind,
    Value<int>? closedCount,
    Value<int>? openedCount,
  }) {
    return StockItemsCompanion(
      id: id ?? this.id,
      paintId: paintId ?? this.paintId,
      label: label ?? this.label,
      consumableKind: consumableKind ?? this.consumableKind,
      closedCount: closedCount ?? this.closedCount,
      openedCount: openedCount ?? this.openedCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (paintId.present) {
      map['paint_id'] = Variable<int>(paintId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (consumableKind.present) {
      map['consumable_kind'] = Variable<String>(
        $StockItemsTable.$converterconsumableKind.toSql(consumableKind.value),
      );
    }
    if (closedCount.present) {
      map['closed_count'] = Variable<int>(closedCount.value);
    }
    if (openedCount.present) {
      map['opened_count'] = Variable<int>(openedCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockItemsCompanion(')
          ..write('id: $id, ')
          ..write('paintId: $paintId, ')
          ..write('label: $label, ')
          ..write('consumableKind: $consumableKind, ')
          ..write('closedCount: $closedCount, ')
          ..write('openedCount: $openedCount')
          ..write(')'))
        .toString();
  }
}

class $KitsTable extends Kits with TableInfo<$KitsTable, Kit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KitsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _manufacturerMeta = const VerificationMeta(
    'manufacturer',
  );
  @override
  late final GeneratedColumn<String> manufacturer = GeneratedColumn<String>(
    'manufacturer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scaleMeta = const VerificationMeta('scale');
  @override
  late final GeneratedColumn<String> scale = GeneratedColumn<String>(
    'scale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<KitStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(KitStatus.notStarted.name),
      ).withConverter<KitStatus>($KitsTable.$converterstatus);
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _schemeMeta = const VerificationMeta('scheme');
  @override
  late final GeneratedColumn<String> scheme = GeneratedColumn<String>(
    'scheme',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PartNumbering, String>
  partNumbering = GeneratedColumn<String>(
    'part_numbering',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(PartNumbering.bySprue.name),
  ).withConverter<PartNumbering>($KitsTable.$converterpartNumbering);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _groupDecalSessionsMeta =
      const VerificationMeta('groupDecalSessions');
  @override
  late final GeneratedColumn<bool> groupDecalSessions = GeneratedColumn<bool>(
    'group_decal_sessions',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("group_decal_sessions" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    manufacturer,
    reference,
    scale,
    status,
    barcode,
    photoPath,
    scheme,
    partNumbering,
    createdAt,
    groupDecalSessions,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kits';
  @override
  VerificationContext validateIntegrity(
    Insertable<Kit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('manufacturer')) {
      context.handle(
        _manufacturerMeta,
        manufacturer.isAcceptableOrUnknown(
          data['manufacturer']!,
          _manufacturerMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_manufacturerMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    } else if (isInserting) {
      context.missing(_referenceMeta);
    }
    if (data.containsKey('scale')) {
      context.handle(
        _scaleMeta,
        scale.isAcceptableOrUnknown(data['scale']!, _scaleMeta),
      );
    } else if (isInserting) {
      context.missing(_scaleMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('scheme')) {
      context.handle(
        _schemeMeta,
        scheme.isAcceptableOrUnknown(data['scheme']!, _schemeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('group_decal_sessions')) {
      context.handle(
        _groupDecalSessionsMeta,
        groupDecalSessions.isAcceptableOrUnknown(
          data['group_decal_sessions']!,
          _groupDecalSessionsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Kit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Kit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      manufacturer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manufacturer'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      )!,
      scale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scale'],
      )!,
      status: $KitsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      scheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheme'],
      ),
      partNumbering: $KitsTable.$converterpartNumbering.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}part_numbering'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      groupDecalSessions: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}group_decal_sessions'],
      )!,
    );
  }

  @override
  $KitsTable createAlias(String alias) {
    return $KitsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<KitStatus, String, String> $converterstatus =
      const EnumNameConverter<KitStatus>(KitStatus.values);
  static JsonTypeConverter2<PartNumbering, String, String>
  $converterpartNumbering = const EnumNameConverter<PartNumbering>(
    PartNumbering.values,
  );
}

class Kit extends DataClass implements Insertable<Kit> {
  final int id;
  final String name;

  /// Kit manufacturer, a KitBrands name; empty when unknown.
  final String manufacturer;

  /// Manufacturer's product number.
  final String reference;

  /// Scale as printed on the box, e.g. "1/48".
  final String scale;
  final KitStatus status;
  final String? barcode;

  /// Box photo, relative to the app's files folder (see PhotoStore); null
  /// when there is none.
  final String? photoPath;

  /// Decoration scheme Eric chose (A, B, C…); null while the palette has
  /// only colours common to all schemes.
  final String? scheme;

  /// How the parts are numbered: per sprue, or plain numbers (Revell).
  final PartNumbering partNumbering;
  final DateTime createdAt;

  /// « Regrouper les décalques » (brick 10c): decal sessions of steps that
  /// follow each other are merged into one. Off by default.
  final bool groupDecalSessions;
  const Kit({
    required this.id,
    required this.name,
    required this.manufacturer,
    required this.reference,
    required this.scale,
    required this.status,
    this.barcode,
    this.photoPath,
    this.scheme,
    required this.partNumbering,
    required this.createdAt,
    required this.groupDecalSessions,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['manufacturer'] = Variable<String>(manufacturer);
    map['reference'] = Variable<String>(reference);
    map['scale'] = Variable<String>(scale);
    {
      map['status'] = Variable<String>(
        $KitsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || scheme != null) {
      map['scheme'] = Variable<String>(scheme);
    }
    {
      map['part_numbering'] = Variable<String>(
        $KitsTable.$converterpartNumbering.toSql(partNumbering),
      );
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['group_decal_sessions'] = Variable<bool>(groupDecalSessions);
    return map;
  }

  KitsCompanion toCompanion(bool nullToAbsent) {
    return KitsCompanion(
      id: Value(id),
      name: Value(name),
      manufacturer: Value(manufacturer),
      reference: Value(reference),
      scale: Value(scale),
      status: Value(status),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      scheme: scheme == null && nullToAbsent
          ? const Value.absent()
          : Value(scheme),
      partNumbering: Value(partNumbering),
      createdAt: Value(createdAt),
      groupDecalSessions: Value(groupDecalSessions),
    );
  }

  factory Kit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Kit(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      manufacturer: serializer.fromJson<String>(json['manufacturer']),
      reference: serializer.fromJson<String>(json['reference']),
      scale: serializer.fromJson<String>(json['scale']),
      status: $KitsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      barcode: serializer.fromJson<String?>(json['barcode']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      scheme: serializer.fromJson<String?>(json['scheme']),
      partNumbering: $KitsTable.$converterpartNumbering.fromJson(
        serializer.fromJson<String>(json['partNumbering']),
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      groupDecalSessions: serializer.fromJson<bool>(json['groupDecalSessions']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'manufacturer': serializer.toJson<String>(manufacturer),
      'reference': serializer.toJson<String>(reference),
      'scale': serializer.toJson<String>(scale),
      'status': serializer.toJson<String>(
        $KitsTable.$converterstatus.toJson(status),
      ),
      'barcode': serializer.toJson<String?>(barcode),
      'photoPath': serializer.toJson<String?>(photoPath),
      'scheme': serializer.toJson<String?>(scheme),
      'partNumbering': serializer.toJson<String>(
        $KitsTable.$converterpartNumbering.toJson(partNumbering),
      ),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'groupDecalSessions': serializer.toJson<bool>(groupDecalSessions),
    };
  }

  Kit copyWith({
    int? id,
    String? name,
    String? manufacturer,
    String? reference,
    String? scale,
    KitStatus? status,
    Value<String?> barcode = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    Value<String?> scheme = const Value.absent(),
    PartNumbering? partNumbering,
    DateTime? createdAt,
    bool? groupDecalSessions,
  }) => Kit(
    id: id ?? this.id,
    name: name ?? this.name,
    manufacturer: manufacturer ?? this.manufacturer,
    reference: reference ?? this.reference,
    scale: scale ?? this.scale,
    status: status ?? this.status,
    barcode: barcode.present ? barcode.value : this.barcode,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    scheme: scheme.present ? scheme.value : this.scheme,
    partNumbering: partNumbering ?? this.partNumbering,
    createdAt: createdAt ?? this.createdAt,
    groupDecalSessions: groupDecalSessions ?? this.groupDecalSessions,
  );
  Kit copyWithCompanion(KitsCompanion data) {
    return Kit(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      manufacturer: data.manufacturer.present
          ? data.manufacturer.value
          : this.manufacturer,
      reference: data.reference.present ? data.reference.value : this.reference,
      scale: data.scale.present ? data.scale.value : this.scale,
      status: data.status.present ? data.status.value : this.status,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      scheme: data.scheme.present ? data.scheme.value : this.scheme,
      partNumbering: data.partNumbering.present
          ? data.partNumbering.value
          : this.partNumbering,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      groupDecalSessions: data.groupDecalSessions.present
          ? data.groupDecalSessions.value
          : this.groupDecalSessions,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Kit(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('manufacturer: $manufacturer, ')
          ..write('reference: $reference, ')
          ..write('scale: $scale, ')
          ..write('status: $status, ')
          ..write('barcode: $barcode, ')
          ..write('photoPath: $photoPath, ')
          ..write('scheme: $scheme, ')
          ..write('partNumbering: $partNumbering, ')
          ..write('createdAt: $createdAt, ')
          ..write('groupDecalSessions: $groupDecalSessions')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    manufacturer,
    reference,
    scale,
    status,
    barcode,
    photoPath,
    scheme,
    partNumbering,
    createdAt,
    groupDecalSessions,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Kit &&
          other.id == this.id &&
          other.name == this.name &&
          other.manufacturer == this.manufacturer &&
          other.reference == this.reference &&
          other.scale == this.scale &&
          other.status == this.status &&
          other.barcode == this.barcode &&
          other.photoPath == this.photoPath &&
          other.scheme == this.scheme &&
          other.partNumbering == this.partNumbering &&
          other.createdAt == this.createdAt &&
          other.groupDecalSessions == this.groupDecalSessions);
}

class KitsCompanion extends UpdateCompanion<Kit> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> manufacturer;
  final Value<String> reference;
  final Value<String> scale;
  final Value<KitStatus> status;
  final Value<String?> barcode;
  final Value<String?> photoPath;
  final Value<String?> scheme;
  final Value<PartNumbering> partNumbering;
  final Value<DateTime> createdAt;
  final Value<bool> groupDecalSessions;
  const KitsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.manufacturer = const Value.absent(),
    this.reference = const Value.absent(),
    this.scale = const Value.absent(),
    this.status = const Value.absent(),
    this.barcode = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.scheme = const Value.absent(),
    this.partNumbering = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.groupDecalSessions = const Value.absent(),
  });
  KitsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String manufacturer,
    required String reference,
    required String scale,
    this.status = const Value.absent(),
    this.barcode = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.scheme = const Value.absent(),
    this.partNumbering = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.groupDecalSessions = const Value.absent(),
  }) : name = Value(name),
       manufacturer = Value(manufacturer),
       reference = Value(reference),
       scale = Value(scale);
  static Insertable<Kit> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? manufacturer,
    Expression<String>? reference,
    Expression<String>? scale,
    Expression<String>? status,
    Expression<String>? barcode,
    Expression<String>? photoPath,
    Expression<String>? scheme,
    Expression<String>? partNumbering,
    Expression<DateTime>? createdAt,
    Expression<bool>? groupDecalSessions,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (manufacturer != null) 'manufacturer': manufacturer,
      if (reference != null) 'reference': reference,
      if (scale != null) 'scale': scale,
      if (status != null) 'status': status,
      if (barcode != null) 'barcode': barcode,
      if (photoPath != null) 'photo_path': photoPath,
      if (scheme != null) 'scheme': scheme,
      if (partNumbering != null) 'part_numbering': partNumbering,
      if (createdAt != null) 'created_at': createdAt,
      if (groupDecalSessions != null)
        'group_decal_sessions': groupDecalSessions,
    });
  }

  KitsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? manufacturer,
    Value<String>? reference,
    Value<String>? scale,
    Value<KitStatus>? status,
    Value<String?>? barcode,
    Value<String?>? photoPath,
    Value<String?>? scheme,
    Value<PartNumbering>? partNumbering,
    Value<DateTime>? createdAt,
    Value<bool>? groupDecalSessions,
  }) {
    return KitsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      manufacturer: manufacturer ?? this.manufacturer,
      reference: reference ?? this.reference,
      scale: scale ?? this.scale,
      status: status ?? this.status,
      barcode: barcode ?? this.barcode,
      photoPath: photoPath ?? this.photoPath,
      scheme: scheme ?? this.scheme,
      partNumbering: partNumbering ?? this.partNumbering,
      createdAt: createdAt ?? this.createdAt,
      groupDecalSessions: groupDecalSessions ?? this.groupDecalSessions,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (manufacturer.present) {
      map['manufacturer'] = Variable<String>(manufacturer.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (scale.present) {
      map['scale'] = Variable<String>(scale.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $KitsTable.$converterstatus.toSql(status.value),
      );
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (scheme.present) {
      map['scheme'] = Variable<String>(scheme.value);
    }
    if (partNumbering.present) {
      map['part_numbering'] = Variable<String>(
        $KitsTable.$converterpartNumbering.toSql(partNumbering.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (groupDecalSessions.present) {
      map['group_decal_sessions'] = Variable<bool>(groupDecalSessions.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KitsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('manufacturer: $manufacturer, ')
          ..write('reference: $reference, ')
          ..write('scale: $scale, ')
          ..write('status: $status, ')
          ..write('barcode: $barcode, ')
          ..write('photoPath: $photoPath, ')
          ..write('scheme: $scheme, ')
          ..write('partNumbering: $partNumbering, ')
          ..write('createdAt: $createdAt, ')
          ..write('groupDecalSessions: $groupDecalSessions')
          ..write(')'))
        .toString();
  }
}

class $DecalSheetsTable extends DecalSheets
    with TableInfo<$DecalSheetsTable, DecalSheet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecalSheetsTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<DecalSheetOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DecalSheetOrigin>($DecalSheetsTable.$converterorigin);
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _scaleMeta = const VerificationMeta('scale');
  @override
  late final GeneratedColumn<String> scale = GeneratedColumn<String>(
    'scale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DecalSheetState?, String>
  stockState = GeneratedColumn<String>(
    'stock_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<DecalSheetState?>($DecalSheetsTable.$converterstockStaten);
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    origin,
    brand,
    reference,
    scale,
    subject,
    stockState,
    kitId,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decal_sheets';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecalSheet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('scale')) {
      context.handle(
        _scaleMeta,
        scale.isAcceptableOrUnknown(data['scale']!, _scaleMeta),
      );
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DecalSheet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecalSheet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      origin: $DecalSheetsTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      )!,
      scale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scale'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      stockState: $DecalSheetsTable.$converterstockStaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}stock_state'],
        ),
      ),
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $DecalSheetsTable createAlias(String alias) {
    return $DecalSheetsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DecalSheetOrigin, String, String> $converterorigin =
      const EnumNameConverter<DecalSheetOrigin>(DecalSheetOrigin.values);
  static JsonTypeConverter2<DecalSheetState, String, String>
  $converterstockState = const EnumNameConverter<DecalSheetState>(
    DecalSheetState.values,
  );
  static JsonTypeConverter2<DecalSheetState?, String?, String?>
  $converterstockStaten = JsonTypeConverter2.asNullable($converterstockState);
}

class DecalSheet extends DataClass implements Insertable<DecalSheet> {
  final int id;
  final DecalSheetOrigin origin;

  /// Maker, reference, scale and subject of an aftermarket sheet; empty for
  /// the kit's own sheet.
  final String brand;
  final String reference;
  final String scale;
  final String subject;

  /// Stock state of an aftermarket sheet; null for a kit's own sheet.
  final DecalSheetState? stockState;

  /// The kit using the sheet; null for an aftermarket sheet in stock. No
  /// assignment table: a sheet has one kit at most.
  final int? kitId;
  final String? notes;
  const DecalSheet({
    required this.id,
    required this.origin,
    required this.brand,
    required this.reference,
    required this.scale,
    required this.subject,
    this.stockState,
    this.kitId,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['origin'] = Variable<String>(
        $DecalSheetsTable.$converterorigin.toSql(origin),
      );
    }
    map['brand'] = Variable<String>(brand);
    map['reference'] = Variable<String>(reference);
    map['scale'] = Variable<String>(scale);
    map['subject'] = Variable<String>(subject);
    if (!nullToAbsent || stockState != null) {
      map['stock_state'] = Variable<String>(
        $DecalSheetsTable.$converterstockStaten.toSql(stockState),
      );
    }
    if (!nullToAbsent || kitId != null) {
      map['kit_id'] = Variable<int>(kitId);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  DecalSheetsCompanion toCompanion(bool nullToAbsent) {
    return DecalSheetsCompanion(
      id: Value(id),
      origin: Value(origin),
      brand: Value(brand),
      reference: Value(reference),
      scale: Value(scale),
      subject: Value(subject),
      stockState: stockState == null && nullToAbsent
          ? const Value.absent()
          : Value(stockState),
      kitId: kitId == null && nullToAbsent
          ? const Value.absent()
          : Value(kitId),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory DecalSheet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecalSheet(
      id: serializer.fromJson<int>(json['id']),
      origin: $DecalSheetsTable.$converterorigin.fromJson(
        serializer.fromJson<String>(json['origin']),
      ),
      brand: serializer.fromJson<String>(json['brand']),
      reference: serializer.fromJson<String>(json['reference']),
      scale: serializer.fromJson<String>(json['scale']),
      subject: serializer.fromJson<String>(json['subject']),
      stockState: $DecalSheetsTable.$converterstockStaten.fromJson(
        serializer.fromJson<String?>(json['stockState']),
      ),
      kitId: serializer.fromJson<int?>(json['kitId']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'origin': serializer.toJson<String>(
        $DecalSheetsTable.$converterorigin.toJson(origin),
      ),
      'brand': serializer.toJson<String>(brand),
      'reference': serializer.toJson<String>(reference),
      'scale': serializer.toJson<String>(scale),
      'subject': serializer.toJson<String>(subject),
      'stockState': serializer.toJson<String?>(
        $DecalSheetsTable.$converterstockStaten.toJson(stockState),
      ),
      'kitId': serializer.toJson<int?>(kitId),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  DecalSheet copyWith({
    int? id,
    DecalSheetOrigin? origin,
    String? brand,
    String? reference,
    String? scale,
    String? subject,
    Value<DecalSheetState?> stockState = const Value.absent(),
    Value<int?> kitId = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => DecalSheet(
    id: id ?? this.id,
    origin: origin ?? this.origin,
    brand: brand ?? this.brand,
    reference: reference ?? this.reference,
    scale: scale ?? this.scale,
    subject: subject ?? this.subject,
    stockState: stockState.present ? stockState.value : this.stockState,
    kitId: kitId.present ? kitId.value : this.kitId,
    notes: notes.present ? notes.value : this.notes,
  );
  DecalSheet copyWithCompanion(DecalSheetsCompanion data) {
    return DecalSheet(
      id: data.id.present ? data.id.value : this.id,
      origin: data.origin.present ? data.origin.value : this.origin,
      brand: data.brand.present ? data.brand.value : this.brand,
      reference: data.reference.present ? data.reference.value : this.reference,
      scale: data.scale.present ? data.scale.value : this.scale,
      subject: data.subject.present ? data.subject.value : this.subject,
      stockState: data.stockState.present
          ? data.stockState.value
          : this.stockState,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecalSheet(')
          ..write('id: $id, ')
          ..write('origin: $origin, ')
          ..write('brand: $brand, ')
          ..write('reference: $reference, ')
          ..write('scale: $scale, ')
          ..write('subject: $subject, ')
          ..write('stockState: $stockState, ')
          ..write('kitId: $kitId, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    origin,
    brand,
    reference,
    scale,
    subject,
    stockState,
    kitId,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecalSheet &&
          other.id == this.id &&
          other.origin == this.origin &&
          other.brand == this.brand &&
          other.reference == this.reference &&
          other.scale == this.scale &&
          other.subject == this.subject &&
          other.stockState == this.stockState &&
          other.kitId == this.kitId &&
          other.notes == this.notes);
}

class DecalSheetsCompanion extends UpdateCompanion<DecalSheet> {
  final Value<int> id;
  final Value<DecalSheetOrigin> origin;
  final Value<String> brand;
  final Value<String> reference;
  final Value<String> scale;
  final Value<String> subject;
  final Value<DecalSheetState?> stockState;
  final Value<int?> kitId;
  final Value<String?> notes;
  const DecalSheetsCompanion({
    this.id = const Value.absent(),
    this.origin = const Value.absent(),
    this.brand = const Value.absent(),
    this.reference = const Value.absent(),
    this.scale = const Value.absent(),
    this.subject = const Value.absent(),
    this.stockState = const Value.absent(),
    this.kitId = const Value.absent(),
    this.notes = const Value.absent(),
  });
  DecalSheetsCompanion.insert({
    this.id = const Value.absent(),
    required DecalSheetOrigin origin,
    this.brand = const Value.absent(),
    this.reference = const Value.absent(),
    this.scale = const Value.absent(),
    this.subject = const Value.absent(),
    this.stockState = const Value.absent(),
    this.kitId = const Value.absent(),
    this.notes = const Value.absent(),
  }) : origin = Value(origin);
  static Insertable<DecalSheet> custom({
    Expression<int>? id,
    Expression<String>? origin,
    Expression<String>? brand,
    Expression<String>? reference,
    Expression<String>? scale,
    Expression<String>? subject,
    Expression<String>? stockState,
    Expression<int>? kitId,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (origin != null) 'origin': origin,
      if (brand != null) 'brand': brand,
      if (reference != null) 'reference': reference,
      if (scale != null) 'scale': scale,
      if (subject != null) 'subject': subject,
      if (stockState != null) 'stock_state': stockState,
      if (kitId != null) 'kit_id': kitId,
      if (notes != null) 'notes': notes,
    });
  }

  DecalSheetsCompanion copyWith({
    Value<int>? id,
    Value<DecalSheetOrigin>? origin,
    Value<String>? brand,
    Value<String>? reference,
    Value<String>? scale,
    Value<String>? subject,
    Value<DecalSheetState?>? stockState,
    Value<int?>? kitId,
    Value<String?>? notes,
  }) {
    return DecalSheetsCompanion(
      id: id ?? this.id,
      origin: origin ?? this.origin,
      brand: brand ?? this.brand,
      reference: reference ?? this.reference,
      scale: scale ?? this.scale,
      subject: subject ?? this.subject,
      stockState: stockState ?? this.stockState,
      kitId: kitId ?? this.kitId,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $DecalSheetsTable.$converterorigin.toSql(origin.value),
      );
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (scale.present) {
      map['scale'] = Variable<String>(scale.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (stockState.present) {
      map['stock_state'] = Variable<String>(
        $DecalSheetsTable.$converterstockStaten.toSql(stockState.value),
      );
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecalSheetsCompanion(')
          ..write('id: $id, ')
          ..write('origin: $origin, ')
          ..write('brand: $brand, ')
          ..write('reference: $reference, ')
          ..write('scale: $scale, ')
          ..write('subject: $subject, ')
          ..write('stockState: $stockState, ')
          ..write('kitId: $kitId, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $PurchaseMarksTable extends PurchaseMarks
    with TableInfo<$PurchaseMarksTable, PurchaseMark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseMarksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _paintIdMeta = const VerificationMeta(
    'paintId',
  );
  @override
  late final GeneratedColumn<int> paintId = GeneratedColumn<int>(
    'paint_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _insteadOfPaintIdMeta = const VerificationMeta(
    'insteadOfPaintId',
  );
  @override
  late final GeneratedColumn<int> insteadOfPaintId = GeneratedColumn<int>(
    'instead_of_paint_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _addedByHandMeta = const VerificationMeta(
    'addedByHand',
  );
  @override
  late final GeneratedColumn<bool> addedByHand = GeneratedColumn<bool>(
    'added_by_hand',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("added_by_hand" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _decalSheetIdMeta = const VerificationMeta(
    'decalSheetId',
  );
  @override
  late final GeneratedColumn<int> decalSheetId = GeneratedColumn<int>(
    'decal_sheet_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decal_sheets (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    paintId,
    label,
    insteadOfPaintId,
    addedByHand,
    orderedAt,
    note,
    createdAt,
    decalSheetId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_marks';
  @override
  VerificationContext validateIntegrity(
    Insertable<PurchaseMark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('paint_id')) {
      context.handle(
        _paintIdMeta,
        paintId.isAcceptableOrUnknown(data['paint_id']!, _paintIdMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('instead_of_paint_id')) {
      context.handle(
        _insteadOfPaintIdMeta,
        insteadOfPaintId.isAcceptableOrUnknown(
          data['instead_of_paint_id']!,
          _insteadOfPaintIdMeta,
        ),
      );
    }
    if (data.containsKey('added_by_hand')) {
      context.handle(
        _addedByHandMeta,
        addedByHand.isAcceptableOrUnknown(
          data['added_by_hand']!,
          _addedByHandMeta,
        ),
      );
    }
    if (data.containsKey('ordered_at')) {
      context.handle(
        _orderedAtMeta,
        orderedAt.isAcceptableOrUnknown(data['ordered_at']!, _orderedAtMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('decal_sheet_id')) {
      context.handle(
        _decalSheetIdMeta,
        decalSheetId.isAcceptableOrUnknown(
          data['decal_sheet_id']!,
          _decalSheetIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseMark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseMark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      paintId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_id'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      insteadOfPaintId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}instead_of_paint_id'],
      ),
      addedByHand: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}added_by_hand'],
      )!,
      orderedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ordered_at'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      decalSheetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}decal_sheet_id'],
      ),
    );
  }

  @override
  $PurchaseMarksTable createAlias(String alias) {
    return $PurchaseMarksTable(attachedDatabase, alias);
  }
}

class PurchaseMark extends DataClass implements Insertable<PurchaseMark> {
  final int id;
  final int? paintId;

  /// Name of a consumable, matched with the stock by name (case, accents
  /// ignored); null for a paint.
  final String? label;

  /// The paint asked for, when "Je ne trouve pas" ordered [paintId] in its
  /// place. At "Reçu", [paintId] becomes the chosen paint of its colours.
  final int? insteadOfPaintId;

  /// Put on the list by hand (a free article), not needed by a kit.
  final bool addedByHand;

  /// When it was ordered; null while it is still to buy.
  final DateTime? orderedAt;
  final String? note;
  final DateTime createdAt;

  /// An aftermarket decal sheet bought by hand (brick 10d-2), with neither
  /// [paintId] nor [label]; at "Reçu" the sheet is in stock.
  final int? decalSheetId;
  const PurchaseMark({
    required this.id,
    this.paintId,
    this.label,
    this.insteadOfPaintId,
    required this.addedByHand,
    this.orderedAt,
    this.note,
    required this.createdAt,
    this.decalSheetId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || paintId != null) {
      map['paint_id'] = Variable<int>(paintId);
    }
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    if (!nullToAbsent || insteadOfPaintId != null) {
      map['instead_of_paint_id'] = Variable<int>(insteadOfPaintId);
    }
    map['added_by_hand'] = Variable<bool>(addedByHand);
    if (!nullToAbsent || orderedAt != null) {
      map['ordered_at'] = Variable<DateTime>(orderedAt);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || decalSheetId != null) {
      map['decal_sheet_id'] = Variable<int>(decalSheetId);
    }
    return map;
  }

  PurchaseMarksCompanion toCompanion(bool nullToAbsent) {
    return PurchaseMarksCompanion(
      id: Value(id),
      paintId: paintId == null && nullToAbsent
          ? const Value.absent()
          : Value(paintId),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      insteadOfPaintId: insteadOfPaintId == null && nullToAbsent
          ? const Value.absent()
          : Value(insteadOfPaintId),
      addedByHand: Value(addedByHand),
      orderedAt: orderedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(orderedAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      decalSheetId: decalSheetId == null && nullToAbsent
          ? const Value.absent()
          : Value(decalSheetId),
    );
  }

  factory PurchaseMark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseMark(
      id: serializer.fromJson<int>(json['id']),
      paintId: serializer.fromJson<int?>(json['paintId']),
      label: serializer.fromJson<String?>(json['label']),
      insteadOfPaintId: serializer.fromJson<int?>(json['insteadOfPaintId']),
      addedByHand: serializer.fromJson<bool>(json['addedByHand']),
      orderedAt: serializer.fromJson<DateTime?>(json['orderedAt']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      decalSheetId: serializer.fromJson<int?>(json['decalSheetId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'paintId': serializer.toJson<int?>(paintId),
      'label': serializer.toJson<String?>(label),
      'insteadOfPaintId': serializer.toJson<int?>(insteadOfPaintId),
      'addedByHand': serializer.toJson<bool>(addedByHand),
      'orderedAt': serializer.toJson<DateTime?>(orderedAt),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'decalSheetId': serializer.toJson<int?>(decalSheetId),
    };
  }

  PurchaseMark copyWith({
    int? id,
    Value<int?> paintId = const Value.absent(),
    Value<String?> label = const Value.absent(),
    Value<int?> insteadOfPaintId = const Value.absent(),
    bool? addedByHand,
    Value<DateTime?> orderedAt = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    Value<int?> decalSheetId = const Value.absent(),
  }) => PurchaseMark(
    id: id ?? this.id,
    paintId: paintId.present ? paintId.value : this.paintId,
    label: label.present ? label.value : this.label,
    insteadOfPaintId: insteadOfPaintId.present
        ? insteadOfPaintId.value
        : this.insteadOfPaintId,
    addedByHand: addedByHand ?? this.addedByHand,
    orderedAt: orderedAt.present ? orderedAt.value : this.orderedAt,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    decalSheetId: decalSheetId.present ? decalSheetId.value : this.decalSheetId,
  );
  PurchaseMark copyWithCompanion(PurchaseMarksCompanion data) {
    return PurchaseMark(
      id: data.id.present ? data.id.value : this.id,
      paintId: data.paintId.present ? data.paintId.value : this.paintId,
      label: data.label.present ? data.label.value : this.label,
      insteadOfPaintId: data.insteadOfPaintId.present
          ? data.insteadOfPaintId.value
          : this.insteadOfPaintId,
      addedByHand: data.addedByHand.present
          ? data.addedByHand.value
          : this.addedByHand,
      orderedAt: data.orderedAt.present ? data.orderedAt.value : this.orderedAt,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      decalSheetId: data.decalSheetId.present
          ? data.decalSheetId.value
          : this.decalSheetId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseMark(')
          ..write('id: $id, ')
          ..write('paintId: $paintId, ')
          ..write('label: $label, ')
          ..write('insteadOfPaintId: $insteadOfPaintId, ')
          ..write('addedByHand: $addedByHand, ')
          ..write('orderedAt: $orderedAt, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('decalSheetId: $decalSheetId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    paintId,
    label,
    insteadOfPaintId,
    addedByHand,
    orderedAt,
    note,
    createdAt,
    decalSheetId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseMark &&
          other.id == this.id &&
          other.paintId == this.paintId &&
          other.label == this.label &&
          other.insteadOfPaintId == this.insteadOfPaintId &&
          other.addedByHand == this.addedByHand &&
          other.orderedAt == this.orderedAt &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.decalSheetId == this.decalSheetId);
}

class PurchaseMarksCompanion extends UpdateCompanion<PurchaseMark> {
  final Value<int> id;
  final Value<int?> paintId;
  final Value<String?> label;
  final Value<int?> insteadOfPaintId;
  final Value<bool> addedByHand;
  final Value<DateTime?> orderedAt;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<int?> decalSheetId;
  const PurchaseMarksCompanion({
    this.id = const Value.absent(),
    this.paintId = const Value.absent(),
    this.label = const Value.absent(),
    this.insteadOfPaintId = const Value.absent(),
    this.addedByHand = const Value.absent(),
    this.orderedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.decalSheetId = const Value.absent(),
  });
  PurchaseMarksCompanion.insert({
    this.id = const Value.absent(),
    this.paintId = const Value.absent(),
    this.label = const Value.absent(),
    this.insteadOfPaintId = const Value.absent(),
    this.addedByHand = const Value.absent(),
    this.orderedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.decalSheetId = const Value.absent(),
  });
  static Insertable<PurchaseMark> custom({
    Expression<int>? id,
    Expression<int>? paintId,
    Expression<String>? label,
    Expression<int>? insteadOfPaintId,
    Expression<bool>? addedByHand,
    Expression<DateTime>? orderedAt,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<int>? decalSheetId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paintId != null) 'paint_id': paintId,
      if (label != null) 'label': label,
      if (insteadOfPaintId != null) 'instead_of_paint_id': insteadOfPaintId,
      if (addedByHand != null) 'added_by_hand': addedByHand,
      if (orderedAt != null) 'ordered_at': orderedAt,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (decalSheetId != null) 'decal_sheet_id': decalSheetId,
    });
  }

  PurchaseMarksCompanion copyWith({
    Value<int>? id,
    Value<int?>? paintId,
    Value<String?>? label,
    Value<int?>? insteadOfPaintId,
    Value<bool>? addedByHand,
    Value<DateTime?>? orderedAt,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<int?>? decalSheetId,
  }) {
    return PurchaseMarksCompanion(
      id: id ?? this.id,
      paintId: paintId ?? this.paintId,
      label: label ?? this.label,
      insteadOfPaintId: insteadOfPaintId ?? this.insteadOfPaintId,
      addedByHand: addedByHand ?? this.addedByHand,
      orderedAt: orderedAt ?? this.orderedAt,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      decalSheetId: decalSheetId ?? this.decalSheetId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (paintId.present) {
      map['paint_id'] = Variable<int>(paintId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (insteadOfPaintId.present) {
      map['instead_of_paint_id'] = Variable<int>(insteadOfPaintId.value);
    }
    if (addedByHand.present) {
      map['added_by_hand'] = Variable<bool>(addedByHand.value);
    }
    if (orderedAt.present) {
      map['ordered_at'] = Variable<DateTime>(orderedAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (decalSheetId.present) {
      map['decal_sheet_id'] = Variable<int>(decalSheetId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseMarksCompanion(')
          ..write('id: $id, ')
          ..write('paintId: $paintId, ')
          ..write('label: $label, ')
          ..write('insteadOfPaintId: $insteadOfPaintId, ')
          ..write('addedByHand: $addedByHand, ')
          ..write('orderedAt: $orderedAt, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('decalSheetId: $decalSheetId')
          ..write(')'))
        .toString();
  }
}

class $KitBrandsTable extends KitBrands
    with TableInfo<$KitBrandsTable, KitBrand> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KitBrandsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kit_brands';
  @override
  VerificationContext validateIntegrity(
    Insertable<KitBrand> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KitBrand map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KitBrand(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $KitBrandsTable createAlias(String alias) {
    return $KitBrandsTable(attachedDatabase, alias);
  }
}

class KitBrand extends DataClass implements Insertable<KitBrand> {
  final int id;
  final String name;
  const KitBrand({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  KitBrandsCompanion toCompanion(bool nullToAbsent) {
    return KitBrandsCompanion(id: Value(id), name: Value(name));
  }

  factory KitBrand.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KitBrand(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  KitBrand copyWith({int? id, String? name}) =>
      KitBrand(id: id ?? this.id, name: name ?? this.name);
  KitBrand copyWithCompanion(KitBrandsCompanion data) {
    return KitBrand(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KitBrand(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KitBrand && other.id == this.id && other.name == this.name);
}

class KitBrandsCompanion extends UpdateCompanion<KitBrand> {
  final Value<int> id;
  final Value<String> name;
  const KitBrandsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
  });
  KitBrandsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
  }) : name = Value(name);
  static Insertable<KitBrand> custom({
    Expression<int>? id,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
    });
  }

  KitBrandsCompanion copyWith({Value<int>? id, Value<String>? name}) {
    return KitBrandsCompanion(id: id ?? this.id, name: name ?? this.name);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KitBrandsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $ManualPagesTable extends ManualPages
    with TableInfo<$ManualPagesTable, ManualPage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ManualPagesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageNumberMeta = const VerificationMeta(
    'pageNumber',
  );
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
    'page_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imageWidthMeta = const VerificationMeta(
    'imageWidth',
  );
  @override
  late final GeneratedColumn<int> imageWidth = GeneratedColumn<int>(
    'image_width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _imageHeightMeta = const VerificationMeta(
    'imageHeight',
  );
  @override
  late final GeneratedColumn<int> imageHeight = GeneratedColumn<int>(
    'image_height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _annotationsMeta = const VerificationMeta(
    'annotations',
  );
  @override
  late final GeneratedColumn<String> annotations = GeneratedColumn<String>(
    'annotations',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verifiedAtMeta = const VerificationMeta(
    'verifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> verifiedAt = GeneratedColumn<DateTime>(
    'verified_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _decalSheetIdMeta = const VerificationMeta(
    'decalSheetId',
  );
  @override
  late final GeneratedColumn<int> decalSheetId = GeneratedColumn<int>(
    'decal_sheet_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decal_sheets (id) ON DELETE SET NULL',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    pageNumber,
    imagePath,
    imageWidth,
    imageHeight,
    annotations,
    verifiedAt,
    decalSheetId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manual_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<ManualPage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
        _pageNumberMeta,
        pageNumber.isAcceptableOrUnknown(data['page_number']!, _pageNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    } else if (isInserting) {
      context.missing(_imagePathMeta);
    }
    if (data.containsKey('image_width')) {
      context.handle(
        _imageWidthMeta,
        imageWidth.isAcceptableOrUnknown(data['image_width']!, _imageWidthMeta),
      );
    }
    if (data.containsKey('image_height')) {
      context.handle(
        _imageHeightMeta,
        imageHeight.isAcceptableOrUnknown(
          data['image_height']!,
          _imageHeightMeta,
        ),
      );
    }
    if (data.containsKey('annotations')) {
      context.handle(
        _annotationsMeta,
        annotations.isAcceptableOrUnknown(
          data['annotations']!,
          _annotationsMeta,
        ),
      );
    }
    if (data.containsKey('verified_at')) {
      context.handle(
        _verifiedAtMeta,
        verifiedAt.isAcceptableOrUnknown(data['verified_at']!, _verifiedAtMeta),
      );
    }
    if (data.containsKey('decal_sheet_id')) {
      context.handle(
        _decalSheetIdMeta,
        decalSheetId.isAcceptableOrUnknown(
          data['decal_sheet_id']!,
          _decalSheetIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kitId, pageNumber},
  ];
  @override
  ManualPage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ManualPage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      pageNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_number'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      )!,
      imageWidth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}image_width'],
      )!,
      imageHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}image_height'],
      )!,
      annotations: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}annotations'],
      ),
      verifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}verified_at'],
      ),
      decalSheetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}decal_sheet_id'],
      ),
    );
  }

  @override
  $ManualPagesTable createAlias(String alias) {
    return $ManualPagesTable(attachedDatabase, alias);
  }
}

class ManualPage extends DataClass implements Insertable<ManualPage> {
  final int id;
  final int kitId;

  /// Display order, starting at 1.
  final int pageNumber;

  /// Image file, relative to the app's files folder (see PhotoStore).
  final String imagePath;

  /// Image size in pixels, to keep annotations aligned with the page.
  final int imageWidth;
  final int imageHeight;

  /// Stylus annotation layer as JSON (see features/manual/annotations.dart),
  /// null when empty. The page image itself is never modified by it.
  final String? annotations;

  /// When Eric marked every marker of the page (PageMarkers): only such
  /// pages are exported to train the detector. Null: not checked.
  final DateTime? verifiedAt;

  /// The aftermarket decal sheet whose marking notice this page is (brick
  /// 10d-2): it leaves the kit with the sheet. Null for the kit's manual.
  final int? decalSheetId;
  const ManualPage({
    required this.id,
    required this.kitId,
    required this.pageNumber,
    required this.imagePath,
    required this.imageWidth,
    required this.imageHeight,
    this.annotations,
    this.verifiedAt,
    this.decalSheetId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    map['page_number'] = Variable<int>(pageNumber);
    map['image_path'] = Variable<String>(imagePath);
    map['image_width'] = Variable<int>(imageWidth);
    map['image_height'] = Variable<int>(imageHeight);
    if (!nullToAbsent || annotations != null) {
      map['annotations'] = Variable<String>(annotations);
    }
    if (!nullToAbsent || verifiedAt != null) {
      map['verified_at'] = Variable<DateTime>(verifiedAt);
    }
    if (!nullToAbsent || decalSheetId != null) {
      map['decal_sheet_id'] = Variable<int>(decalSheetId);
    }
    return map;
  }

  ManualPagesCompanion toCompanion(bool nullToAbsent) {
    return ManualPagesCompanion(
      id: Value(id),
      kitId: Value(kitId),
      pageNumber: Value(pageNumber),
      imagePath: Value(imagePath),
      imageWidth: Value(imageWidth),
      imageHeight: Value(imageHeight),
      annotations: annotations == null && nullToAbsent
          ? const Value.absent()
          : Value(annotations),
      verifiedAt: verifiedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(verifiedAt),
      decalSheetId: decalSheetId == null && nullToAbsent
          ? const Value.absent()
          : Value(decalSheetId),
    );
  }

  factory ManualPage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ManualPage(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      imagePath: serializer.fromJson<String>(json['imagePath']),
      imageWidth: serializer.fromJson<int>(json['imageWidth']),
      imageHeight: serializer.fromJson<int>(json['imageHeight']),
      annotations: serializer.fromJson<String?>(json['annotations']),
      verifiedAt: serializer.fromJson<DateTime?>(json['verifiedAt']),
      decalSheetId: serializer.fromJson<int?>(json['decalSheetId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'imagePath': serializer.toJson<String>(imagePath),
      'imageWidth': serializer.toJson<int>(imageWidth),
      'imageHeight': serializer.toJson<int>(imageHeight),
      'annotations': serializer.toJson<String?>(annotations),
      'verifiedAt': serializer.toJson<DateTime?>(verifiedAt),
      'decalSheetId': serializer.toJson<int?>(decalSheetId),
    };
  }

  ManualPage copyWith({
    int? id,
    int? kitId,
    int? pageNumber,
    String? imagePath,
    int? imageWidth,
    int? imageHeight,
    Value<String?> annotations = const Value.absent(),
    Value<DateTime?> verifiedAt = const Value.absent(),
    Value<int?> decalSheetId = const Value.absent(),
  }) => ManualPage(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    pageNumber: pageNumber ?? this.pageNumber,
    imagePath: imagePath ?? this.imagePath,
    imageWidth: imageWidth ?? this.imageWidth,
    imageHeight: imageHeight ?? this.imageHeight,
    annotations: annotations.present ? annotations.value : this.annotations,
    verifiedAt: verifiedAt.present ? verifiedAt.value : this.verifiedAt,
    decalSheetId: decalSheetId.present ? decalSheetId.value : this.decalSheetId,
  );
  ManualPage copyWithCompanion(ManualPagesCompanion data) {
    return ManualPage(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      pageNumber: data.pageNumber.present
          ? data.pageNumber.value
          : this.pageNumber,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      imageWidth: data.imageWidth.present
          ? data.imageWidth.value
          : this.imageWidth,
      imageHeight: data.imageHeight.present
          ? data.imageHeight.value
          : this.imageHeight,
      annotations: data.annotations.present
          ? data.annotations.value
          : this.annotations,
      verifiedAt: data.verifiedAt.present
          ? data.verifiedAt.value
          : this.verifiedAt,
      decalSheetId: data.decalSheetId.present
          ? data.decalSheetId.value
          : this.decalSheetId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ManualPage(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('imagePath: $imagePath, ')
          ..write('imageWidth: $imageWidth, ')
          ..write('imageHeight: $imageHeight, ')
          ..write('annotations: $annotations, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('decalSheetId: $decalSheetId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kitId,
    pageNumber,
    imagePath,
    imageWidth,
    imageHeight,
    annotations,
    verifiedAt,
    decalSheetId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ManualPage &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.pageNumber == this.pageNumber &&
          other.imagePath == this.imagePath &&
          other.imageWidth == this.imageWidth &&
          other.imageHeight == this.imageHeight &&
          other.annotations == this.annotations &&
          other.verifiedAt == this.verifiedAt &&
          other.decalSheetId == this.decalSheetId);
}

class ManualPagesCompanion extends UpdateCompanion<ManualPage> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int> pageNumber;
  final Value<String> imagePath;
  final Value<int> imageWidth;
  final Value<int> imageHeight;
  final Value<String?> annotations;
  final Value<DateTime?> verifiedAt;
  final Value<int?> decalSheetId;
  const ManualPagesCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.imageWidth = const Value.absent(),
    this.imageHeight = const Value.absent(),
    this.annotations = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.decalSheetId = const Value.absent(),
  });
  ManualPagesCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    required int pageNumber,
    required String imagePath,
    this.imageWidth = const Value.absent(),
    this.imageHeight = const Value.absent(),
    this.annotations = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.decalSheetId = const Value.absent(),
  }) : kitId = Value(kitId),
       pageNumber = Value(pageNumber),
       imagePath = Value(imagePath);
  static Insertable<ManualPage> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? pageNumber,
    Expression<String>? imagePath,
    Expression<int>? imageWidth,
    Expression<int>? imageHeight,
    Expression<String>? annotations,
    Expression<DateTime>? verifiedAt,
    Expression<int>? decalSheetId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (imagePath != null) 'image_path': imagePath,
      if (imageWidth != null) 'image_width': imageWidth,
      if (imageHeight != null) 'image_height': imageHeight,
      if (annotations != null) 'annotations': annotations,
      if (verifiedAt != null) 'verified_at': verifiedAt,
      if (decalSheetId != null) 'decal_sheet_id': decalSheetId,
    });
  }

  ManualPagesCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int>? pageNumber,
    Value<String>? imagePath,
    Value<int>? imageWidth,
    Value<int>? imageHeight,
    Value<String?>? annotations,
    Value<DateTime?>? verifiedAt,
    Value<int?>? decalSheetId,
  }) {
    return ManualPagesCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      pageNumber: pageNumber ?? this.pageNumber,
      imagePath: imagePath ?? this.imagePath,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
      annotations: annotations ?? this.annotations,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      decalSheetId: decalSheetId ?? this.decalSheetId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (imageWidth.present) {
      map['image_width'] = Variable<int>(imageWidth.value);
    }
    if (imageHeight.present) {
      map['image_height'] = Variable<int>(imageHeight.value);
    }
    if (annotations.present) {
      map['annotations'] = Variable<String>(annotations.value);
    }
    if (verifiedAt.present) {
      map['verified_at'] = Variable<DateTime>(verifiedAt.value);
    }
    if (decalSheetId.present) {
      map['decal_sheet_id'] = Variable<int>(decalSheetId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ManualPagesCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('imagePath: $imagePath, ')
          ..write('imageWidth: $imageWidth, ')
          ..write('imageHeight: $imageHeight, ')
          ..write('annotations: $annotations, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('decalSheetId: $decalSheetId')
          ..write(')'))
        .toString();
  }
}

class $BuildStepsTable extends BuildSteps
    with TableInfo<$BuildStepsTable, BuildStep> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BuildStepsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<StepKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(StepKind.assembly.name),
      ).withConverter<StepKind>($BuildStepsTable.$converterkind);
  static const VerificationMeta _schemeMeta = const VerificationMeta('scheme');
  @override
  late final GeneratedColumn<String> scheme = GeneratedColumn<String>(
    'scheme',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDoneMeta = const VerificationMeta('isDone');
  @override
  late final GeneratedColumn<bool> isDone = GeneratedColumn<bool>(
    'is_done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _startsSubassemblyMeta = const VerificationMeta(
    'startsSubassembly',
  );
  @override
  late final GeneratedColumn<bool> startsSubassembly = GeneratedColumn<bool>(
    'starts_subassembly',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("starts_subassembly" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _mountAfterStepIdMeta = const VerificationMeta(
    'mountAfterStepId',
  );
  @override
  late final GeneratedColumn<int> mountAfterStepId = GeneratedColumn<int>(
    'mount_after_step_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    number,
    kind,
    scheme,
    isDone,
    startsSubassembly,
    mountAfterStepId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'build_steps';
  @override
  VerificationContext validateIntegrity(
    Insertable<BuildStep> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('scheme')) {
      context.handle(
        _schemeMeta,
        scheme.isAcceptableOrUnknown(data['scheme']!, _schemeMeta),
      );
    }
    if (data.containsKey('is_done')) {
      context.handle(
        _isDoneMeta,
        isDone.isAcceptableOrUnknown(data['is_done']!, _isDoneMeta),
      );
    }
    if (data.containsKey('starts_subassembly')) {
      context.handle(
        _startsSubassemblyMeta,
        startsSubassembly.isAcceptableOrUnknown(
          data['starts_subassembly']!,
          _startsSubassemblyMeta,
        ),
      );
    }
    if (data.containsKey('mount_after_step_id')) {
      context.handle(
        _mountAfterStepIdMeta,
        mountAfterStepId.isAcceptableOrUnknown(
          data['mount_after_step_id']!,
          _mountAfterStepIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kitId, number},
  ];
  @override
  BuildStep map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BuildStep(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      kind: $BuildStepsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      scheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheme'],
      ),
      isDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_done'],
      )!,
      startsSubassembly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}starts_subassembly'],
      )!,
      mountAfterStepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mount_after_step_id'],
      ),
    );
  }

  @override
  $BuildStepsTable createAlias(String alias) {
    return $BuildStepsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<StepKind, String, String> $converterkind =
      const EnumNameConverter<StepKind>(StepKind.values);
}

class BuildStep extends DataClass implements Insertable<BuildStep> {
  final int id;
  final int kitId;

  /// Assembly steps: 1 to N, always continuous. Marking steps: from
  /// [markingStepBase] up, never shown, out of the way of the renumbering.
  final int number;

  /// Assembly or final marking (brick 10). A marking step has one zone
  /// covering the whole of each of its pages.
  final StepKind kind;

  /// Scheme of a marking step (A, B…); null for all schemes, and for an
  /// assembly step.
  final String? scheme;
  final bool isDone;

  /// The step starts a sub-assembly from loose parts instead of going on
  /// from the step before (ergonomics lot 7).
  final bool startsSubassembly;

  /// Eric's own assembly order (ergonomics lot 8), set on the first step of
  /// a sub-assembly only: the whole sub-assembly is built right after this
  /// step. Null keeps the manual's order. No foreign key, like
  /// [PlacementColours.paintAfterStepId]: a step gone, or no longer before
  /// the step taking the sub-assembly up, reads as the manual's order.
  final int? mountAfterStepId;
  const BuildStep({
    required this.id,
    required this.kitId,
    required this.number,
    required this.kind,
    this.scheme,
    required this.isDone,
    required this.startsSubassembly,
    this.mountAfterStepId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    map['number'] = Variable<int>(number);
    {
      map['kind'] = Variable<String>(
        $BuildStepsTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || scheme != null) {
      map['scheme'] = Variable<String>(scheme);
    }
    map['is_done'] = Variable<bool>(isDone);
    map['starts_subassembly'] = Variable<bool>(startsSubassembly);
    if (!nullToAbsent || mountAfterStepId != null) {
      map['mount_after_step_id'] = Variable<int>(mountAfterStepId);
    }
    return map;
  }

  BuildStepsCompanion toCompanion(bool nullToAbsent) {
    return BuildStepsCompanion(
      id: Value(id),
      kitId: Value(kitId),
      number: Value(number),
      kind: Value(kind),
      scheme: scheme == null && nullToAbsent
          ? const Value.absent()
          : Value(scheme),
      isDone: Value(isDone),
      startsSubassembly: Value(startsSubassembly),
      mountAfterStepId: mountAfterStepId == null && nullToAbsent
          ? const Value.absent()
          : Value(mountAfterStepId),
    );
  }

  factory BuildStep.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BuildStep(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      number: serializer.fromJson<int>(json['number']),
      kind: $BuildStepsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      scheme: serializer.fromJson<String?>(json['scheme']),
      isDone: serializer.fromJson<bool>(json['isDone']),
      startsSubassembly: serializer.fromJson<bool>(json['startsSubassembly']),
      mountAfterStepId: serializer.fromJson<int?>(json['mountAfterStepId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'number': serializer.toJson<int>(number),
      'kind': serializer.toJson<String>(
        $BuildStepsTable.$converterkind.toJson(kind),
      ),
      'scheme': serializer.toJson<String?>(scheme),
      'isDone': serializer.toJson<bool>(isDone),
      'startsSubassembly': serializer.toJson<bool>(startsSubassembly),
      'mountAfterStepId': serializer.toJson<int?>(mountAfterStepId),
    };
  }

  BuildStep copyWith({
    int? id,
    int? kitId,
    int? number,
    StepKind? kind,
    Value<String?> scheme = const Value.absent(),
    bool? isDone,
    bool? startsSubassembly,
    Value<int?> mountAfterStepId = const Value.absent(),
  }) => BuildStep(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    number: number ?? this.number,
    kind: kind ?? this.kind,
    scheme: scheme.present ? scheme.value : this.scheme,
    isDone: isDone ?? this.isDone,
    startsSubassembly: startsSubassembly ?? this.startsSubassembly,
    mountAfterStepId: mountAfterStepId.present
        ? mountAfterStepId.value
        : this.mountAfterStepId,
  );
  BuildStep copyWithCompanion(BuildStepsCompanion data) {
    return BuildStep(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      number: data.number.present ? data.number.value : this.number,
      kind: data.kind.present ? data.kind.value : this.kind,
      scheme: data.scheme.present ? data.scheme.value : this.scheme,
      isDone: data.isDone.present ? data.isDone.value : this.isDone,
      startsSubassembly: data.startsSubassembly.present
          ? data.startsSubassembly.value
          : this.startsSubassembly,
      mountAfterStepId: data.mountAfterStepId.present
          ? data.mountAfterStepId.value
          : this.mountAfterStepId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BuildStep(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('number: $number, ')
          ..write('kind: $kind, ')
          ..write('scheme: $scheme, ')
          ..write('isDone: $isDone, ')
          ..write('startsSubassembly: $startsSubassembly, ')
          ..write('mountAfterStepId: $mountAfterStepId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kitId,
    number,
    kind,
    scheme,
    isDone,
    startsSubassembly,
    mountAfterStepId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuildStep &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.number == this.number &&
          other.kind == this.kind &&
          other.scheme == this.scheme &&
          other.isDone == this.isDone &&
          other.startsSubassembly == this.startsSubassembly &&
          other.mountAfterStepId == this.mountAfterStepId);
}

class BuildStepsCompanion extends UpdateCompanion<BuildStep> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int> number;
  final Value<StepKind> kind;
  final Value<String?> scheme;
  final Value<bool> isDone;
  final Value<bool> startsSubassembly;
  final Value<int?> mountAfterStepId;
  const BuildStepsCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.number = const Value.absent(),
    this.kind = const Value.absent(),
    this.scheme = const Value.absent(),
    this.isDone = const Value.absent(),
    this.startsSubassembly = const Value.absent(),
    this.mountAfterStepId = const Value.absent(),
  });
  BuildStepsCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    required int number,
    this.kind = const Value.absent(),
    this.scheme = const Value.absent(),
    this.isDone = const Value.absent(),
    this.startsSubassembly = const Value.absent(),
    this.mountAfterStepId = const Value.absent(),
  }) : kitId = Value(kitId),
       number = Value(number);
  static Insertable<BuildStep> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? number,
    Expression<String>? kind,
    Expression<String>? scheme,
    Expression<bool>? isDone,
    Expression<bool>? startsSubassembly,
    Expression<int>? mountAfterStepId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (number != null) 'number': number,
      if (kind != null) 'kind': kind,
      if (scheme != null) 'scheme': scheme,
      if (isDone != null) 'is_done': isDone,
      if (startsSubassembly != null) 'starts_subassembly': startsSubassembly,
      if (mountAfterStepId != null) 'mount_after_step_id': mountAfterStepId,
    });
  }

  BuildStepsCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int>? number,
    Value<StepKind>? kind,
    Value<String?>? scheme,
    Value<bool>? isDone,
    Value<bool>? startsSubassembly,
    Value<int?>? mountAfterStepId,
  }) {
    return BuildStepsCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      number: number ?? this.number,
      kind: kind ?? this.kind,
      scheme: scheme ?? this.scheme,
      isDone: isDone ?? this.isDone,
      startsSubassembly: startsSubassembly ?? this.startsSubassembly,
      mountAfterStepId: mountAfterStepId ?? this.mountAfterStepId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $BuildStepsTable.$converterkind.toSql(kind.value),
      );
    }
    if (scheme.present) {
      map['scheme'] = Variable<String>(scheme.value);
    }
    if (isDone.present) {
      map['is_done'] = Variable<bool>(isDone.value);
    }
    if (startsSubassembly.present) {
      map['starts_subassembly'] = Variable<bool>(startsSubassembly.value);
    }
    if (mountAfterStepId.present) {
      map['mount_after_step_id'] = Variable<int>(mountAfterStepId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BuildStepsCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('number: $number, ')
          ..write('kind: $kind, ')
          ..write('scheme: $scheme, ')
          ..write('isDone: $isDone, ')
          ..write('startsSubassembly: $startsSubassembly, ')
          ..write('mountAfterStepId: $mountAfterStepId')
          ..write(')'))
        .toString();
  }
}

class $StepZonesTable extends StepZones
    with TableInfo<$StepZonesTable, StepZone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StepZonesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<int> stepId = GeneratedColumn<int>(
    'step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES build_steps (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _leftMeta = const VerificationMeta('left');
  @override
  late final GeneratedColumn<double> left = GeneratedColumn<double>(
    'left',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topMeta = const VerificationMeta('top');
  @override
  late final GeneratedColumn<double> top = GeneratedColumn<double>(
    'top',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isProposedMeta = const VerificationMeta(
    'isProposed',
  );
  @override
  late final GeneratedColumn<bool> isProposed = GeneratedColumn<bool>(
    'is_proposed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_proposed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isVerifiedMeta = const VerificationMeta(
    'isVerified',
  );
  @override
  late final GeneratedColumn<bool> isVerified = GeneratedColumn<bool>(
    'is_verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_verified" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stepId,
    pageId,
    left,
    top,
    width,
    height,
    isProposed,
    isVerified,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'step_zones';
  @override
  VerificationContext validateIntegrity(
    Insertable<StepZone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stepIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('left')) {
      context.handle(
        _leftMeta,
        left.isAcceptableOrUnknown(data['left']!, _leftMeta),
      );
    } else if (isInserting) {
      context.missing(_leftMeta);
    }
    if (data.containsKey('top')) {
      context.handle(
        _topMeta,
        top.isAcceptableOrUnknown(data['top']!, _topMeta),
      );
    } else if (isInserting) {
      context.missing(_topMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('is_proposed')) {
      context.handle(
        _isProposedMeta,
        isProposed.isAcceptableOrUnknown(data['is_proposed']!, _isProposedMeta),
      );
    }
    if (data.containsKey('is_verified')) {
      context.handle(
        _isVerifiedMeta,
        isVerified.isAcceptableOrUnknown(data['is_verified']!, _isVerifiedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StepZone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StepZone(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      left: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}left'],
      )!,
      top: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      isProposed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_proposed'],
      )!,
      isVerified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_verified'],
      )!,
    );
  }

  @override
  $StepZonesTable createAlias(String alias) {
    return $StepZonesTable(attachedDatabase, alias);
  }
}

class StepZone extends DataClass implements Insertable<StepZone> {
  final int id;
  final int stepId;
  final int pageId;
  final double left;
  final double top;
  final double width;
  final double height;

  /// Proposed by the automatic reading (brick 7) and not checked by Eric
  /// yet. Any change by Eric makes it his own (false).
  final bool isProposed;

  /// Eric checked the step on this page: every colour mark and part is
  /// placed (brick 7d). Set on all the zones of a step at once.
  final bool isVerified;
  const StepZone({
    required this.id,
    required this.stepId,
    required this.pageId,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.isProposed,
    required this.isVerified,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['step_id'] = Variable<int>(stepId);
    map['page_id'] = Variable<int>(pageId);
    map['left'] = Variable<double>(left);
    map['top'] = Variable<double>(top);
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    map['is_proposed'] = Variable<bool>(isProposed);
    map['is_verified'] = Variable<bool>(isVerified);
    return map;
  }

  StepZonesCompanion toCompanion(bool nullToAbsent) {
    return StepZonesCompanion(
      id: Value(id),
      stepId: Value(stepId),
      pageId: Value(pageId),
      left: Value(left),
      top: Value(top),
      width: Value(width),
      height: Value(height),
      isProposed: Value(isProposed),
      isVerified: Value(isVerified),
    );
  }

  factory StepZone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StepZone(
      id: serializer.fromJson<int>(json['id']),
      stepId: serializer.fromJson<int>(json['stepId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      left: serializer.fromJson<double>(json['left']),
      top: serializer.fromJson<double>(json['top']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      isProposed: serializer.fromJson<bool>(json['isProposed']),
      isVerified: serializer.fromJson<bool>(json['isVerified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'stepId': serializer.toJson<int>(stepId),
      'pageId': serializer.toJson<int>(pageId),
      'left': serializer.toJson<double>(left),
      'top': serializer.toJson<double>(top),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'isProposed': serializer.toJson<bool>(isProposed),
      'isVerified': serializer.toJson<bool>(isVerified),
    };
  }

  StepZone copyWith({
    int? id,
    int? stepId,
    int? pageId,
    double? left,
    double? top,
    double? width,
    double? height,
    bool? isProposed,
    bool? isVerified,
  }) => StepZone(
    id: id ?? this.id,
    stepId: stepId ?? this.stepId,
    pageId: pageId ?? this.pageId,
    left: left ?? this.left,
    top: top ?? this.top,
    width: width ?? this.width,
    height: height ?? this.height,
    isProposed: isProposed ?? this.isProposed,
    isVerified: isVerified ?? this.isVerified,
  );
  StepZone copyWithCompanion(StepZonesCompanion data) {
    return StepZone(
      id: data.id.present ? data.id.value : this.id,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      left: data.left.present ? data.left.value : this.left,
      top: data.top.present ? data.top.value : this.top,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      isProposed: data.isProposed.present
          ? data.isProposed.value
          : this.isProposed,
      isVerified: data.isVerified.present
          ? data.isVerified.value
          : this.isVerified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StepZone(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('pageId: $pageId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('isProposed: $isProposed, ')
          ..write('isVerified: $isVerified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    stepId,
    pageId,
    left,
    top,
    width,
    height,
    isProposed,
    isVerified,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StepZone &&
          other.id == this.id &&
          other.stepId == this.stepId &&
          other.pageId == this.pageId &&
          other.left == this.left &&
          other.top == this.top &&
          other.width == this.width &&
          other.height == this.height &&
          other.isProposed == this.isProposed &&
          other.isVerified == this.isVerified);
}

class StepZonesCompanion extends UpdateCompanion<StepZone> {
  final Value<int> id;
  final Value<int> stepId;
  final Value<int> pageId;
  final Value<double> left;
  final Value<double> top;
  final Value<double> width;
  final Value<double> height;
  final Value<bool> isProposed;
  final Value<bool> isVerified;
  const StepZonesCompanion({
    this.id = const Value.absent(),
    this.stepId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.isProposed = const Value.absent(),
    this.isVerified = const Value.absent(),
  });
  StepZonesCompanion.insert({
    this.id = const Value.absent(),
    required int stepId,
    required int pageId,
    required double left,
    required double top,
    required double width,
    required double height,
    this.isProposed = const Value.absent(),
    this.isVerified = const Value.absent(),
  }) : stepId = Value(stepId),
       pageId = Value(pageId),
       left = Value(left),
       top = Value(top),
       width = Value(width),
       height = Value(height);
  static Insertable<StepZone> custom({
    Expression<int>? id,
    Expression<int>? stepId,
    Expression<int>? pageId,
    Expression<double>? left,
    Expression<double>? top,
    Expression<double>? width,
    Expression<double>? height,
    Expression<bool>? isProposed,
    Expression<bool>? isVerified,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stepId != null) 'step_id': stepId,
      if (pageId != null) 'page_id': pageId,
      if (left != null) 'left': left,
      if (top != null) 'top': top,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (isProposed != null) 'is_proposed': isProposed,
      if (isVerified != null) 'is_verified': isVerified,
    });
  }

  StepZonesCompanion copyWith({
    Value<int>? id,
    Value<int>? stepId,
    Value<int>? pageId,
    Value<double>? left,
    Value<double>? top,
    Value<double>? width,
    Value<double>? height,
    Value<bool>? isProposed,
    Value<bool>? isVerified,
  }) {
    return StepZonesCompanion(
      id: id ?? this.id,
      stepId: stepId ?? this.stepId,
      pageId: pageId ?? this.pageId,
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
      isProposed: isProposed ?? this.isProposed,
      isVerified: isVerified ?? this.isVerified,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<int>(stepId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (left.present) {
      map['left'] = Variable<double>(left.value);
    }
    if (top.present) {
      map['top'] = Variable<double>(top.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (isProposed.present) {
      map['is_proposed'] = Variable<bool>(isProposed.value);
    }
    if (isVerified.present) {
      map['is_verified'] = Variable<bool>(isVerified.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StepZonesCompanion(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('pageId: $pageId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('isProposed: $isProposed, ')
          ..write('isVerified: $isVerified')
          ..write(')'))
        .toString();
  }
}

class $StepLinksTable extends StepLinks
    with TableInfo<$StepLinksTable, StepLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StepLinksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<int> stepId = GeneratedColumn<int>(
    'step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES build_steps (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fromStepIdMeta = const VerificationMeta(
    'fromStepId',
  );
  @override
  late final GeneratedColumn<int> fromStepId = GeneratedColumn<int>(
    'from_step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES build_steps (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _leftMeta = const VerificationMeta('left');
  @override
  late final GeneratedColumn<double> left = GeneratedColumn<double>(
    'left',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topMeta = const VerificationMeta('top');
  @override
  late final GeneratedColumn<double> top = GeneratedColumn<double>(
    'top',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stepId,
    fromStepId,
    pageId,
    left,
    top,
    width,
    height,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'step_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<StepLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stepIdMeta);
    }
    if (data.containsKey('from_step_id')) {
      context.handle(
        _fromStepIdMeta,
        fromStepId.isAcceptableOrUnknown(
          data['from_step_id']!,
          _fromStepIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromStepIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('left')) {
      context.handle(
        _leftMeta,
        left.isAcceptableOrUnknown(data['left']!, _leftMeta),
      );
    } else if (isInserting) {
      context.missing(_leftMeta);
    }
    if (data.containsKey('top')) {
      context.handle(
        _topMeta,
        top.isAcceptableOrUnknown(data['top']!, _topMeta),
      );
    } else if (isInserting) {
      context.missing(_topMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StepLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StepLink(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_id'],
      )!,
      fromStepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}from_step_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      left: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}left'],
      )!,
      top: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $StepLinksTable createAlias(String alias) {
    return $StepLinksTable(attachedDatabase, alias);
  }
}

class StepLink extends DataClass implements Insertable<StepLink> {
  final int id;

  /// The step that takes the sub-assembly up.
  final int stepId;

  /// The earlier step taken up.
  final int fromStepId;
  final int pageId;

  /// Box of the printed reference, in fractions of the page.
  final double left;
  final double top;
  final double width;
  final double height;
  final DateTime createdAt;
  const StepLink({
    required this.id,
    required this.stepId,
    required this.fromStepId,
    required this.pageId,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['step_id'] = Variable<int>(stepId);
    map['from_step_id'] = Variable<int>(fromStepId);
    map['page_id'] = Variable<int>(pageId);
    map['left'] = Variable<double>(left);
    map['top'] = Variable<double>(top);
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  StepLinksCompanion toCompanion(bool nullToAbsent) {
    return StepLinksCompanion(
      id: Value(id),
      stepId: Value(stepId),
      fromStepId: Value(fromStepId),
      pageId: Value(pageId),
      left: Value(left),
      top: Value(top),
      width: Value(width),
      height: Value(height),
      createdAt: Value(createdAt),
    );
  }

  factory StepLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StepLink(
      id: serializer.fromJson<int>(json['id']),
      stepId: serializer.fromJson<int>(json['stepId']),
      fromStepId: serializer.fromJson<int>(json['fromStepId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      left: serializer.fromJson<double>(json['left']),
      top: serializer.fromJson<double>(json['top']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'stepId': serializer.toJson<int>(stepId),
      'fromStepId': serializer.toJson<int>(fromStepId),
      'pageId': serializer.toJson<int>(pageId),
      'left': serializer.toJson<double>(left),
      'top': serializer.toJson<double>(top),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  StepLink copyWith({
    int? id,
    int? stepId,
    int? fromStepId,
    int? pageId,
    double? left,
    double? top,
    double? width,
    double? height,
    DateTime? createdAt,
  }) => StepLink(
    id: id ?? this.id,
    stepId: stepId ?? this.stepId,
    fromStepId: fromStepId ?? this.fromStepId,
    pageId: pageId ?? this.pageId,
    left: left ?? this.left,
    top: top ?? this.top,
    width: width ?? this.width,
    height: height ?? this.height,
    createdAt: createdAt ?? this.createdAt,
  );
  StepLink copyWithCompanion(StepLinksCompanion data) {
    return StepLink(
      id: data.id.present ? data.id.value : this.id,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      fromStepId: data.fromStepId.present
          ? data.fromStepId.value
          : this.fromStepId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      left: data.left.present ? data.left.value : this.left,
      top: data.top.present ? data.top.value : this.top,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StepLink(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('fromStepId: $fromStepId, ')
          ..write('pageId: $pageId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    stepId,
    fromStepId,
    pageId,
    left,
    top,
    width,
    height,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StepLink &&
          other.id == this.id &&
          other.stepId == this.stepId &&
          other.fromStepId == this.fromStepId &&
          other.pageId == this.pageId &&
          other.left == this.left &&
          other.top == this.top &&
          other.width == this.width &&
          other.height == this.height &&
          other.createdAt == this.createdAt);
}

class StepLinksCompanion extends UpdateCompanion<StepLink> {
  final Value<int> id;
  final Value<int> stepId;
  final Value<int> fromStepId;
  final Value<int> pageId;
  final Value<double> left;
  final Value<double> top;
  final Value<double> width;
  final Value<double> height;
  final Value<DateTime> createdAt;
  const StepLinksCompanion({
    this.id = const Value.absent(),
    this.stepId = const Value.absent(),
    this.fromStepId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  StepLinksCompanion.insert({
    this.id = const Value.absent(),
    required int stepId,
    required int fromStepId,
    required int pageId,
    required double left,
    required double top,
    required double width,
    required double height,
    this.createdAt = const Value.absent(),
  }) : stepId = Value(stepId),
       fromStepId = Value(fromStepId),
       pageId = Value(pageId),
       left = Value(left),
       top = Value(top),
       width = Value(width),
       height = Value(height);
  static Insertable<StepLink> custom({
    Expression<int>? id,
    Expression<int>? stepId,
    Expression<int>? fromStepId,
    Expression<int>? pageId,
    Expression<double>? left,
    Expression<double>? top,
    Expression<double>? width,
    Expression<double>? height,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stepId != null) 'step_id': stepId,
      if (fromStepId != null) 'from_step_id': fromStepId,
      if (pageId != null) 'page_id': pageId,
      if (left != null) 'left': left,
      if (top != null) 'top': top,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  StepLinksCompanion copyWith({
    Value<int>? id,
    Value<int>? stepId,
    Value<int>? fromStepId,
    Value<int>? pageId,
    Value<double>? left,
    Value<double>? top,
    Value<double>? width,
    Value<double>? height,
    Value<DateTime>? createdAt,
  }) {
    return StepLinksCompanion(
      id: id ?? this.id,
      stepId: stepId ?? this.stepId,
      fromStepId: fromStepId ?? this.fromStepId,
      pageId: pageId ?? this.pageId,
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<int>(stepId.value);
    }
    if (fromStepId.present) {
      map['from_step_id'] = Variable<int>(fromStepId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (left.present) {
      map['left'] = Variable<double>(left.value);
    }
    if (top.present) {
      map['top'] = Variable<double>(top.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StepLinksCompanion(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('fromStepId: $fromStepId, ')
          ..write('pageId: $pageId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SpruesTable extends Sprues with TableInfo<$SpruesTable, Sprue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpruesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _partCountMeta = const VerificationMeta(
    'partCount',
  );
  @override
  late final GeneratedColumn<int> partCount = GeneratedColumn<int>(
    'part_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _copiesMeta = const VerificationMeta('copies');
  @override
  late final GeneratedColumn<int> copies = GeneratedColumn<int>(
    'copies',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    name,
    partCount,
    copies,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sprues';
  @override
  VerificationContext validateIntegrity(
    Insertable<Sprue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('part_count')) {
      context.handle(
        _partCountMeta,
        partCount.isAcceptableOrUnknown(data['part_count']!, _partCountMeta),
      );
    } else if (isInserting) {
      context.missing(_partCountMeta);
    }
    if (data.containsKey('copies')) {
      context.handle(
        _copiesMeta,
        copies.isAcceptableOrUnknown(data['copies']!, _copiesMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kitId, name},
  ];
  @override
  Sprue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Sprue(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      partCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}part_count'],
      )!,
      copies: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}copies'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $SpruesTable createAlias(String alias) {
    return $SpruesTable(attachedDatabase, alias);
  }
}

class Sprue extends DataClass implements Insertable<Sprue> {
  final int id;
  final int kitId;

  /// Letter printed on the sprue ("B", "PE": its parts are "B12"), or a
  /// name Eric gives when the manual prints none ("Carrosserie").
  final String name;
  final int partCount;

  /// Identical sprues in the box.
  final int copies;

  /// Order of declaration.
  final int sortOrder;
  const Sprue({
    required this.id,
    required this.kitId,
    required this.name,
    required this.partCount,
    required this.copies,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    map['name'] = Variable<String>(name);
    map['part_count'] = Variable<int>(partCount);
    map['copies'] = Variable<int>(copies);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  SpruesCompanion toCompanion(bool nullToAbsent) {
    return SpruesCompanion(
      id: Value(id),
      kitId: Value(kitId),
      name: Value(name),
      partCount: Value(partCount),
      copies: Value(copies),
      sortOrder: Value(sortOrder),
    );
  }

  factory Sprue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Sprue(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      name: serializer.fromJson<String>(json['name']),
      partCount: serializer.fromJson<int>(json['partCount']),
      copies: serializer.fromJson<int>(json['copies']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'name': serializer.toJson<String>(name),
      'partCount': serializer.toJson<int>(partCount),
      'copies': serializer.toJson<int>(copies),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Sprue copyWith({
    int? id,
    int? kitId,
    String? name,
    int? partCount,
    int? copies,
    int? sortOrder,
  }) => Sprue(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    name: name ?? this.name,
    partCount: partCount ?? this.partCount,
    copies: copies ?? this.copies,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Sprue copyWithCompanion(SpruesCompanion data) {
    return Sprue(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      name: data.name.present ? data.name.value : this.name,
      partCount: data.partCount.present ? data.partCount.value : this.partCount,
      copies: data.copies.present ? data.copies.value : this.copies,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Sprue(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('name: $name, ')
          ..write('partCount: $partCount, ')
          ..write('copies: $copies, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kitId, name, partCount, copies, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Sprue &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.name == this.name &&
          other.partCount == this.partCount &&
          other.copies == this.copies &&
          other.sortOrder == this.sortOrder);
}

class SpruesCompanion extends UpdateCompanion<Sprue> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<String> name;
  final Value<int> partCount;
  final Value<int> copies;
  final Value<int> sortOrder;
  const SpruesCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.name = const Value.absent(),
    this.partCount = const Value.absent(),
    this.copies = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  SpruesCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    required String name,
    required int partCount,
    this.copies = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : kitId = Value(kitId),
       name = Value(name),
       partCount = Value(partCount);
  static Insertable<Sprue> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<String>? name,
    Expression<int>? partCount,
    Expression<int>? copies,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (name != null) 'name': name,
      if (partCount != null) 'part_count': partCount,
      if (copies != null) 'copies': copies,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  SpruesCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<String>? name,
    Value<int>? partCount,
    Value<int>? copies,
    Value<int>? sortOrder,
  }) {
    return SpruesCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      name: name ?? this.name,
      partCount: partCount ?? this.partCount,
      copies: copies ?? this.copies,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (partCount.present) {
      map['part_count'] = Variable<int>(partCount.value);
    }
    if (copies.present) {
      map['copies'] = Variable<int>(copies.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpruesCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('name: $name, ')
          ..write('partCount: $partCount, ')
          ..write('copies: $copies, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $PartsTable extends Parts with TableInfo<$PartsTable, Part> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PartsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sprueIdMeta = const VerificationMeta(
    'sprueId',
  );
  @override
  late final GeneratedColumn<int> sprueId = GeneratedColumn<int>(
    'sprue_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sprues (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isUnusedMeta = const VerificationMeta(
    'isUnused',
  );
  @override
  late final GeneratedColumn<bool> isUnused = GeneratedColumn<bool>(
    'is_unused',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_unused" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    sprueId,
    number,
    reference,
    isUnused,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'parts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Part> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('sprue_id')) {
      context.handle(
        _sprueIdMeta,
        sprueId.isAcceptableOrUnknown(data['sprue_id']!, _sprueIdMeta),
      );
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    } else if (isInserting) {
      context.missing(_referenceMeta);
    }
    if (data.containsKey('is_unused')) {
      context.handle(
        _isUnusedMeta,
        isUnused.isAcceptableOrUnknown(data['is_unused']!, _isUnusedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kitId, reference},
  ];
  @override
  Part map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Part(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      sprueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sprue_id'],
      ),
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      )!,
      isUnused: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_unused'],
      )!,
    );
  }

  @override
  $PartsTable createAlias(String alias) {
    return $PartsTable(attachedDatabase, alias);
  }
}

class Part extends DataClass implements Insertable<Part> {
  final int id;
  final int kitId;

  /// Its sprue; null for a plain number with no sprue. Deleting a sprue
  /// deletes its parts.
  final int? sprueId;

  /// Number on its sprue ("28" of "B28") or in the kit (Revell "26").
  final int number;

  /// Name shown, worked out from the sprue, the number and the kit's
  /// numbering ("B28", "28", "Carrosserie 3"); kept up to date by
  /// parts_upkeep.dart, unique in the kit.
  final String reference;

  /// Not used in this version of the kit.
  final bool isUnused;
  const Part({
    required this.id,
    required this.kitId,
    this.sprueId,
    required this.number,
    required this.reference,
    required this.isUnused,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    if (!nullToAbsent || sprueId != null) {
      map['sprue_id'] = Variable<int>(sprueId);
    }
    map['number'] = Variable<int>(number);
    map['reference'] = Variable<String>(reference);
    map['is_unused'] = Variable<bool>(isUnused);
    return map;
  }

  PartsCompanion toCompanion(bool nullToAbsent) {
    return PartsCompanion(
      id: Value(id),
      kitId: Value(kitId),
      sprueId: sprueId == null && nullToAbsent
          ? const Value.absent()
          : Value(sprueId),
      number: Value(number),
      reference: Value(reference),
      isUnused: Value(isUnused),
    );
  }

  factory Part.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Part(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      sprueId: serializer.fromJson<int?>(json['sprueId']),
      number: serializer.fromJson<int>(json['number']),
      reference: serializer.fromJson<String>(json['reference']),
      isUnused: serializer.fromJson<bool>(json['isUnused']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'sprueId': serializer.toJson<int?>(sprueId),
      'number': serializer.toJson<int>(number),
      'reference': serializer.toJson<String>(reference),
      'isUnused': serializer.toJson<bool>(isUnused),
    };
  }

  Part copyWith({
    int? id,
    int? kitId,
    Value<int?> sprueId = const Value.absent(),
    int? number,
    String? reference,
    bool? isUnused,
  }) => Part(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    sprueId: sprueId.present ? sprueId.value : this.sprueId,
    number: number ?? this.number,
    reference: reference ?? this.reference,
    isUnused: isUnused ?? this.isUnused,
  );
  Part copyWithCompanion(PartsCompanion data) {
    return Part(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      sprueId: data.sprueId.present ? data.sprueId.value : this.sprueId,
      number: data.number.present ? data.number.value : this.number,
      reference: data.reference.present ? data.reference.value : this.reference,
      isUnused: data.isUnused.present ? data.isUnused.value : this.isUnused,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Part(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('sprueId: $sprueId, ')
          ..write('number: $number, ')
          ..write('reference: $reference, ')
          ..write('isUnused: $isUnused')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kitId, sprueId, number, reference, isUnused);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Part &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.sprueId == this.sprueId &&
          other.number == this.number &&
          other.reference == this.reference &&
          other.isUnused == this.isUnused);
}

class PartsCompanion extends UpdateCompanion<Part> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int?> sprueId;
  final Value<int> number;
  final Value<String> reference;
  final Value<bool> isUnused;
  const PartsCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.sprueId = const Value.absent(),
    this.number = const Value.absent(),
    this.reference = const Value.absent(),
    this.isUnused = const Value.absent(),
  });
  PartsCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    this.sprueId = const Value.absent(),
    required int number,
    required String reference,
    this.isUnused = const Value.absent(),
  }) : kitId = Value(kitId),
       number = Value(number),
       reference = Value(reference);
  static Insertable<Part> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? sprueId,
    Expression<int>? number,
    Expression<String>? reference,
    Expression<bool>? isUnused,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (sprueId != null) 'sprue_id': sprueId,
      if (number != null) 'number': number,
      if (reference != null) 'reference': reference,
      if (isUnused != null) 'is_unused': isUnused,
    });
  }

  PartsCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int?>? sprueId,
    Value<int>? number,
    Value<String>? reference,
    Value<bool>? isUnused,
  }) {
    return PartsCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      sprueId: sprueId ?? this.sprueId,
      number: number ?? this.number,
      reference: reference ?? this.reference,
      isUnused: isUnused ?? this.isUnused,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (sprueId.present) {
      map['sprue_id'] = Variable<int>(sprueId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (isUnused.present) {
      map['is_unused'] = Variable<bool>(isUnused.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PartsCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('sprueId: $sprueId, ')
          ..write('number: $number, ')
          ..write('reference: $reference, ')
          ..write('isUnused: $isUnused')
          ..write(')'))
        .toString();
  }
}

class $PaletteSwatchesTable extends PaletteSwatches
    with TableInfo<$PaletteSwatchesTable, PaletteSwatch> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaletteSwatchesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _manualCodeMeta = const VerificationMeta(
    'manualCode',
  );
  @override
  late final GeneratedColumn<String> manualCode = GeneratedColumn<String>(
    'manual_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemeMeta = const VerificationMeta('scheme');
  @override
  late final GeneratedColumn<String> scheme = GeneratedColumn<String>(
    'scheme',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manualPaintIdMeta = const VerificationMeta(
    'manualPaintId',
  );
  @override
  late final GeneratedColumn<int> manualPaintId = GeneratedColumn<int>(
    'manual_paint_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id)',
    ),
  );
  static const VerificationMeta _paintIdMeta = const VerificationMeta(
    'paintId',
  );
  @override
  late final GeneratedColumn<int> paintId = GeneratedColumn<int>(
    'paint_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id)',
    ),
  );
  static const VerificationMeta _addedForDecalMeta = const VerificationMeta(
    'addedForDecal',
  );
  @override
  late final GeneratedColumn<bool> addedForDecal = GeneratedColumn<bool>(
    'added_for_decal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("added_for_decal" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    number,
    manualCode,
    scheme,
    manualPaintId,
    paintId,
    addedForDecal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'palette_swatches';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaletteSwatch> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('manual_code')) {
      context.handle(
        _manualCodeMeta,
        manualCode.isAcceptableOrUnknown(data['manual_code']!, _manualCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_manualCodeMeta);
    }
    if (data.containsKey('scheme')) {
      context.handle(
        _schemeMeta,
        scheme.isAcceptableOrUnknown(data['scheme']!, _schemeMeta),
      );
    }
    if (data.containsKey('manual_paint_id')) {
      context.handle(
        _manualPaintIdMeta,
        manualPaintId.isAcceptableOrUnknown(
          data['manual_paint_id']!,
          _manualPaintIdMeta,
        ),
      );
    }
    if (data.containsKey('paint_id')) {
      context.handle(
        _paintIdMeta,
        paintId.isAcceptableOrUnknown(data['paint_id']!, _paintIdMeta),
      );
    }
    if (data.containsKey('added_for_decal')) {
      context.handle(
        _addedForDecalMeta,
        addedForDecal.isAcceptableOrUnknown(
          data['added_for_decal']!,
          _addedForDecalMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaletteSwatch map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaletteSwatch(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      manualCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manual_code'],
      )!,
      scheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheme'],
      ),
      manualPaintId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}manual_paint_id'],
      ),
      paintId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_id'],
      ),
      addedForDecal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}added_for_decal'],
      )!,
    );
  }

  @override
  $PaletteSwatchesTable createAlias(String alias) {
    return $PaletteSwatchesTable(attachedDatabase, alias);
  }
}

class PaletteSwatch extends DataClass implements Insertable<PaletteSwatch> {
  final int id;
  final int kitId;
  final int number;

  /// Colour code as printed in the manual, e.g. "XF-62" or "H330".
  final String manualCode;

  /// Decoration scheme (A, B, C…); null for a colour used by all schemes.
  final String? scheme;

  /// Catalogue paint the manual calls for; null when its code is not in the
  /// catalogue.
  final int? manualPaintId;

  /// Paint Eric chose himself (a variant or an equivalent); null to follow
  /// the automatic proposal, which tracks the stock (see palette_review.dart).
  final int? paintId;

  /// Added by « + Nouvelle couleur » for a decal painted instead (brick
  /// 10c): it goes again when no longer used anywhere.
  final bool addedForDecal;
  const PaletteSwatch({
    required this.id,
    required this.kitId,
    required this.number,
    required this.manualCode,
    this.scheme,
    this.manualPaintId,
    this.paintId,
    required this.addedForDecal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    map['number'] = Variable<int>(number);
    map['manual_code'] = Variable<String>(manualCode);
    if (!nullToAbsent || scheme != null) {
      map['scheme'] = Variable<String>(scheme);
    }
    if (!nullToAbsent || manualPaintId != null) {
      map['manual_paint_id'] = Variable<int>(manualPaintId);
    }
    if (!nullToAbsent || paintId != null) {
      map['paint_id'] = Variable<int>(paintId);
    }
    map['added_for_decal'] = Variable<bool>(addedForDecal);
    return map;
  }

  PaletteSwatchesCompanion toCompanion(bool nullToAbsent) {
    return PaletteSwatchesCompanion(
      id: Value(id),
      kitId: Value(kitId),
      number: Value(number),
      manualCode: Value(manualCode),
      scheme: scheme == null && nullToAbsent
          ? const Value.absent()
          : Value(scheme),
      manualPaintId: manualPaintId == null && nullToAbsent
          ? const Value.absent()
          : Value(manualPaintId),
      paintId: paintId == null && nullToAbsent
          ? const Value.absent()
          : Value(paintId),
      addedForDecal: Value(addedForDecal),
    );
  }

  factory PaletteSwatch.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaletteSwatch(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      number: serializer.fromJson<int>(json['number']),
      manualCode: serializer.fromJson<String>(json['manualCode']),
      scheme: serializer.fromJson<String?>(json['scheme']),
      manualPaintId: serializer.fromJson<int?>(json['manualPaintId']),
      paintId: serializer.fromJson<int?>(json['paintId']),
      addedForDecal: serializer.fromJson<bool>(json['addedForDecal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'number': serializer.toJson<int>(number),
      'manualCode': serializer.toJson<String>(manualCode),
      'scheme': serializer.toJson<String?>(scheme),
      'manualPaintId': serializer.toJson<int?>(manualPaintId),
      'paintId': serializer.toJson<int?>(paintId),
      'addedForDecal': serializer.toJson<bool>(addedForDecal),
    };
  }

  PaletteSwatch copyWith({
    int? id,
    int? kitId,
    int? number,
    String? manualCode,
    Value<String?> scheme = const Value.absent(),
    Value<int?> manualPaintId = const Value.absent(),
    Value<int?> paintId = const Value.absent(),
    bool? addedForDecal,
  }) => PaletteSwatch(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    number: number ?? this.number,
    manualCode: manualCode ?? this.manualCode,
    scheme: scheme.present ? scheme.value : this.scheme,
    manualPaintId: manualPaintId.present
        ? manualPaintId.value
        : this.manualPaintId,
    paintId: paintId.present ? paintId.value : this.paintId,
    addedForDecal: addedForDecal ?? this.addedForDecal,
  );
  PaletteSwatch copyWithCompanion(PaletteSwatchesCompanion data) {
    return PaletteSwatch(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      number: data.number.present ? data.number.value : this.number,
      manualCode: data.manualCode.present
          ? data.manualCode.value
          : this.manualCode,
      scheme: data.scheme.present ? data.scheme.value : this.scheme,
      manualPaintId: data.manualPaintId.present
          ? data.manualPaintId.value
          : this.manualPaintId,
      paintId: data.paintId.present ? data.paintId.value : this.paintId,
      addedForDecal: data.addedForDecal.present
          ? data.addedForDecal.value
          : this.addedForDecal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaletteSwatch(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('number: $number, ')
          ..write('manualCode: $manualCode, ')
          ..write('scheme: $scheme, ')
          ..write('manualPaintId: $manualPaintId, ')
          ..write('paintId: $paintId, ')
          ..write('addedForDecal: $addedForDecal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kitId,
    number,
    manualCode,
    scheme,
    manualPaintId,
    paintId,
    addedForDecal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaletteSwatch &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.number == this.number &&
          other.manualCode == this.manualCode &&
          other.scheme == this.scheme &&
          other.manualPaintId == this.manualPaintId &&
          other.paintId == this.paintId &&
          other.addedForDecal == this.addedForDecal);
}

class PaletteSwatchesCompanion extends UpdateCompanion<PaletteSwatch> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int> number;
  final Value<String> manualCode;
  final Value<String?> scheme;
  final Value<int?> manualPaintId;
  final Value<int?> paintId;
  final Value<bool> addedForDecal;
  const PaletteSwatchesCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.number = const Value.absent(),
    this.manualCode = const Value.absent(),
    this.scheme = const Value.absent(),
    this.manualPaintId = const Value.absent(),
    this.paintId = const Value.absent(),
    this.addedForDecal = const Value.absent(),
  });
  PaletteSwatchesCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    required int number,
    required String manualCode,
    this.scheme = const Value.absent(),
    this.manualPaintId = const Value.absent(),
    this.paintId = const Value.absent(),
    this.addedForDecal = const Value.absent(),
  }) : kitId = Value(kitId),
       number = Value(number),
       manualCode = Value(manualCode);
  static Insertable<PaletteSwatch> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? number,
    Expression<String>? manualCode,
    Expression<String>? scheme,
    Expression<int>? manualPaintId,
    Expression<int>? paintId,
    Expression<bool>? addedForDecal,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (number != null) 'number': number,
      if (manualCode != null) 'manual_code': manualCode,
      if (scheme != null) 'scheme': scheme,
      if (manualPaintId != null) 'manual_paint_id': manualPaintId,
      if (paintId != null) 'paint_id': paintId,
      if (addedForDecal != null) 'added_for_decal': addedForDecal,
    });
  }

  PaletteSwatchesCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int>? number,
    Value<String>? manualCode,
    Value<String?>? scheme,
    Value<int?>? manualPaintId,
    Value<int?>? paintId,
    Value<bool>? addedForDecal,
  }) {
    return PaletteSwatchesCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      number: number ?? this.number,
      manualCode: manualCode ?? this.manualCode,
      scheme: scheme ?? this.scheme,
      manualPaintId: manualPaintId ?? this.manualPaintId,
      paintId: paintId ?? this.paintId,
      addedForDecal: addedForDecal ?? this.addedForDecal,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (manualCode.present) {
      map['manual_code'] = Variable<String>(manualCode.value);
    }
    if (scheme.present) {
      map['scheme'] = Variable<String>(scheme.value);
    }
    if (manualPaintId.present) {
      map['manual_paint_id'] = Variable<int>(manualPaintId.value);
    }
    if (paintId.present) {
      map['paint_id'] = Variable<int>(paintId.value);
    }
    if (addedForDecal.present) {
      map['added_for_decal'] = Variable<bool>(addedForDecal.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaletteSwatchesCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('number: $number, ')
          ..write('manualCode: $manualCode, ')
          ..write('scheme: $scheme, ')
          ..write('manualPaintId: $manualPaintId, ')
          ..write('paintId: $paintId, ')
          ..write('addedForDecal: $addedForDecal')
          ..write(')'))
        .toString();
  }
}

class $PlacementsTable extends Placements
    with TableInfo<$PlacementsTable, Placement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacementsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<int> stepId = GeneratedColumn<int>(
    'step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES build_steps (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _partIdMeta = const VerificationMeta('partId');
  @override
  late final GeneratedColumn<int> partId = GeneratedColumn<int>(
    'part_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES parts (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelLeftMeta = const VerificationMeta(
    'labelLeft',
  );
  @override
  late final GeneratedColumn<double> labelLeft = GeneratedColumn<double>(
    'label_left',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelTopMeta = const VerificationMeta(
    'labelTop',
  );
  @override
  late final GeneratedColumn<double> labelTop = GeneratedColumn<double>(
    'label_top',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelWidthMeta = const VerificationMeta(
    'labelWidth',
  );
  @override
  late final GeneratedColumn<double> labelWidth = GeneratedColumn<double>(
    'label_width',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelHeightMeta = const VerificationMeta(
    'labelHeight',
  );
  @override
  late final GeneratedColumn<double> labelHeight = GeneratedColumn<double>(
    'label_height',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stepId,
    partId,
    pageId,
    x,
    y,
    labelLeft,
    labelTop,
    labelWidth,
    labelHeight,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'placements';
  @override
  VerificationContext validateIntegrity(
    Insertable<Placement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stepIdMeta);
    }
    if (data.containsKey('part_id')) {
      context.handle(
        _partIdMeta,
        partId.isAcceptableOrUnknown(data['part_id']!, _partIdMeta),
      );
    } else if (isInserting) {
      context.missing(_partIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('label_left')) {
      context.handle(
        _labelLeftMeta,
        labelLeft.isAcceptableOrUnknown(data['label_left']!, _labelLeftMeta),
      );
    }
    if (data.containsKey('label_top')) {
      context.handle(
        _labelTopMeta,
        labelTop.isAcceptableOrUnknown(data['label_top']!, _labelTopMeta),
      );
    }
    if (data.containsKey('label_width')) {
      context.handle(
        _labelWidthMeta,
        labelWidth.isAcceptableOrUnknown(data['label_width']!, _labelWidthMeta),
      );
    }
    if (data.containsKey('label_height')) {
      context.handle(
        _labelHeightMeta,
        labelHeight.isAcceptableOrUnknown(
          data['label_height']!,
          _labelHeightMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Placement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Placement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_id'],
      )!,
      partId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}part_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      labelLeft: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_left'],
      ),
      labelTop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_top'],
      ),
      labelWidth: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_width'],
      ),
      labelHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_height'],
      ),
    );
  }

  @override
  $PlacementsTable createAlias(String alias) {
    return $PlacementsTable(attachedDatabase, alias);
  }
}

class Placement extends DataClass implements Insertable<Placement> {
  final int id;

  /// Tied to the step and the page, not to the zone: a zone is recreated
  /// when the page is cropped again.
  final int stepId;
  final int partId;

  /// Page where the part is drawn (a step may span two pages).
  final int pageId;

  /// Point of the part's reference on the page.
  final double x;
  final double y;

  /// Box of the printed reference around the point, found in the page image
  /// (brick 7e), fractions of the page; null while not found (a placement
  /// from before 7e, whose point is on a colour mark, or nothing
  /// character-like at the point). Exported as a `partLabel`.
  final double? labelLeft;
  final double? labelTop;
  final double? labelWidth;
  final double? labelHeight;
  const Placement({
    required this.id,
    required this.stepId,
    required this.partId,
    required this.pageId,
    required this.x,
    required this.y,
    this.labelLeft,
    this.labelTop,
    this.labelWidth,
    this.labelHeight,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['step_id'] = Variable<int>(stepId);
    map['part_id'] = Variable<int>(partId);
    map['page_id'] = Variable<int>(pageId);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    if (!nullToAbsent || labelLeft != null) {
      map['label_left'] = Variable<double>(labelLeft);
    }
    if (!nullToAbsent || labelTop != null) {
      map['label_top'] = Variable<double>(labelTop);
    }
    if (!nullToAbsent || labelWidth != null) {
      map['label_width'] = Variable<double>(labelWidth);
    }
    if (!nullToAbsent || labelHeight != null) {
      map['label_height'] = Variable<double>(labelHeight);
    }
    return map;
  }

  PlacementsCompanion toCompanion(bool nullToAbsent) {
    return PlacementsCompanion(
      id: Value(id),
      stepId: Value(stepId),
      partId: Value(partId),
      pageId: Value(pageId),
      x: Value(x),
      y: Value(y),
      labelLeft: labelLeft == null && nullToAbsent
          ? const Value.absent()
          : Value(labelLeft),
      labelTop: labelTop == null && nullToAbsent
          ? const Value.absent()
          : Value(labelTop),
      labelWidth: labelWidth == null && nullToAbsent
          ? const Value.absent()
          : Value(labelWidth),
      labelHeight: labelHeight == null && nullToAbsent
          ? const Value.absent()
          : Value(labelHeight),
    );
  }

  factory Placement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Placement(
      id: serializer.fromJson<int>(json['id']),
      stepId: serializer.fromJson<int>(json['stepId']),
      partId: serializer.fromJson<int>(json['partId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      labelLeft: serializer.fromJson<double?>(json['labelLeft']),
      labelTop: serializer.fromJson<double?>(json['labelTop']),
      labelWidth: serializer.fromJson<double?>(json['labelWidth']),
      labelHeight: serializer.fromJson<double?>(json['labelHeight']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'stepId': serializer.toJson<int>(stepId),
      'partId': serializer.toJson<int>(partId),
      'pageId': serializer.toJson<int>(pageId),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'labelLeft': serializer.toJson<double?>(labelLeft),
      'labelTop': serializer.toJson<double?>(labelTop),
      'labelWidth': serializer.toJson<double?>(labelWidth),
      'labelHeight': serializer.toJson<double?>(labelHeight),
    };
  }

  Placement copyWith({
    int? id,
    int? stepId,
    int? partId,
    int? pageId,
    double? x,
    double? y,
    Value<double?> labelLeft = const Value.absent(),
    Value<double?> labelTop = const Value.absent(),
    Value<double?> labelWidth = const Value.absent(),
    Value<double?> labelHeight = const Value.absent(),
  }) => Placement(
    id: id ?? this.id,
    stepId: stepId ?? this.stepId,
    partId: partId ?? this.partId,
    pageId: pageId ?? this.pageId,
    x: x ?? this.x,
    y: y ?? this.y,
    labelLeft: labelLeft.present ? labelLeft.value : this.labelLeft,
    labelTop: labelTop.present ? labelTop.value : this.labelTop,
    labelWidth: labelWidth.present ? labelWidth.value : this.labelWidth,
    labelHeight: labelHeight.present ? labelHeight.value : this.labelHeight,
  );
  Placement copyWithCompanion(PlacementsCompanion data) {
    return Placement(
      id: data.id.present ? data.id.value : this.id,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      partId: data.partId.present ? data.partId.value : this.partId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      labelLeft: data.labelLeft.present ? data.labelLeft.value : this.labelLeft,
      labelTop: data.labelTop.present ? data.labelTop.value : this.labelTop,
      labelWidth: data.labelWidth.present
          ? data.labelWidth.value
          : this.labelWidth,
      labelHeight: data.labelHeight.present
          ? data.labelHeight.value
          : this.labelHeight,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Placement(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('partId: $partId, ')
          ..write('pageId: $pageId, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('labelLeft: $labelLeft, ')
          ..write('labelTop: $labelTop, ')
          ..write('labelWidth: $labelWidth, ')
          ..write('labelHeight: $labelHeight')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    stepId,
    partId,
    pageId,
    x,
    y,
    labelLeft,
    labelTop,
    labelWidth,
    labelHeight,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Placement &&
          other.id == this.id &&
          other.stepId == this.stepId &&
          other.partId == this.partId &&
          other.pageId == this.pageId &&
          other.x == this.x &&
          other.y == this.y &&
          other.labelLeft == this.labelLeft &&
          other.labelTop == this.labelTop &&
          other.labelWidth == this.labelWidth &&
          other.labelHeight == this.labelHeight);
}

class PlacementsCompanion extends UpdateCompanion<Placement> {
  final Value<int> id;
  final Value<int> stepId;
  final Value<int> partId;
  final Value<int> pageId;
  final Value<double> x;
  final Value<double> y;
  final Value<double?> labelLeft;
  final Value<double?> labelTop;
  final Value<double?> labelWidth;
  final Value<double?> labelHeight;
  const PlacementsCompanion({
    this.id = const Value.absent(),
    this.stepId = const Value.absent(),
    this.partId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.labelLeft = const Value.absent(),
    this.labelTop = const Value.absent(),
    this.labelWidth = const Value.absent(),
    this.labelHeight = const Value.absent(),
  });
  PlacementsCompanion.insert({
    this.id = const Value.absent(),
    required int stepId,
    required int partId,
    required int pageId,
    required double x,
    required double y,
    this.labelLeft = const Value.absent(),
    this.labelTop = const Value.absent(),
    this.labelWidth = const Value.absent(),
    this.labelHeight = const Value.absent(),
  }) : stepId = Value(stepId),
       partId = Value(partId),
       pageId = Value(pageId),
       x = Value(x),
       y = Value(y);
  static Insertable<Placement> custom({
    Expression<int>? id,
    Expression<int>? stepId,
    Expression<int>? partId,
    Expression<int>? pageId,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? labelLeft,
    Expression<double>? labelTop,
    Expression<double>? labelWidth,
    Expression<double>? labelHeight,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stepId != null) 'step_id': stepId,
      if (partId != null) 'part_id': partId,
      if (pageId != null) 'page_id': pageId,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (labelLeft != null) 'label_left': labelLeft,
      if (labelTop != null) 'label_top': labelTop,
      if (labelWidth != null) 'label_width': labelWidth,
      if (labelHeight != null) 'label_height': labelHeight,
    });
  }

  PlacementsCompanion copyWith({
    Value<int>? id,
    Value<int>? stepId,
    Value<int>? partId,
    Value<int>? pageId,
    Value<double>? x,
    Value<double>? y,
    Value<double?>? labelLeft,
    Value<double?>? labelTop,
    Value<double?>? labelWidth,
    Value<double?>? labelHeight,
  }) {
    return PlacementsCompanion(
      id: id ?? this.id,
      stepId: stepId ?? this.stepId,
      partId: partId ?? this.partId,
      pageId: pageId ?? this.pageId,
      x: x ?? this.x,
      y: y ?? this.y,
      labelLeft: labelLeft ?? this.labelLeft,
      labelTop: labelTop ?? this.labelTop,
      labelWidth: labelWidth ?? this.labelWidth,
      labelHeight: labelHeight ?? this.labelHeight,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<int>(stepId.value);
    }
    if (partId.present) {
      map['part_id'] = Variable<int>(partId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (labelLeft.present) {
      map['label_left'] = Variable<double>(labelLeft.value);
    }
    if (labelTop.present) {
      map['label_top'] = Variable<double>(labelTop.value);
    }
    if (labelWidth.present) {
      map['label_width'] = Variable<double>(labelWidth.value);
    }
    if (labelHeight.present) {
      map['label_height'] = Variable<double>(labelHeight.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacementsCompanion(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('partId: $partId, ')
          ..write('pageId: $pageId, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('labelLeft: $labelLeft, ')
          ..write('labelTop: $labelTop, ')
          ..write('labelWidth: $labelWidth, ')
          ..write('labelHeight: $labelHeight')
          ..write(')'))
        .toString();
  }
}

class $PlacementColoursTable extends PlacementColours
    with TableInfo<$PlacementColoursTable, PlacementColour> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacementColoursTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _placementIdMeta = const VerificationMeta(
    'placementId',
  );
  @override
  late final GeneratedColumn<int> placementId = GeneratedColumn<int>(
    'placement_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES placements (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _swatchIdMeta = const VerificationMeta(
    'swatchId',
  );
  @override
  late final GeneratedColumn<int> swatchId = GeneratedColumn<int>(
    'swatch_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES palette_swatches (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _isPaintedMeta = const VerificationMeta(
    'isPainted',
  );
  @override
  late final GeneratedColumn<bool> isPainted = GeneratedColumn<bool>(
    'is_painted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_painted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _paintAfterStepIdMeta = const VerificationMeta(
    'paintAfterStepId',
  );
  @override
  late final GeneratedColumn<int> paintAfterStepId = GeneratedColumn<int>(
    'paint_after_step_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    placementId,
    swatchId,
    isPainted,
    paintAfterStepId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'placement_colours';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlacementColour> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('placement_id')) {
      context.handle(
        _placementIdMeta,
        placementId.isAcceptableOrUnknown(
          data['placement_id']!,
          _placementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_placementIdMeta);
    }
    if (data.containsKey('swatch_id')) {
      context.handle(
        _swatchIdMeta,
        swatchId.isAcceptableOrUnknown(data['swatch_id']!, _swatchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_swatchIdMeta);
    }
    if (data.containsKey('is_painted')) {
      context.handle(
        _isPaintedMeta,
        isPainted.isAcceptableOrUnknown(data['is_painted']!, _isPaintedMeta),
      );
    }
    if (data.containsKey('paint_after_step_id')) {
      context.handle(
        _paintAfterStepIdMeta,
        paintAfterStepId.isAcceptableOrUnknown(
          data['paint_after_step_id']!,
          _paintAfterStepIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {placementId, swatchId},
  ];
  @override
  PlacementColour map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlacementColour(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      placementId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}placement_id'],
      )!,
      swatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}swatch_id'],
      )!,
      isPainted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_painted'],
      )!,
      paintAfterStepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_after_step_id'],
      ),
    );
  }

  @override
  $PlacementColoursTable createAlias(String alias) {
    return $PlacementColoursTable(attachedDatabase, alias);
  }
}

class PlacementColour extends DataClass implements Insertable<PlacementColour> {
  final int id;
  final int placementId;
  final int swatchId;
  final bool isPainted;

  /// When to paint (ergonomics lot 6): null = before assembly, on the
  /// sprue; a step id = after that step is assembled (the placement's step
  /// or a later one). No foreign key on purpose: a step that is gone, or
  /// now before the placement's step, reads as the placement's step.
  final int? paintAfterStepId;
  const PlacementColour({
    required this.id,
    required this.placementId,
    required this.swatchId,
    required this.isPainted,
    this.paintAfterStepId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['placement_id'] = Variable<int>(placementId);
    map['swatch_id'] = Variable<int>(swatchId);
    map['is_painted'] = Variable<bool>(isPainted);
    if (!nullToAbsent || paintAfterStepId != null) {
      map['paint_after_step_id'] = Variable<int>(paintAfterStepId);
    }
    return map;
  }

  PlacementColoursCompanion toCompanion(bool nullToAbsent) {
    return PlacementColoursCompanion(
      id: Value(id),
      placementId: Value(placementId),
      swatchId: Value(swatchId),
      isPainted: Value(isPainted),
      paintAfterStepId: paintAfterStepId == null && nullToAbsent
          ? const Value.absent()
          : Value(paintAfterStepId),
    );
  }

  factory PlacementColour.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlacementColour(
      id: serializer.fromJson<int>(json['id']),
      placementId: serializer.fromJson<int>(json['placementId']),
      swatchId: serializer.fromJson<int>(json['swatchId']),
      isPainted: serializer.fromJson<bool>(json['isPainted']),
      paintAfterStepId: serializer.fromJson<int?>(json['paintAfterStepId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'placementId': serializer.toJson<int>(placementId),
      'swatchId': serializer.toJson<int>(swatchId),
      'isPainted': serializer.toJson<bool>(isPainted),
      'paintAfterStepId': serializer.toJson<int?>(paintAfterStepId),
    };
  }

  PlacementColour copyWith({
    int? id,
    int? placementId,
    int? swatchId,
    bool? isPainted,
    Value<int?> paintAfterStepId = const Value.absent(),
  }) => PlacementColour(
    id: id ?? this.id,
    placementId: placementId ?? this.placementId,
    swatchId: swatchId ?? this.swatchId,
    isPainted: isPainted ?? this.isPainted,
    paintAfterStepId: paintAfterStepId.present
        ? paintAfterStepId.value
        : this.paintAfterStepId,
  );
  PlacementColour copyWithCompanion(PlacementColoursCompanion data) {
    return PlacementColour(
      id: data.id.present ? data.id.value : this.id,
      placementId: data.placementId.present
          ? data.placementId.value
          : this.placementId,
      swatchId: data.swatchId.present ? data.swatchId.value : this.swatchId,
      isPainted: data.isPainted.present ? data.isPainted.value : this.isPainted,
      paintAfterStepId: data.paintAfterStepId.present
          ? data.paintAfterStepId.value
          : this.paintAfterStepId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlacementColour(')
          ..write('id: $id, ')
          ..write('placementId: $placementId, ')
          ..write('swatchId: $swatchId, ')
          ..write('isPainted: $isPainted, ')
          ..write('paintAfterStepId: $paintAfterStepId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, placementId, swatchId, isPainted, paintAfterStepId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlacementColour &&
          other.id == this.id &&
          other.placementId == this.placementId &&
          other.swatchId == this.swatchId &&
          other.isPainted == this.isPainted &&
          other.paintAfterStepId == this.paintAfterStepId);
}

class PlacementColoursCompanion extends UpdateCompanion<PlacementColour> {
  final Value<int> id;
  final Value<int> placementId;
  final Value<int> swatchId;
  final Value<bool> isPainted;
  final Value<int?> paintAfterStepId;
  const PlacementColoursCompanion({
    this.id = const Value.absent(),
    this.placementId = const Value.absent(),
    this.swatchId = const Value.absent(),
    this.isPainted = const Value.absent(),
    this.paintAfterStepId = const Value.absent(),
  });
  PlacementColoursCompanion.insert({
    this.id = const Value.absent(),
    required int placementId,
    required int swatchId,
    this.isPainted = const Value.absent(),
    this.paintAfterStepId = const Value.absent(),
  }) : placementId = Value(placementId),
       swatchId = Value(swatchId);
  static Insertable<PlacementColour> custom({
    Expression<int>? id,
    Expression<int>? placementId,
    Expression<int>? swatchId,
    Expression<bool>? isPainted,
    Expression<int>? paintAfterStepId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (placementId != null) 'placement_id': placementId,
      if (swatchId != null) 'swatch_id': swatchId,
      if (isPainted != null) 'is_painted': isPainted,
      if (paintAfterStepId != null) 'paint_after_step_id': paintAfterStepId,
    });
  }

  PlacementColoursCompanion copyWith({
    Value<int>? id,
    Value<int>? placementId,
    Value<int>? swatchId,
    Value<bool>? isPainted,
    Value<int?>? paintAfterStepId,
  }) {
    return PlacementColoursCompanion(
      id: id ?? this.id,
      placementId: placementId ?? this.placementId,
      swatchId: swatchId ?? this.swatchId,
      isPainted: isPainted ?? this.isPainted,
      paintAfterStepId: paintAfterStepId ?? this.paintAfterStepId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (placementId.present) {
      map['placement_id'] = Variable<int>(placementId.value);
    }
    if (swatchId.present) {
      map['swatch_id'] = Variable<int>(swatchId.value);
    }
    if (isPainted.present) {
      map['is_painted'] = Variable<bool>(isPainted.value);
    }
    if (paintAfterStepId.present) {
      map['paint_after_step_id'] = Variable<int>(paintAfterStepId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacementColoursCompanion(')
          ..write('id: $id, ')
          ..write('placementId: $placementId, ')
          ..write('swatchId: $swatchId, ')
          ..write('isPainted: $isPainted, ')
          ..write('paintAfterStepId: $paintAfterStepId')
          ..write(')'))
        .toString();
  }
}

class $PlacementLabelsTable extends PlacementLabels
    with TableInfo<$PlacementLabelsTable, PlacementLabel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacementLabelsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _placementIdMeta = const VerificationMeta(
    'placementId',
  );
  @override
  late final GeneratedColumn<int> placementId = GeneratedColumn<int>(
    'placement_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES placements (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelLeftMeta = const VerificationMeta(
    'labelLeft',
  );
  @override
  late final GeneratedColumn<double> labelLeft = GeneratedColumn<double>(
    'label_left',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelTopMeta = const VerificationMeta(
    'labelTop',
  );
  @override
  late final GeneratedColumn<double> labelTop = GeneratedColumn<double>(
    'label_top',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelWidthMeta = const VerificationMeta(
    'labelWidth',
  );
  @override
  late final GeneratedColumn<double> labelWidth = GeneratedColumn<double>(
    'label_width',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelHeightMeta = const VerificationMeta(
    'labelHeight',
  );
  @override
  late final GeneratedColumn<double> labelHeight = GeneratedColumn<double>(
    'label_height',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    placementId,
    x,
    y,
    labelLeft,
    labelTop,
    labelWidth,
    labelHeight,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'placement_labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlacementLabel> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('placement_id')) {
      context.handle(
        _placementIdMeta,
        placementId.isAcceptableOrUnknown(
          data['placement_id']!,
          _placementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_placementIdMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('label_left')) {
      context.handle(
        _labelLeftMeta,
        labelLeft.isAcceptableOrUnknown(data['label_left']!, _labelLeftMeta),
      );
    }
    if (data.containsKey('label_top')) {
      context.handle(
        _labelTopMeta,
        labelTop.isAcceptableOrUnknown(data['label_top']!, _labelTopMeta),
      );
    }
    if (data.containsKey('label_width')) {
      context.handle(
        _labelWidthMeta,
        labelWidth.isAcceptableOrUnknown(data['label_width']!, _labelWidthMeta),
      );
    }
    if (data.containsKey('label_height')) {
      context.handle(
        _labelHeightMeta,
        labelHeight.isAcceptableOrUnknown(
          data['label_height']!,
          _labelHeightMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlacementLabel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlacementLabel(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      placementId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}placement_id'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      labelLeft: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_left'],
      ),
      labelTop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_top'],
      ),
      labelWidth: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_width'],
      ),
      labelHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}label_height'],
      ),
    );
  }

  @override
  $PlacementLabelsTable createAlias(String alias) {
    return $PlacementLabelsTable(attachedDatabase, alias);
  }
}

class PlacementLabel extends DataClass implements Insertable<PlacementLabel> {
  final int id;
  final int placementId;

  /// Point touched on the reference, fractions of the page.
  final double x;
  final double y;

  /// Box of the printed reference, as [Placements.labelLeft]; null while
  /// not found.
  final double? labelLeft;
  final double? labelTop;
  final double? labelWidth;
  final double? labelHeight;
  const PlacementLabel({
    required this.id,
    required this.placementId,
    required this.x,
    required this.y,
    this.labelLeft,
    this.labelTop,
    this.labelWidth,
    this.labelHeight,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['placement_id'] = Variable<int>(placementId);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    if (!nullToAbsent || labelLeft != null) {
      map['label_left'] = Variable<double>(labelLeft);
    }
    if (!nullToAbsent || labelTop != null) {
      map['label_top'] = Variable<double>(labelTop);
    }
    if (!nullToAbsent || labelWidth != null) {
      map['label_width'] = Variable<double>(labelWidth);
    }
    if (!nullToAbsent || labelHeight != null) {
      map['label_height'] = Variable<double>(labelHeight);
    }
    return map;
  }

  PlacementLabelsCompanion toCompanion(bool nullToAbsent) {
    return PlacementLabelsCompanion(
      id: Value(id),
      placementId: Value(placementId),
      x: Value(x),
      y: Value(y),
      labelLeft: labelLeft == null && nullToAbsent
          ? const Value.absent()
          : Value(labelLeft),
      labelTop: labelTop == null && nullToAbsent
          ? const Value.absent()
          : Value(labelTop),
      labelWidth: labelWidth == null && nullToAbsent
          ? const Value.absent()
          : Value(labelWidth),
      labelHeight: labelHeight == null && nullToAbsent
          ? const Value.absent()
          : Value(labelHeight),
    );
  }

  factory PlacementLabel.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlacementLabel(
      id: serializer.fromJson<int>(json['id']),
      placementId: serializer.fromJson<int>(json['placementId']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      labelLeft: serializer.fromJson<double?>(json['labelLeft']),
      labelTop: serializer.fromJson<double?>(json['labelTop']),
      labelWidth: serializer.fromJson<double?>(json['labelWidth']),
      labelHeight: serializer.fromJson<double?>(json['labelHeight']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'placementId': serializer.toJson<int>(placementId),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'labelLeft': serializer.toJson<double?>(labelLeft),
      'labelTop': serializer.toJson<double?>(labelTop),
      'labelWidth': serializer.toJson<double?>(labelWidth),
      'labelHeight': serializer.toJson<double?>(labelHeight),
    };
  }

  PlacementLabel copyWith({
    int? id,
    int? placementId,
    double? x,
    double? y,
    Value<double?> labelLeft = const Value.absent(),
    Value<double?> labelTop = const Value.absent(),
    Value<double?> labelWidth = const Value.absent(),
    Value<double?> labelHeight = const Value.absent(),
  }) => PlacementLabel(
    id: id ?? this.id,
    placementId: placementId ?? this.placementId,
    x: x ?? this.x,
    y: y ?? this.y,
    labelLeft: labelLeft.present ? labelLeft.value : this.labelLeft,
    labelTop: labelTop.present ? labelTop.value : this.labelTop,
    labelWidth: labelWidth.present ? labelWidth.value : this.labelWidth,
    labelHeight: labelHeight.present ? labelHeight.value : this.labelHeight,
  );
  PlacementLabel copyWithCompanion(PlacementLabelsCompanion data) {
    return PlacementLabel(
      id: data.id.present ? data.id.value : this.id,
      placementId: data.placementId.present
          ? data.placementId.value
          : this.placementId,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      labelLeft: data.labelLeft.present ? data.labelLeft.value : this.labelLeft,
      labelTop: data.labelTop.present ? data.labelTop.value : this.labelTop,
      labelWidth: data.labelWidth.present
          ? data.labelWidth.value
          : this.labelWidth,
      labelHeight: data.labelHeight.present
          ? data.labelHeight.value
          : this.labelHeight,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlacementLabel(')
          ..write('id: $id, ')
          ..write('placementId: $placementId, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('labelLeft: $labelLeft, ')
          ..write('labelTop: $labelTop, ')
          ..write('labelWidth: $labelWidth, ')
          ..write('labelHeight: $labelHeight')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    placementId,
    x,
    y,
    labelLeft,
    labelTop,
    labelWidth,
    labelHeight,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlacementLabel &&
          other.id == this.id &&
          other.placementId == this.placementId &&
          other.x == this.x &&
          other.y == this.y &&
          other.labelLeft == this.labelLeft &&
          other.labelTop == this.labelTop &&
          other.labelWidth == this.labelWidth &&
          other.labelHeight == this.labelHeight);
}

class PlacementLabelsCompanion extends UpdateCompanion<PlacementLabel> {
  final Value<int> id;
  final Value<int> placementId;
  final Value<double> x;
  final Value<double> y;
  final Value<double?> labelLeft;
  final Value<double?> labelTop;
  final Value<double?> labelWidth;
  final Value<double?> labelHeight;
  const PlacementLabelsCompanion({
    this.id = const Value.absent(),
    this.placementId = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.labelLeft = const Value.absent(),
    this.labelTop = const Value.absent(),
    this.labelWidth = const Value.absent(),
    this.labelHeight = const Value.absent(),
  });
  PlacementLabelsCompanion.insert({
    this.id = const Value.absent(),
    required int placementId,
    required double x,
    required double y,
    this.labelLeft = const Value.absent(),
    this.labelTop = const Value.absent(),
    this.labelWidth = const Value.absent(),
    this.labelHeight = const Value.absent(),
  }) : placementId = Value(placementId),
       x = Value(x),
       y = Value(y);
  static Insertable<PlacementLabel> custom({
    Expression<int>? id,
    Expression<int>? placementId,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? labelLeft,
    Expression<double>? labelTop,
    Expression<double>? labelWidth,
    Expression<double>? labelHeight,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (placementId != null) 'placement_id': placementId,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (labelLeft != null) 'label_left': labelLeft,
      if (labelTop != null) 'label_top': labelTop,
      if (labelWidth != null) 'label_width': labelWidth,
      if (labelHeight != null) 'label_height': labelHeight,
    });
  }

  PlacementLabelsCompanion copyWith({
    Value<int>? id,
    Value<int>? placementId,
    Value<double>? x,
    Value<double>? y,
    Value<double?>? labelLeft,
    Value<double?>? labelTop,
    Value<double?>? labelWidth,
    Value<double?>? labelHeight,
  }) {
    return PlacementLabelsCompanion(
      id: id ?? this.id,
      placementId: placementId ?? this.placementId,
      x: x ?? this.x,
      y: y ?? this.y,
      labelLeft: labelLeft ?? this.labelLeft,
      labelTop: labelTop ?? this.labelTop,
      labelWidth: labelWidth ?? this.labelWidth,
      labelHeight: labelHeight ?? this.labelHeight,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (placementId.present) {
      map['placement_id'] = Variable<int>(placementId.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (labelLeft.present) {
      map['label_left'] = Variable<double>(labelLeft.value);
    }
    if (labelTop.present) {
      map['label_top'] = Variable<double>(labelTop.value);
    }
    if (labelWidth.present) {
      map['label_width'] = Variable<double>(labelWidth.value);
    }
    if (labelHeight.present) {
      map['label_height'] = Variable<double>(labelHeight.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacementLabelsCompanion(')
          ..write('id: $id, ')
          ..write('placementId: $placementId, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('labelLeft: $labelLeft, ')
          ..write('labelTop: $labelTop, ')
          ..write('labelWidth: $labelWidth, ')
          ..write('labelHeight: $labelHeight')
          ..write(')'))
        .toString();
  }
}

class $KitExtraNeedsTable extends KitExtraNeeds
    with TableInfo<$KitExtraNeedsTable, KitExtraNeed> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KitExtraNeedsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _paintIdMeta = const VerificationMeta(
    'paintId',
  );
  @override
  late final GeneratedColumn<int> paintId = GeneratedColumn<int>(
    'paint_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES paints (id)',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    paintId,
    label,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kit_extra_needs';
  @override
  VerificationContext validateIntegrity(
    Insertable<KitExtraNeed> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('paint_id')) {
      context.handle(
        _paintIdMeta,
        paintId.isAcceptableOrUnknown(data['paint_id']!, _paintIdMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KitExtraNeed map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KitExtraNeed(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      paintId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_id'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $KitExtraNeedsTable createAlias(String alias) {
    return $KitExtraNeedsTable(attachedDatabase, alias);
  }
}

class KitExtraNeed extends DataClass implements Insertable<KitExtraNeed> {
  final int id;
  final int kitId;

  /// The catalogue paint; null for a consumable.
  final int? paintId;

  /// Name of a consumable ("Apprêt gris Tamiya"), matched with the stock's
  /// consumables by name (case, accents ignored); null for a paint.
  final String? label;

  /// Why it is needed ("vernis final", "2 couches").
  final String? note;
  final DateTime createdAt;
  const KitExtraNeed({
    required this.id,
    required this.kitId,
    this.paintId,
    this.label,
    this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    if (!nullToAbsent || paintId != null) {
      map['paint_id'] = Variable<int>(paintId);
    }
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  KitExtraNeedsCompanion toCompanion(bool nullToAbsent) {
    return KitExtraNeedsCompanion(
      id: Value(id),
      kitId: Value(kitId),
      paintId: paintId == null && nullToAbsent
          ? const Value.absent()
          : Value(paintId),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory KitExtraNeed.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KitExtraNeed(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      paintId: serializer.fromJson<int?>(json['paintId']),
      label: serializer.fromJson<String?>(json['label']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'paintId': serializer.toJson<int?>(paintId),
      'label': serializer.toJson<String?>(label),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  KitExtraNeed copyWith({
    int? id,
    int? kitId,
    Value<int?> paintId = const Value.absent(),
    Value<String?> label = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
  }) => KitExtraNeed(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    paintId: paintId.present ? paintId.value : this.paintId,
    label: label.present ? label.value : this.label,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  KitExtraNeed copyWithCompanion(KitExtraNeedsCompanion data) {
    return KitExtraNeed(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      paintId: data.paintId.present ? data.paintId.value : this.paintId,
      label: data.label.present ? data.label.value : this.label,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KitExtraNeed(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('paintId: $paintId, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kitId, paintId, label, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KitExtraNeed &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.paintId == this.paintId &&
          other.label == this.label &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class KitExtraNeedsCompanion extends UpdateCompanion<KitExtraNeed> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int?> paintId;
  final Value<String?> label;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const KitExtraNeedsCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.paintId = const Value.absent(),
    this.label = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  KitExtraNeedsCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    this.paintId = const Value.absent(),
    this.label = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : kitId = Value(kitId);
  static Insertable<KitExtraNeed> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? paintId,
    Expression<String>? label,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (paintId != null) 'paint_id': paintId,
      if (label != null) 'label': label,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  KitExtraNeedsCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int?>? paintId,
    Value<String?>? label,
    Value<String?>? note,
    Value<DateTime>? createdAt,
  }) {
    return KitExtraNeedsCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      paintId: paintId ?? this.paintId,
      label: label ?? this.label,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (paintId.present) {
      map['paint_id'] = Variable<int>(paintId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KitExtraNeedsCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('paintId: $paintId, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ColourMarksTable extends ColourMarks
    with TableInfo<$ColourMarksTable, ColourMark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ColourMarksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<int> stepId = GeneratedColumn<int>(
    'step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES build_steps (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _swatchIdMeta = const VerificationMeta(
    'swatchId',
  );
  @override
  late final GeneratedColumn<int> swatchId = GeneratedColumn<int>(
    'swatch_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES palette_swatches (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _leftMeta = const VerificationMeta('left');
  @override
  late final GeneratedColumn<double> left = GeneratedColumn<double>(
    'left',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topMeta = const VerificationMeta('top');
  @override
  late final GeneratedColumn<double> top = GeneratedColumn<double>(
    'top',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _paintAfterStepIdMeta = const VerificationMeta(
    'paintAfterStepId',
  );
  @override
  late final GeneratedColumn<int> paintAfterStepId = GeneratedColumn<int>(
    'paint_after_step_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stepId,
    pageId,
    swatchId,
    left,
    top,
    width,
    height,
    createdAt,
    paintAfterStepId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'colour_marks';
  @override
  VerificationContext validateIntegrity(
    Insertable<ColourMark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stepIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('swatch_id')) {
      context.handle(
        _swatchIdMeta,
        swatchId.isAcceptableOrUnknown(data['swatch_id']!, _swatchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_swatchIdMeta);
    }
    if (data.containsKey('left')) {
      context.handle(
        _leftMeta,
        left.isAcceptableOrUnknown(data['left']!, _leftMeta),
      );
    } else if (isInserting) {
      context.missing(_leftMeta);
    }
    if (data.containsKey('top')) {
      context.handle(
        _topMeta,
        top.isAcceptableOrUnknown(data['top']!, _topMeta),
      );
    } else if (isInserting) {
      context.missing(_topMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('paint_after_step_id')) {
      context.handle(
        _paintAfterStepIdMeta,
        paintAfterStepId.isAcceptableOrUnknown(
          data['paint_after_step_id']!,
          _paintAfterStepIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ColourMark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ColourMark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      swatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}swatch_id'],
      )!,
      left: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}left'],
      )!,
      top: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      paintAfterStepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paint_after_step_id'],
      ),
    );
  }

  @override
  $ColourMarksTable createAlias(String alias) {
    return $ColourMarksTable(attachedDatabase, alias);
  }
}

class ColourMark extends DataClass implements Insertable<ColourMark> {
  final int id;
  final int stepId;
  final int pageId;
  final int swatchId;

  /// Box of the printed marker, in fractions of the page.
  final double left;
  final double top;
  final double width;
  final double height;
  final DateTime createdAt;

  /// When to paint, as [PlacementColours.paintAfterStepId] (a sub-assembly
  /// painted once built).
  final int? paintAfterStepId;
  const ColourMark({
    required this.id,
    required this.stepId,
    required this.pageId,
    required this.swatchId,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.createdAt,
    this.paintAfterStepId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['step_id'] = Variable<int>(stepId);
    map['page_id'] = Variable<int>(pageId);
    map['swatch_id'] = Variable<int>(swatchId);
    map['left'] = Variable<double>(left);
    map['top'] = Variable<double>(top);
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || paintAfterStepId != null) {
      map['paint_after_step_id'] = Variable<int>(paintAfterStepId);
    }
    return map;
  }

  ColourMarksCompanion toCompanion(bool nullToAbsent) {
    return ColourMarksCompanion(
      id: Value(id),
      stepId: Value(stepId),
      pageId: Value(pageId),
      swatchId: Value(swatchId),
      left: Value(left),
      top: Value(top),
      width: Value(width),
      height: Value(height),
      createdAt: Value(createdAt),
      paintAfterStepId: paintAfterStepId == null && nullToAbsent
          ? const Value.absent()
          : Value(paintAfterStepId),
    );
  }

  factory ColourMark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ColourMark(
      id: serializer.fromJson<int>(json['id']),
      stepId: serializer.fromJson<int>(json['stepId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      swatchId: serializer.fromJson<int>(json['swatchId']),
      left: serializer.fromJson<double>(json['left']),
      top: serializer.fromJson<double>(json['top']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      paintAfterStepId: serializer.fromJson<int?>(json['paintAfterStepId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'stepId': serializer.toJson<int>(stepId),
      'pageId': serializer.toJson<int>(pageId),
      'swatchId': serializer.toJson<int>(swatchId),
      'left': serializer.toJson<double>(left),
      'top': serializer.toJson<double>(top),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'paintAfterStepId': serializer.toJson<int?>(paintAfterStepId),
    };
  }

  ColourMark copyWith({
    int? id,
    int? stepId,
    int? pageId,
    int? swatchId,
    double? left,
    double? top,
    double? width,
    double? height,
    DateTime? createdAt,
    Value<int?> paintAfterStepId = const Value.absent(),
  }) => ColourMark(
    id: id ?? this.id,
    stepId: stepId ?? this.stepId,
    pageId: pageId ?? this.pageId,
    swatchId: swatchId ?? this.swatchId,
    left: left ?? this.left,
    top: top ?? this.top,
    width: width ?? this.width,
    height: height ?? this.height,
    createdAt: createdAt ?? this.createdAt,
    paintAfterStepId: paintAfterStepId.present
        ? paintAfterStepId.value
        : this.paintAfterStepId,
  );
  ColourMark copyWithCompanion(ColourMarksCompanion data) {
    return ColourMark(
      id: data.id.present ? data.id.value : this.id,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      swatchId: data.swatchId.present ? data.swatchId.value : this.swatchId,
      left: data.left.present ? data.left.value : this.left,
      top: data.top.present ? data.top.value : this.top,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      paintAfterStepId: data.paintAfterStepId.present
          ? data.paintAfterStepId.value
          : this.paintAfterStepId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ColourMark(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('pageId: $pageId, ')
          ..write('swatchId: $swatchId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('createdAt: $createdAt, ')
          ..write('paintAfterStepId: $paintAfterStepId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    stepId,
    pageId,
    swatchId,
    left,
    top,
    width,
    height,
    createdAt,
    paintAfterStepId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ColourMark &&
          other.id == this.id &&
          other.stepId == this.stepId &&
          other.pageId == this.pageId &&
          other.swatchId == this.swatchId &&
          other.left == this.left &&
          other.top == this.top &&
          other.width == this.width &&
          other.height == this.height &&
          other.createdAt == this.createdAt &&
          other.paintAfterStepId == this.paintAfterStepId);
}

class ColourMarksCompanion extends UpdateCompanion<ColourMark> {
  final Value<int> id;
  final Value<int> stepId;
  final Value<int> pageId;
  final Value<int> swatchId;
  final Value<double> left;
  final Value<double> top;
  final Value<double> width;
  final Value<double> height;
  final Value<DateTime> createdAt;
  final Value<int?> paintAfterStepId;
  const ColourMarksCompanion({
    this.id = const Value.absent(),
    this.stepId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.swatchId = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.paintAfterStepId = const Value.absent(),
  });
  ColourMarksCompanion.insert({
    this.id = const Value.absent(),
    required int stepId,
    required int pageId,
    required int swatchId,
    required double left,
    required double top,
    required double width,
    required double height,
    this.createdAt = const Value.absent(),
    this.paintAfterStepId = const Value.absent(),
  }) : stepId = Value(stepId),
       pageId = Value(pageId),
       swatchId = Value(swatchId),
       left = Value(left),
       top = Value(top),
       width = Value(width),
       height = Value(height);
  static Insertable<ColourMark> custom({
    Expression<int>? id,
    Expression<int>? stepId,
    Expression<int>? pageId,
    Expression<int>? swatchId,
    Expression<double>? left,
    Expression<double>? top,
    Expression<double>? width,
    Expression<double>? height,
    Expression<DateTime>? createdAt,
    Expression<int>? paintAfterStepId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stepId != null) 'step_id': stepId,
      if (pageId != null) 'page_id': pageId,
      if (swatchId != null) 'swatch_id': swatchId,
      if (left != null) 'left': left,
      if (top != null) 'top': top,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (createdAt != null) 'created_at': createdAt,
      if (paintAfterStepId != null) 'paint_after_step_id': paintAfterStepId,
    });
  }

  ColourMarksCompanion copyWith({
    Value<int>? id,
    Value<int>? stepId,
    Value<int>? pageId,
    Value<int>? swatchId,
    Value<double>? left,
    Value<double>? top,
    Value<double>? width,
    Value<double>? height,
    Value<DateTime>? createdAt,
    Value<int?>? paintAfterStepId,
  }) {
    return ColourMarksCompanion(
      id: id ?? this.id,
      stepId: stepId ?? this.stepId,
      pageId: pageId ?? this.pageId,
      swatchId: swatchId ?? this.swatchId,
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
      createdAt: createdAt ?? this.createdAt,
      paintAfterStepId: paintAfterStepId ?? this.paintAfterStepId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<int>(stepId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (swatchId.present) {
      map['swatch_id'] = Variable<int>(swatchId.value);
    }
    if (left.present) {
      map['left'] = Variable<double>(left.value);
    }
    if (top.present) {
      map['top'] = Variable<double>(top.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (paintAfterStepId.present) {
      map['paint_after_step_id'] = Variable<int>(paintAfterStepId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ColourMarksCompanion(')
          ..write('id: $id, ')
          ..write('stepId: $stepId, ')
          ..write('pageId: $pageId, ')
          ..write('swatchId: $swatchId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('createdAt: $createdAt, ')
          ..write('paintAfterStepId: $paintAfterStepId')
          ..write(')'))
        .toString();
  }
}

class $PageReadingsTable extends PageReadings
    with TableInfo<$PageReadingsTable, PageReading> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PageReadingsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<DateTime> readAt = GeneratedColumn<DateTime>(
    'read_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _resultJsonMeta = const VerificationMeta(
    'resultJson',
  );
  @override
  late final GeneratedColumn<String> resultJson = GeneratedColumn<String>(
    'result_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, pageId, readAt, resultJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'page_readings';
  @override
  VerificationContext validateIntegrity(
    Insertable<PageReading> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('result_json')) {
      context.handle(
        _resultJsonMeta,
        resultJson.isAcceptableOrUnknown(data['result_json']!, _resultJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_resultJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PageReading map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PageReading(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at'],
      )!,
      resultJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_json'],
      )!,
    );
  }

  @override
  $PageReadingsTable createAlias(String alias) {
    return $PageReadingsTable(attachedDatabase, alias);
  }
}

class PageReading extends DataClass implements Insertable<PageReading> {
  final int id;
  final int pageId;
  final DateTime readAt;
  final String resultJson;
  const PageReading({
    required this.id,
    required this.pageId,
    required this.readAt,
    required this.resultJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['page_id'] = Variable<int>(pageId);
    map['read_at'] = Variable<DateTime>(readAt);
    map['result_json'] = Variable<String>(resultJson);
    return map;
  }

  PageReadingsCompanion toCompanion(bool nullToAbsent) {
    return PageReadingsCompanion(
      id: Value(id),
      pageId: Value(pageId),
      readAt: Value(readAt),
      resultJson: Value(resultJson),
    );
  }

  factory PageReading.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PageReading(
      id: serializer.fromJson<int>(json['id']),
      pageId: serializer.fromJson<int>(json['pageId']),
      readAt: serializer.fromJson<DateTime>(json['readAt']),
      resultJson: serializer.fromJson<String>(json['resultJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pageId': serializer.toJson<int>(pageId),
      'readAt': serializer.toJson<DateTime>(readAt),
      'resultJson': serializer.toJson<String>(resultJson),
    };
  }

  PageReading copyWith({
    int? id,
    int? pageId,
    DateTime? readAt,
    String? resultJson,
  }) => PageReading(
    id: id ?? this.id,
    pageId: pageId ?? this.pageId,
    readAt: readAt ?? this.readAt,
    resultJson: resultJson ?? this.resultJson,
  );
  PageReading copyWithCompanion(PageReadingsCompanion data) {
    return PageReading(
      id: data.id.present ? data.id.value : this.id,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      resultJson: data.resultJson.present
          ? data.resultJson.value
          : this.resultJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PageReading(')
          ..write('id: $id, ')
          ..write('pageId: $pageId, ')
          ..write('readAt: $readAt, ')
          ..write('resultJson: $resultJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, pageId, readAt, resultJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PageReading &&
          other.id == this.id &&
          other.pageId == this.pageId &&
          other.readAt == this.readAt &&
          other.resultJson == this.resultJson);
}

class PageReadingsCompanion extends UpdateCompanion<PageReading> {
  final Value<int> id;
  final Value<int> pageId;
  final Value<DateTime> readAt;
  final Value<String> resultJson;
  const PageReadingsCompanion({
    this.id = const Value.absent(),
    this.pageId = const Value.absent(),
    this.readAt = const Value.absent(),
    this.resultJson = const Value.absent(),
  });
  PageReadingsCompanion.insert({
    this.id = const Value.absent(),
    required int pageId,
    this.readAt = const Value.absent(),
    required String resultJson,
  }) : pageId = Value(pageId),
       resultJson = Value(resultJson);
  static Insertable<PageReading> custom({
    Expression<int>? id,
    Expression<int>? pageId,
    Expression<DateTime>? readAt,
    Expression<String>? resultJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pageId != null) 'page_id': pageId,
      if (readAt != null) 'read_at': readAt,
      if (resultJson != null) 'result_json': resultJson,
    });
  }

  PageReadingsCompanion copyWith({
    Value<int>? id,
    Value<int>? pageId,
    Value<DateTime>? readAt,
    Value<String>? resultJson,
  }) {
    return PageReadingsCompanion(
      id: id ?? this.id,
      pageId: pageId ?? this.pageId,
      readAt: readAt ?? this.readAt,
      resultJson: resultJson ?? this.resultJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<DateTime>(readAt.value);
    }
    if (resultJson.present) {
      map['result_json'] = Variable<String>(resultJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PageReadingsCompanion(')
          ..write('id: $id, ')
          ..write('pageId: $pageId, ')
          ..write('readAt: $readAt, ')
          ..write('resultJson: $resultJson')
          ..write(')'))
        .toString();
  }
}

class $ColourTableRowsTable extends ColourTableRows
    with TableInfo<$ColourTableRowsTable, ColourTableRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ColourTableRowsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _otherCodesMeta = const VerificationMeta(
    'otherCodes',
  );
  @override
  late final GeneratedColumn<String> otherCodes = GeneratedColumn<String>(
    'other_codes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _leftMeta = const VerificationMeta('left');
  @override
  late final GeneratedColumn<double> left = GeneratedColumn<double>(
    'left',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _topMeta = const VerificationMeta('top');
  @override
  late final GeneratedColumn<double> top = GeneratedColumn<double>(
    'top',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _swatchIdMeta = const VerificationMeta(
    'swatchId',
  );
  @override
  late final GeneratedColumn<int> swatchId = GeneratedColumn<int>(
    'swatch_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES palette_swatches (id) ON DELETE SET NULL',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    position,
    code,
    label,
    otherCodes,
    pageId,
    left,
    top,
    width,
    height,
    swatchId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'colour_table_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<ColourTableRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('other_codes')) {
      context.handle(
        _otherCodesMeta,
        otherCodes.isAcceptableOrUnknown(data['other_codes']!, _otherCodesMeta),
      );
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('left')) {
      context.handle(
        _leftMeta,
        left.isAcceptableOrUnknown(data['left']!, _leftMeta),
      );
    }
    if (data.containsKey('top')) {
      context.handle(
        _topMeta,
        top.isAcceptableOrUnknown(data['top']!, _topMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('swatch_id')) {
      context.handle(
        _swatchIdMeta,
        swatchId.isAcceptableOrUnknown(data['swatch_id']!, _swatchIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ColourTableRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ColourTableRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      otherCodes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}other_codes'],
      ),
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      ),
      left: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}left'],
      ),
      top: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      ),
      swatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}swatch_id'],
      ),
    );
  }

  @override
  $ColourTableRowsTable createAlias(String alias) {
    return $ColourTableRowsTable(attachedDatabase, alias);
  }
}

class ColourTableRow extends DataClass implements Insertable<ColourTableRow> {
  final int id;
  final int kitId;

  /// Order in the table, from 1.
  final int position;

  /// Catalogue code of the colour, e.g. "C28"; empty when not read.
  final String code;

  /// The mark printed next to the parts, e.g. "28" (Platz), "XF-16"
  /// (Tamiya) or "A" (a Revell letter); empty when not read. Null on rows
  /// stored before it existed: the code then stands for it.
  final String? label;

  /// Codes of other ranges on the same row, for information ("H18 · 4681").
  final String? otherCodes;

  /// Page and box of the code as printed, fractions of the page; null for a
  /// row Eric added by hand.
  final int? pageId;
  final double? left;
  final double? top;
  final double? width;
  final double? height;

  /// The palette colour of this row; null while it is not validated.
  final int? swatchId;
  const ColourTableRow({
    required this.id,
    required this.kitId,
    required this.position,
    required this.code,
    this.label,
    this.otherCodes,
    this.pageId,
    this.left,
    this.top,
    this.width,
    this.height,
    this.swatchId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    map['position'] = Variable<int>(position);
    map['code'] = Variable<String>(code);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    if (!nullToAbsent || otherCodes != null) {
      map['other_codes'] = Variable<String>(otherCodes);
    }
    if (!nullToAbsent || pageId != null) {
      map['page_id'] = Variable<int>(pageId);
    }
    if (!nullToAbsent || left != null) {
      map['left'] = Variable<double>(left);
    }
    if (!nullToAbsent || top != null) {
      map['top'] = Variable<double>(top);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<double>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<double>(height);
    }
    if (!nullToAbsent || swatchId != null) {
      map['swatch_id'] = Variable<int>(swatchId);
    }
    return map;
  }

  ColourTableRowsCompanion toCompanion(bool nullToAbsent) {
    return ColourTableRowsCompanion(
      id: Value(id),
      kitId: Value(kitId),
      position: Value(position),
      code: Value(code),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      otherCodes: otherCodes == null && nullToAbsent
          ? const Value.absent()
          : Value(otherCodes),
      pageId: pageId == null && nullToAbsent
          ? const Value.absent()
          : Value(pageId),
      left: left == null && nullToAbsent ? const Value.absent() : Value(left),
      top: top == null && nullToAbsent ? const Value.absent() : Value(top),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      swatchId: swatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(swatchId),
    );
  }

  factory ColourTableRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ColourTableRow(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      position: serializer.fromJson<int>(json['position']),
      code: serializer.fromJson<String>(json['code']),
      label: serializer.fromJson<String?>(json['label']),
      otherCodes: serializer.fromJson<String?>(json['otherCodes']),
      pageId: serializer.fromJson<int?>(json['pageId']),
      left: serializer.fromJson<double?>(json['left']),
      top: serializer.fromJson<double?>(json['top']),
      width: serializer.fromJson<double?>(json['width']),
      height: serializer.fromJson<double?>(json['height']),
      swatchId: serializer.fromJson<int?>(json['swatchId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'position': serializer.toJson<int>(position),
      'code': serializer.toJson<String>(code),
      'label': serializer.toJson<String?>(label),
      'otherCodes': serializer.toJson<String?>(otherCodes),
      'pageId': serializer.toJson<int?>(pageId),
      'left': serializer.toJson<double?>(left),
      'top': serializer.toJson<double?>(top),
      'width': serializer.toJson<double?>(width),
      'height': serializer.toJson<double?>(height),
      'swatchId': serializer.toJson<int?>(swatchId),
    };
  }

  ColourTableRow copyWith({
    int? id,
    int? kitId,
    int? position,
    String? code,
    Value<String?> label = const Value.absent(),
    Value<String?> otherCodes = const Value.absent(),
    Value<int?> pageId = const Value.absent(),
    Value<double?> left = const Value.absent(),
    Value<double?> top = const Value.absent(),
    Value<double?> width = const Value.absent(),
    Value<double?> height = const Value.absent(),
    Value<int?> swatchId = const Value.absent(),
  }) => ColourTableRow(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    position: position ?? this.position,
    code: code ?? this.code,
    label: label.present ? label.value : this.label,
    otherCodes: otherCodes.present ? otherCodes.value : this.otherCodes,
    pageId: pageId.present ? pageId.value : this.pageId,
    left: left.present ? left.value : this.left,
    top: top.present ? top.value : this.top,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    swatchId: swatchId.present ? swatchId.value : this.swatchId,
  );
  ColourTableRow copyWithCompanion(ColourTableRowsCompanion data) {
    return ColourTableRow(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      position: data.position.present ? data.position.value : this.position,
      code: data.code.present ? data.code.value : this.code,
      label: data.label.present ? data.label.value : this.label,
      otherCodes: data.otherCodes.present
          ? data.otherCodes.value
          : this.otherCodes,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      left: data.left.present ? data.left.value : this.left,
      top: data.top.present ? data.top.value : this.top,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      swatchId: data.swatchId.present ? data.swatchId.value : this.swatchId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ColourTableRow(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('position: $position, ')
          ..write('code: $code, ')
          ..write('label: $label, ')
          ..write('otherCodes: $otherCodes, ')
          ..write('pageId: $pageId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('swatchId: $swatchId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kitId,
    position,
    code,
    label,
    otherCodes,
    pageId,
    left,
    top,
    width,
    height,
    swatchId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ColourTableRow &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.position == this.position &&
          other.code == this.code &&
          other.label == this.label &&
          other.otherCodes == this.otherCodes &&
          other.pageId == this.pageId &&
          other.left == this.left &&
          other.top == this.top &&
          other.width == this.width &&
          other.height == this.height &&
          other.swatchId == this.swatchId);
}

class ColourTableRowsCompanion extends UpdateCompanion<ColourTableRow> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int> position;
  final Value<String> code;
  final Value<String?> label;
  final Value<String?> otherCodes;
  final Value<int?> pageId;
  final Value<double?> left;
  final Value<double?> top;
  final Value<double?> width;
  final Value<double?> height;
  final Value<int?> swatchId;
  const ColourTableRowsCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.position = const Value.absent(),
    this.code = const Value.absent(),
    this.label = const Value.absent(),
    this.otherCodes = const Value.absent(),
    this.pageId = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.swatchId = const Value.absent(),
  });
  ColourTableRowsCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    required int position,
    required String code,
    this.label = const Value.absent(),
    this.otherCodes = const Value.absent(),
    this.pageId = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.swatchId = const Value.absent(),
  }) : kitId = Value(kitId),
       position = Value(position),
       code = Value(code);
  static Insertable<ColourTableRow> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? position,
    Expression<String>? code,
    Expression<String>? label,
    Expression<String>? otherCodes,
    Expression<int>? pageId,
    Expression<double>? left,
    Expression<double>? top,
    Expression<double>? width,
    Expression<double>? height,
    Expression<int>? swatchId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (position != null) 'position': position,
      if (code != null) 'code': code,
      if (label != null) 'label': label,
      if (otherCodes != null) 'other_codes': otherCodes,
      if (pageId != null) 'page_id': pageId,
      if (left != null) 'left': left,
      if (top != null) 'top': top,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (swatchId != null) 'swatch_id': swatchId,
    });
  }

  ColourTableRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int>? position,
    Value<String>? code,
    Value<String?>? label,
    Value<String?>? otherCodes,
    Value<int?>? pageId,
    Value<double?>? left,
    Value<double?>? top,
    Value<double?>? width,
    Value<double?>? height,
    Value<int?>? swatchId,
  }) {
    return ColourTableRowsCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      position: position ?? this.position,
      code: code ?? this.code,
      label: label ?? this.label,
      otherCodes: otherCodes ?? this.otherCodes,
      pageId: pageId ?? this.pageId,
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
      swatchId: swatchId ?? this.swatchId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (otherCodes.present) {
      map['other_codes'] = Variable<String>(otherCodes.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (left.present) {
      map['left'] = Variable<double>(left.value);
    }
    if (top.present) {
      map['top'] = Variable<double>(top.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (swatchId.present) {
      map['swatch_id'] = Variable<int>(swatchId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ColourTableRowsCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('position: $position, ')
          ..write('code: $code, ')
          ..write('label: $label, ')
          ..write('otherCodes: $otherCodes, ')
          ..write('pageId: $pageId, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('swatchId: $swatchId')
          ..write(')'))
        .toString();
  }
}

class $PageMarkersTable extends PageMarkers
    with TableInfo<$PageMarkersTable, PageMarker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PageMarkersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MarkerKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MarkerKind>($PageMarkersTable.$converterkind);
  static const VerificationMeta _leftMeta = const VerificationMeta('left');
  @override
  late final GeneratedColumn<double> left = GeneratedColumn<double>(
    'left',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topMeta = const VerificationMeta('top');
  @override
  late final GeneratedColumn<double> top = GeneratedColumn<double>(
    'top',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isProposedMeta = const VerificationMeta(
    'isProposed',
  );
  @override
  late final GeneratedColumn<bool> isProposed = GeneratedColumn<bool>(
    'is_proposed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_proposed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pageId,
    kind,
    left,
    top,
    width,
    height,
    isProposed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'page_markers';
  @override
  VerificationContext validateIntegrity(
    Insertable<PageMarker> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('left')) {
      context.handle(
        _leftMeta,
        left.isAcceptableOrUnknown(data['left']!, _leftMeta),
      );
    } else if (isInserting) {
      context.missing(_leftMeta);
    }
    if (data.containsKey('top')) {
      context.handle(
        _topMeta,
        top.isAcceptableOrUnknown(data['top']!, _topMeta),
      );
    } else if (isInserting) {
      context.missing(_topMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('is_proposed')) {
      context.handle(
        _isProposedMeta,
        isProposed.isAcceptableOrUnknown(data['is_proposed']!, _isProposedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PageMarker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PageMarker(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      kind: $PageMarkersTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      left: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}left'],
      )!,
      top: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      isProposed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_proposed'],
      )!,
    );
  }

  @override
  $PageMarkersTable createAlias(String alias) {
    return $PageMarkersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MarkerKind, String, String> $converterkind =
      const EnumNameConverter<MarkerKind>(MarkerKind.values);
}

class PageMarker extends DataClass implements Insertable<PageMarker> {
  final int id;
  final int pageId;
  final MarkerKind kind;
  final double left;
  final double top;
  final double width;
  final double height;

  /// Proposed by the reading, not checked yet: never exported.
  final bool isProposed;
  const PageMarker({
    required this.id,
    required this.pageId,
    required this.kind,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.isProposed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['page_id'] = Variable<int>(pageId);
    {
      map['kind'] = Variable<String>(
        $PageMarkersTable.$converterkind.toSql(kind),
      );
    }
    map['left'] = Variable<double>(left);
    map['top'] = Variable<double>(top);
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    map['is_proposed'] = Variable<bool>(isProposed);
    return map;
  }

  PageMarkersCompanion toCompanion(bool nullToAbsent) {
    return PageMarkersCompanion(
      id: Value(id),
      pageId: Value(pageId),
      kind: Value(kind),
      left: Value(left),
      top: Value(top),
      width: Value(width),
      height: Value(height),
      isProposed: Value(isProposed),
    );
  }

  factory PageMarker.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PageMarker(
      id: serializer.fromJson<int>(json['id']),
      pageId: serializer.fromJson<int>(json['pageId']),
      kind: $PageMarkersTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      left: serializer.fromJson<double>(json['left']),
      top: serializer.fromJson<double>(json['top']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      isProposed: serializer.fromJson<bool>(json['isProposed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pageId': serializer.toJson<int>(pageId),
      'kind': serializer.toJson<String>(
        $PageMarkersTable.$converterkind.toJson(kind),
      ),
      'left': serializer.toJson<double>(left),
      'top': serializer.toJson<double>(top),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'isProposed': serializer.toJson<bool>(isProposed),
    };
  }

  PageMarker copyWith({
    int? id,
    int? pageId,
    MarkerKind? kind,
    double? left,
    double? top,
    double? width,
    double? height,
    bool? isProposed,
  }) => PageMarker(
    id: id ?? this.id,
    pageId: pageId ?? this.pageId,
    kind: kind ?? this.kind,
    left: left ?? this.left,
    top: top ?? this.top,
    width: width ?? this.width,
    height: height ?? this.height,
    isProposed: isProposed ?? this.isProposed,
  );
  PageMarker copyWithCompanion(PageMarkersCompanion data) {
    return PageMarker(
      id: data.id.present ? data.id.value : this.id,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      kind: data.kind.present ? data.kind.value : this.kind,
      left: data.left.present ? data.left.value : this.left,
      top: data.top.present ? data.top.value : this.top,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      isProposed: data.isProposed.present
          ? data.isProposed.value
          : this.isProposed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PageMarker(')
          ..write('id: $id, ')
          ..write('pageId: $pageId, ')
          ..write('kind: $kind, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('isProposed: $isProposed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, pageId, kind, left, top, width, height, isProposed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PageMarker &&
          other.id == this.id &&
          other.pageId == this.pageId &&
          other.kind == this.kind &&
          other.left == this.left &&
          other.top == this.top &&
          other.width == this.width &&
          other.height == this.height &&
          other.isProposed == this.isProposed);
}

class PageMarkersCompanion extends UpdateCompanion<PageMarker> {
  final Value<int> id;
  final Value<int> pageId;
  final Value<MarkerKind> kind;
  final Value<double> left;
  final Value<double> top;
  final Value<double> width;
  final Value<double> height;
  final Value<bool> isProposed;
  const PageMarkersCompanion({
    this.id = const Value.absent(),
    this.pageId = const Value.absent(),
    this.kind = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.isProposed = const Value.absent(),
  });
  PageMarkersCompanion.insert({
    this.id = const Value.absent(),
    required int pageId,
    required MarkerKind kind,
    required double left,
    required double top,
    required double width,
    required double height,
    this.isProposed = const Value.absent(),
  }) : pageId = Value(pageId),
       kind = Value(kind),
       left = Value(left),
       top = Value(top),
       width = Value(width),
       height = Value(height);
  static Insertable<PageMarker> custom({
    Expression<int>? id,
    Expression<int>? pageId,
    Expression<String>? kind,
    Expression<double>? left,
    Expression<double>? top,
    Expression<double>? width,
    Expression<double>? height,
    Expression<bool>? isProposed,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pageId != null) 'page_id': pageId,
      if (kind != null) 'kind': kind,
      if (left != null) 'left': left,
      if (top != null) 'top': top,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (isProposed != null) 'is_proposed': isProposed,
    });
  }

  PageMarkersCompanion copyWith({
    Value<int>? id,
    Value<int>? pageId,
    Value<MarkerKind>? kind,
    Value<double>? left,
    Value<double>? top,
    Value<double>? width,
    Value<double>? height,
    Value<bool>? isProposed,
  }) {
    return PageMarkersCompanion(
      id: id ?? this.id,
      pageId: pageId ?? this.pageId,
      kind: kind ?? this.kind,
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
      isProposed: isProposed ?? this.isProposed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $PageMarkersTable.$converterkind.toSql(kind.value),
      );
    }
    if (left.present) {
      map['left'] = Variable<double>(left.value);
    }
    if (top.present) {
      map['top'] = Variable<double>(top.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (isProposed.present) {
      map['is_proposed'] = Variable<bool>(isProposed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PageMarkersCompanion(')
          ..write('id: $id, ')
          ..write('pageId: $pageId, ')
          ..write('kind: $kind, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('isProposed: $isProposed')
          ..write(')'))
        .toString();
  }
}

class $DecalsTable extends Decals with TableInfo<$DecalsTable, Decal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecalsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sheetIdMeta = const VerificationMeta(
    'sheetId',
  );
  @override
  late final GeneratedColumn<int> sheetId = GeneratedColumn<int>(
    'sheet_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decal_sheets (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, sheetId, number];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decals';
  @override
  VerificationContext validateIntegrity(
    Insertable<Decal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sheet_id')) {
      context.handle(
        _sheetIdMeta,
        sheetId.isAcceptableOrUnknown(data['sheet_id']!, _sheetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sheetIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Decal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Decal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sheetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sheet_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
    );
  }

  @override
  $DecalsTable createAlias(String alias) {
    return $DecalsTable(attachedDatabase, alias);
  }
}

class Decal extends DataClass implements Insertable<Decal> {
  final int id;
  final int sheetId;
  final String number;
  const Decal({required this.id, required this.sheetId, required this.number});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sheet_id'] = Variable<int>(sheetId);
    map['number'] = Variable<String>(number);
    return map;
  }

  DecalsCompanion toCompanion(bool nullToAbsent) {
    return DecalsCompanion(
      id: Value(id),
      sheetId: Value(sheetId),
      number: Value(number),
    );
  }

  factory Decal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Decal(
      id: serializer.fromJson<int>(json['id']),
      sheetId: serializer.fromJson<int>(json['sheetId']),
      number: serializer.fromJson<String>(json['number']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sheetId': serializer.toJson<int>(sheetId),
      'number': serializer.toJson<String>(number),
    };
  }

  Decal copyWith({int? id, int? sheetId, String? number}) => Decal(
    id: id ?? this.id,
    sheetId: sheetId ?? this.sheetId,
    number: number ?? this.number,
  );
  Decal copyWithCompanion(DecalsCompanion data) {
    return Decal(
      id: data.id.present ? data.id.value : this.id,
      sheetId: data.sheetId.present ? data.sheetId.value : this.sheetId,
      number: data.number.present ? data.number.value : this.number,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Decal(')
          ..write('id: $id, ')
          ..write('sheetId: $sheetId, ')
          ..write('number: $number')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sheetId, number);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Decal &&
          other.id == this.id &&
          other.sheetId == this.sheetId &&
          other.number == this.number);
}

class DecalsCompanion extends UpdateCompanion<Decal> {
  final Value<int> id;
  final Value<int> sheetId;
  final Value<String> number;
  const DecalsCompanion({
    this.id = const Value.absent(),
    this.sheetId = const Value.absent(),
    this.number = const Value.absent(),
  });
  DecalsCompanion.insert({
    this.id = const Value.absent(),
    required int sheetId,
    required String number,
  }) : sheetId = Value(sheetId),
       number = Value(number);
  static Insertable<Decal> custom({
    Expression<int>? id,
    Expression<int>? sheetId,
    Expression<String>? number,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sheetId != null) 'sheet_id': sheetId,
      if (number != null) 'number': number,
    });
  }

  DecalsCompanion copyWith({
    Value<int>? id,
    Value<int>? sheetId,
    Value<String>? number,
  }) {
    return DecalsCompanion(
      id: id ?? this.id,
      sheetId: sheetId ?? this.sheetId,
      number: number ?? this.number,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sheetId.present) {
      map['sheet_id'] = Variable<int>(sheetId.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecalsCompanion(')
          ..write('id: $id, ')
          ..write('sheetId: $sheetId, ')
          ..write('number: $number')
          ..write(')'))
        .toString();
  }
}

class $DecalPlacementsTable extends DecalPlacements
    with TableInfo<$DecalPlacementsTable, DecalPlacement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecalPlacementsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kitIdMeta = const VerificationMeta('kitId');
  @override
  late final GeneratedColumn<int> kitId = GeneratedColumn<int>(
    'kit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kits (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<int> stepId = GeneratedColumn<int>(
    'step_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES build_steps (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES manual_pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _decalIdMeta = const VerificationMeta(
    'decalId',
  );
  @override
  late final GeneratedColumn<int> decalId = GeneratedColumn<int>(
    'decal_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decals (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _schemeMeta = const VerificationMeta('scheme');
  @override
  late final GeneratedColumn<String> scheme = GeneratedColumn<String>(
    'scheme',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _leftMeta = const VerificationMeta('left');
  @override
  late final GeneratedColumn<double> left = GeneratedColumn<double>(
    'left',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topMeta = const VerificationMeta('top');
  @override
  late final GeneratedColumn<double> top = GeneratedColumn<double>(
    'top',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DecalState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(DecalState.todo.name),
      ).withConverter<DecalState>($DecalPlacementsTable.$converterstate);
  @override
  late final GeneratedColumnWithTypeConverter<DecalDamageOutcome?, String>
  damageOutcome =
      GeneratedColumn<String>(
        'damage_outcome',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DecalDamageOutcome?>(
        $DecalPlacementsTable.$converterdamageOutcomen,
      );
  static const VerificationMeta _replacedByIdMeta = const VerificationMeta(
    'replacedById',
  );
  @override
  late final GeneratedColumn<int> replacedById = GeneratedColumn<int>(
    'replaced_by_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decals (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _linkedPlacementIdMeta = const VerificationMeta(
    'linkedPlacementId',
  );
  @override
  late final GeneratedColumn<int> linkedPlacementId = GeneratedColumn<int>(
    'linked_placement_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decal_placements (id) ON DELETE CASCADE',
    ),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kitId,
    stepId,
    pageId,
    decalId,
    scheme,
    left,
    top,
    width,
    height,
    state,
    damageOutcome,
    replacedById,
    linkedPlacementId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decal_placements';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecalPlacement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kit_id')) {
      context.handle(
        _kitIdMeta,
        kitId.isAcceptableOrUnknown(data['kit_id']!, _kitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kitIdMeta);
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stepIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('decal_id')) {
      context.handle(
        _decalIdMeta,
        decalId.isAcceptableOrUnknown(data['decal_id']!, _decalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_decalIdMeta);
    }
    if (data.containsKey('scheme')) {
      context.handle(
        _schemeMeta,
        scheme.isAcceptableOrUnknown(data['scheme']!, _schemeMeta),
      );
    }
    if (data.containsKey('left')) {
      context.handle(
        _leftMeta,
        left.isAcceptableOrUnknown(data['left']!, _leftMeta),
      );
    } else if (isInserting) {
      context.missing(_leftMeta);
    }
    if (data.containsKey('top')) {
      context.handle(
        _topMeta,
        top.isAcceptableOrUnknown(data['top']!, _topMeta),
      );
    } else if (isInserting) {
      context.missing(_topMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('replaced_by_id')) {
      context.handle(
        _replacedByIdMeta,
        replacedById.isAcceptableOrUnknown(
          data['replaced_by_id']!,
          _replacedByIdMeta,
        ),
      );
    }
    if (data.containsKey('linked_placement_id')) {
      context.handle(
        _linkedPlacementIdMeta,
        linkedPlacementId.isAcceptableOrUnknown(
          data['linked_placement_id']!,
          _linkedPlacementIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DecalPlacement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecalPlacement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kit_id'],
      )!,
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      decalId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}decal_id'],
      )!,
      scheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheme'],
      ),
      left: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}left'],
      )!,
      top: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      state: $DecalPlacementsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      damageOutcome: $DecalPlacementsTable.$converterdamageOutcomen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}damage_outcome'],
        ),
      ),
      replacedById: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}replaced_by_id'],
      ),
      linkedPlacementId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}linked_placement_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DecalPlacementsTable createAlias(String alias) {
    return $DecalPlacementsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DecalState, String, String> $converterstate =
      const EnumNameConverter<DecalState>(DecalState.values);
  static JsonTypeConverter2<DecalDamageOutcome, String, String>
  $converterdamageOutcome = const EnumNameConverter<DecalDamageOutcome>(
    DecalDamageOutcome.values,
  );
  static JsonTypeConverter2<DecalDamageOutcome?, String?, String?>
  $converterdamageOutcomen = JsonTypeConverter2.asNullable(
    $converterdamageOutcome,
  );
}

class DecalPlacement extends DataClass implements Insertable<DecalPlacement> {
  final int id;
  final int kitId;
  final int stepId;
  final int pageId;
  final int decalId;

  /// Scheme (A, B…); null for all schemes.
  final String? scheme;

  /// Box of the printed marker, in fractions of the page.
  final double left;
  final double top;
  final double width;
  final double height;
  final DecalState state;

  /// What became of a damaged decal; null otherwise.
  final DecalDamageOutcome? damageOutcome;

  /// The decal laid instead of a damaged one (another sheet of the kit).
  final int? replacedById;

  /// A marker of the final marking linked to the placement made at a step:
  /// the same decal, never counted twice.
  final int? linkedPlacementId;
  final DateTime createdAt;
  const DecalPlacement({
    required this.id,
    required this.kitId,
    required this.stepId,
    required this.pageId,
    required this.decalId,
    this.scheme,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.state,
    this.damageOutcome,
    this.replacedById,
    this.linkedPlacementId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kit_id'] = Variable<int>(kitId);
    map['step_id'] = Variable<int>(stepId);
    map['page_id'] = Variable<int>(pageId);
    map['decal_id'] = Variable<int>(decalId);
    if (!nullToAbsent || scheme != null) {
      map['scheme'] = Variable<String>(scheme);
    }
    map['left'] = Variable<double>(left);
    map['top'] = Variable<double>(top);
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    {
      map['state'] = Variable<String>(
        $DecalPlacementsTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || damageOutcome != null) {
      map['damage_outcome'] = Variable<String>(
        $DecalPlacementsTable.$converterdamageOutcomen.toSql(damageOutcome),
      );
    }
    if (!nullToAbsent || replacedById != null) {
      map['replaced_by_id'] = Variable<int>(replacedById);
    }
    if (!nullToAbsent || linkedPlacementId != null) {
      map['linked_placement_id'] = Variable<int>(linkedPlacementId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DecalPlacementsCompanion toCompanion(bool nullToAbsent) {
    return DecalPlacementsCompanion(
      id: Value(id),
      kitId: Value(kitId),
      stepId: Value(stepId),
      pageId: Value(pageId),
      decalId: Value(decalId),
      scheme: scheme == null && nullToAbsent
          ? const Value.absent()
          : Value(scheme),
      left: Value(left),
      top: Value(top),
      width: Value(width),
      height: Value(height),
      state: Value(state),
      damageOutcome: damageOutcome == null && nullToAbsent
          ? const Value.absent()
          : Value(damageOutcome),
      replacedById: replacedById == null && nullToAbsent
          ? const Value.absent()
          : Value(replacedById),
      linkedPlacementId: linkedPlacementId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedPlacementId),
      createdAt: Value(createdAt),
    );
  }

  factory DecalPlacement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecalPlacement(
      id: serializer.fromJson<int>(json['id']),
      kitId: serializer.fromJson<int>(json['kitId']),
      stepId: serializer.fromJson<int>(json['stepId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      decalId: serializer.fromJson<int>(json['decalId']),
      scheme: serializer.fromJson<String?>(json['scheme']),
      left: serializer.fromJson<double>(json['left']),
      top: serializer.fromJson<double>(json['top']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      state: $DecalPlacementsTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      damageOutcome: $DecalPlacementsTable.$converterdamageOutcomen.fromJson(
        serializer.fromJson<String?>(json['damageOutcome']),
      ),
      replacedById: serializer.fromJson<int?>(json['replacedById']),
      linkedPlacementId: serializer.fromJson<int?>(json['linkedPlacementId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kitId': serializer.toJson<int>(kitId),
      'stepId': serializer.toJson<int>(stepId),
      'pageId': serializer.toJson<int>(pageId),
      'decalId': serializer.toJson<int>(decalId),
      'scheme': serializer.toJson<String?>(scheme),
      'left': serializer.toJson<double>(left),
      'top': serializer.toJson<double>(top),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'state': serializer.toJson<String>(
        $DecalPlacementsTable.$converterstate.toJson(state),
      ),
      'damageOutcome': serializer.toJson<String?>(
        $DecalPlacementsTable.$converterdamageOutcomen.toJson(damageOutcome),
      ),
      'replacedById': serializer.toJson<int?>(replacedById),
      'linkedPlacementId': serializer.toJson<int?>(linkedPlacementId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DecalPlacement copyWith({
    int? id,
    int? kitId,
    int? stepId,
    int? pageId,
    int? decalId,
    Value<String?> scheme = const Value.absent(),
    double? left,
    double? top,
    double? width,
    double? height,
    DecalState? state,
    Value<DecalDamageOutcome?> damageOutcome = const Value.absent(),
    Value<int?> replacedById = const Value.absent(),
    Value<int?> linkedPlacementId = const Value.absent(),
    DateTime? createdAt,
  }) => DecalPlacement(
    id: id ?? this.id,
    kitId: kitId ?? this.kitId,
    stepId: stepId ?? this.stepId,
    pageId: pageId ?? this.pageId,
    decalId: decalId ?? this.decalId,
    scheme: scheme.present ? scheme.value : this.scheme,
    left: left ?? this.left,
    top: top ?? this.top,
    width: width ?? this.width,
    height: height ?? this.height,
    state: state ?? this.state,
    damageOutcome: damageOutcome.present
        ? damageOutcome.value
        : this.damageOutcome,
    replacedById: replacedById.present ? replacedById.value : this.replacedById,
    linkedPlacementId: linkedPlacementId.present
        ? linkedPlacementId.value
        : this.linkedPlacementId,
    createdAt: createdAt ?? this.createdAt,
  );
  DecalPlacement copyWithCompanion(DecalPlacementsCompanion data) {
    return DecalPlacement(
      id: data.id.present ? data.id.value : this.id,
      kitId: data.kitId.present ? data.kitId.value : this.kitId,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      decalId: data.decalId.present ? data.decalId.value : this.decalId,
      scheme: data.scheme.present ? data.scheme.value : this.scheme,
      left: data.left.present ? data.left.value : this.left,
      top: data.top.present ? data.top.value : this.top,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      state: data.state.present ? data.state.value : this.state,
      damageOutcome: data.damageOutcome.present
          ? data.damageOutcome.value
          : this.damageOutcome,
      replacedById: data.replacedById.present
          ? data.replacedById.value
          : this.replacedById,
      linkedPlacementId: data.linkedPlacementId.present
          ? data.linkedPlacementId.value
          : this.linkedPlacementId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecalPlacement(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('stepId: $stepId, ')
          ..write('pageId: $pageId, ')
          ..write('decalId: $decalId, ')
          ..write('scheme: $scheme, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('state: $state, ')
          ..write('damageOutcome: $damageOutcome, ')
          ..write('replacedById: $replacedById, ')
          ..write('linkedPlacementId: $linkedPlacementId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kitId,
    stepId,
    pageId,
    decalId,
    scheme,
    left,
    top,
    width,
    height,
    state,
    damageOutcome,
    replacedById,
    linkedPlacementId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecalPlacement &&
          other.id == this.id &&
          other.kitId == this.kitId &&
          other.stepId == this.stepId &&
          other.pageId == this.pageId &&
          other.decalId == this.decalId &&
          other.scheme == this.scheme &&
          other.left == this.left &&
          other.top == this.top &&
          other.width == this.width &&
          other.height == this.height &&
          other.state == this.state &&
          other.damageOutcome == this.damageOutcome &&
          other.replacedById == this.replacedById &&
          other.linkedPlacementId == this.linkedPlacementId &&
          other.createdAt == this.createdAt);
}

class DecalPlacementsCompanion extends UpdateCompanion<DecalPlacement> {
  final Value<int> id;
  final Value<int> kitId;
  final Value<int> stepId;
  final Value<int> pageId;
  final Value<int> decalId;
  final Value<String?> scheme;
  final Value<double> left;
  final Value<double> top;
  final Value<double> width;
  final Value<double> height;
  final Value<DecalState> state;
  final Value<DecalDamageOutcome?> damageOutcome;
  final Value<int?> replacedById;
  final Value<int?> linkedPlacementId;
  final Value<DateTime> createdAt;
  const DecalPlacementsCompanion({
    this.id = const Value.absent(),
    this.kitId = const Value.absent(),
    this.stepId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.decalId = const Value.absent(),
    this.scheme = const Value.absent(),
    this.left = const Value.absent(),
    this.top = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.state = const Value.absent(),
    this.damageOutcome = const Value.absent(),
    this.replacedById = const Value.absent(),
    this.linkedPlacementId = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DecalPlacementsCompanion.insert({
    this.id = const Value.absent(),
    required int kitId,
    required int stepId,
    required int pageId,
    required int decalId,
    this.scheme = const Value.absent(),
    required double left,
    required double top,
    required double width,
    required double height,
    this.state = const Value.absent(),
    this.damageOutcome = const Value.absent(),
    this.replacedById = const Value.absent(),
    this.linkedPlacementId = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : kitId = Value(kitId),
       stepId = Value(stepId),
       pageId = Value(pageId),
       decalId = Value(decalId),
       left = Value(left),
       top = Value(top),
       width = Value(width),
       height = Value(height);
  static Insertable<DecalPlacement> custom({
    Expression<int>? id,
    Expression<int>? kitId,
    Expression<int>? stepId,
    Expression<int>? pageId,
    Expression<int>? decalId,
    Expression<String>? scheme,
    Expression<double>? left,
    Expression<double>? top,
    Expression<double>? width,
    Expression<double>? height,
    Expression<String>? state,
    Expression<String>? damageOutcome,
    Expression<int>? replacedById,
    Expression<int>? linkedPlacementId,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kitId != null) 'kit_id': kitId,
      if (stepId != null) 'step_id': stepId,
      if (pageId != null) 'page_id': pageId,
      if (decalId != null) 'decal_id': decalId,
      if (scheme != null) 'scheme': scheme,
      if (left != null) 'left': left,
      if (top != null) 'top': top,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (state != null) 'state': state,
      if (damageOutcome != null) 'damage_outcome': damageOutcome,
      if (replacedById != null) 'replaced_by_id': replacedById,
      if (linkedPlacementId != null) 'linked_placement_id': linkedPlacementId,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DecalPlacementsCompanion copyWith({
    Value<int>? id,
    Value<int>? kitId,
    Value<int>? stepId,
    Value<int>? pageId,
    Value<int>? decalId,
    Value<String?>? scheme,
    Value<double>? left,
    Value<double>? top,
    Value<double>? width,
    Value<double>? height,
    Value<DecalState>? state,
    Value<DecalDamageOutcome?>? damageOutcome,
    Value<int?>? replacedById,
    Value<int?>? linkedPlacementId,
    Value<DateTime>? createdAt,
  }) {
    return DecalPlacementsCompanion(
      id: id ?? this.id,
      kitId: kitId ?? this.kitId,
      stepId: stepId ?? this.stepId,
      pageId: pageId ?? this.pageId,
      decalId: decalId ?? this.decalId,
      scheme: scheme ?? this.scheme,
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
      state: state ?? this.state,
      damageOutcome: damageOutcome ?? this.damageOutcome,
      replacedById: replacedById ?? this.replacedById,
      linkedPlacementId: linkedPlacementId ?? this.linkedPlacementId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kitId.present) {
      map['kit_id'] = Variable<int>(kitId.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<int>(stepId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (decalId.present) {
      map['decal_id'] = Variable<int>(decalId.value);
    }
    if (scheme.present) {
      map['scheme'] = Variable<String>(scheme.value);
    }
    if (left.present) {
      map['left'] = Variable<double>(left.value);
    }
    if (top.present) {
      map['top'] = Variable<double>(top.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $DecalPlacementsTable.$converterstate.toSql(state.value),
      );
    }
    if (damageOutcome.present) {
      map['damage_outcome'] = Variable<String>(
        $DecalPlacementsTable.$converterdamageOutcomen.toSql(
          damageOutcome.value,
        ),
      );
    }
    if (replacedById.present) {
      map['replaced_by_id'] = Variable<int>(replacedById.value);
    }
    if (linkedPlacementId.present) {
      map['linked_placement_id'] = Variable<int>(linkedPlacementId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecalPlacementsCompanion(')
          ..write('id: $id, ')
          ..write('kitId: $kitId, ')
          ..write('stepId: $stepId, ')
          ..write('pageId: $pageId, ')
          ..write('decalId: $decalId, ')
          ..write('scheme: $scheme, ')
          ..write('left: $left, ')
          ..write('top: $top, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('state: $state, ')
          ..write('damageOutcome: $damageOutcome, ')
          ..write('replacedById: $replacedById, ')
          ..write('linkedPlacementId: $linkedPlacementId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DecalPlacementColoursTable extends DecalPlacementColours
    with TableInfo<$DecalPlacementColoursTable, DecalPlacementColour> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecalPlacementColoursTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _placementIdMeta = const VerificationMeta(
    'placementId',
  );
  @override
  late final GeneratedColumn<int> placementId = GeneratedColumn<int>(
    'placement_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decal_placements (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _swatchIdMeta = const VerificationMeta(
    'swatchId',
  );
  @override
  late final GeneratedColumn<int> swatchId = GeneratedColumn<int>(
    'swatch_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES palette_swatches (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, placementId, swatchId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decal_placement_colours';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecalPlacementColour> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('placement_id')) {
      context.handle(
        _placementIdMeta,
        placementId.isAcceptableOrUnknown(
          data['placement_id']!,
          _placementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_placementIdMeta);
    }
    if (data.containsKey('swatch_id')) {
      context.handle(
        _swatchIdMeta,
        swatchId.isAcceptableOrUnknown(data['swatch_id']!, _swatchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_swatchIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {placementId, swatchId},
  ];
  @override
  DecalPlacementColour map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecalPlacementColour(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      placementId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}placement_id'],
      )!,
      swatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}swatch_id'],
      )!,
    );
  }

  @override
  $DecalPlacementColoursTable createAlias(String alias) {
    return $DecalPlacementColoursTable(attachedDatabase, alias);
  }
}

class DecalPlacementColour extends DataClass
    implements Insertable<DecalPlacementColour> {
  final int id;
  final int placementId;
  final int swatchId;
  const DecalPlacementColour({
    required this.id,
    required this.placementId,
    required this.swatchId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['placement_id'] = Variable<int>(placementId);
    map['swatch_id'] = Variable<int>(swatchId);
    return map;
  }

  DecalPlacementColoursCompanion toCompanion(bool nullToAbsent) {
    return DecalPlacementColoursCompanion(
      id: Value(id),
      placementId: Value(placementId),
      swatchId: Value(swatchId),
    );
  }

  factory DecalPlacementColour.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecalPlacementColour(
      id: serializer.fromJson<int>(json['id']),
      placementId: serializer.fromJson<int>(json['placementId']),
      swatchId: serializer.fromJson<int>(json['swatchId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'placementId': serializer.toJson<int>(placementId),
      'swatchId': serializer.toJson<int>(swatchId),
    };
  }

  DecalPlacementColour copyWith({int? id, int? placementId, int? swatchId}) =>
      DecalPlacementColour(
        id: id ?? this.id,
        placementId: placementId ?? this.placementId,
        swatchId: swatchId ?? this.swatchId,
      );
  DecalPlacementColour copyWithCompanion(DecalPlacementColoursCompanion data) {
    return DecalPlacementColour(
      id: data.id.present ? data.id.value : this.id,
      placementId: data.placementId.present
          ? data.placementId.value
          : this.placementId,
      swatchId: data.swatchId.present ? data.swatchId.value : this.swatchId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecalPlacementColour(')
          ..write('id: $id, ')
          ..write('placementId: $placementId, ')
          ..write('swatchId: $swatchId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, placementId, swatchId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecalPlacementColour &&
          other.id == this.id &&
          other.placementId == this.placementId &&
          other.swatchId == this.swatchId);
}

class DecalPlacementColoursCompanion
    extends UpdateCompanion<DecalPlacementColour> {
  final Value<int> id;
  final Value<int> placementId;
  final Value<int> swatchId;
  const DecalPlacementColoursCompanion({
    this.id = const Value.absent(),
    this.placementId = const Value.absent(),
    this.swatchId = const Value.absent(),
  });
  DecalPlacementColoursCompanion.insert({
    this.id = const Value.absent(),
    required int placementId,
    required int swatchId,
  }) : placementId = Value(placementId),
       swatchId = Value(swatchId);
  static Insertable<DecalPlacementColour> custom({
    Expression<int>? id,
    Expression<int>? placementId,
    Expression<int>? swatchId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (placementId != null) 'placement_id': placementId,
      if (swatchId != null) 'swatch_id': swatchId,
    });
  }

  DecalPlacementColoursCompanion copyWith({
    Value<int>? id,
    Value<int>? placementId,
    Value<int>? swatchId,
  }) {
    return DecalPlacementColoursCompanion(
      id: id ?? this.id,
      placementId: placementId ?? this.placementId,
      swatchId: swatchId ?? this.swatchId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (placementId.present) {
      map['placement_id'] = Variable<int>(placementId.value);
    }
    if (swatchId.present) {
      map['swatch_id'] = Variable<int>(swatchId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecalPlacementColoursCompanion(')
          ..write('id: $id, ')
          ..write('placementId: $placementId, ')
          ..write('swatchId: $swatchId')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BrandsTable brands = $BrandsTable(this);
  late final $PaintsTable paints = $PaintsTable(this);
  late final $PaintMatchesTable paintMatches = $PaintMatchesTable(this);
  late final $StockItemsTable stockItems = $StockItemsTable(this);
  late final $KitsTable kits = $KitsTable(this);
  late final $DecalSheetsTable decalSheets = $DecalSheetsTable(this);
  late final $PurchaseMarksTable purchaseMarks = $PurchaseMarksTable(this);
  late final $KitBrandsTable kitBrands = $KitBrandsTable(this);
  late final $ManualPagesTable manualPages = $ManualPagesTable(this);
  late final $BuildStepsTable buildSteps = $BuildStepsTable(this);
  late final $StepZonesTable stepZones = $StepZonesTable(this);
  late final $StepLinksTable stepLinks = $StepLinksTable(this);
  late final $SpruesTable sprues = $SpruesTable(this);
  late final $PartsTable parts = $PartsTable(this);
  late final $PaletteSwatchesTable paletteSwatches = $PaletteSwatchesTable(
    this,
  );
  late final $PlacementsTable placements = $PlacementsTable(this);
  late final $PlacementColoursTable placementColours = $PlacementColoursTable(
    this,
  );
  late final $PlacementLabelsTable placementLabels = $PlacementLabelsTable(
    this,
  );
  late final $KitExtraNeedsTable kitExtraNeeds = $KitExtraNeedsTable(this);
  late final $ColourMarksTable colourMarks = $ColourMarksTable(this);
  late final $PageReadingsTable pageReadings = $PageReadingsTable(this);
  late final $ColourTableRowsTable colourTableRows = $ColourTableRowsTable(
    this,
  );
  late final $PageMarkersTable pageMarkers = $PageMarkersTable(this);
  late final $DecalsTable decals = $DecalsTable(this);
  late final $DecalPlacementsTable decalPlacements = $DecalPlacementsTable(
    this,
  );
  late final $DecalPlacementColoursTable decalPlacementColours =
      $DecalPlacementColoursTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    brands,
    paints,
    paintMatches,
    stockItems,
    kits,
    decalSheets,
    purchaseMarks,
    kitBrands,
    manualPages,
    buildSteps,
    stepZones,
    stepLinks,
    sprues,
    parts,
    paletteSwatches,
    placements,
    placementColours,
    placementLabels,
    kitExtraNeeds,
    colourMarks,
    pageReadings,
    colourTableRows,
    pageMarkers,
    decals,
    decalPlacements,
    decalPlacementColours,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'paints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('paint_matches', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'paints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('paint_matches', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_sheets', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'paints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('purchase_marks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'paints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('purchase_marks', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decal_sheets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('purchase_marks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('manual_pages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decal_sheets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('manual_pages', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('build_steps', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'build_steps',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('step_zones', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('step_zones', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'build_steps',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('step_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'build_steps',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('step_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('step_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sprues', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('parts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sprues',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('parts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('palette_swatches', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'build_steps',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'parts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'placements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('placement_colours', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'palette_swatches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('placement_colours', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'placements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('placement_labels', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('kit_extra_needs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'build_steps',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('colour_marks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('colour_marks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'palette_swatches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('colour_marks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('page_readings', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('colour_table_rows', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('colour_table_rows', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'palette_swatches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('colour_table_rows', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('page_markers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decal_sheets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decals', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kits',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'build_steps',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'manual_pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decals',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decals',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placements', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decal_placements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'decal_placements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placement_colours', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'palette_swatches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('decal_placement_colours', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$BrandsTableCreateCompanionBuilder = BrandsCompanion Function({
  Value<int> id,
  required String name,
});
typedef $$BrandsTableUpdateCompanionBuilder = BrandsCompanion Function({
  Value<int> id,
  Value<String> name,
});

final class $$BrandsTableReferences
    extends BaseReferences<_$AppDatabase, $BrandsTable, Brand> {
  $$BrandsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PaintsTable, List<Paint>> _paintsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.paints,
    aliasName: 'brands__id__paints__brand_id',
  );

  $$PaintsTableProcessedTableManager get paintsRefs {
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.brandId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_paintsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BrandsTableFilterComposer
    extends Composer<_$AppDatabase, $BrandsTable> {
  $$BrandsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> paintsRefs(
    Expression<bool> Function($$PaintsTableFilterComposer f) f,
  ) {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.brandId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BrandsTableOrderingComposer
    extends Composer<_$AppDatabase, $BrandsTable> {
  $$BrandsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BrandsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BrandsTable> {
  $$BrandsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  Expression<T> paintsRefs<T extends Object>(
    Expression<T> Function($$PaintsTableAnnotationComposer a) f,
  ) {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.brandId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BrandsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BrandsTable,
          Brand,
          $$BrandsTableFilterComposer,
          $$BrandsTableOrderingComposer,
          $$BrandsTableAnnotationComposer,
          $$BrandsTableCreateCompanionBuilder,
          $$BrandsTableUpdateCompanionBuilder,
          (Brand, $$BrandsTableReferences),
          Brand,
          PrefetchHooks Function({bool paintsRefs})
        > {
  $$BrandsTableTableManager(_$AppDatabase db, $BrandsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BrandsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BrandsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BrandsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
          }) => BrandsCompanion(id: id, name: name),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
          }) => BrandsCompanion.insert(id: id, name: name),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BrandsTable, Brand>(table),
                  $$BrandsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({paintsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (paintsRefs) db.paints],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (paintsRefs)
                    await $_getPrefetchedDataByColumns<
                      Brand,
                      $BrandsTable,
                      Paint,
                      $PaintsTable
                    >(
                      currentTable: table,
                      referencedTable: $$BrandsTableReferences._paintsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$BrandsTableReferences(db, table, p0).paintsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'brand_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BrandsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BrandsTable,
      Brand,
      $$BrandsTableFilterComposer,
      $$BrandsTableOrderingComposer,
      $$BrandsTableAnnotationComposer,
      $$BrandsTableCreateCompanionBuilder,
      $$BrandsTableUpdateCompanionBuilder,
      (Brand, $$BrandsTableReferences),
      Brand,
      PrefetchHooks Function({bool paintsRefs})
    >;
typedef $$PaintsTableCreateCompanionBuilder = PaintsCompanion Function({
  Value<int> id,
  required int brandId,
  required String range,
  required String code,
  required String name,
  required int color,
});
typedef $$PaintsTableUpdateCompanionBuilder = PaintsCompanion Function({
  Value<int> id,
  Value<int> brandId,
  Value<String> range,
  Value<String> code,
  Value<String> name,
  Value<int> color,
});

final class $$PaintsTableReferences
    extends BaseReferences<_$AppDatabase, $PaintsTable, Paint> {
  $$PaintsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BrandsTable _brandIdTable(_$AppDatabase db) =>
      db.brands.createAlias('paints__brand_id__brands__id');

  $$BrandsTableProcessedTableManager get brandId {
    final $_column = $_itemColumn<int>('brand_id')!;

    final manager = $$BrandsTableTableManager(
      $_db,
      $_db.brands,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_brandIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PaintMatchesTable, List<PaintMatch>>
  _matchesAsATable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.paintMatches,
    aliasName: 'paints__id__paint_matches__paint_a_id',
  );

  $$PaintMatchesTableProcessedTableManager get matchesAsA {
    final manager = $$PaintMatchesTableTableManager(
      $_db,
      $_db.paintMatches,
    ).filter((f) => f.paintAId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchesAsATable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaintMatchesTable, List<PaintMatch>>
  _matchesAsBTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.paintMatches,
    aliasName: 'paints__id__paint_matches__paint_b_id',
  );

  $$PaintMatchesTableProcessedTableManager get matchesAsB {
    final manager = $$PaintMatchesTableTableManager(
      $_db,
      $_db.paintMatches,
    ).filter((f) => f.paintBId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchesAsBTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StockItemsTable, List<StockItem>>
  _stockItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.stockItems,
    aliasName: 'paints__id__stock_items__paint_id',
  );

  $$StockItemsTableProcessedTableManager get stockItemsRefs {
    final manager = $$StockItemsTableTableManager(
      $_db,
      $_db.stockItems,
    ).filter((f) => f.paintId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_stockItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaletteSwatchesTable, List<PaletteSwatch>>
  _swatchesAsManualPaintTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.paletteSwatches,
        aliasName: 'paints__id__palette_swatches__manual_paint_id',
      );

  $$PaletteSwatchesTableProcessedTableManager get swatchesAsManualPaint {
    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.manualPaintId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _swatchesAsManualPaintTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaletteSwatchesTable, List<PaletteSwatch>>
  _swatchesAsChosenPaintTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.paletteSwatches,
        aliasName: 'paints__id__palette_swatches__paint_id',
      );

  $$PaletteSwatchesTableProcessedTableManager get swatchesAsChosenPaint {
    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.paintId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _swatchesAsChosenPaintTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$KitExtraNeedsTable, List<KitExtraNeed>>
  _kitExtraNeedsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.kitExtraNeeds,
    aliasName: 'paints__id__kit_extra_needs__paint_id',
  );

  $$KitExtraNeedsTableProcessedTableManager get kitExtraNeedsRefs {
    final manager = $$KitExtraNeedsTableTableManager(
      $_db,
      $_db.kitExtraNeeds,
    ).filter((f) => f.paintId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_kitExtraNeedsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PaintsTableFilterComposer
    extends Composer<_$AppDatabase, $PaintsTable> {
  $$PaintsTableFilterComposer({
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

  ColumnFilters<String> get range => $composableBuilder(
    column: $table.range,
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

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  $$BrandsTableFilterComposer get brandId {
    final $$BrandsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.brandId,
      referencedTable: $db.brands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BrandsTableFilterComposer(
            $db: $db,
            $table: $db.brands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> matchesAsA(
    Expression<bool> Function($$PaintMatchesTableFilterComposer f) f,
  ) {
    final $$PaintMatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paintMatches,
      getReferencedColumn: (t) => t.paintAId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintMatchesTableFilterComposer(
            $db: $db,
            $table: $db.paintMatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> matchesAsB(
    Expression<bool> Function($$PaintMatchesTableFilterComposer f) f,
  ) {
    final $$PaintMatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paintMatches,
      getReferencedColumn: (t) => t.paintBId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintMatchesTableFilterComposer(
            $db: $db,
            $table: $db.paintMatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> stockItemsRefs(
    Expression<bool> Function($$StockItemsTableFilterComposer f) f,
  ) {
    final $$StockItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stockItems,
      getReferencedColumn: (t) => t.paintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StockItemsTableFilterComposer(
            $db: $db,
            $table: $db.stockItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> swatchesAsManualPaint(
    Expression<bool> Function($$PaletteSwatchesTableFilterComposer f) f,
  ) {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.manualPaintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> swatchesAsChosenPaint(
    Expression<bool> Function($$PaletteSwatchesTableFilterComposer f) f,
  ) {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.paintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> kitExtraNeedsRefs(
    Expression<bool> Function($$KitExtraNeedsTableFilterComposer f) f,
  ) {
    final $$KitExtraNeedsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kitExtraNeeds,
      getReferencedColumn: (t) => t.paintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitExtraNeedsTableFilterComposer(
            $db: $db,
            $table: $db.kitExtraNeeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PaintsTableOrderingComposer
    extends Composer<_$AppDatabase, $PaintsTable> {
  $$PaintsTableOrderingComposer({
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

  ColumnOrderings<String> get range => $composableBuilder(
    column: $table.range,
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

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  $$BrandsTableOrderingComposer get brandId {
    final $$BrandsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.brandId,
      referencedTable: $db.brands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BrandsTableOrderingComposer(
            $db: $db,
            $table: $db.brands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaintsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaintsTable> {
  $$PaintsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get range =>
      $composableBuilder(column: $table.range, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  $$BrandsTableAnnotationComposer get brandId {
    final $$BrandsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.brandId,
      referencedTable: $db.brands,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BrandsTableAnnotationComposer(
            $db: $db,
            $table: $db.brands,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> matchesAsA<T extends Object>(
    Expression<T> Function($$PaintMatchesTableAnnotationComposer a) f,
  ) {
    final $$PaintMatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paintMatches,
      getReferencedColumn: (t) => t.paintAId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintMatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paintMatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> matchesAsB<T extends Object>(
    Expression<T> Function($$PaintMatchesTableAnnotationComposer a) f,
  ) {
    final $$PaintMatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paintMatches,
      getReferencedColumn: (t) => t.paintBId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintMatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paintMatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> stockItemsRefs<T extends Object>(
    Expression<T> Function($$StockItemsTableAnnotationComposer a) f,
  ) {
    final $$StockItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stockItems,
      getReferencedColumn: (t) => t.paintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StockItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.stockItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> swatchesAsManualPaint<T extends Object>(
    Expression<T> Function($$PaletteSwatchesTableAnnotationComposer a) f,
  ) {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.manualPaintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> swatchesAsChosenPaint<T extends Object>(
    Expression<T> Function($$PaletteSwatchesTableAnnotationComposer a) f,
  ) {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.paintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> kitExtraNeedsRefs<T extends Object>(
    Expression<T> Function($$KitExtraNeedsTableAnnotationComposer a) f,
  ) {
    final $$KitExtraNeedsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kitExtraNeeds,
      getReferencedColumn: (t) => t.paintId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitExtraNeedsTableAnnotationComposer(
            $db: $db,
            $table: $db.kitExtraNeeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PaintsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaintsTable,
          Paint,
          $$PaintsTableFilterComposer,
          $$PaintsTableOrderingComposer,
          $$PaintsTableAnnotationComposer,
          $$PaintsTableCreateCompanionBuilder,
          $$PaintsTableUpdateCompanionBuilder,
          (Paint, $$PaintsTableReferences),
          Paint,
          PrefetchHooks Function({
            bool brandId,
            bool matchesAsA,
            bool matchesAsB,
            bool stockItemsRefs,
            bool swatchesAsManualPaint,
            bool swatchesAsChosenPaint,
            bool kitExtraNeedsRefs,
          })
        > {
  $$PaintsTableTableManager(_$AppDatabase db, $PaintsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaintsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaintsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaintsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> brandId = const Value.absent(),
                Value<String> range = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> color = const Value.absent(),
              }) => PaintsCompanion(
                id: id,
                brandId: brandId,
                range: range,
                code: code,
                name: name,
                color: color,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int brandId,
                required String range,
                required String code,
                required String name,
                required int color,
              }) => PaintsCompanion.insert(
                id: id,
                brandId: brandId,
                range: range,
                code: code,
                name: name,
                color: color,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaintsTable, Paint>(table),
                  $$PaintsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                brandId = false,
                matchesAsA = false,
                matchesAsB = false,
                stockItemsRefs = false,
                swatchesAsManualPaint = false,
                swatchesAsChosenPaint = false,
                kitExtraNeedsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (matchesAsA) db.paintMatches,
                    if (matchesAsB) db.paintMatches,
                    if (stockItemsRefs) db.stockItems,
                    if (swatchesAsManualPaint) db.paletteSwatches,
                    if (swatchesAsChosenPaint) db.paletteSwatches,
                    if (kitExtraNeedsRefs) db.kitExtraNeeds,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (brandId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.brandId,
                            referencedTable: $$PaintsTableReferences
                                ._brandIdTable(db),
                            referencedColumn: $$PaintsTableReferences
                                ._brandIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (matchesAsA)
                        await $_getPrefetchedDataByColumns<
                          Paint,
                          $PaintsTable,
                          PaintMatch,
                          $PaintMatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaintsTableReferences
                              ._matchesAsATable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaintsTableReferences(db, table, p0).matchesAsA,
                          currentColumn: 'id',
                          referencedColumn: 'paint_a_id',
                          typedResults: items,
                        ),
                      if (matchesAsB)
                        await $_getPrefetchedDataByColumns<
                          Paint,
                          $PaintsTable,
                          PaintMatch,
                          $PaintMatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaintsTableReferences
                              ._matchesAsBTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaintsTableReferences(db, table, p0).matchesAsB,
                          currentColumn: 'id',
                          referencedColumn: 'paint_b_id',
                          typedResults: items,
                        ),
                      if (stockItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Paint,
                          $PaintsTable,
                          StockItem,
                          $StockItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaintsTableReferences
                              ._stockItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaintsTableReferences(
                                db,
                                table,
                                p0,
                              ).stockItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'paint_id',
                          typedResults: items,
                        ),
                      if (swatchesAsManualPaint)
                        await $_getPrefetchedDataByColumns<
                          Paint,
                          $PaintsTable,
                          PaletteSwatch,
                          $PaletteSwatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaintsTableReferences
                              ._swatchesAsManualPaintTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaintsTableReferences(
                                db,
                                table,
                                p0,
                              ).swatchesAsManualPaint,
                          currentColumn: 'id',
                          referencedColumn: 'manual_paint_id',
                          typedResults: items,
                        ),
                      if (swatchesAsChosenPaint)
                        await $_getPrefetchedDataByColumns<
                          Paint,
                          $PaintsTable,
                          PaletteSwatch,
                          $PaletteSwatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaintsTableReferences
                              ._swatchesAsChosenPaintTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaintsTableReferences(
                                db,
                                table,
                                p0,
                              ).swatchesAsChosenPaint,
                          currentColumn: 'id',
                          referencedColumn: 'paint_id',
                          typedResults: items,
                        ),
                      if (kitExtraNeedsRefs)
                        await $_getPrefetchedDataByColumns<
                          Paint,
                          $PaintsTable,
                          KitExtraNeed,
                          $KitExtraNeedsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaintsTableReferences
                              ._kitExtraNeedsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaintsTableReferences(
                                db,
                                table,
                                p0,
                              ).kitExtraNeedsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'paint_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PaintsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaintsTable,
      Paint,
      $$PaintsTableFilterComposer,
      $$PaintsTableOrderingComposer,
      $$PaintsTableAnnotationComposer,
      $$PaintsTableCreateCompanionBuilder,
      $$PaintsTableUpdateCompanionBuilder,
      (Paint, $$PaintsTableReferences),
      Paint,
      PrefetchHooks Function({
        bool brandId,
        bool matchesAsA,
        bool matchesAsB,
        bool stockItemsRefs,
        bool swatchesAsManualPaint,
        bool swatchesAsChosenPaint,
        bool kitExtraNeedsRefs,
      })
    >;
typedef $$PaintMatchesTableCreateCompanionBuilder =
    PaintMatchesCompanion Function({
      Value<int> id,
      required int paintAId,
      required int paintBId,
      required MatchConfidence confidence,
      required MatchSource source,
    });
typedef $$PaintMatchesTableUpdateCompanionBuilder =
    PaintMatchesCompanion Function({
      Value<int> id,
      Value<int> paintAId,
      Value<int> paintBId,
      Value<MatchConfidence> confidence,
      Value<MatchSource> source,
    });

final class $$PaintMatchesTableReferences
    extends BaseReferences<_$AppDatabase, $PaintMatchesTable, PaintMatch> {
  $$PaintMatchesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PaintsTable _paintAIdTable(_$AppDatabase db) =>
      db.paints.createAlias('paint_matches__paint_a_id__paints__id');

  $$PaintsTableProcessedTableManager get paintAId {
    final $_column = $_itemColumn<int>('paint_a_id')!;

    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paintAIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaintsTable _paintBIdTable(_$AppDatabase db) =>
      db.paints.createAlias('paint_matches__paint_b_id__paints__id');

  $$PaintsTableProcessedTableManager get paintBId {
    final $_column = $_itemColumn<int>('paint_b_id')!;

    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paintBIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PaintMatchesTableFilterComposer
    extends Composer<_$AppDatabase, $PaintMatchesTable> {
  $$PaintMatchesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<MatchConfidence, MatchConfidence, String>
  get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<MatchSource, MatchSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$PaintsTableFilterComposer get paintAId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintAId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableFilterComposer get paintBId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintBId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaintMatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $PaintMatchesTable> {
  $$PaintMatchesTableOrderingComposer({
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

  ColumnOrderings<String> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  $$PaintsTableOrderingComposer get paintAId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintAId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableOrderingComposer get paintBId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintBId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaintMatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaintMatchesTable> {
  $$PaintMatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MatchConfidence, String> get confidence =>
      $composableBuilder(
        column: $table.confidence,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<MatchSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  $$PaintsTableAnnotationComposer get paintAId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintAId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableAnnotationComposer get paintBId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintBId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaintMatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaintMatchesTable,
          PaintMatch,
          $$PaintMatchesTableFilterComposer,
          $$PaintMatchesTableOrderingComposer,
          $$PaintMatchesTableAnnotationComposer,
          $$PaintMatchesTableCreateCompanionBuilder,
          $$PaintMatchesTableUpdateCompanionBuilder,
          (PaintMatch, $$PaintMatchesTableReferences),
          PaintMatch,
          PrefetchHooks Function({bool paintAId, bool paintBId})
        > {
  $$PaintMatchesTableTableManager(_$AppDatabase db, $PaintMatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaintMatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaintMatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaintMatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> paintAId = const Value.absent(),
                Value<int> paintBId = const Value.absent(),
                Value<MatchConfidence> confidence = const Value.absent(),
                Value<MatchSource> source = const Value.absent(),
              }) => PaintMatchesCompanion(
                id: id,
                paintAId: paintAId,
                paintBId: paintBId,
                confidence: confidence,
                source: source,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int paintAId,
                required int paintBId,
                required MatchConfidence confidence,
                required MatchSource source,
              }) => PaintMatchesCompanion.insert(
                id: id,
                paintAId: paintAId,
                paintBId: paintBId,
                confidence: confidence,
                source: source,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaintMatchesTable, PaintMatch>(table),
                  $$PaintMatchesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({paintAId = false, paintBId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (paintAId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.paintAId,
                        referencedTable: $$PaintMatchesTableReferences
                            ._paintAIdTable(db),
                        referencedColumn: $$PaintMatchesTableReferences
                            ._paintAIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (paintBId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.paintBId,
                        referencedTable: $$PaintMatchesTableReferences
                            ._paintBIdTable(db),
                        referencedColumn: $$PaintMatchesTableReferences
                            ._paintBIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PaintMatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaintMatchesTable,
      PaintMatch,
      $$PaintMatchesTableFilterComposer,
      $$PaintMatchesTableOrderingComposer,
      $$PaintMatchesTableAnnotationComposer,
      $$PaintMatchesTableCreateCompanionBuilder,
      $$PaintMatchesTableUpdateCompanionBuilder,
      (PaintMatch, $$PaintMatchesTableReferences),
      PaintMatch,
      PrefetchHooks Function({bool paintAId, bool paintBId})
    >;
typedef $$StockItemsTableCreateCompanionBuilder = StockItemsCompanion Function({
  Value<int> id,
  Value<int?> paintId,
  Value<String?> label,
  Value<ConsumableKind> consumableKind,
  Value<int> closedCount,
  Value<int> openedCount,
});
typedef $$StockItemsTableUpdateCompanionBuilder = StockItemsCompanion Function({
  Value<int> id,
  Value<int?> paintId,
  Value<String?> label,
  Value<ConsumableKind> consumableKind,
  Value<int> closedCount,
  Value<int> openedCount,
});

final class $$StockItemsTableReferences
    extends BaseReferences<_$AppDatabase, $StockItemsTable, StockItem> {
  $$StockItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PaintsTable _paintIdTable(_$AppDatabase db) =>
      db.paints.createAlias('stock_items__paint_id__paints__id');

  $$PaintsTableProcessedTableManager? get paintId {
    final $_column = $_itemColumn<int>('paint_id');
    if ($_column == null) return null;
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paintIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StockItemsTableFilterComposer
    extends Composer<_$AppDatabase, $StockItemsTable> {
  $$StockItemsTableFilterComposer({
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

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ConsumableKind, ConsumableKind, String>
  get consumableKind => $composableBuilder(
    column: $table.consumableKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get closedCount => $composableBuilder(
    column: $table.closedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openedCount => $composableBuilder(
    column: $table.openedCount,
    builder: (column) => ColumnFilters(column),
  );

  $$PaintsTableFilterComposer get paintId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $StockItemsTable> {
  $$StockItemsTableOrderingComposer({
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

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get consumableKind => $composableBuilder(
    column: $table.consumableKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closedCount => $composableBuilder(
    column: $table.closedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedCount => $composableBuilder(
    column: $table.openedCount,
    builder: (column) => ColumnOrderings(column),
  );

  $$PaintsTableOrderingComposer get paintId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockItemsTable> {
  $$StockItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ConsumableKind, String> get consumableKind =>
      $composableBuilder(
        column: $table.consumableKind,
        builder: (column) => column,
      );

  GeneratedColumn<int> get closedCount => $composableBuilder(
    column: $table.closedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get openedCount => $composableBuilder(
    column: $table.openedCount,
    builder: (column) => column,
  );

  $$PaintsTableAnnotationComposer get paintId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockItemsTable,
          StockItem,
          $$StockItemsTableFilterComposer,
          $$StockItemsTableOrderingComposer,
          $$StockItemsTableAnnotationComposer,
          $$StockItemsTableCreateCompanionBuilder,
          $$StockItemsTableUpdateCompanionBuilder,
          (StockItem, $$StockItemsTableReferences),
          StockItem,
          PrefetchHooks Function({bool paintId})
        > {
  $$StockItemsTableTableManager(_$AppDatabase db, $StockItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StockItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<ConsumableKind> consumableKind = const Value.absent(),
                Value<int> closedCount = const Value.absent(),
                Value<int> openedCount = const Value.absent(),
              }) => StockItemsCompanion(
                id: id,
                paintId: paintId,
                label: label,
                consumableKind: consumableKind,
                closedCount: closedCount,
                openedCount: openedCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<ConsumableKind> consumableKind = const Value.absent(),
                Value<int> closedCount = const Value.absent(),
                Value<int> openedCount = const Value.absent(),
              }) => StockItemsCompanion.insert(
                id: id,
                paintId: paintId,
                label: label,
                consumableKind: consumableKind,
                closedCount: closedCount,
                openedCount: openedCount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockItemsTable, StockItem>(table),
                  $$StockItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({paintId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (paintId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.paintId,
                        referencedTable: $$StockItemsTableReferences
                            ._paintIdTable(db),
                        referencedColumn: $$StockItemsTableReferences
                            ._paintIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$StockItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockItemsTable,
      StockItem,
      $$StockItemsTableFilterComposer,
      $$StockItemsTableOrderingComposer,
      $$StockItemsTableAnnotationComposer,
      $$StockItemsTableCreateCompanionBuilder,
      $$StockItemsTableUpdateCompanionBuilder,
      (StockItem, $$StockItemsTableReferences),
      StockItem,
      PrefetchHooks Function({bool paintId})
    >;
typedef $$KitsTableCreateCompanionBuilder = KitsCompanion Function({
  Value<int> id,
  required String name,
  required String manufacturer,
  required String reference,
  required String scale,
  Value<KitStatus> status,
  Value<String?> barcode,
  Value<String?> photoPath,
  Value<String?> scheme,
  Value<PartNumbering> partNumbering,
  Value<DateTime> createdAt,
  Value<bool> groupDecalSessions,
});
typedef $$KitsTableUpdateCompanionBuilder = KitsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> manufacturer,
  Value<String> reference,
  Value<String> scale,
  Value<KitStatus> status,
  Value<String?> barcode,
  Value<String?> photoPath,
  Value<String?> scheme,
  Value<PartNumbering> partNumbering,
  Value<DateTime> createdAt,
  Value<bool> groupDecalSessions,
});

final class $$KitsTableReferences
    extends BaseReferences<_$AppDatabase, $KitsTable, Kit> {
  $$KitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DecalSheetsTable, List<DecalSheet>>
  _decalSheetsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.decalSheets,
    aliasName: 'kits__id__decal_sheets__kit_id',
  );

  $$DecalSheetsTableProcessedTableManager get decalSheetsRefs {
    final manager = $$DecalSheetsTableTableManager(
      $_db,
      $_db.decalSheets,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_decalSheetsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ManualPagesTable, List<ManualPage>>
  _manualPagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.manualPages,
    aliasName: 'kits__id__manual_pages__kit_id',
  );

  $$ManualPagesTableProcessedTableManager get manualPagesRefs {
    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_manualPagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BuildStepsTable, List<BuildStep>>
  _buildStepsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.buildSteps,
    aliasName: 'kits__id__build_steps__kit_id',
  );

  $$BuildStepsTableProcessedTableManager get buildStepsRefs {
    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_buildStepsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SpruesTable, List<Sprue>> _spruesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sprues,
    aliasName: 'kits__id__sprues__kit_id',
  );

  $$SpruesTableProcessedTableManager get spruesRefs {
    final manager = $$SpruesTableTableManager(
      $_db,
      $_db.sprues,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_spruesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PartsTable, List<Part>> _partsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.parts,
    aliasName: 'kits__id__parts__kit_id',
  );

  $$PartsTableProcessedTableManager get partsRefs {
    final manager = $$PartsTableTableManager(
      $_db,
      $_db.parts,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_partsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaletteSwatchesTable, List<PaletteSwatch>>
  _paletteSwatchesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.paletteSwatches,
    aliasName: 'kits__id__palette_swatches__kit_id',
  );

  $$PaletteSwatchesTableProcessedTableManager get paletteSwatchesRefs {
    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _paletteSwatchesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$KitExtraNeedsTable, List<KitExtraNeed>>
  _kitExtraNeedsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.kitExtraNeeds,
    aliasName: 'kits__id__kit_extra_needs__kit_id',
  );

  $$KitExtraNeedsTableProcessedTableManager get kitExtraNeedsRefs {
    final manager = $$KitExtraNeedsTableTableManager(
      $_db,
      $_db.kitExtraNeeds,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_kitExtraNeedsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ColourTableRowsTable, List<ColourTableRow>>
  _colourTableRowsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.colourTableRows,
    aliasName: 'kits__id__colour_table_rows__kit_id',
  );

  $$ColourTableRowsTableProcessedTableManager get colourTableRowsRefs {
    final manager = $$ColourTableRowsTableTableManager(
      $_db,
      $_db.colourTableRows,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _colourTableRowsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DecalPlacementsTable, List<DecalPlacement>>
  _decalPlacementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.decalPlacements,
    aliasName: 'kits__id__decal_placements__kit_id',
  );

  $$DecalPlacementsTableProcessedTableManager get decalPlacementsRefs {
    final manager = $$DecalPlacementsTableTableManager(
      $_db,
      $_db.decalPlacements,
    ).filter((f) => f.kitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _decalPlacementsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$KitsTableFilterComposer extends Composer<_$AppDatabase, $KitsTable> {
  $$KitsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manufacturer => $composableBuilder(
    column: $table.manufacturer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scale => $composableBuilder(
    column: $table.scale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<KitStatus, KitStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PartNumbering, PartNumbering, String>
  get partNumbering => $composableBuilder(
    column: $table.partNumbering,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get groupDecalSessions => $composableBuilder(
    column: $table.groupDecalSessions,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> decalSheetsRefs(
    Expression<bool> Function($$DecalSheetsTableFilterComposer f) f,
  ) {
    final $$DecalSheetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableFilterComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> manualPagesRefs(
    Expression<bool> Function($$ManualPagesTableFilterComposer f) f,
  ) {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> buildStepsRefs(
    Expression<bool> Function($$BuildStepsTableFilterComposer f) f,
  ) {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> spruesRefs(
    Expression<bool> Function($$SpruesTableFilterComposer f) f,
  ) {
    final $$SpruesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sprues,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpruesTableFilterComposer(
            $db: $db,
            $table: $db.sprues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> partsRefs(
    Expression<bool> Function($$PartsTableFilterComposer f) f,
  ) {
    final $$PartsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableFilterComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paletteSwatchesRefs(
    Expression<bool> Function($$PaletteSwatchesTableFilterComposer f) f,
  ) {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> kitExtraNeedsRefs(
    Expression<bool> Function($$KitExtraNeedsTableFilterComposer f) f,
  ) {
    final $$KitExtraNeedsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kitExtraNeeds,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitExtraNeedsTableFilterComposer(
            $db: $db,
            $table: $db.kitExtraNeeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> colourTableRowsRefs(
    Expression<bool> Function($$ColourTableRowsTableFilterComposer f) f,
  ) {
    final $$ColourTableRowsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourTableRows,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourTableRowsTableFilterComposer(
            $db: $db,
            $table: $db.colourTableRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> decalPlacementsRefs(
    Expression<bool> Function($$DecalPlacementsTableFilterComposer f) f,
  ) {
    final $$DecalPlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableFilterComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KitsTableOrderingComposer extends Composer<_$AppDatabase, $KitsTable> {
  $$KitsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manufacturer => $composableBuilder(
    column: $table.manufacturer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scale => $composableBuilder(
    column: $table.scale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partNumbering => $composableBuilder(
    column: $table.partNumbering,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get groupDecalSessions => $composableBuilder(
    column: $table.groupDecalSessions,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KitsTable> {
  $$KitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get manufacturer => $composableBuilder(
    column: $table.manufacturer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get scale =>
      $composableBuilder(column: $table.scale, builder: (column) => column);

  GeneratedColumnWithTypeConverter<KitStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get scheme =>
      $composableBuilder(column: $table.scheme, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PartNumbering, String> get partNumbering =>
      $composableBuilder(
        column: $table.partNumbering,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get groupDecalSessions => $composableBuilder(
    column: $table.groupDecalSessions,
    builder: (column) => column,
  );

  Expression<T> decalSheetsRefs<T extends Object>(
    Expression<T> Function($$DecalSheetsTableAnnotationComposer a) f,
  ) {
    final $$DecalSheetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> manualPagesRefs<T extends Object>(
    Expression<T> Function($$ManualPagesTableAnnotationComposer a) f,
  ) {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> buildStepsRefs<T extends Object>(
    Expression<T> Function($$BuildStepsTableAnnotationComposer a) f,
  ) {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> spruesRefs<T extends Object>(
    Expression<T> Function($$SpruesTableAnnotationComposer a) f,
  ) {
    final $$SpruesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sprues,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpruesTableAnnotationComposer(
            $db: $db,
            $table: $db.sprues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> partsRefs<T extends Object>(
    Expression<T> Function($$PartsTableAnnotationComposer a) f,
  ) {
    final $$PartsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableAnnotationComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paletteSwatchesRefs<T extends Object>(
    Expression<T> Function($$PaletteSwatchesTableAnnotationComposer a) f,
  ) {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> kitExtraNeedsRefs<T extends Object>(
    Expression<T> Function($$KitExtraNeedsTableAnnotationComposer a) f,
  ) {
    final $$KitExtraNeedsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kitExtraNeeds,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitExtraNeedsTableAnnotationComposer(
            $db: $db,
            $table: $db.kitExtraNeeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> colourTableRowsRefs<T extends Object>(
    Expression<T> Function($$ColourTableRowsTableAnnotationComposer a) f,
  ) {
    final $$ColourTableRowsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourTableRows,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourTableRowsTableAnnotationComposer(
            $db: $db,
            $table: $db.colourTableRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> decalPlacementsRefs<T extends Object>(
    Expression<T> Function($$DecalPlacementsTableAnnotationComposer a) f,
  ) {
    final $$DecalPlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.kitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KitsTable,
          Kit,
          $$KitsTableFilterComposer,
          $$KitsTableOrderingComposer,
          $$KitsTableAnnotationComposer,
          $$KitsTableCreateCompanionBuilder,
          $$KitsTableUpdateCompanionBuilder,
          (Kit, $$KitsTableReferences),
          Kit,
          PrefetchHooks Function({
            bool decalSheetsRefs,
            bool manualPagesRefs,
            bool buildStepsRefs,
            bool spruesRefs,
            bool partsRefs,
            bool paletteSwatchesRefs,
            bool kitExtraNeedsRefs,
            bool colourTableRowsRefs,
            bool decalPlacementsRefs,
          })
        > {
  $$KitsTableTableManager(_$AppDatabase db, $KitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> manufacturer = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<String> scale = const Value.absent(),
                Value<KitStatus> status = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> scheme = const Value.absent(),
                Value<PartNumbering> partNumbering = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> groupDecalSessions = const Value.absent(),
              }) => KitsCompanion(
                id: id,
                name: name,
                manufacturer: manufacturer,
                reference: reference,
                scale: scale,
                status: status,
                barcode: barcode,
                photoPath: photoPath,
                scheme: scheme,
                partNumbering: partNumbering,
                createdAt: createdAt,
                groupDecalSessions: groupDecalSessions,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String manufacturer,
                required String reference,
                required String scale,
                Value<KitStatus> status = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> scheme = const Value.absent(),
                Value<PartNumbering> partNumbering = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> groupDecalSessions = const Value.absent(),
              }) => KitsCompanion.insert(
                id: id,
                name: name,
                manufacturer: manufacturer,
                reference: reference,
                scale: scale,
                status: status,
                barcode: barcode,
                photoPath: photoPath,
                scheme: scheme,
                partNumbering: partNumbering,
                createdAt: createdAt,
                groupDecalSessions: groupDecalSessions,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KitsTable, Kit>(table),
                  $$KitsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                decalSheetsRefs = false,
                manualPagesRefs = false,
                buildStepsRefs = false,
                spruesRefs = false,
                partsRefs = false,
                paletteSwatchesRefs = false,
                kitExtraNeedsRefs = false,
                colourTableRowsRefs = false,
                decalPlacementsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (decalSheetsRefs) db.decalSheets,
                    if (manualPagesRefs) db.manualPages,
                    if (buildStepsRefs) db.buildSteps,
                    if (spruesRefs) db.sprues,
                    if (partsRefs) db.parts,
                    if (paletteSwatchesRefs) db.paletteSwatches,
                    if (kitExtraNeedsRefs) db.kitExtraNeeds,
                    if (colourTableRowsRefs) db.colourTableRows,
                    if (decalPlacementsRefs) db.decalPlacements,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (decalSheetsRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          DecalSheet,
                          $DecalSheetsTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._decalSheetsRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).decalSheetsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (manualPagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          ManualPage,
                          $ManualPagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._manualPagesRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).manualPagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (buildStepsRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          BuildStep,
                          $BuildStepsTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._buildStepsRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).buildStepsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (spruesRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          Sprue,
                          $SpruesTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._spruesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KitsTableReferences(db, table, p0).spruesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (partsRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          Part,
                          $PartsTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._partsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KitsTableReferences(db, table, p0).partsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (paletteSwatchesRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          PaletteSwatch,
                          $PaletteSwatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._paletteSwatchesRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).paletteSwatchesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (kitExtraNeedsRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          KitExtraNeed,
                          $KitExtraNeedsTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._kitExtraNeedsRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).kitExtraNeedsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (colourTableRowsRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          ColourTableRow,
                          $ColourTableRowsTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._colourTableRowsRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).colourTableRowsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                      if (decalPlacementsRefs)
                        await $_getPrefetchedDataByColumns<
                          Kit,
                          $KitsTable,
                          DecalPlacement,
                          $DecalPlacementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$KitsTableReferences
                              ._decalPlacementsRefsTable(db),
                          managerFromTypedResult: (p0) => $$KitsTableReferences(
                            db,
                            table,
                            p0,
                          ).decalPlacementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kit_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$KitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KitsTable,
      Kit,
      $$KitsTableFilterComposer,
      $$KitsTableOrderingComposer,
      $$KitsTableAnnotationComposer,
      $$KitsTableCreateCompanionBuilder,
      $$KitsTableUpdateCompanionBuilder,
      (Kit, $$KitsTableReferences),
      Kit,
      PrefetchHooks Function({
        bool decalSheetsRefs,
        bool manualPagesRefs,
        bool buildStepsRefs,
        bool spruesRefs,
        bool partsRefs,
        bool paletteSwatchesRefs,
        bool kitExtraNeedsRefs,
        bool colourTableRowsRefs,
        bool decalPlacementsRefs,
      })
    >;
typedef $$DecalSheetsTableCreateCompanionBuilder =
    DecalSheetsCompanion Function({
      Value<int> id,
      required DecalSheetOrigin origin,
      Value<String> brand,
      Value<String> reference,
      Value<String> scale,
      Value<String> subject,
      Value<DecalSheetState?> stockState,
      Value<int?> kitId,
      Value<String?> notes,
    });
typedef $$DecalSheetsTableUpdateCompanionBuilder =
    DecalSheetsCompanion Function({
      Value<int> id,
      Value<DecalSheetOrigin> origin,
      Value<String> brand,
      Value<String> reference,
      Value<String> scale,
      Value<String> subject,
      Value<DecalSheetState?> stockState,
      Value<int?> kitId,
      Value<String?> notes,
    });

final class $$DecalSheetsTableReferences
    extends BaseReferences<_$AppDatabase, $DecalSheetsTable, DecalSheet> {
  $$DecalSheetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('decal_sheets__kit_id__kits__id');

  $$KitsTableProcessedTableManager? get kitId {
    final $_column = $_itemColumn<int>('kit_id');
    if ($_column == null) return null;
    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PurchaseMarksTable, List<PurchaseMark>>
  _purchaseMarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.purchaseMarks,
    aliasName: 'decal_sheets__id__purchase_marks__decal_sheet_id',
  );

  $$PurchaseMarksTableProcessedTableManager get purchaseMarksRefs {
    final manager = $$PurchaseMarksTableTableManager(
      $_db,
      $_db.purchaseMarks,
    ).filter((f) => f.decalSheetId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_purchaseMarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ManualPagesTable, List<ManualPage>>
  _manualPagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.manualPages,
    aliasName: 'decal_sheets__id__manual_pages__decal_sheet_id',
  );

  $$ManualPagesTableProcessedTableManager get manualPagesRefs {
    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.decalSheetId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_manualPagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DecalsTable, List<Decal>> _decalsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.decals,
    aliasName: 'decal_sheets__id__decals__sheet_id',
  );

  $$DecalsTableProcessedTableManager get decalsRefs {
    final manager = $$DecalsTableTableManager(
      $_db,
      $_db.decals,
    ).filter((f) => f.sheetId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_decalsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DecalSheetsTableFilterComposer
    extends Composer<_$AppDatabase, $DecalSheetsTable> {
  $$DecalSheetsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<DecalSheetOrigin, DecalSheetOrigin, String>
  get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scale => $composableBuilder(
    column: $table.scale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DecalSheetState?, DecalSheetState, String>
  get stockState => $composableBuilder(
    column: $table.stockState,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> purchaseMarksRefs(
    Expression<bool> Function($$PurchaseMarksTableFilterComposer f) f,
  ) {
    final $$PurchaseMarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseMarks,
      getReferencedColumn: (t) => t.decalSheetId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PurchaseMarksTableFilterComposer(
            $db: $db,
            $table: $db.purchaseMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> manualPagesRefs(
    Expression<bool> Function($$ManualPagesTableFilterComposer f) f,
  ) {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.decalSheetId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> decalsRefs(
    Expression<bool> Function($$DecalsTableFilterComposer f) f,
  ) {
    final $$DecalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.sheetId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableFilterComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DecalSheetsTableOrderingComposer
    extends Composer<_$AppDatabase, $DecalSheetsTable> {
  $$DecalSheetsTableOrderingComposer({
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

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scale => $composableBuilder(
    column: $table.scale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockState => $composableBuilder(
    column: $table.stockState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalSheetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecalSheetsTable> {
  $$DecalSheetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DecalSheetOrigin, String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get scale =>
      $composableBuilder(column: $table.scale, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DecalSheetState?, String> get stockState =>
      $composableBuilder(
        column: $table.stockState,
        builder: (column) => column,
      );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> purchaseMarksRefs<T extends Object>(
    Expression<T> Function($$PurchaseMarksTableAnnotationComposer a) f,
  ) {
    final $$PurchaseMarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseMarks,
      getReferencedColumn: (t) => t.decalSheetId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PurchaseMarksTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> manualPagesRefs<T extends Object>(
    Expression<T> Function($$ManualPagesTableAnnotationComposer a) f,
  ) {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.decalSheetId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> decalsRefs<T extends Object>(
    Expression<T> Function($$DecalsTableAnnotationComposer a) f,
  ) {
    final $$DecalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.sheetId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableAnnotationComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DecalSheetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecalSheetsTable,
          DecalSheet,
          $$DecalSheetsTableFilterComposer,
          $$DecalSheetsTableOrderingComposer,
          $$DecalSheetsTableAnnotationComposer,
          $$DecalSheetsTableCreateCompanionBuilder,
          $$DecalSheetsTableUpdateCompanionBuilder,
          (DecalSheet, $$DecalSheetsTableReferences),
          DecalSheet,
          PrefetchHooks Function({
            bool kitId,
            bool purchaseMarksRefs,
            bool manualPagesRefs,
            bool decalsRefs,
          })
        > {
  $$DecalSheetsTableTableManager(_$AppDatabase db, $DecalSheetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecalSheetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecalSheetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecalSheetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DecalSheetOrigin> origin = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<String> scale = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<DecalSheetState?> stockState = const Value.absent(),
                Value<int?> kitId = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => DecalSheetsCompanion(
                id: id,
                origin: origin,
                brand: brand,
                reference: reference,
                scale: scale,
                subject: subject,
                stockState: stockState,
                kitId: kitId,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DecalSheetOrigin origin,
                Value<String> brand = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<String> scale = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<DecalSheetState?> stockState = const Value.absent(),
                Value<int?> kitId = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => DecalSheetsCompanion.insert(
                id: id,
                origin: origin,
                brand: brand,
                reference: reference,
                scale: scale,
                subject: subject,
                stockState: stockState,
                kitId: kitId,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecalSheetsTable, DecalSheet>(table),
                  $$DecalSheetsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                kitId = false,
                purchaseMarksRefs = false,
                manualPagesRefs = false,
                decalsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (purchaseMarksRefs) db.purchaseMarks,
                    if (manualPagesRefs) db.manualPages,
                    if (decalsRefs) db.decals,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$DecalSheetsTableReferences
                                ._kitIdTable(db),
                            referencedColumn: $$DecalSheetsTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (purchaseMarksRefs)
                        await $_getPrefetchedDataByColumns<
                          DecalSheet,
                          $DecalSheetsTable,
                          PurchaseMark,
                          $PurchaseMarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$DecalSheetsTableReferences
                              ._purchaseMarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DecalSheetsTableReferences(
                                db,
                                table,
                                p0,
                              ).purchaseMarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'decal_sheet_id',
                          typedResults: items,
                        ),
                      if (manualPagesRefs)
                        await $_getPrefetchedDataByColumns<
                          DecalSheet,
                          $DecalSheetsTable,
                          ManualPage,
                          $ManualPagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$DecalSheetsTableReferences
                              ._manualPagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DecalSheetsTableReferences(
                                db,
                                table,
                                p0,
                              ).manualPagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'decal_sheet_id',
                          typedResults: items,
                        ),
                      if (decalsRefs)
                        await $_getPrefetchedDataByColumns<
                          DecalSheet,
                          $DecalSheetsTable,
                          Decal,
                          $DecalsTable
                        >(
                          currentTable: table,
                          referencedTable: $$DecalSheetsTableReferences
                              ._decalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DecalSheetsTableReferences(
                                db,
                                table,
                                p0,
                              ).decalsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sheet_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DecalSheetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecalSheetsTable,
      DecalSheet,
      $$DecalSheetsTableFilterComposer,
      $$DecalSheetsTableOrderingComposer,
      $$DecalSheetsTableAnnotationComposer,
      $$DecalSheetsTableCreateCompanionBuilder,
      $$DecalSheetsTableUpdateCompanionBuilder,
      (DecalSheet, $$DecalSheetsTableReferences),
      DecalSheet,
      PrefetchHooks Function({
        bool kitId,
        bool purchaseMarksRefs,
        bool manualPagesRefs,
        bool decalsRefs,
      })
    >;
typedef $$PurchaseMarksTableCreateCompanionBuilder =
    PurchaseMarksCompanion Function({
      Value<int> id,
      Value<int?> paintId,
      Value<String?> label,
      Value<int?> insteadOfPaintId,
      Value<bool> addedByHand,
      Value<DateTime?> orderedAt,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<int?> decalSheetId,
    });
typedef $$PurchaseMarksTableUpdateCompanionBuilder =
    PurchaseMarksCompanion Function({
      Value<int> id,
      Value<int?> paintId,
      Value<String?> label,
      Value<int?> insteadOfPaintId,
      Value<bool> addedByHand,
      Value<DateTime?> orderedAt,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<int?> decalSheetId,
    });

final class $$PurchaseMarksTableReferences
    extends BaseReferences<_$AppDatabase, $PurchaseMarksTable, PurchaseMark> {
  $$PurchaseMarksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PaintsTable _paintIdTable(_$AppDatabase db) =>
      db.paints.createAlias('purchase_marks__paint_id__paints__id');

  $$PaintsTableProcessedTableManager? get paintId {
    final $_column = $_itemColumn<int>('paint_id');
    if ($_column == null) return null;
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paintIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaintsTable _insteadOfPaintIdTable(_$AppDatabase db) =>
      db.paints.createAlias('purchase_marks__instead_of_paint_id__paints__id');

  $$PaintsTableProcessedTableManager? get insteadOfPaintId {
    final $_column = $_itemColumn<int>('instead_of_paint_id');
    if ($_column == null) return null;
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_insteadOfPaintIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DecalSheetsTable _decalSheetIdTable(_$AppDatabase db) => db
      .decalSheets
      .createAlias('purchase_marks__decal_sheet_id__decal_sheets__id');

  $$DecalSheetsTableProcessedTableManager? get decalSheetId {
    final $_column = $_itemColumn<int>('decal_sheet_id');
    if ($_column == null) return null;
    final manager = $$DecalSheetsTableTableManager(
      $_db,
      $_db.decalSheets,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_decalSheetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PurchaseMarksTableFilterComposer
    extends Composer<_$AppDatabase, $PurchaseMarksTable> {
  $$PurchaseMarksTableFilterComposer({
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

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get addedByHand => $composableBuilder(
    column: $table.addedByHand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get orderedAt => $composableBuilder(
    column: $table.orderedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PaintsTableFilterComposer get paintId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableFilterComposer get insteadOfPaintId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.insteadOfPaintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalSheetsTableFilterComposer get decalSheetId {
    final $$DecalSheetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalSheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableFilterComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseMarksTableOrderingComposer
    extends Composer<_$AppDatabase, $PurchaseMarksTable> {
  $$PurchaseMarksTableOrderingComposer({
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

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get addedByHand => $composableBuilder(
    column: $table.addedByHand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get orderedAt => $composableBuilder(
    column: $table.orderedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PaintsTableOrderingComposer get paintId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableOrderingComposer get insteadOfPaintId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.insteadOfPaintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalSheetsTableOrderingComposer get decalSheetId {
    final $$DecalSheetsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalSheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableOrderingComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseMarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $PurchaseMarksTable> {
  $$PurchaseMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<bool> get addedByHand => $composableBuilder(
    column: $table.addedByHand,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get orderedAt =>
      $composableBuilder(column: $table.orderedAt, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$PaintsTableAnnotationComposer get paintId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableAnnotationComposer get insteadOfPaintId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.insteadOfPaintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalSheetsTableAnnotationComposer get decalSheetId {
    final $$DecalSheetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalSheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseMarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchaseMarksTable,
          PurchaseMark,
          $$PurchaseMarksTableFilterComposer,
          $$PurchaseMarksTableOrderingComposer,
          $$PurchaseMarksTableAnnotationComposer,
          $$PurchaseMarksTableCreateCompanionBuilder,
          $$PurchaseMarksTableUpdateCompanionBuilder,
          (PurchaseMark, $$PurchaseMarksTableReferences),
          PurchaseMark,
          PrefetchHooks Function({
            bool paintId,
            bool insteadOfPaintId,
            bool decalSheetId,
          })
        > {
  $$PurchaseMarksTableTableManager(_$AppDatabase db, $PurchaseMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PurchaseMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PurchaseMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PurchaseMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<int?> insteadOfPaintId = const Value.absent(),
                Value<bool> addedByHand = const Value.absent(),
                Value<DateTime?> orderedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int?> decalSheetId = const Value.absent(),
              }) => PurchaseMarksCompanion(
                id: id,
                paintId: paintId,
                label: label,
                insteadOfPaintId: insteadOfPaintId,
                addedByHand: addedByHand,
                orderedAt: orderedAt,
                note: note,
                createdAt: createdAt,
                decalSheetId: decalSheetId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<int?> insteadOfPaintId = const Value.absent(),
                Value<bool> addedByHand = const Value.absent(),
                Value<DateTime?> orderedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int?> decalSheetId = const Value.absent(),
              }) => PurchaseMarksCompanion.insert(
                id: id,
                paintId: paintId,
                label: label,
                insteadOfPaintId: insteadOfPaintId,
                addedByHand: addedByHand,
                orderedAt: orderedAt,
                note: note,
                createdAt: createdAt,
                decalSheetId: decalSheetId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PurchaseMarksTable, PurchaseMark>(table),
                  $$PurchaseMarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                paintId = false,
                insteadOfPaintId = false,
                decalSheetId = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (paintId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.paintId,
                            referencedTable: $$PurchaseMarksTableReferences
                                ._paintIdTable(db),
                            referencedColumn: $$PurchaseMarksTableReferences
                                ._paintIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (insteadOfPaintId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.insteadOfPaintId,
                            referencedTable: $$PurchaseMarksTableReferences
                                ._insteadOfPaintIdTable(db),
                            referencedColumn: $$PurchaseMarksTableReferences
                                ._insteadOfPaintIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (decalSheetId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.decalSheetId,
                            referencedTable: $$PurchaseMarksTableReferences
                                ._decalSheetIdTable(db),
                            referencedColumn: $$PurchaseMarksTableReferences
                                ._decalSheetIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$PurchaseMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchaseMarksTable,
      PurchaseMark,
      $$PurchaseMarksTableFilterComposer,
      $$PurchaseMarksTableOrderingComposer,
      $$PurchaseMarksTableAnnotationComposer,
      $$PurchaseMarksTableCreateCompanionBuilder,
      $$PurchaseMarksTableUpdateCompanionBuilder,
      (PurchaseMark, $$PurchaseMarksTableReferences),
      PurchaseMark,
      PrefetchHooks Function({
        bool paintId,
        bool insteadOfPaintId,
        bool decalSheetId,
      })
    >;
typedef $$KitBrandsTableCreateCompanionBuilder = KitBrandsCompanion Function({
  Value<int> id,
  required String name,
});
typedef $$KitBrandsTableUpdateCompanionBuilder = KitBrandsCompanion Function({
  Value<int> id,
  Value<String> name,
});

class $$KitBrandsTableFilterComposer
    extends Composer<_$AppDatabase, $KitBrandsTable> {
  $$KitBrandsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KitBrandsTableOrderingComposer
    extends Composer<_$AppDatabase, $KitBrandsTable> {
  $$KitBrandsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KitBrandsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KitBrandsTable> {
  $$KitBrandsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$KitBrandsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KitBrandsTable,
          KitBrand,
          $$KitBrandsTableFilterComposer,
          $$KitBrandsTableOrderingComposer,
          $$KitBrandsTableAnnotationComposer,
          $$KitBrandsTableCreateCompanionBuilder,
          $$KitBrandsTableUpdateCompanionBuilder,
          (KitBrand, BaseReferences<_$AppDatabase, $KitBrandsTable, KitBrand>),
          KitBrand,
          PrefetchHooks Function()
        > {
  $$KitBrandsTableTableManager(_$AppDatabase db, $KitBrandsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KitBrandsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KitBrandsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KitBrandsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
          }) => KitBrandsCompanion(id: id, name: name),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
          }) => KitBrandsCompanion.insert(id: id, name: name),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KitBrandsTable, KitBrand>(table),
                  BaseReferences<_$AppDatabase, $KitBrandsTable, KitBrand>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KitBrandsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KitBrandsTable,
      KitBrand,
      $$KitBrandsTableFilterComposer,
      $$KitBrandsTableOrderingComposer,
      $$KitBrandsTableAnnotationComposer,
      $$KitBrandsTableCreateCompanionBuilder,
      $$KitBrandsTableUpdateCompanionBuilder,
      (KitBrand, BaseReferences<_$AppDatabase, $KitBrandsTable, KitBrand>),
      KitBrand,
      PrefetchHooks Function()
    >;
typedef $$ManualPagesTableCreateCompanionBuilder =
    ManualPagesCompanion Function({
      Value<int> id,
      required int kitId,
      required int pageNumber,
      required String imagePath,
      Value<int> imageWidth,
      Value<int> imageHeight,
      Value<String?> annotations,
      Value<DateTime?> verifiedAt,
      Value<int?> decalSheetId,
    });
typedef $$ManualPagesTableUpdateCompanionBuilder =
    ManualPagesCompanion Function({
      Value<int> id,
      Value<int> kitId,
      Value<int> pageNumber,
      Value<String> imagePath,
      Value<int> imageWidth,
      Value<int> imageHeight,
      Value<String?> annotations,
      Value<DateTime?> verifiedAt,
      Value<int?> decalSheetId,
    });

final class $$ManualPagesTableReferences
    extends BaseReferences<_$AppDatabase, $ManualPagesTable, ManualPage> {
  $$ManualPagesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('manual_pages__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DecalSheetsTable _decalSheetIdTable(_$AppDatabase db) => db
      .decalSheets
      .createAlias('manual_pages__decal_sheet_id__decal_sheets__id');

  $$DecalSheetsTableProcessedTableManager? get decalSheetId {
    final $_column = $_itemColumn<int>('decal_sheet_id');
    if ($_column == null) return null;
    final manager = $$DecalSheetsTableTableManager(
      $_db,
      $_db.decalSheets,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_decalSheetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$StepZonesTable, List<StepZone>>
  _stepZonesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.stepZones,
    aliasName: 'manual_pages__id__step_zones__page_id',
  );

  $$StepZonesTableProcessedTableManager get stepZonesRefs {
    final manager = $$StepZonesTableTableManager(
      $_db,
      $_db.stepZones,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_stepZonesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StepLinksTable, List<StepLink>>
  _stepLinksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.stepLinks,
    aliasName: 'manual_pages__id__step_links__page_id',
  );

  $$StepLinksTableProcessedTableManager get stepLinksRefs {
    final manager = $$StepLinksTableTableManager(
      $_db,
      $_db.stepLinks,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_stepLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlacementsTable, List<Placement>>
  _placementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.placements,
    aliasName: 'manual_pages__id__placements__page_id',
  );

  $$PlacementsTableProcessedTableManager get placementsRefs {
    final manager = $$PlacementsTableTableManager(
      $_db,
      $_db.placements,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_placementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ColourMarksTable, List<ColourMark>>
  _colourMarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.colourMarks,
    aliasName: 'manual_pages__id__colour_marks__page_id',
  );

  $$ColourMarksTableProcessedTableManager get colourMarksRefs {
    final manager = $$ColourMarksTableTableManager(
      $_db,
      $_db.colourMarks,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_colourMarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PageReadingsTable, List<PageReading>>
  _pageReadingsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pageReadings,
    aliasName: 'manual_pages__id__page_readings__page_id',
  );

  $$PageReadingsTableProcessedTableManager get pageReadingsRefs {
    final manager = $$PageReadingsTableTableManager(
      $_db,
      $_db.pageReadings,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_pageReadingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ColourTableRowsTable, List<ColourTableRow>>
  _colourTableRowsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.colourTableRows,
    aliasName: 'manual_pages__id__colour_table_rows__page_id',
  );

  $$ColourTableRowsTableProcessedTableManager get colourTableRowsRefs {
    final manager = $$ColourTableRowsTableTableManager(
      $_db,
      $_db.colourTableRows,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _colourTableRowsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PageMarkersTable, List<PageMarker>>
  _pageMarkersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pageMarkers,
    aliasName: 'manual_pages__id__page_markers__page_id',
  );

  $$PageMarkersTableProcessedTableManager get pageMarkersRefs {
    final manager = $$PageMarkersTableTableManager(
      $_db,
      $_db.pageMarkers,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_pageMarkersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DecalPlacementsTable, List<DecalPlacement>>
  _decalPlacementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.decalPlacements,
    aliasName: 'manual_pages__id__decal_placements__page_id',
  );

  $$DecalPlacementsTableProcessedTableManager get decalPlacementsRefs {
    final manager = $$DecalPlacementsTableTableManager(
      $_db,
      $_db.decalPlacements,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _decalPlacementsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ManualPagesTableFilterComposer
    extends Composer<_$AppDatabase, $ManualPagesTable> {
  $$ManualPagesTableFilterComposer({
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

  ColumnFilters<int> get pageNumber => $composableBuilder(
    column: $table.pageNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get imageWidth => $composableBuilder(
    column: $table.imageWidth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get imageHeight => $composableBuilder(
    column: $table.imageHeight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get annotations => $composableBuilder(
    column: $table.annotations,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalSheetsTableFilterComposer get decalSheetId {
    final $$DecalSheetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalSheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableFilterComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> stepZonesRefs(
    Expression<bool> Function($$StepZonesTableFilterComposer f) f,
  ) {
    final $$StepZonesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stepZones,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StepZonesTableFilterComposer(
            $db: $db,
            $table: $db.stepZones,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> stepLinksRefs(
    Expression<bool> Function($$StepLinksTableFilterComposer f) f,
  ) {
    final $$StepLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stepLinks,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StepLinksTableFilterComposer(
            $db: $db,
            $table: $db.stepLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> placementsRefs(
    Expression<bool> Function($$PlacementsTableFilterComposer f) f,
  ) {
    final $$PlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableFilterComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> colourMarksRefs(
    Expression<bool> Function($$ColourMarksTableFilterComposer f) f,
  ) {
    final $$ColourMarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourMarks,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourMarksTableFilterComposer(
            $db: $db,
            $table: $db.colourMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pageReadingsRefs(
    Expression<bool> Function($$PageReadingsTableFilterComposer f) f,
  ) {
    final $$PageReadingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageReadings,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageReadingsTableFilterComposer(
            $db: $db,
            $table: $db.pageReadings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> colourTableRowsRefs(
    Expression<bool> Function($$ColourTableRowsTableFilterComposer f) f,
  ) {
    final $$ColourTableRowsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourTableRows,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourTableRowsTableFilterComposer(
            $db: $db,
            $table: $db.colourTableRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pageMarkersRefs(
    Expression<bool> Function($$PageMarkersTableFilterComposer f) f,
  ) {
    final $$PageMarkersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageMarkers,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageMarkersTableFilterComposer(
            $db: $db,
            $table: $db.pageMarkers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> decalPlacementsRefs(
    Expression<bool> Function($$DecalPlacementsTableFilterComposer f) f,
  ) {
    final $$DecalPlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableFilterComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ManualPagesTableOrderingComposer
    extends Composer<_$AppDatabase, $ManualPagesTable> {
  $$ManualPagesTableOrderingComposer({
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

  ColumnOrderings<int> get pageNumber => $composableBuilder(
    column: $table.pageNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get imageWidth => $composableBuilder(
    column: $table.imageWidth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get imageHeight => $composableBuilder(
    column: $table.imageHeight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get annotations => $composableBuilder(
    column: $table.annotations,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalSheetsTableOrderingComposer get decalSheetId {
    final $$DecalSheetsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalSheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableOrderingComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ManualPagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ManualPagesTable> {
  $$ManualPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
    column: $table.pageNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<int> get imageWidth => $composableBuilder(
    column: $table.imageWidth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get imageHeight => $composableBuilder(
    column: $table.imageHeight,
    builder: (column) => column,
  );

  GeneratedColumn<String> get annotations => $composableBuilder(
    column: $table.annotations,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => column,
  );

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalSheetsTableAnnotationComposer get decalSheetId {
    final $$DecalSheetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalSheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> stepZonesRefs<T extends Object>(
    Expression<T> Function($$StepZonesTableAnnotationComposer a) f,
  ) {
    final $$StepZonesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stepZones,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StepZonesTableAnnotationComposer(
            $db: $db,
            $table: $db.stepZones,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> stepLinksRefs<T extends Object>(
    Expression<T> Function($$StepLinksTableAnnotationComposer a) f,
  ) {
    final $$StepLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stepLinks,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StepLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.stepLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> placementsRefs<T extends Object>(
    Expression<T> Function($$PlacementsTableAnnotationComposer a) f,
  ) {
    final $$PlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> colourMarksRefs<T extends Object>(
    Expression<T> Function($$ColourMarksTableAnnotationComposer a) f,
  ) {
    final $$ColourMarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourMarks,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourMarksTableAnnotationComposer(
            $db: $db,
            $table: $db.colourMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pageReadingsRefs<T extends Object>(
    Expression<T> Function($$PageReadingsTableAnnotationComposer a) f,
  ) {
    final $$PageReadingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageReadings,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageReadingsTableAnnotationComposer(
            $db: $db,
            $table: $db.pageReadings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> colourTableRowsRefs<T extends Object>(
    Expression<T> Function($$ColourTableRowsTableAnnotationComposer a) f,
  ) {
    final $$ColourTableRowsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourTableRows,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourTableRowsTableAnnotationComposer(
            $db: $db,
            $table: $db.colourTableRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pageMarkersRefs<T extends Object>(
    Expression<T> Function($$PageMarkersTableAnnotationComposer a) f,
  ) {
    final $$PageMarkersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageMarkers,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageMarkersTableAnnotationComposer(
            $db: $db,
            $table: $db.pageMarkers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> decalPlacementsRefs<T extends Object>(
    Expression<T> Function($$DecalPlacementsTableAnnotationComposer a) f,
  ) {
    final $$DecalPlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ManualPagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ManualPagesTable,
          ManualPage,
          $$ManualPagesTableFilterComposer,
          $$ManualPagesTableOrderingComposer,
          $$ManualPagesTableAnnotationComposer,
          $$ManualPagesTableCreateCompanionBuilder,
          $$ManualPagesTableUpdateCompanionBuilder,
          (ManualPage, $$ManualPagesTableReferences),
          ManualPage,
          PrefetchHooks Function({
            bool kitId,
            bool decalSheetId,
            bool stepZonesRefs,
            bool stepLinksRefs,
            bool placementsRefs,
            bool colourMarksRefs,
            bool pageReadingsRefs,
            bool colourTableRowsRefs,
            bool pageMarkersRefs,
            bool decalPlacementsRefs,
          })
        > {
  $$ManualPagesTableTableManager(_$AppDatabase db, $ManualPagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ManualPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ManualPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ManualPagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int> pageNumber = const Value.absent(),
                Value<String> imagePath = const Value.absent(),
                Value<int> imageWidth = const Value.absent(),
                Value<int> imageHeight = const Value.absent(),
                Value<String?> annotations = const Value.absent(),
                Value<DateTime?> verifiedAt = const Value.absent(),
                Value<int?> decalSheetId = const Value.absent(),
              }) => ManualPagesCompanion(
                id: id,
                kitId: kitId,
                pageNumber: pageNumber,
                imagePath: imagePath,
                imageWidth: imageWidth,
                imageHeight: imageHeight,
                annotations: annotations,
                verifiedAt: verifiedAt,
                decalSheetId: decalSheetId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                required int pageNumber,
                required String imagePath,
                Value<int> imageWidth = const Value.absent(),
                Value<int> imageHeight = const Value.absent(),
                Value<String?> annotations = const Value.absent(),
                Value<DateTime?> verifiedAt = const Value.absent(),
                Value<int?> decalSheetId = const Value.absent(),
              }) => ManualPagesCompanion.insert(
                id: id,
                kitId: kitId,
                pageNumber: pageNumber,
                imagePath: imagePath,
                imageWidth: imageWidth,
                imageHeight: imageHeight,
                annotations: annotations,
                verifiedAt: verifiedAt,
                decalSheetId: decalSheetId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ManualPagesTable, ManualPage>(table),
                  $$ManualPagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                kitId = false,
                decalSheetId = false,
                stepZonesRefs = false,
                stepLinksRefs = false,
                placementsRefs = false,
                colourMarksRefs = false,
                pageReadingsRefs = false,
                colourTableRowsRefs = false,
                pageMarkersRefs = false,
                decalPlacementsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (stepZonesRefs) db.stepZones,
                    if (stepLinksRefs) db.stepLinks,
                    if (placementsRefs) db.placements,
                    if (colourMarksRefs) db.colourMarks,
                    if (pageReadingsRefs) db.pageReadings,
                    if (colourTableRowsRefs) db.colourTableRows,
                    if (pageMarkersRefs) db.pageMarkers,
                    if (decalPlacementsRefs) db.decalPlacements,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$ManualPagesTableReferences
                                ._kitIdTable(db),
                            referencedColumn: $$ManualPagesTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (decalSheetId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.decalSheetId,
                            referencedTable: $$ManualPagesTableReferences
                                ._decalSheetIdTable(db),
                            referencedColumn: $$ManualPagesTableReferences
                                ._decalSheetIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (stepZonesRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          StepZone,
                          $StepZonesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._stepZonesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).stepZonesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (stepLinksRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          StepLink,
                          $StepLinksTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._stepLinksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).stepLinksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (placementsRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          Placement,
                          $PlacementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._placementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).placementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (colourMarksRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          ColourMark,
                          $ColourMarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._colourMarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).colourMarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (pageReadingsRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          PageReading,
                          $PageReadingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._pageReadingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).pageReadingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (colourTableRowsRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          ColourTableRow,
                          $ColourTableRowsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._colourTableRowsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).colourTableRowsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (pageMarkersRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          PageMarker,
                          $PageMarkersTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._pageMarkersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).pageMarkersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (decalPlacementsRefs)
                        await $_getPrefetchedDataByColumns<
                          ManualPage,
                          $ManualPagesTable,
                          DecalPlacement,
                          $DecalPlacementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ManualPagesTableReferences
                              ._decalPlacementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ManualPagesTableReferences(
                                db,
                                table,
                                p0,
                              ).decalPlacementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ManualPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ManualPagesTable,
      ManualPage,
      $$ManualPagesTableFilterComposer,
      $$ManualPagesTableOrderingComposer,
      $$ManualPagesTableAnnotationComposer,
      $$ManualPagesTableCreateCompanionBuilder,
      $$ManualPagesTableUpdateCompanionBuilder,
      (ManualPage, $$ManualPagesTableReferences),
      ManualPage,
      PrefetchHooks Function({
        bool kitId,
        bool decalSheetId,
        bool stepZonesRefs,
        bool stepLinksRefs,
        bool placementsRefs,
        bool colourMarksRefs,
        bool pageReadingsRefs,
        bool colourTableRowsRefs,
        bool pageMarkersRefs,
        bool decalPlacementsRefs,
      })
    >;
typedef $$BuildStepsTableCreateCompanionBuilder = BuildStepsCompanion Function({
  Value<int> id,
  required int kitId,
  required int number,
  Value<StepKind> kind,
  Value<String?> scheme,
  Value<bool> isDone,
  Value<bool> startsSubassembly,
  Value<int?> mountAfterStepId,
});
typedef $$BuildStepsTableUpdateCompanionBuilder = BuildStepsCompanion Function({
  Value<int> id,
  Value<int> kitId,
  Value<int> number,
  Value<StepKind> kind,
  Value<String?> scheme,
  Value<bool> isDone,
  Value<bool> startsSubassembly,
  Value<int?> mountAfterStepId,
});

final class $$BuildStepsTableReferences
    extends BaseReferences<_$AppDatabase, $BuildStepsTable, BuildStep> {
  $$BuildStepsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('build_steps__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$StepZonesTable, List<StepZone>>
  _stepZonesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.stepZones,
    aliasName: 'build_steps__id__step_zones__step_id',
  );

  $$StepZonesTableProcessedTableManager get stepZonesRefs {
    final manager = $$StepZonesTableTableManager(
      $_db,
      $_db.stepZones,
    ).filter((f) => f.stepId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_stepZonesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlacementsTable, List<Placement>>
  _placementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.placements,
    aliasName: 'build_steps__id__placements__step_id',
  );

  $$PlacementsTableProcessedTableManager get placementsRefs {
    final manager = $$PlacementsTableTableManager(
      $_db,
      $_db.placements,
    ).filter((f) => f.stepId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_placementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ColourMarksTable, List<ColourMark>>
  _colourMarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.colourMarks,
    aliasName: 'build_steps__id__colour_marks__step_id',
  );

  $$ColourMarksTableProcessedTableManager get colourMarksRefs {
    final manager = $$ColourMarksTableTableManager(
      $_db,
      $_db.colourMarks,
    ).filter((f) => f.stepId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_colourMarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DecalPlacementsTable, List<DecalPlacement>>
  _decalPlacementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.decalPlacements,
    aliasName: 'build_steps__id__decal_placements__step_id',
  );

  $$DecalPlacementsTableProcessedTableManager get decalPlacementsRefs {
    final manager = $$DecalPlacementsTableTableManager(
      $_db,
      $_db.decalPlacements,
    ).filter((f) => f.stepId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _decalPlacementsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BuildStepsTableFilterComposer
    extends Composer<_$AppDatabase, $BuildStepsTable> {
  $$BuildStepsTableFilterComposer({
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

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<StepKind, StepKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDone => $composableBuilder(
    column: $table.isDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get startsSubassembly => $composableBuilder(
    column: $table.startsSubassembly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mountAfterStepId => $composableBuilder(
    column: $table.mountAfterStepId,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> stepZonesRefs(
    Expression<bool> Function($$StepZonesTableFilterComposer f) f,
  ) {
    final $$StepZonesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stepZones,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StepZonesTableFilterComposer(
            $db: $db,
            $table: $db.stepZones,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> placementsRefs(
    Expression<bool> Function($$PlacementsTableFilterComposer f) f,
  ) {
    final $$PlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableFilterComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> colourMarksRefs(
    Expression<bool> Function($$ColourMarksTableFilterComposer f) f,
  ) {
    final $$ColourMarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourMarks,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourMarksTableFilterComposer(
            $db: $db,
            $table: $db.colourMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> decalPlacementsRefs(
    Expression<bool> Function($$DecalPlacementsTableFilterComposer f) f,
  ) {
    final $$DecalPlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableFilterComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BuildStepsTableOrderingComposer
    extends Composer<_$AppDatabase, $BuildStepsTable> {
  $$BuildStepsTableOrderingComposer({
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

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDone => $composableBuilder(
    column: $table.isDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get startsSubassembly => $composableBuilder(
    column: $table.startsSubassembly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mountAfterStepId => $composableBuilder(
    column: $table.mountAfterStepId,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BuildStepsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BuildStepsTable> {
  $$BuildStepsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumnWithTypeConverter<StepKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get scheme =>
      $composableBuilder(column: $table.scheme, builder: (column) => column);

  GeneratedColumn<bool> get isDone =>
      $composableBuilder(column: $table.isDone, builder: (column) => column);

  GeneratedColumn<bool> get startsSubassembly => $composableBuilder(
    column: $table.startsSubassembly,
    builder: (column) => column,
  );

  GeneratedColumn<int> get mountAfterStepId => $composableBuilder(
    column: $table.mountAfterStepId,
    builder: (column) => column,
  );

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> stepZonesRefs<T extends Object>(
    Expression<T> Function($$StepZonesTableAnnotationComposer a) f,
  ) {
    final $$StepZonesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stepZones,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StepZonesTableAnnotationComposer(
            $db: $db,
            $table: $db.stepZones,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> placementsRefs<T extends Object>(
    Expression<T> Function($$PlacementsTableAnnotationComposer a) f,
  ) {
    final $$PlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> colourMarksRefs<T extends Object>(
    Expression<T> Function($$ColourMarksTableAnnotationComposer a) f,
  ) {
    final $$ColourMarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourMarks,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourMarksTableAnnotationComposer(
            $db: $db,
            $table: $db.colourMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> decalPlacementsRefs<T extends Object>(
    Expression<T> Function($$DecalPlacementsTableAnnotationComposer a) f,
  ) {
    final $$DecalPlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.stepId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BuildStepsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BuildStepsTable,
          BuildStep,
          $$BuildStepsTableFilterComposer,
          $$BuildStepsTableOrderingComposer,
          $$BuildStepsTableAnnotationComposer,
          $$BuildStepsTableCreateCompanionBuilder,
          $$BuildStepsTableUpdateCompanionBuilder,
          (BuildStep, $$BuildStepsTableReferences),
          BuildStep,
          PrefetchHooks Function({
            bool kitId,
            bool stepZonesRefs,
            bool placementsRefs,
            bool colourMarksRefs,
            bool decalPlacementsRefs,
          })
        > {
  $$BuildStepsTableTableManager(_$AppDatabase db, $BuildStepsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BuildStepsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BuildStepsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BuildStepsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<StepKind> kind = const Value.absent(),
                Value<String?> scheme = const Value.absent(),
                Value<bool> isDone = const Value.absent(),
                Value<bool> startsSubassembly = const Value.absent(),
                Value<int?> mountAfterStepId = const Value.absent(),
              }) => BuildStepsCompanion(
                id: id,
                kitId: kitId,
                number: number,
                kind: kind,
                scheme: scheme,
                isDone: isDone,
                startsSubassembly: startsSubassembly,
                mountAfterStepId: mountAfterStepId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                required int number,
                Value<StepKind> kind = const Value.absent(),
                Value<String?> scheme = const Value.absent(),
                Value<bool> isDone = const Value.absent(),
                Value<bool> startsSubassembly = const Value.absent(),
                Value<int?> mountAfterStepId = const Value.absent(),
              }) => BuildStepsCompanion.insert(
                id: id,
                kitId: kitId,
                number: number,
                kind: kind,
                scheme: scheme,
                isDone: isDone,
                startsSubassembly: startsSubassembly,
                mountAfterStepId: mountAfterStepId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BuildStepsTable, BuildStep>(table),
                  $$BuildStepsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                kitId = false,
                stepZonesRefs = false,
                placementsRefs = false,
                colourMarksRefs = false,
                decalPlacementsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (stepZonesRefs) db.stepZones,
                    if (placementsRefs) db.placements,
                    if (colourMarksRefs) db.colourMarks,
                    if (decalPlacementsRefs) db.decalPlacements,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$BuildStepsTableReferences
                                ._kitIdTable(db),
                            referencedColumn: $$BuildStepsTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (stepZonesRefs)
                        await $_getPrefetchedDataByColumns<
                          BuildStep,
                          $BuildStepsTable,
                          StepZone,
                          $StepZonesTable
                        >(
                          currentTable: table,
                          referencedTable: $$BuildStepsTableReferences
                              ._stepZonesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BuildStepsTableReferences(
                                db,
                                table,
                                p0,
                              ).stepZonesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'step_id',
                          typedResults: items,
                        ),
                      if (placementsRefs)
                        await $_getPrefetchedDataByColumns<
                          BuildStep,
                          $BuildStepsTable,
                          Placement,
                          $PlacementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BuildStepsTableReferences
                              ._placementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BuildStepsTableReferences(
                                db,
                                table,
                                p0,
                              ).placementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'step_id',
                          typedResults: items,
                        ),
                      if (colourMarksRefs)
                        await $_getPrefetchedDataByColumns<
                          BuildStep,
                          $BuildStepsTable,
                          ColourMark,
                          $ColourMarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$BuildStepsTableReferences
                              ._colourMarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BuildStepsTableReferences(
                                db,
                                table,
                                p0,
                              ).colourMarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'step_id',
                          typedResults: items,
                        ),
                      if (decalPlacementsRefs)
                        await $_getPrefetchedDataByColumns<
                          BuildStep,
                          $BuildStepsTable,
                          DecalPlacement,
                          $DecalPlacementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BuildStepsTableReferences
                              ._decalPlacementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BuildStepsTableReferences(
                                db,
                                table,
                                p0,
                              ).decalPlacementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'step_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$BuildStepsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BuildStepsTable,
      BuildStep,
      $$BuildStepsTableFilterComposer,
      $$BuildStepsTableOrderingComposer,
      $$BuildStepsTableAnnotationComposer,
      $$BuildStepsTableCreateCompanionBuilder,
      $$BuildStepsTableUpdateCompanionBuilder,
      (BuildStep, $$BuildStepsTableReferences),
      BuildStep,
      PrefetchHooks Function({
        bool kitId,
        bool stepZonesRefs,
        bool placementsRefs,
        bool colourMarksRefs,
        bool decalPlacementsRefs,
      })
    >;
typedef $$StepZonesTableCreateCompanionBuilder = StepZonesCompanion Function({
  Value<int> id,
  required int stepId,
  required int pageId,
  required double left,
  required double top,
  required double width,
  required double height,
  Value<bool> isProposed,
  Value<bool> isVerified,
});
typedef $$StepZonesTableUpdateCompanionBuilder = StepZonesCompanion Function({
  Value<int> id,
  Value<int> stepId,
  Value<int> pageId,
  Value<double> left,
  Value<double> top,
  Value<double> width,
  Value<double> height,
  Value<bool> isProposed,
  Value<bool> isVerified,
});

final class $$StepZonesTableReferences
    extends BaseReferences<_$AppDatabase, $StepZonesTable, StepZone> {
  $$StepZonesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BuildStepsTable _stepIdTable(_$AppDatabase db) =>
      db.buildSteps.createAlias('step_zones__step_id__build_steps__id');

  $$BuildStepsTableProcessedTableManager get stepId {
    final $_column = $_itemColumn<int>('step_id')!;

    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_stepIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('step_zones__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StepZonesTableFilterComposer
    extends Composer<_$AppDatabase, $StepZonesTable> {
  $$StepZonesTableFilterComposer({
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

  ColumnFilters<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isProposed => $composableBuilder(
    column: $table.isProposed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isVerified => $composableBuilder(
    column: $table.isVerified,
    builder: (column) => ColumnFilters(column),
  );

  $$BuildStepsTableFilterComposer get stepId {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StepZonesTableOrderingComposer
    extends Composer<_$AppDatabase, $StepZonesTable> {
  $$StepZonesTableOrderingComposer({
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

  ColumnOrderings<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isProposed => $composableBuilder(
    column: $table.isProposed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isVerified => $composableBuilder(
    column: $table.isVerified,
    builder: (column) => ColumnOrderings(column),
  );

  $$BuildStepsTableOrderingComposer get stepId {
    final $$BuildStepsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableOrderingComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StepZonesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StepZonesTable> {
  $$StepZonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get left =>
      $composableBuilder(column: $table.left, builder: (column) => column);

  GeneratedColumn<double> get top =>
      $composableBuilder(column: $table.top, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<bool> get isProposed => $composableBuilder(
    column: $table.isProposed,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isVerified => $composableBuilder(
    column: $table.isVerified,
    builder: (column) => column,
  );

  $$BuildStepsTableAnnotationComposer get stepId {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StepZonesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StepZonesTable,
          StepZone,
          $$StepZonesTableFilterComposer,
          $$StepZonesTableOrderingComposer,
          $$StepZonesTableAnnotationComposer,
          $$StepZonesTableCreateCompanionBuilder,
          $$StepZonesTableUpdateCompanionBuilder,
          (StepZone, $$StepZonesTableReferences),
          StepZone,
          PrefetchHooks Function({bool stepId, bool pageId})
        > {
  $$StepZonesTableTableManager(_$AppDatabase db, $StepZonesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StepZonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StepZonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StepZonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> stepId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<double> left = const Value.absent(),
                Value<double> top = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<bool> isProposed = const Value.absent(),
                Value<bool> isVerified = const Value.absent(),
              }) => StepZonesCompanion(
                id: id,
                stepId: stepId,
                pageId: pageId,
                left: left,
                top: top,
                width: width,
                height: height,
                isProposed: isProposed,
                isVerified: isVerified,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int stepId,
                required int pageId,
                required double left,
                required double top,
                required double width,
                required double height,
                Value<bool> isProposed = const Value.absent(),
                Value<bool> isVerified = const Value.absent(),
              }) => StepZonesCompanion.insert(
                id: id,
                stepId: stepId,
                pageId: pageId,
                left: left,
                top: top,
                width: width,
                height: height,
                isProposed: isProposed,
                isVerified: isVerified,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StepZonesTable, StepZone>(table),
                  $$StepZonesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({stepId = false, pageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (stepId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.stepId,
                        referencedTable: $$StepZonesTableReferences
                            ._stepIdTable(db),
                        referencedColumn: $$StepZonesTableReferences
                            ._stepIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$StepZonesTableReferences
                            ._pageIdTable(db),
                        referencedColumn: $$StepZonesTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$StepZonesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StepZonesTable,
      StepZone,
      $$StepZonesTableFilterComposer,
      $$StepZonesTableOrderingComposer,
      $$StepZonesTableAnnotationComposer,
      $$StepZonesTableCreateCompanionBuilder,
      $$StepZonesTableUpdateCompanionBuilder,
      (StepZone, $$StepZonesTableReferences),
      StepZone,
      PrefetchHooks Function({bool stepId, bool pageId})
    >;
typedef $$StepLinksTableCreateCompanionBuilder = StepLinksCompanion Function({
  Value<int> id,
  required int stepId,
  required int fromStepId,
  required int pageId,
  required double left,
  required double top,
  required double width,
  required double height,
  Value<DateTime> createdAt,
});
typedef $$StepLinksTableUpdateCompanionBuilder = StepLinksCompanion Function({
  Value<int> id,
  Value<int> stepId,
  Value<int> fromStepId,
  Value<int> pageId,
  Value<double> left,
  Value<double> top,
  Value<double> width,
  Value<double> height,
  Value<DateTime> createdAt,
});

final class $$StepLinksTableReferences
    extends BaseReferences<_$AppDatabase, $StepLinksTable, StepLink> {
  $$StepLinksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BuildStepsTable _stepIdTable(_$AppDatabase db) =>
      db.buildSteps.createAlias('step_links__step_id__build_steps__id');

  $$BuildStepsTableProcessedTableManager get stepId {
    final $_column = $_itemColumn<int>('step_id')!;

    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_stepIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $BuildStepsTable _fromStepIdTable(_$AppDatabase db) =>
      db.buildSteps.createAlias('step_links__from_step_id__build_steps__id');

  $$BuildStepsTableProcessedTableManager get fromStepId {
    final $_column = $_itemColumn<int>('from_step_id')!;

    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fromStepIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('step_links__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StepLinksTableFilterComposer
    extends Composer<_$AppDatabase, $StepLinksTable> {
  $$StepLinksTableFilterComposer({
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

  ColumnFilters<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BuildStepsTableFilterComposer get stepId {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildStepsTableFilterComposer get fromStepId {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fromStepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StepLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $StepLinksTable> {
  $$StepLinksTableOrderingComposer({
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

  ColumnOrderings<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BuildStepsTableOrderingComposer get stepId {
    final $$BuildStepsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableOrderingComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildStepsTableOrderingComposer get fromStepId {
    final $$BuildStepsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fromStepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableOrderingComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StepLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $StepLinksTable> {
  $$StepLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get left =>
      $composableBuilder(column: $table.left, builder: (column) => column);

  GeneratedColumn<double> get top =>
      $composableBuilder(column: $table.top, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BuildStepsTableAnnotationComposer get stepId {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildStepsTableAnnotationComposer get fromStepId {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fromStepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StepLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StepLinksTable,
          StepLink,
          $$StepLinksTableFilterComposer,
          $$StepLinksTableOrderingComposer,
          $$StepLinksTableAnnotationComposer,
          $$StepLinksTableCreateCompanionBuilder,
          $$StepLinksTableUpdateCompanionBuilder,
          (StepLink, $$StepLinksTableReferences),
          StepLink,
          PrefetchHooks Function({bool stepId, bool fromStepId, bool pageId})
        > {
  $$StepLinksTableTableManager(_$AppDatabase db, $StepLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StepLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StepLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StepLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> stepId = const Value.absent(),
                Value<int> fromStepId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<double> left = const Value.absent(),
                Value<double> top = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => StepLinksCompanion(
                id: id,
                stepId: stepId,
                fromStepId: fromStepId,
                pageId: pageId,
                left: left,
                top: top,
                width: width,
                height: height,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int stepId,
                required int fromStepId,
                required int pageId,
                required double left,
                required double top,
                required double width,
                required double height,
                Value<DateTime> createdAt = const Value.absent(),
              }) => StepLinksCompanion.insert(
                id: id,
                stepId: stepId,
                fromStepId: fromStepId,
                pageId: pageId,
                left: left,
                top: top,
                width: width,
                height: height,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StepLinksTable, StepLink>(table),
                  $$StepLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({stepId = false, fromStepId = false, pageId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (stepId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.stepId,
                            referencedTable: $$StepLinksTableReferences
                                ._stepIdTable(db),
                            referencedColumn: $$StepLinksTableReferences
                                ._stepIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (fromStepId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fromStepId,
                            referencedTable: $$StepLinksTableReferences
                                ._fromStepIdTable(db),
                            referencedColumn: $$StepLinksTableReferences
                                ._fromStepIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (pageId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.pageId,
                            referencedTable: $$StepLinksTableReferences
                                ._pageIdTable(db),
                            referencedColumn: $$StepLinksTableReferences
                                ._pageIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$StepLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StepLinksTable,
      StepLink,
      $$StepLinksTableFilterComposer,
      $$StepLinksTableOrderingComposer,
      $$StepLinksTableAnnotationComposer,
      $$StepLinksTableCreateCompanionBuilder,
      $$StepLinksTableUpdateCompanionBuilder,
      (StepLink, $$StepLinksTableReferences),
      StepLink,
      PrefetchHooks Function({bool stepId, bool fromStepId, bool pageId})
    >;
typedef $$SpruesTableCreateCompanionBuilder = SpruesCompanion Function({
  Value<int> id,
  required int kitId,
  required String name,
  required int partCount,
  Value<int> copies,
  Value<int> sortOrder,
});
typedef $$SpruesTableUpdateCompanionBuilder = SpruesCompanion Function({
  Value<int> id,
  Value<int> kitId,
  Value<String> name,
  Value<int> partCount,
  Value<int> copies,
  Value<int> sortOrder,
});

final class $$SpruesTableReferences
    extends BaseReferences<_$AppDatabase, $SpruesTable, Sprue> {
  $$SpruesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('sprues__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PartsTable, List<Part>> _partsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.parts,
    aliasName: 'sprues__id__parts__sprue_id',
  );

  $$PartsTableProcessedTableManager get partsRefs {
    final manager = $$PartsTableTableManager(
      $_db,
      $_db.parts,
    ).filter((f) => f.sprueId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_partsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpruesTableFilterComposer
    extends Composer<_$AppDatabase, $SpruesTable> {
  $$SpruesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get partCount => $composableBuilder(
    column: $table.partCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get copies => $composableBuilder(
    column: $table.copies,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> partsRefs(
    Expression<bool> Function($$PartsTableFilterComposer f) f,
  ) {
    final $$PartsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.sprueId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableFilterComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpruesTableOrderingComposer
    extends Composer<_$AppDatabase, $SpruesTable> {
  $$SpruesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get partCount => $composableBuilder(
    column: $table.partCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get copies => $composableBuilder(
    column: $table.copies,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpruesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpruesTable> {
  $$SpruesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get partCount =>
      $composableBuilder(column: $table.partCount, builder: (column) => column);

  GeneratedColumn<int> get copies =>
      $composableBuilder(column: $table.copies, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> partsRefs<T extends Object>(
    Expression<T> Function($$PartsTableAnnotationComposer a) f,
  ) {
    final $$PartsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.sprueId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableAnnotationComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpruesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpruesTable,
          Sprue,
          $$SpruesTableFilterComposer,
          $$SpruesTableOrderingComposer,
          $$SpruesTableAnnotationComposer,
          $$SpruesTableCreateCompanionBuilder,
          $$SpruesTableUpdateCompanionBuilder,
          (Sprue, $$SpruesTableReferences),
          Sprue,
          PrefetchHooks Function({bool kitId, bool partsRefs})
        > {
  $$SpruesTableTableManager(_$AppDatabase db, $SpruesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpruesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpruesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpruesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> partCount = const Value.absent(),
                Value<int> copies = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => SpruesCompanion(
                id: id,
                kitId: kitId,
                name: name,
                partCount: partCount,
                copies: copies,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                required String name,
                required int partCount,
                Value<int> copies = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => SpruesCompanion.insert(
                id: id,
                kitId: kitId,
                name: name,
                partCount: partCount,
                copies: copies,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpruesTable, Sprue>(table),
                  $$SpruesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kitId = false, partsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (partsRefs) db.parts],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kitId,
                        referencedTable: $$SpruesTableReferences._kitIdTable(
                          db,
                        ),
                        referencedColumn: $$SpruesTableReferences
                            ._kitIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (partsRefs)
                    await $_getPrefetchedDataByColumns<
                      Sprue,
                      $SpruesTable,
                      Part,
                      $PartsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SpruesTableReferences._partsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$SpruesTableReferences(db, table, p0).partsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'sprue_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SpruesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpruesTable,
      Sprue,
      $$SpruesTableFilterComposer,
      $$SpruesTableOrderingComposer,
      $$SpruesTableAnnotationComposer,
      $$SpruesTableCreateCompanionBuilder,
      $$SpruesTableUpdateCompanionBuilder,
      (Sprue, $$SpruesTableReferences),
      Sprue,
      PrefetchHooks Function({bool kitId, bool partsRefs})
    >;
typedef $$PartsTableCreateCompanionBuilder = PartsCompanion Function({
  Value<int> id,
  required int kitId,
  Value<int?> sprueId,
  required int number,
  required String reference,
  Value<bool> isUnused,
});
typedef $$PartsTableUpdateCompanionBuilder = PartsCompanion Function({
  Value<int> id,
  Value<int> kitId,
  Value<int?> sprueId,
  Value<int> number,
  Value<String> reference,
  Value<bool> isUnused,
});

final class $$PartsTableReferences
    extends BaseReferences<_$AppDatabase, $PartsTable, Part> {
  $$PartsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('parts__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SpruesTable _sprueIdTable(_$AppDatabase db) =>
      db.sprues.createAlias('parts__sprue_id__sprues__id');

  $$SpruesTableProcessedTableManager? get sprueId {
    final $_column = $_itemColumn<int>('sprue_id');
    if ($_column == null) return null;
    final manager = $$SpruesTableTableManager(
      $_db,
      $_db.sprues,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sprueIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PlacementsTable, List<Placement>>
  _placementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.placements,
    aliasName: 'parts__id__placements__part_id',
  );

  $$PlacementsTableProcessedTableManager get placementsRefs {
    final manager = $$PlacementsTableTableManager(
      $_db,
      $_db.placements,
    ).filter((f) => f.partId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_placementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PartsTableFilterComposer extends Composer<_$AppDatabase, $PartsTable> {
  $$PartsTableFilterComposer({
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

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isUnused => $composableBuilder(
    column: $table.isUnused,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpruesTableFilterComposer get sprueId {
    final $$SpruesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sprueId,
      referencedTable: $db.sprues,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpruesTableFilterComposer(
            $db: $db,
            $table: $db.sprues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> placementsRefs(
    Expression<bool> Function($$PlacementsTableFilterComposer f) f,
  ) {
    final $$PlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.partId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableFilterComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PartsTableOrderingComposer
    extends Composer<_$AppDatabase, $PartsTable> {
  $$PartsTableOrderingComposer({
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

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isUnused => $composableBuilder(
    column: $table.isUnused,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpruesTableOrderingComposer get sprueId {
    final $$SpruesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sprueId,
      referencedTable: $db.sprues,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpruesTableOrderingComposer(
            $db: $db,
            $table: $db.sprues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PartsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PartsTable> {
  $$PartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<bool> get isUnused =>
      $composableBuilder(column: $table.isUnused, builder: (column) => column);

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpruesTableAnnotationComposer get sprueId {
    final $$SpruesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sprueId,
      referencedTable: $db.sprues,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpruesTableAnnotationComposer(
            $db: $db,
            $table: $db.sprues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> placementsRefs<T extends Object>(
    Expression<T> Function($$PlacementsTableAnnotationComposer a) f,
  ) {
    final $$PlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.partId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PartsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PartsTable,
          Part,
          $$PartsTableFilterComposer,
          $$PartsTableOrderingComposer,
          $$PartsTableAnnotationComposer,
          $$PartsTableCreateCompanionBuilder,
          $$PartsTableUpdateCompanionBuilder,
          (Part, $$PartsTableReferences),
          Part,
          PrefetchHooks Function({
            bool kitId,
            bool sprueId,
            bool placementsRefs,
          })
        > {
  $$PartsTableTableManager(_$AppDatabase db, $PartsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PartsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PartsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PartsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int?> sprueId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<bool> isUnused = const Value.absent(),
              }) => PartsCompanion(
                id: id,
                kitId: kitId,
                sprueId: sprueId,
                number: number,
                reference: reference,
                isUnused: isUnused,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                Value<int?> sprueId = const Value.absent(),
                required int number,
                required String reference,
                Value<bool> isUnused = const Value.absent(),
              }) => PartsCompanion.insert(
                id: id,
                kitId: kitId,
                sprueId: sprueId,
                number: number,
                reference: reference,
                isUnused: isUnused,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PartsTable, Part>(table),
                  $$PartsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({kitId = false, sprueId = false, placementsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (placementsRefs) db.placements],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$PartsTableReferences._kitIdTable(
                              db,
                            ),
                            referencedColumn: $$PartsTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (sprueId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sprueId,
                            referencedTable: $$PartsTableReferences
                                ._sprueIdTable(db),
                            referencedColumn: $$PartsTableReferences
                                ._sprueIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (placementsRefs)
                        await $_getPrefetchedDataByColumns<
                          Part,
                          $PartsTable,
                          Placement,
                          $PlacementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PartsTableReferences
                              ._placementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PartsTableReferences(
                                db,
                                table,
                                p0,
                              ).placementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'part_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PartsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PartsTable,
      Part,
      $$PartsTableFilterComposer,
      $$PartsTableOrderingComposer,
      $$PartsTableAnnotationComposer,
      $$PartsTableCreateCompanionBuilder,
      $$PartsTableUpdateCompanionBuilder,
      (Part, $$PartsTableReferences),
      Part,
      PrefetchHooks Function({bool kitId, bool sprueId, bool placementsRefs})
    >;
typedef $$PaletteSwatchesTableCreateCompanionBuilder =
    PaletteSwatchesCompanion Function({
      Value<int> id,
      required int kitId,
      required int number,
      required String manualCode,
      Value<String?> scheme,
      Value<int?> manualPaintId,
      Value<int?> paintId,
      Value<bool> addedForDecal,
    });
typedef $$PaletteSwatchesTableUpdateCompanionBuilder =
    PaletteSwatchesCompanion Function({
      Value<int> id,
      Value<int> kitId,
      Value<int> number,
      Value<String> manualCode,
      Value<String?> scheme,
      Value<int?> manualPaintId,
      Value<int?> paintId,
      Value<bool> addedForDecal,
    });

final class $$PaletteSwatchesTableReferences
    extends
        BaseReferences<_$AppDatabase, $PaletteSwatchesTable, PaletteSwatch> {
  $$PaletteSwatchesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('palette_swatches__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaintsTable _manualPaintIdTable(_$AppDatabase db) =>
      db.paints.createAlias('palette_swatches__manual_paint_id__paints__id');

  $$PaintsTableProcessedTableManager? get manualPaintId {
    final $_column = $_itemColumn<int>('manual_paint_id');
    if ($_column == null) return null;
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_manualPaintIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaintsTable _paintIdTable(_$AppDatabase db) =>
      db.paints.createAlias('palette_swatches__paint_id__paints__id');

  $$PaintsTableProcessedTableManager? get paintId {
    final $_column = $_itemColumn<int>('paint_id');
    if ($_column == null) return null;
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paintIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PlacementColoursTable, List<PlacementColour>>
  _placementColoursRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.placementColours,
    aliasName: 'palette_swatches__id__placement_colours__swatch_id',
  );

  $$PlacementColoursTableProcessedTableManager get placementColoursRefs {
    final manager = $$PlacementColoursTableTableManager(
      $_db,
      $_db.placementColours,
    ).filter((f) => f.swatchId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _placementColoursRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ColourMarksTable, List<ColourMark>>
  _colourMarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.colourMarks,
    aliasName: 'palette_swatches__id__colour_marks__swatch_id',
  );

  $$ColourMarksTableProcessedTableManager get colourMarksRefs {
    final manager = $$ColourMarksTableTableManager(
      $_db,
      $_db.colourMarks,
    ).filter((f) => f.swatchId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_colourMarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ColourTableRowsTable, List<ColourTableRow>>
  _colourTableRowsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.colourTableRows,
    aliasName: 'palette_swatches__id__colour_table_rows__swatch_id',
  );

  $$ColourTableRowsTableProcessedTableManager get colourTableRowsRefs {
    final manager = $$ColourTableRowsTableTableManager(
      $_db,
      $_db.colourTableRows,
    ).filter((f) => f.swatchId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _colourTableRowsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $DecalPlacementColoursTable,
    List<DecalPlacementColour>
  >
  _decalPlacementColoursRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.decalPlacementColours,
        aliasName: 'palette_swatches__id__decal_placement_colours__swatch_id',
      );

  $$DecalPlacementColoursTableProcessedTableManager
  get decalPlacementColoursRefs {
    final manager = $$DecalPlacementColoursTableTableManager(
      $_db,
      $_db.decalPlacementColours,
    ).filter((f) => f.swatchId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _decalPlacementColoursRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PaletteSwatchesTableFilterComposer
    extends Composer<_$AppDatabase, $PaletteSwatchesTable> {
  $$PaletteSwatchesTableFilterComposer({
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

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manualCode => $composableBuilder(
    column: $table.manualCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get addedForDecal => $composableBuilder(
    column: $table.addedForDecal,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableFilterComposer get manualPaintId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.manualPaintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableFilterComposer get paintId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> placementColoursRefs(
    Expression<bool> Function($$PlacementColoursTableFilterComposer f) f,
  ) {
    final $$PlacementColoursTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placementColours,
      getReferencedColumn: (t) => t.swatchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementColoursTableFilterComposer(
            $db: $db,
            $table: $db.placementColours,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> colourMarksRefs(
    Expression<bool> Function($$ColourMarksTableFilterComposer f) f,
  ) {
    final $$ColourMarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourMarks,
      getReferencedColumn: (t) => t.swatchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourMarksTableFilterComposer(
            $db: $db,
            $table: $db.colourMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> colourTableRowsRefs(
    Expression<bool> Function($$ColourTableRowsTableFilterComposer f) f,
  ) {
    final $$ColourTableRowsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourTableRows,
      getReferencedColumn: (t) => t.swatchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourTableRowsTableFilterComposer(
            $db: $db,
            $table: $db.colourTableRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> decalPlacementColoursRefs(
    Expression<bool> Function($$DecalPlacementColoursTableFilterComposer f) f,
  ) {
    final $$DecalPlacementColoursTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.decalPlacementColours,
          getReferencedColumn: (t) => t.swatchId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DecalPlacementColoursTableFilterComposer(
                $db: $db,
                $table: $db.decalPlacementColours,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PaletteSwatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $PaletteSwatchesTable> {
  $$PaletteSwatchesTableOrderingComposer({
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

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manualCode => $composableBuilder(
    column: $table.manualCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get addedForDecal => $composableBuilder(
    column: $table.addedForDecal,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableOrderingComposer get manualPaintId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.manualPaintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableOrderingComposer get paintId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaletteSwatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaletteSwatchesTable> {
  $$PaletteSwatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get manualCode => $composableBuilder(
    column: $table.manualCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheme =>
      $composableBuilder(column: $table.scheme, builder: (column) => column);

  GeneratedColumn<bool> get addedForDecal => $composableBuilder(
    column: $table.addedForDecal,
    builder: (column) => column,
  );

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableAnnotationComposer get manualPaintId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.manualPaintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableAnnotationComposer get paintId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> placementColoursRefs<T extends Object>(
    Expression<T> Function($$PlacementColoursTableAnnotationComposer a) f,
  ) {
    final $$PlacementColoursTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placementColours,
      getReferencedColumn: (t) => t.swatchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementColoursTableAnnotationComposer(
            $db: $db,
            $table: $db.placementColours,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> colourMarksRefs<T extends Object>(
    Expression<T> Function($$ColourMarksTableAnnotationComposer a) f,
  ) {
    final $$ColourMarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourMarks,
      getReferencedColumn: (t) => t.swatchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourMarksTableAnnotationComposer(
            $db: $db,
            $table: $db.colourMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> colourTableRowsRefs<T extends Object>(
    Expression<T> Function($$ColourTableRowsTableAnnotationComposer a) f,
  ) {
    final $$ColourTableRowsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.colourTableRows,
      getReferencedColumn: (t) => t.swatchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ColourTableRowsTableAnnotationComposer(
            $db: $db,
            $table: $db.colourTableRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> decalPlacementColoursRefs<T extends Object>(
    Expression<T> Function($$DecalPlacementColoursTableAnnotationComposer a) f,
  ) {
    final $$DecalPlacementColoursTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.decalPlacementColours,
          getReferencedColumn: (t) => t.swatchId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DecalPlacementColoursTableAnnotationComposer(
                $db: $db,
                $table: $db.decalPlacementColours,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PaletteSwatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaletteSwatchesTable,
          PaletteSwatch,
          $$PaletteSwatchesTableFilterComposer,
          $$PaletteSwatchesTableOrderingComposer,
          $$PaletteSwatchesTableAnnotationComposer,
          $$PaletteSwatchesTableCreateCompanionBuilder,
          $$PaletteSwatchesTableUpdateCompanionBuilder,
          (PaletteSwatch, $$PaletteSwatchesTableReferences),
          PaletteSwatch,
          PrefetchHooks Function({
            bool kitId,
            bool manualPaintId,
            bool paintId,
            bool placementColoursRefs,
            bool colourMarksRefs,
            bool colourTableRowsRefs,
            bool decalPlacementColoursRefs,
          })
        > {
  $$PaletteSwatchesTableTableManager(
    _$AppDatabase db,
    $PaletteSwatchesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaletteSwatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaletteSwatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaletteSwatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<String> manualCode = const Value.absent(),
                Value<String?> scheme = const Value.absent(),
                Value<int?> manualPaintId = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<bool> addedForDecal = const Value.absent(),
              }) => PaletteSwatchesCompanion(
                id: id,
                kitId: kitId,
                number: number,
                manualCode: manualCode,
                scheme: scheme,
                manualPaintId: manualPaintId,
                paintId: paintId,
                addedForDecal: addedForDecal,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                required int number,
                required String manualCode,
                Value<String?> scheme = const Value.absent(),
                Value<int?> manualPaintId = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<bool> addedForDecal = const Value.absent(),
              }) => PaletteSwatchesCompanion.insert(
                id: id,
                kitId: kitId,
                number: number,
                manualCode: manualCode,
                scheme: scheme,
                manualPaintId: manualPaintId,
                paintId: paintId,
                addedForDecal: addedForDecal,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaletteSwatchesTable, PaletteSwatch>(table),
                  $$PaletteSwatchesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                kitId = false,
                manualPaintId = false,
                paintId = false,
                placementColoursRefs = false,
                colourMarksRefs = false,
                colourTableRowsRefs = false,
                decalPlacementColoursRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (placementColoursRefs) db.placementColours,
                    if (colourMarksRefs) db.colourMarks,
                    if (colourTableRowsRefs) db.colourTableRows,
                    if (decalPlacementColoursRefs) db.decalPlacementColours,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$PaletteSwatchesTableReferences
                                ._kitIdTable(db),
                            referencedColumn: $$PaletteSwatchesTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (manualPaintId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.manualPaintId,
                            referencedTable: $$PaletteSwatchesTableReferences
                                ._manualPaintIdTable(db),
                            referencedColumn: $$PaletteSwatchesTableReferences
                                ._manualPaintIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (paintId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.paintId,
                            referencedTable: $$PaletteSwatchesTableReferences
                                ._paintIdTable(db),
                            referencedColumn: $$PaletteSwatchesTableReferences
                                ._paintIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (placementColoursRefs)
                        await $_getPrefetchedDataByColumns<
                          PaletteSwatch,
                          $PaletteSwatchesTable,
                          PlacementColour,
                          $PlacementColoursTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaletteSwatchesTableReferences
                              ._placementColoursRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaletteSwatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).placementColoursRefs,
                          currentColumn: 'id',
                          referencedColumn: 'swatch_id',
                          typedResults: items,
                        ),
                      if (colourMarksRefs)
                        await $_getPrefetchedDataByColumns<
                          PaletteSwatch,
                          $PaletteSwatchesTable,
                          ColourMark,
                          $ColourMarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaletteSwatchesTableReferences
                              ._colourMarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaletteSwatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).colourMarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'swatch_id',
                          typedResults: items,
                        ),
                      if (colourTableRowsRefs)
                        await $_getPrefetchedDataByColumns<
                          PaletteSwatch,
                          $PaletteSwatchesTable,
                          ColourTableRow,
                          $ColourTableRowsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaletteSwatchesTableReferences
                              ._colourTableRowsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaletteSwatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).colourTableRowsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'swatch_id',
                          typedResults: items,
                        ),
                      if (decalPlacementColoursRefs)
                        await $_getPrefetchedDataByColumns<
                          PaletteSwatch,
                          $PaletteSwatchesTable,
                          DecalPlacementColour,
                          $DecalPlacementColoursTable
                        >(
                          currentTable: table,
                          referencedTable: $$PaletteSwatchesTableReferences
                              ._decalPlacementColoursRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaletteSwatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).decalPlacementColoursRefs,
                          currentColumn: 'id',
                          referencedColumn: 'swatch_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PaletteSwatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaletteSwatchesTable,
      PaletteSwatch,
      $$PaletteSwatchesTableFilterComposer,
      $$PaletteSwatchesTableOrderingComposer,
      $$PaletteSwatchesTableAnnotationComposer,
      $$PaletteSwatchesTableCreateCompanionBuilder,
      $$PaletteSwatchesTableUpdateCompanionBuilder,
      (PaletteSwatch, $$PaletteSwatchesTableReferences),
      PaletteSwatch,
      PrefetchHooks Function({
        bool kitId,
        bool manualPaintId,
        bool paintId,
        bool placementColoursRefs,
        bool colourMarksRefs,
        bool colourTableRowsRefs,
        bool decalPlacementColoursRefs,
      })
    >;
typedef $$PlacementsTableCreateCompanionBuilder = PlacementsCompanion Function({
  Value<int> id,
  required int stepId,
  required int partId,
  required int pageId,
  required double x,
  required double y,
  Value<double?> labelLeft,
  Value<double?> labelTop,
  Value<double?> labelWidth,
  Value<double?> labelHeight,
});
typedef $$PlacementsTableUpdateCompanionBuilder = PlacementsCompanion Function({
  Value<int> id,
  Value<int> stepId,
  Value<int> partId,
  Value<int> pageId,
  Value<double> x,
  Value<double> y,
  Value<double?> labelLeft,
  Value<double?> labelTop,
  Value<double?> labelWidth,
  Value<double?> labelHeight,
});

final class $$PlacementsTableReferences
    extends BaseReferences<_$AppDatabase, $PlacementsTable, Placement> {
  $$PlacementsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BuildStepsTable _stepIdTable(_$AppDatabase db) =>
      db.buildSteps.createAlias('placements__step_id__build_steps__id');

  $$BuildStepsTableProcessedTableManager get stepId {
    final $_column = $_itemColumn<int>('step_id')!;

    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_stepIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PartsTable _partIdTable(_$AppDatabase db) =>
      db.parts.createAlias('placements__part_id__parts__id');

  $$PartsTableProcessedTableManager get partId {
    final $_column = $_itemColumn<int>('part_id')!;

    final manager = $$PartsTableTableManager(
      $_db,
      $_db.parts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_partIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('placements__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PlacementColoursTable, List<PlacementColour>>
  _placementColoursRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.placementColours,
    aliasName: 'placements__id__placement_colours__placement_id',
  );

  $$PlacementColoursTableProcessedTableManager get placementColoursRefs {
    final manager = $$PlacementColoursTableTableManager(
      $_db,
      $_db.placementColours,
    ).filter((f) => f.placementId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _placementColoursRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlacementLabelsTable, List<PlacementLabel>>
  _placementLabelsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.placementLabels,
    aliasName: 'placements__id__placement_labels__placement_id',
  );

  $$PlacementLabelsTableProcessedTableManager get placementLabelsRefs {
    final manager = $$PlacementLabelsTableTableManager(
      $_db,
      $_db.placementLabels,
    ).filter((f) => f.placementId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _placementLabelsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PlacementsTableFilterComposer
    extends Composer<_$AppDatabase, $PlacementsTable> {
  $$PlacementsTableFilterComposer({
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

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelLeft => $composableBuilder(
    column: $table.labelLeft,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelTop => $composableBuilder(
    column: $table.labelTop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelWidth => $composableBuilder(
    column: $table.labelWidth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelHeight => $composableBuilder(
    column: $table.labelHeight,
    builder: (column) => ColumnFilters(column),
  );

  $$BuildStepsTableFilterComposer get stepId {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PartsTableFilterComposer get partId {
    final $$PartsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.partId,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableFilterComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> placementColoursRefs(
    Expression<bool> Function($$PlacementColoursTableFilterComposer f) f,
  ) {
    final $$PlacementColoursTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placementColours,
      getReferencedColumn: (t) => t.placementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementColoursTableFilterComposer(
            $db: $db,
            $table: $db.placementColours,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> placementLabelsRefs(
    Expression<bool> Function($$PlacementLabelsTableFilterComposer f) f,
  ) {
    final $$PlacementLabelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placementLabels,
      getReferencedColumn: (t) => t.placementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementLabelsTableFilterComposer(
            $db: $db,
            $table: $db.placementLabels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlacementsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlacementsTable> {
  $$PlacementsTableOrderingComposer({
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

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelLeft => $composableBuilder(
    column: $table.labelLeft,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelTop => $composableBuilder(
    column: $table.labelTop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelWidth => $composableBuilder(
    column: $table.labelWidth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelHeight => $composableBuilder(
    column: $table.labelHeight,
    builder: (column) => ColumnOrderings(column),
  );

  $$BuildStepsTableOrderingComposer get stepId {
    final $$BuildStepsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableOrderingComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PartsTableOrderingComposer get partId {
    final $$PartsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.partId,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableOrderingComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlacementsTable> {
  $$PlacementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get labelLeft =>
      $composableBuilder(column: $table.labelLeft, builder: (column) => column);

  GeneratedColumn<double> get labelTop =>
      $composableBuilder(column: $table.labelTop, builder: (column) => column);

  GeneratedColumn<double> get labelWidth => $composableBuilder(
    column: $table.labelWidth,
    builder: (column) => column,
  );

  GeneratedColumn<double> get labelHeight => $composableBuilder(
    column: $table.labelHeight,
    builder: (column) => column,
  );

  $$BuildStepsTableAnnotationComposer get stepId {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PartsTableAnnotationComposer get partId {
    final $$PartsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.partId,
      referencedTable: $db.parts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PartsTableAnnotationComposer(
            $db: $db,
            $table: $db.parts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> placementColoursRefs<T extends Object>(
    Expression<T> Function($$PlacementColoursTableAnnotationComposer a) f,
  ) {
    final $$PlacementColoursTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placementColours,
      getReferencedColumn: (t) => t.placementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementColoursTableAnnotationComposer(
            $db: $db,
            $table: $db.placementColours,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> placementLabelsRefs<T extends Object>(
    Expression<T> Function($$PlacementLabelsTableAnnotationComposer a) f,
  ) {
    final $$PlacementLabelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.placementLabels,
      getReferencedColumn: (t) => t.placementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementLabelsTableAnnotationComposer(
            $db: $db,
            $table: $db.placementLabels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlacementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlacementsTable,
          Placement,
          $$PlacementsTableFilterComposer,
          $$PlacementsTableOrderingComposer,
          $$PlacementsTableAnnotationComposer,
          $$PlacementsTableCreateCompanionBuilder,
          $$PlacementsTableUpdateCompanionBuilder,
          (Placement, $$PlacementsTableReferences),
          Placement,
          PrefetchHooks Function({
            bool stepId,
            bool partId,
            bool pageId,
            bool placementColoursRefs,
            bool placementLabelsRefs,
          })
        > {
  $$PlacementsTableTableManager(_$AppDatabase db, $PlacementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> stepId = const Value.absent(),
                Value<int> partId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double?> labelLeft = const Value.absent(),
                Value<double?> labelTop = const Value.absent(),
                Value<double?> labelWidth = const Value.absent(),
                Value<double?> labelHeight = const Value.absent(),
              }) => PlacementsCompanion(
                id: id,
                stepId: stepId,
                partId: partId,
                pageId: pageId,
                x: x,
                y: y,
                labelLeft: labelLeft,
                labelTop: labelTop,
                labelWidth: labelWidth,
                labelHeight: labelHeight,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int stepId,
                required int partId,
                required int pageId,
                required double x,
                required double y,
                Value<double?> labelLeft = const Value.absent(),
                Value<double?> labelTop = const Value.absent(),
                Value<double?> labelWidth = const Value.absent(),
                Value<double?> labelHeight = const Value.absent(),
              }) => PlacementsCompanion.insert(
                id: id,
                stepId: stepId,
                partId: partId,
                pageId: pageId,
                x: x,
                y: y,
                labelLeft: labelLeft,
                labelTop: labelTop,
                labelWidth: labelWidth,
                labelHeight: labelHeight,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacementsTable, Placement>(table),
                  $$PlacementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                stepId = false,
                partId = false,
                pageId = false,
                placementColoursRefs = false,
                placementLabelsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (placementColoursRefs) db.placementColours,
                    if (placementLabelsRefs) db.placementLabels,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (stepId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.stepId,
                            referencedTable: $$PlacementsTableReferences
                                ._stepIdTable(db),
                            referencedColumn: $$PlacementsTableReferences
                                ._stepIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (partId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.partId,
                            referencedTable: $$PlacementsTableReferences
                                ._partIdTable(db),
                            referencedColumn: $$PlacementsTableReferences
                                ._partIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (pageId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.pageId,
                            referencedTable: $$PlacementsTableReferences
                                ._pageIdTable(db),
                            referencedColumn: $$PlacementsTableReferences
                                ._pageIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (placementColoursRefs)
                        await $_getPrefetchedDataByColumns<
                          Placement,
                          $PlacementsTable,
                          PlacementColour,
                          $PlacementColoursTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlacementsTableReferences
                              ._placementColoursRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlacementsTableReferences(
                                db,
                                table,
                                p0,
                              ).placementColoursRefs,
                          currentColumn: 'id',
                          referencedColumn: 'placement_id',
                          typedResults: items,
                        ),
                      if (placementLabelsRefs)
                        await $_getPrefetchedDataByColumns<
                          Placement,
                          $PlacementsTable,
                          PlacementLabel,
                          $PlacementLabelsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlacementsTableReferences
                              ._placementLabelsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlacementsTableReferences(
                                db,
                                table,
                                p0,
                              ).placementLabelsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'placement_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PlacementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlacementsTable,
      Placement,
      $$PlacementsTableFilterComposer,
      $$PlacementsTableOrderingComposer,
      $$PlacementsTableAnnotationComposer,
      $$PlacementsTableCreateCompanionBuilder,
      $$PlacementsTableUpdateCompanionBuilder,
      (Placement, $$PlacementsTableReferences),
      Placement,
      PrefetchHooks Function({
        bool stepId,
        bool partId,
        bool pageId,
        bool placementColoursRefs,
        bool placementLabelsRefs,
      })
    >;
typedef $$PlacementColoursTableCreateCompanionBuilder =
    PlacementColoursCompanion Function({
      Value<int> id,
      required int placementId,
      required int swatchId,
      Value<bool> isPainted,
      Value<int?> paintAfterStepId,
    });
typedef $$PlacementColoursTableUpdateCompanionBuilder =
    PlacementColoursCompanion Function({
      Value<int> id,
      Value<int> placementId,
      Value<int> swatchId,
      Value<bool> isPainted,
      Value<int?> paintAfterStepId,
    });

final class $$PlacementColoursTableReferences
    extends
        BaseReferences<_$AppDatabase, $PlacementColoursTable, PlacementColour> {
  $$PlacementColoursTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PlacementsTable _placementIdTable(_$AppDatabase db) => db.placements
      .createAlias('placement_colours__placement_id__placements__id');

  $$PlacementsTableProcessedTableManager get placementId {
    final $_column = $_itemColumn<int>('placement_id')!;

    final manager = $$PlacementsTableTableManager(
      $_db,
      $_db.placements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_placementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaletteSwatchesTable _swatchIdTable(_$AppDatabase db) => db
      .paletteSwatches
      .createAlias('placement_colours__swatch_id__palette_swatches__id');

  $$PaletteSwatchesTableProcessedTableManager get swatchId {
    final $_column = $_itemColumn<int>('swatch_id')!;

    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_swatchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlacementColoursTableFilterComposer
    extends Composer<_$AppDatabase, $PlacementColoursTable> {
  $$PlacementColoursTableFilterComposer({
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

  ColumnFilters<bool> get isPainted => $composableBuilder(
    column: $table.isPainted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paintAfterStepId => $composableBuilder(
    column: $table.paintAfterStepId,
    builder: (column) => ColumnFilters(column),
  );

  $$PlacementsTableFilterComposer get placementId {
    final $$PlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableFilterComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableFilterComposer get swatchId {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementColoursTableOrderingComposer
    extends Composer<_$AppDatabase, $PlacementColoursTable> {
  $$PlacementColoursTableOrderingComposer({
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

  ColumnOrderings<bool> get isPainted => $composableBuilder(
    column: $table.isPainted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paintAfterStepId => $composableBuilder(
    column: $table.paintAfterStepId,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlacementsTableOrderingComposer get placementId {
    final $$PlacementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableOrderingComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableOrderingComposer get swatchId {
    final $$PaletteSwatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableOrderingComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementColoursTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlacementColoursTable> {
  $$PlacementColoursTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get isPainted =>
      $composableBuilder(column: $table.isPainted, builder: (column) => column);

  GeneratedColumn<int> get paintAfterStepId => $composableBuilder(
    column: $table.paintAfterStepId,
    builder: (column) => column,
  );

  $$PlacementsTableAnnotationComposer get placementId {
    final $$PlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableAnnotationComposer get swatchId {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementColoursTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlacementColoursTable,
          PlacementColour,
          $$PlacementColoursTableFilterComposer,
          $$PlacementColoursTableOrderingComposer,
          $$PlacementColoursTableAnnotationComposer,
          $$PlacementColoursTableCreateCompanionBuilder,
          $$PlacementColoursTableUpdateCompanionBuilder,
          (PlacementColour, $$PlacementColoursTableReferences),
          PlacementColour,
          PrefetchHooks Function({bool placementId, bool swatchId})
        > {
  $$PlacementColoursTableTableManager(
    _$AppDatabase db,
    $PlacementColoursTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacementColoursTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacementColoursTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacementColoursTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> placementId = const Value.absent(),
                Value<int> swatchId = const Value.absent(),
                Value<bool> isPainted = const Value.absent(),
                Value<int?> paintAfterStepId = const Value.absent(),
              }) => PlacementColoursCompanion(
                id: id,
                placementId: placementId,
                swatchId: swatchId,
                isPainted: isPainted,
                paintAfterStepId: paintAfterStepId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int placementId,
                required int swatchId,
                Value<bool> isPainted = const Value.absent(),
                Value<int?> paintAfterStepId = const Value.absent(),
              }) => PlacementColoursCompanion.insert(
                id: id,
                placementId: placementId,
                swatchId: swatchId,
                isPainted: isPainted,
                paintAfterStepId: paintAfterStepId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacementColoursTable, PlacementColour>(table),
                  $$PlacementColoursTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({placementId = false, swatchId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (placementId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.placementId,
                        referencedTable: $$PlacementColoursTableReferences
                            ._placementIdTable(db),
                        referencedColumn: $$PlacementColoursTableReferences
                            ._placementIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (swatchId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.swatchId,
                        referencedTable: $$PlacementColoursTableReferences
                            ._swatchIdTable(db),
                        referencedColumn: $$PlacementColoursTableReferences
                            ._swatchIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlacementColoursTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlacementColoursTable,
      PlacementColour,
      $$PlacementColoursTableFilterComposer,
      $$PlacementColoursTableOrderingComposer,
      $$PlacementColoursTableAnnotationComposer,
      $$PlacementColoursTableCreateCompanionBuilder,
      $$PlacementColoursTableUpdateCompanionBuilder,
      (PlacementColour, $$PlacementColoursTableReferences),
      PlacementColour,
      PrefetchHooks Function({bool placementId, bool swatchId})
    >;
typedef $$PlacementLabelsTableCreateCompanionBuilder =
    PlacementLabelsCompanion Function({
      Value<int> id,
      required int placementId,
      required double x,
      required double y,
      Value<double?> labelLeft,
      Value<double?> labelTop,
      Value<double?> labelWidth,
      Value<double?> labelHeight,
    });
typedef $$PlacementLabelsTableUpdateCompanionBuilder =
    PlacementLabelsCompanion Function({
      Value<int> id,
      Value<int> placementId,
      Value<double> x,
      Value<double> y,
      Value<double?> labelLeft,
      Value<double?> labelTop,
      Value<double?> labelWidth,
      Value<double?> labelHeight,
    });

final class $$PlacementLabelsTableReferences
    extends
        BaseReferences<_$AppDatabase, $PlacementLabelsTable, PlacementLabel> {
  $$PlacementLabelsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PlacementsTable _placementIdTable(_$AppDatabase db) => db.placements
      .createAlias('placement_labels__placement_id__placements__id');

  $$PlacementsTableProcessedTableManager get placementId {
    final $_column = $_itemColumn<int>('placement_id')!;

    final manager = $$PlacementsTableTableManager(
      $_db,
      $_db.placements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_placementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlacementLabelsTableFilterComposer
    extends Composer<_$AppDatabase, $PlacementLabelsTable> {
  $$PlacementLabelsTableFilterComposer({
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

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelLeft => $composableBuilder(
    column: $table.labelLeft,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelTop => $composableBuilder(
    column: $table.labelTop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelWidth => $composableBuilder(
    column: $table.labelWidth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get labelHeight => $composableBuilder(
    column: $table.labelHeight,
    builder: (column) => ColumnFilters(column),
  );

  $$PlacementsTableFilterComposer get placementId {
    final $$PlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableFilterComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementLabelsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlacementLabelsTable> {
  $$PlacementLabelsTableOrderingComposer({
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

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelLeft => $composableBuilder(
    column: $table.labelLeft,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelTop => $composableBuilder(
    column: $table.labelTop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelWidth => $composableBuilder(
    column: $table.labelWidth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get labelHeight => $composableBuilder(
    column: $table.labelHeight,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlacementsTableOrderingComposer get placementId {
    final $$PlacementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableOrderingComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementLabelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlacementLabelsTable> {
  $$PlacementLabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get labelLeft =>
      $composableBuilder(column: $table.labelLeft, builder: (column) => column);

  GeneratedColumn<double> get labelTop =>
      $composableBuilder(column: $table.labelTop, builder: (column) => column);

  GeneratedColumn<double> get labelWidth => $composableBuilder(
    column: $table.labelWidth,
    builder: (column) => column,
  );

  GeneratedColumn<double> get labelHeight => $composableBuilder(
    column: $table.labelHeight,
    builder: (column) => column,
  );

  $$PlacementsTableAnnotationComposer get placementId {
    final $$PlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.placements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.placements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlacementLabelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlacementLabelsTable,
          PlacementLabel,
          $$PlacementLabelsTableFilterComposer,
          $$PlacementLabelsTableOrderingComposer,
          $$PlacementLabelsTableAnnotationComposer,
          $$PlacementLabelsTableCreateCompanionBuilder,
          $$PlacementLabelsTableUpdateCompanionBuilder,
          (PlacementLabel, $$PlacementLabelsTableReferences),
          PlacementLabel,
          PrefetchHooks Function({bool placementId})
        > {
  $$PlacementLabelsTableTableManager(
    _$AppDatabase db,
    $PlacementLabelsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacementLabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacementLabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacementLabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> placementId = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double?> labelLeft = const Value.absent(),
                Value<double?> labelTop = const Value.absent(),
                Value<double?> labelWidth = const Value.absent(),
                Value<double?> labelHeight = const Value.absent(),
              }) => PlacementLabelsCompanion(
                id: id,
                placementId: placementId,
                x: x,
                y: y,
                labelLeft: labelLeft,
                labelTop: labelTop,
                labelWidth: labelWidth,
                labelHeight: labelHeight,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int placementId,
                required double x,
                required double y,
                Value<double?> labelLeft = const Value.absent(),
                Value<double?> labelTop = const Value.absent(),
                Value<double?> labelWidth = const Value.absent(),
                Value<double?> labelHeight = const Value.absent(),
              }) => PlacementLabelsCompanion.insert(
                id: id,
                placementId: placementId,
                x: x,
                y: y,
                labelLeft: labelLeft,
                labelTop: labelTop,
                labelWidth: labelWidth,
                labelHeight: labelHeight,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacementLabelsTable, PlacementLabel>(table),
                  $$PlacementLabelsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({placementId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (placementId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.placementId,
                        referencedTable: $$PlacementLabelsTableReferences
                            ._placementIdTable(db),
                        referencedColumn: $$PlacementLabelsTableReferences
                            ._placementIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlacementLabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlacementLabelsTable,
      PlacementLabel,
      $$PlacementLabelsTableFilterComposer,
      $$PlacementLabelsTableOrderingComposer,
      $$PlacementLabelsTableAnnotationComposer,
      $$PlacementLabelsTableCreateCompanionBuilder,
      $$PlacementLabelsTableUpdateCompanionBuilder,
      (PlacementLabel, $$PlacementLabelsTableReferences),
      PlacementLabel,
      PrefetchHooks Function({bool placementId})
    >;
typedef $$KitExtraNeedsTableCreateCompanionBuilder =
    KitExtraNeedsCompanion Function({
      Value<int> id,
      required int kitId,
      Value<int?> paintId,
      Value<String?> label,
      Value<String?> note,
      Value<DateTime> createdAt,
    });
typedef $$KitExtraNeedsTableUpdateCompanionBuilder =
    KitExtraNeedsCompanion Function({
      Value<int> id,
      Value<int> kitId,
      Value<int?> paintId,
      Value<String?> label,
      Value<String?> note,
      Value<DateTime> createdAt,
    });

final class $$KitExtraNeedsTableReferences
    extends BaseReferences<_$AppDatabase, $KitExtraNeedsTable, KitExtraNeed> {
  $$KitExtraNeedsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('kit_extra_needs__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaintsTable _paintIdTable(_$AppDatabase db) =>
      db.paints.createAlias('kit_extra_needs__paint_id__paints__id');

  $$PaintsTableProcessedTableManager? get paintId {
    final $_column = $_itemColumn<int>('paint_id');
    if ($_column == null) return null;
    final manager = $$PaintsTableTableManager(
      $_db,
      $_db.paints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paintIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$KitExtraNeedsTableFilterComposer
    extends Composer<_$AppDatabase, $KitExtraNeedsTable> {
  $$KitExtraNeedsTableFilterComposer({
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

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableFilterComposer get paintId {
    final $$PaintsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableFilterComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KitExtraNeedsTableOrderingComposer
    extends Composer<_$AppDatabase, $KitExtraNeedsTable> {
  $$KitExtraNeedsTableOrderingComposer({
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

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableOrderingComposer get paintId {
    final $$PaintsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableOrderingComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KitExtraNeedsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KitExtraNeedsTable> {
  $$KitExtraNeedsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaintsTableAnnotationComposer get paintId {
    final $$PaintsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paintId,
      referencedTable: $db.paints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaintsTableAnnotationComposer(
            $db: $db,
            $table: $db.paints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KitExtraNeedsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KitExtraNeedsTable,
          KitExtraNeed,
          $$KitExtraNeedsTableFilterComposer,
          $$KitExtraNeedsTableOrderingComposer,
          $$KitExtraNeedsTableAnnotationComposer,
          $$KitExtraNeedsTableCreateCompanionBuilder,
          $$KitExtraNeedsTableUpdateCompanionBuilder,
          (KitExtraNeed, $$KitExtraNeedsTableReferences),
          KitExtraNeed,
          PrefetchHooks Function({bool kitId, bool paintId})
        > {
  $$KitExtraNeedsTableTableManager(_$AppDatabase db, $KitExtraNeedsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KitExtraNeedsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KitExtraNeedsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KitExtraNeedsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int?> paintId = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => KitExtraNeedsCompanion(
                id: id,
                kitId: kitId,
                paintId: paintId,
                label: label,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                Value<int?> paintId = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => KitExtraNeedsCompanion.insert(
                id: id,
                kitId: kitId,
                paintId: paintId,
                label: label,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KitExtraNeedsTable, KitExtraNeed>(table),
                  $$KitExtraNeedsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kitId = false, paintId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kitId,
                        referencedTable: $$KitExtraNeedsTableReferences
                            ._kitIdTable(db),
                        referencedColumn: $$KitExtraNeedsTableReferences
                            ._kitIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (paintId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.paintId,
                        referencedTable: $$KitExtraNeedsTableReferences
                            ._paintIdTable(db),
                        referencedColumn: $$KitExtraNeedsTableReferences
                            ._paintIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$KitExtraNeedsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KitExtraNeedsTable,
      KitExtraNeed,
      $$KitExtraNeedsTableFilterComposer,
      $$KitExtraNeedsTableOrderingComposer,
      $$KitExtraNeedsTableAnnotationComposer,
      $$KitExtraNeedsTableCreateCompanionBuilder,
      $$KitExtraNeedsTableUpdateCompanionBuilder,
      (KitExtraNeed, $$KitExtraNeedsTableReferences),
      KitExtraNeed,
      PrefetchHooks Function({bool kitId, bool paintId})
    >;
typedef $$ColourMarksTableCreateCompanionBuilder =
    ColourMarksCompanion Function({
      Value<int> id,
      required int stepId,
      required int pageId,
      required int swatchId,
      required double left,
      required double top,
      required double width,
      required double height,
      Value<DateTime> createdAt,
      Value<int?> paintAfterStepId,
    });
typedef $$ColourMarksTableUpdateCompanionBuilder =
    ColourMarksCompanion Function({
      Value<int> id,
      Value<int> stepId,
      Value<int> pageId,
      Value<int> swatchId,
      Value<double> left,
      Value<double> top,
      Value<double> width,
      Value<double> height,
      Value<DateTime> createdAt,
      Value<int?> paintAfterStepId,
    });

final class $$ColourMarksTableReferences
    extends BaseReferences<_$AppDatabase, $ColourMarksTable, ColourMark> {
  $$ColourMarksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BuildStepsTable _stepIdTable(_$AppDatabase db) =>
      db.buildSteps.createAlias('colour_marks__step_id__build_steps__id');

  $$BuildStepsTableProcessedTableManager get stepId {
    final $_column = $_itemColumn<int>('step_id')!;

    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_stepIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('colour_marks__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaletteSwatchesTable _swatchIdTable(_$AppDatabase db) => db
      .paletteSwatches
      .createAlias('colour_marks__swatch_id__palette_swatches__id');

  $$PaletteSwatchesTableProcessedTableManager get swatchId {
    final $_column = $_itemColumn<int>('swatch_id')!;

    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_swatchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ColourMarksTableFilterComposer
    extends Composer<_$AppDatabase, $ColourMarksTable> {
  $$ColourMarksTableFilterComposer({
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

  ColumnFilters<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paintAfterStepId => $composableBuilder(
    column: $table.paintAfterStepId,
    builder: (column) => ColumnFilters(column),
  );

  $$BuildStepsTableFilterComposer get stepId {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableFilterComposer get swatchId {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ColourMarksTableOrderingComposer
    extends Composer<_$AppDatabase, $ColourMarksTable> {
  $$ColourMarksTableOrderingComposer({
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

  ColumnOrderings<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paintAfterStepId => $composableBuilder(
    column: $table.paintAfterStepId,
    builder: (column) => ColumnOrderings(column),
  );

  $$BuildStepsTableOrderingComposer get stepId {
    final $$BuildStepsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableOrderingComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableOrderingComposer get swatchId {
    final $$PaletteSwatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableOrderingComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ColourMarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $ColourMarksTable> {
  $$ColourMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get left =>
      $composableBuilder(column: $table.left, builder: (column) => column);

  GeneratedColumn<double> get top =>
      $composableBuilder(column: $table.top, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get paintAfterStepId => $composableBuilder(
    column: $table.paintAfterStepId,
    builder: (column) => column,
  );

  $$BuildStepsTableAnnotationComposer get stepId {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableAnnotationComposer get swatchId {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ColourMarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ColourMarksTable,
          ColourMark,
          $$ColourMarksTableFilterComposer,
          $$ColourMarksTableOrderingComposer,
          $$ColourMarksTableAnnotationComposer,
          $$ColourMarksTableCreateCompanionBuilder,
          $$ColourMarksTableUpdateCompanionBuilder,
          (ColourMark, $$ColourMarksTableReferences),
          ColourMark,
          PrefetchHooks Function({bool stepId, bool pageId, bool swatchId})
        > {
  $$ColourMarksTableTableManager(_$AppDatabase db, $ColourMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ColourMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ColourMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ColourMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> stepId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<int> swatchId = const Value.absent(),
                Value<double> left = const Value.absent(),
                Value<double> top = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int?> paintAfterStepId = const Value.absent(),
              }) => ColourMarksCompanion(
                id: id,
                stepId: stepId,
                pageId: pageId,
                swatchId: swatchId,
                left: left,
                top: top,
                width: width,
                height: height,
                createdAt: createdAt,
                paintAfterStepId: paintAfterStepId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int stepId,
                required int pageId,
                required int swatchId,
                required double left,
                required double top,
                required double width,
                required double height,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int?> paintAfterStepId = const Value.absent(),
              }) => ColourMarksCompanion.insert(
                id: id,
                stepId: stepId,
                pageId: pageId,
                swatchId: swatchId,
                left: left,
                top: top,
                width: width,
                height: height,
                createdAt: createdAt,
                paintAfterStepId: paintAfterStepId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ColourMarksTable, ColourMark>(table),
                  $$ColourMarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({stepId = false, pageId = false, swatchId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (stepId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.stepId,
                            referencedTable: $$ColourMarksTableReferences
                                ._stepIdTable(db),
                            referencedColumn: $$ColourMarksTableReferences
                                ._stepIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (pageId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.pageId,
                            referencedTable: $$ColourMarksTableReferences
                                ._pageIdTable(db),
                            referencedColumn: $$ColourMarksTableReferences
                                ._pageIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (swatchId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.swatchId,
                            referencedTable: $$ColourMarksTableReferences
                                ._swatchIdTable(db),
                            referencedColumn: $$ColourMarksTableReferences
                                ._swatchIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$ColourMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ColourMarksTable,
      ColourMark,
      $$ColourMarksTableFilterComposer,
      $$ColourMarksTableOrderingComposer,
      $$ColourMarksTableAnnotationComposer,
      $$ColourMarksTableCreateCompanionBuilder,
      $$ColourMarksTableUpdateCompanionBuilder,
      (ColourMark, $$ColourMarksTableReferences),
      ColourMark,
      PrefetchHooks Function({bool stepId, bool pageId, bool swatchId})
    >;
typedef $$PageReadingsTableCreateCompanionBuilder =
    PageReadingsCompanion Function({
      Value<int> id,
      required int pageId,
      Value<DateTime> readAt,
      required String resultJson,
    });
typedef $$PageReadingsTableUpdateCompanionBuilder =
    PageReadingsCompanion Function({
      Value<int> id,
      Value<int> pageId,
      Value<DateTime> readAt,
      Value<String> resultJson,
    });

final class $$PageReadingsTableReferences
    extends BaseReferences<_$AppDatabase, $PageReadingsTable, PageReading> {
  $$PageReadingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('page_readings__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PageReadingsTableFilterComposer
    extends Composer<_$AppDatabase, $PageReadingsTable> {
  $$PageReadingsTableFilterComposer({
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

  ColumnFilters<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnFilters(column),
  );

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageReadingsTableOrderingComposer
    extends Composer<_$AppDatabase, $PageReadingsTable> {
  $$PageReadingsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageReadingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PageReadingsTable> {
  $$PageReadingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => column,
  );

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageReadingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PageReadingsTable,
          PageReading,
          $$PageReadingsTableFilterComposer,
          $$PageReadingsTableOrderingComposer,
          $$PageReadingsTableAnnotationComposer,
          $$PageReadingsTableCreateCompanionBuilder,
          $$PageReadingsTableUpdateCompanionBuilder,
          (PageReading, $$PageReadingsTableReferences),
          PageReading,
          PrefetchHooks Function({bool pageId})
        > {
  $$PageReadingsTableTableManager(_$AppDatabase db, $PageReadingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PageReadingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PageReadingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PageReadingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<DateTime> readAt = const Value.absent(),
                Value<String> resultJson = const Value.absent(),
              }) => PageReadingsCompanion(
                id: id,
                pageId: pageId,
                readAt: readAt,
                resultJson: resultJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int pageId,
                Value<DateTime> readAt = const Value.absent(),
                required String resultJson,
              }) => PageReadingsCompanion.insert(
                id: id,
                pageId: pageId,
                readAt: readAt,
                resultJson: resultJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PageReadingsTable, PageReading>(table),
                  $$PageReadingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$PageReadingsTableReferences
                            ._pageIdTable(db),
                        referencedColumn: $$PageReadingsTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PageReadingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PageReadingsTable,
      PageReading,
      $$PageReadingsTableFilterComposer,
      $$PageReadingsTableOrderingComposer,
      $$PageReadingsTableAnnotationComposer,
      $$PageReadingsTableCreateCompanionBuilder,
      $$PageReadingsTableUpdateCompanionBuilder,
      (PageReading, $$PageReadingsTableReferences),
      PageReading,
      PrefetchHooks Function({bool pageId})
    >;
typedef $$ColourTableRowsTableCreateCompanionBuilder =
    ColourTableRowsCompanion Function({
      Value<int> id,
      required int kitId,
      required int position,
      required String code,
      Value<String?> label,
      Value<String?> otherCodes,
      Value<int?> pageId,
      Value<double?> left,
      Value<double?> top,
      Value<double?> width,
      Value<double?> height,
      Value<int?> swatchId,
    });
typedef $$ColourTableRowsTableUpdateCompanionBuilder =
    ColourTableRowsCompanion Function({
      Value<int> id,
      Value<int> kitId,
      Value<int> position,
      Value<String> code,
      Value<String?> label,
      Value<String?> otherCodes,
      Value<int?> pageId,
      Value<double?> left,
      Value<double?> top,
      Value<double?> width,
      Value<double?> height,
      Value<int?> swatchId,
    });

final class $$ColourTableRowsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ColourTableRowsTable, ColourTableRow> {
  $$ColourTableRowsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('colour_table_rows__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) => db.manualPages
      .createAlias('colour_table_rows__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager? get pageId {
    final $_column = $_itemColumn<int>('page_id');
    if ($_column == null) return null;
    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaletteSwatchesTable _swatchIdTable(_$AppDatabase db) => db
      .paletteSwatches
      .createAlias('colour_table_rows__swatch_id__palette_swatches__id');

  $$PaletteSwatchesTableProcessedTableManager? get swatchId {
    final $_column = $_itemColumn<int>('swatch_id');
    if ($_column == null) return null;
    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_swatchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ColourTableRowsTableFilterComposer
    extends Composer<_$AppDatabase, $ColourTableRowsTable> {
  $$ColourTableRowsTableFilterComposer({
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

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otherCodes => $composableBuilder(
    column: $table.otherCodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableFilterComposer get swatchId {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ColourTableRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $ColourTableRowsTable> {
  $$ColourTableRowsTableOrderingComposer({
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

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otherCodes => $composableBuilder(
    column: $table.otherCodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableOrderingComposer get swatchId {
    final $$PaletteSwatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableOrderingComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ColourTableRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ColourTableRowsTable> {
  $$ColourTableRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get otherCodes => $composableBuilder(
    column: $table.otherCodes,
    builder: (column) => column,
  );

  GeneratedColumn<double> get left =>
      $composableBuilder(column: $table.left, builder: (column) => column);

  GeneratedColumn<double> get top =>
      $composableBuilder(column: $table.top, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableAnnotationComposer get swatchId {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ColourTableRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ColourTableRowsTable,
          ColourTableRow,
          $$ColourTableRowsTableFilterComposer,
          $$ColourTableRowsTableOrderingComposer,
          $$ColourTableRowsTableAnnotationComposer,
          $$ColourTableRowsTableCreateCompanionBuilder,
          $$ColourTableRowsTableUpdateCompanionBuilder,
          (ColourTableRow, $$ColourTableRowsTableReferences),
          ColourTableRow,
          PrefetchHooks Function({bool kitId, bool pageId, bool swatchId})
        > {
  $$ColourTableRowsTableTableManager(
    _$AppDatabase db,
    $ColourTableRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ColourTableRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ColourTableRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ColourTableRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<String?> otherCodes = const Value.absent(),
                Value<int?> pageId = const Value.absent(),
                Value<double?> left = const Value.absent(),
                Value<double?> top = const Value.absent(),
                Value<double?> width = const Value.absent(),
                Value<double?> height = const Value.absent(),
                Value<int?> swatchId = const Value.absent(),
              }) => ColourTableRowsCompanion(
                id: id,
                kitId: kitId,
                position: position,
                code: code,
                label: label,
                otherCodes: otherCodes,
                pageId: pageId,
                left: left,
                top: top,
                width: width,
                height: height,
                swatchId: swatchId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                required int position,
                required String code,
                Value<String?> label = const Value.absent(),
                Value<String?> otherCodes = const Value.absent(),
                Value<int?> pageId = const Value.absent(),
                Value<double?> left = const Value.absent(),
                Value<double?> top = const Value.absent(),
                Value<double?> width = const Value.absent(),
                Value<double?> height = const Value.absent(),
                Value<int?> swatchId = const Value.absent(),
              }) => ColourTableRowsCompanion.insert(
                id: id,
                kitId: kitId,
                position: position,
                code: code,
                label: label,
                otherCodes: otherCodes,
                pageId: pageId,
                left: left,
                top: top,
                width: width,
                height: height,
                swatchId: swatchId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ColourTableRowsTable, ColourTableRow>(table),
                  $$ColourTableRowsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({kitId = false, pageId = false, swatchId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$ColourTableRowsTableReferences
                                ._kitIdTable(db),
                            referencedColumn: $$ColourTableRowsTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (pageId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.pageId,
                            referencedTable: $$ColourTableRowsTableReferences
                                ._pageIdTable(db),
                            referencedColumn: $$ColourTableRowsTableReferences
                                ._pageIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (swatchId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.swatchId,
                            referencedTable: $$ColourTableRowsTableReferences
                                ._swatchIdTable(db),
                            referencedColumn: $$ColourTableRowsTableReferences
                                ._swatchIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$ColourTableRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ColourTableRowsTable,
      ColourTableRow,
      $$ColourTableRowsTableFilterComposer,
      $$ColourTableRowsTableOrderingComposer,
      $$ColourTableRowsTableAnnotationComposer,
      $$ColourTableRowsTableCreateCompanionBuilder,
      $$ColourTableRowsTableUpdateCompanionBuilder,
      (ColourTableRow, $$ColourTableRowsTableReferences),
      ColourTableRow,
      PrefetchHooks Function({bool kitId, bool pageId, bool swatchId})
    >;
typedef $$PageMarkersTableCreateCompanionBuilder =
    PageMarkersCompanion Function({
      Value<int> id,
      required int pageId,
      required MarkerKind kind,
      required double left,
      required double top,
      required double width,
      required double height,
      Value<bool> isProposed,
    });
typedef $$PageMarkersTableUpdateCompanionBuilder =
    PageMarkersCompanion Function({
      Value<int> id,
      Value<int> pageId,
      Value<MarkerKind> kind,
      Value<double> left,
      Value<double> top,
      Value<double> width,
      Value<double> height,
      Value<bool> isProposed,
    });

final class $$PageMarkersTableReferences
    extends BaseReferences<_$AppDatabase, $PageMarkersTable, PageMarker> {
  $$PageMarkersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('page_markers__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PageMarkersTableFilterComposer
    extends Composer<_$AppDatabase, $PageMarkersTable> {
  $$PageMarkersTableFilterComposer({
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

  ColumnWithTypeConverterFilters<MarkerKind, MarkerKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isProposed => $composableBuilder(
    column: $table.isProposed,
    builder: (column) => ColumnFilters(column),
  );

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageMarkersTableOrderingComposer
    extends Composer<_$AppDatabase, $PageMarkersTable> {
  $$PageMarkersTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isProposed => $composableBuilder(
    column: $table.isProposed,
    builder: (column) => ColumnOrderings(column),
  );

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageMarkersTableAnnotationComposer
    extends Composer<_$AppDatabase, $PageMarkersTable> {
  $$PageMarkersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MarkerKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get left =>
      $composableBuilder(column: $table.left, builder: (column) => column);

  GeneratedColumn<double> get top =>
      $composableBuilder(column: $table.top, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<bool> get isProposed => $composableBuilder(
    column: $table.isProposed,
    builder: (column) => column,
  );

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageMarkersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PageMarkersTable,
          PageMarker,
          $$PageMarkersTableFilterComposer,
          $$PageMarkersTableOrderingComposer,
          $$PageMarkersTableAnnotationComposer,
          $$PageMarkersTableCreateCompanionBuilder,
          $$PageMarkersTableUpdateCompanionBuilder,
          (PageMarker, $$PageMarkersTableReferences),
          PageMarker,
          PrefetchHooks Function({bool pageId})
        > {
  $$PageMarkersTableTableManager(_$AppDatabase db, $PageMarkersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PageMarkersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PageMarkersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PageMarkersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<MarkerKind> kind = const Value.absent(),
                Value<double> left = const Value.absent(),
                Value<double> top = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<bool> isProposed = const Value.absent(),
              }) => PageMarkersCompanion(
                id: id,
                pageId: pageId,
                kind: kind,
                left: left,
                top: top,
                width: width,
                height: height,
                isProposed: isProposed,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int pageId,
                required MarkerKind kind,
                required double left,
                required double top,
                required double width,
                required double height,
                Value<bool> isProposed = const Value.absent(),
              }) => PageMarkersCompanion.insert(
                id: id,
                pageId: pageId,
                kind: kind,
                left: left,
                top: top,
                width: width,
                height: height,
                isProposed: isProposed,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PageMarkersTable, PageMarker>(table),
                  $$PageMarkersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$PageMarkersTableReferences
                            ._pageIdTable(db),
                        referencedColumn: $$PageMarkersTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PageMarkersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PageMarkersTable,
      PageMarker,
      $$PageMarkersTableFilterComposer,
      $$PageMarkersTableOrderingComposer,
      $$PageMarkersTableAnnotationComposer,
      $$PageMarkersTableCreateCompanionBuilder,
      $$PageMarkersTableUpdateCompanionBuilder,
      (PageMarker, $$PageMarkersTableReferences),
      PageMarker,
      PrefetchHooks Function({bool pageId})
    >;
typedef $$DecalsTableCreateCompanionBuilder = DecalsCompanion Function({
  Value<int> id,
  required int sheetId,
  required String number,
});
typedef $$DecalsTableUpdateCompanionBuilder = DecalsCompanion Function({
  Value<int> id,
  Value<int> sheetId,
  Value<String> number,
});

final class $$DecalsTableReferences
    extends BaseReferences<_$AppDatabase, $DecalsTable, Decal> {
  $$DecalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DecalSheetsTable _sheetIdTable(_$AppDatabase db) =>
      db.decalSheets.createAlias('decals__sheet_id__decal_sheets__id');

  $$DecalSheetsTableProcessedTableManager get sheetId {
    final $_column = $_itemColumn<int>('sheet_id')!;

    final manager = $$DecalSheetsTableTableManager(
      $_db,
      $_db.decalSheets,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sheetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DecalsTableFilterComposer
    extends Composer<_$AppDatabase, $DecalsTable> {
  $$DecalsTableFilterComposer({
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

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  $$DecalSheetsTableFilterComposer get sheetId {
    final $$DecalSheetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableFilterComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalsTableOrderingComposer
    extends Composer<_$AppDatabase, $DecalsTable> {
  $$DecalsTableOrderingComposer({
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

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  $$DecalSheetsTableOrderingComposer get sheetId {
    final $$DecalSheetsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableOrderingComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecalsTable> {
  $$DecalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  $$DecalSheetsTableAnnotationComposer get sheetId {
    final $$DecalSheetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sheetId,
      referencedTable: $db.decalSheets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalSheetsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalSheets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecalsTable,
          Decal,
          $$DecalsTableFilterComposer,
          $$DecalsTableOrderingComposer,
          $$DecalsTableAnnotationComposer,
          $$DecalsTableCreateCompanionBuilder,
          $$DecalsTableUpdateCompanionBuilder,
          (Decal, $$DecalsTableReferences),
          Decal,
          PrefetchHooks Function({bool sheetId})
        > {
  $$DecalsTableTableManager(_$AppDatabase db, $DecalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> sheetId = const Value.absent(),
            Value<String> number = const Value.absent(),
          }) => DecalsCompanion(id: id, sheetId: sheetId, number: number),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int sheetId,
                required String number,
              }) => DecalsCompanion.insert(
                id: id,
                sheetId: sheetId,
                number: number,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecalsTable, Decal>(table),
                  $$DecalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sheetId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sheetId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sheetId,
                        referencedTable: $$DecalsTableReferences._sheetIdTable(
                          db,
                        ),
                        referencedColumn: $$DecalsTableReferences
                            ._sheetIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DecalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecalsTable,
      Decal,
      $$DecalsTableFilterComposer,
      $$DecalsTableOrderingComposer,
      $$DecalsTableAnnotationComposer,
      $$DecalsTableCreateCompanionBuilder,
      $$DecalsTableUpdateCompanionBuilder,
      (Decal, $$DecalsTableReferences),
      Decal,
      PrefetchHooks Function({bool sheetId})
    >;
typedef $$DecalPlacementsTableCreateCompanionBuilder =
    DecalPlacementsCompanion Function({
      Value<int> id,
      required int kitId,
      required int stepId,
      required int pageId,
      required int decalId,
      Value<String?> scheme,
      required double left,
      required double top,
      required double width,
      required double height,
      Value<DecalState> state,
      Value<DecalDamageOutcome?> damageOutcome,
      Value<int?> replacedById,
      Value<int?> linkedPlacementId,
      Value<DateTime> createdAt,
    });
typedef $$DecalPlacementsTableUpdateCompanionBuilder =
    DecalPlacementsCompanion Function({
      Value<int> id,
      Value<int> kitId,
      Value<int> stepId,
      Value<int> pageId,
      Value<int> decalId,
      Value<String?> scheme,
      Value<double> left,
      Value<double> top,
      Value<double> width,
      Value<double> height,
      Value<DecalState> state,
      Value<DecalDamageOutcome?> damageOutcome,
      Value<int?> replacedById,
      Value<int?> linkedPlacementId,
      Value<DateTime> createdAt,
    });

final class $$DecalPlacementsTableReferences
    extends
        BaseReferences<_$AppDatabase, $DecalPlacementsTable, DecalPlacement> {
  $$DecalPlacementsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KitsTable _kitIdTable(_$AppDatabase db) =>
      db.kits.createAlias('decal_placements__kit_id__kits__id');

  $$KitsTableProcessedTableManager get kitId {
    final $_column = $_itemColumn<int>('kit_id')!;

    final manager = $$KitsTableTableManager(
      $_db,
      $_db.kits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $BuildStepsTable _stepIdTable(_$AppDatabase db) =>
      db.buildSteps.createAlias('decal_placements__step_id__build_steps__id');

  $$BuildStepsTableProcessedTableManager get stepId {
    final $_column = $_itemColumn<int>('step_id')!;

    final manager = $$BuildStepsTableTableManager(
      $_db,
      $_db.buildSteps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_stepIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ManualPagesTable _pageIdTable(_$AppDatabase db) =>
      db.manualPages.createAlias('decal_placements__page_id__manual_pages__id');

  $$ManualPagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$ManualPagesTableTableManager(
      $_db,
      $_db.manualPages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DecalsTable _decalIdTable(_$AppDatabase db) =>
      db.decals.createAlias('decal_placements__decal_id__decals__id');

  $$DecalsTableProcessedTableManager get decalId {
    final $_column = $_itemColumn<int>('decal_id')!;

    final manager = $$DecalsTableTableManager(
      $_db,
      $_db.decals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_decalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DecalsTable _replacedByIdTable(_$AppDatabase db) =>
      db.decals.createAlias('decal_placements__replaced_by_id__decals__id');

  $$DecalsTableProcessedTableManager? get replacedById {
    final $_column = $_itemColumn<int>('replaced_by_id');
    if ($_column == null) return null;
    final manager = $$DecalsTableTableManager(
      $_db,
      $_db.decals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_replacedByIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DecalPlacementsTable _linkedPlacementIdTable(_$AppDatabase db) =>
      db.decalPlacements.createAlias(
        'decal_placements__linked_placement_id__decal_placements__id',
      );

  $$DecalPlacementsTableProcessedTableManager? get linkedPlacementId {
    final $_column = $_itemColumn<int>('linked_placement_id');
    if ($_column == null) return null;
    final manager = $$DecalPlacementsTableTableManager(
      $_db,
      $_db.decalPlacements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_linkedPlacementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $DecalPlacementColoursTable,
    List<DecalPlacementColour>
  >
  _decalPlacementColoursRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.decalPlacementColours,
        aliasName:
            'decal_placements__id__decal_placement_colours__placement_id',
      );

  $$DecalPlacementColoursTableProcessedTableManager
  get decalPlacementColoursRefs {
    final manager = $$DecalPlacementColoursTableTableManager(
      $_db,
      $_db.decalPlacementColours,
    ).filter((f) => f.placementId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _decalPlacementColoursRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DecalPlacementsTableFilterComposer
    extends Composer<_$AppDatabase, $DecalPlacementsTable> {
  $$DecalPlacementsTableFilterComposer({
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

  ColumnFilters<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DecalState, DecalState, String> get state =>
      $composableBuilder(
        column: $table.state,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<
    DecalDamageOutcome?,
    DecalDamageOutcome,
    String
  >
  get damageOutcome => $composableBuilder(
    column: $table.damageOutcome,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$KitsTableFilterComposer get kitId {
    final $$KitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableFilterComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildStepsTableFilterComposer get stepId {
    final $$BuildStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableFilterComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableFilterComposer get pageId {
    final $$ManualPagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableFilterComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalsTableFilterComposer get decalId {
    final $$DecalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalId,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableFilterComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalsTableFilterComposer get replacedById {
    final $$DecalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.replacedById,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableFilterComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalPlacementsTableFilterComposer get linkedPlacementId {
    final $$DecalPlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedPlacementId,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableFilterComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> decalPlacementColoursRefs(
    Expression<bool> Function($$DecalPlacementColoursTableFilterComposer f) f,
  ) {
    final $$DecalPlacementColoursTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.decalPlacementColours,
          getReferencedColumn: (t) => t.placementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DecalPlacementColoursTableFilterComposer(
                $db: $db,
                $table: $db.decalPlacementColours,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$DecalPlacementsTableOrderingComposer
    extends Composer<_$AppDatabase, $DecalPlacementsTable> {
  $$DecalPlacementsTableOrderingComposer({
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

  ColumnOrderings<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get left => $composableBuilder(
    column: $table.left,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get top => $composableBuilder(
    column: $table.top,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get damageOutcome => $composableBuilder(
    column: $table.damageOutcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$KitsTableOrderingComposer get kitId {
    final $$KitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableOrderingComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildStepsTableOrderingComposer get stepId {
    final $$BuildStepsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableOrderingComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableOrderingComposer get pageId {
    final $$ManualPagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableOrderingComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalsTableOrderingComposer get decalId {
    final $$DecalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalId,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableOrderingComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalsTableOrderingComposer get replacedById {
    final $$DecalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.replacedById,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableOrderingComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalPlacementsTableOrderingComposer get linkedPlacementId {
    final $$DecalPlacementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedPlacementId,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableOrderingComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalPlacementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecalPlacementsTable> {
  $$DecalPlacementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scheme =>
      $composableBuilder(column: $table.scheme, builder: (column) => column);

  GeneratedColumn<double> get left =>
      $composableBuilder(column: $table.left, builder: (column) => column);

  GeneratedColumn<double> get top =>
      $composableBuilder(column: $table.top, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DecalState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DecalDamageOutcome?, String>
  get damageOutcome => $composableBuilder(
    column: $table.damageOutcome,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$KitsTableAnnotationComposer get kitId {
    final $$KitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kitId,
      referencedTable: $db.kits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KitsTableAnnotationComposer(
            $db: $db,
            $table: $db.kits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildStepsTableAnnotationComposer get stepId {
    final $$BuildStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.stepId,
      referencedTable: $db.buildSteps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ManualPagesTableAnnotationComposer get pageId {
    final $$ManualPagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.manualPages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ManualPagesTableAnnotationComposer(
            $db: $db,
            $table: $db.manualPages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalsTableAnnotationComposer get decalId {
    final $$DecalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.decalId,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableAnnotationComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalsTableAnnotationComposer get replacedById {
    final $$DecalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.replacedById,
      referencedTable: $db.decals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalsTableAnnotationComposer(
            $db: $db,
            $table: $db.decals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DecalPlacementsTableAnnotationComposer get linkedPlacementId {
    final $$DecalPlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedPlacementId,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> decalPlacementColoursRefs<T extends Object>(
    Expression<T> Function($$DecalPlacementColoursTableAnnotationComposer a) f,
  ) {
    final $$DecalPlacementColoursTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.decalPlacementColours,
          getReferencedColumn: (t) => t.placementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DecalPlacementColoursTableAnnotationComposer(
                $db: $db,
                $table: $db.decalPlacementColours,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$DecalPlacementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecalPlacementsTable,
          DecalPlacement,
          $$DecalPlacementsTableFilterComposer,
          $$DecalPlacementsTableOrderingComposer,
          $$DecalPlacementsTableAnnotationComposer,
          $$DecalPlacementsTableCreateCompanionBuilder,
          $$DecalPlacementsTableUpdateCompanionBuilder,
          (DecalPlacement, $$DecalPlacementsTableReferences),
          DecalPlacement,
          PrefetchHooks Function({
            bool kitId,
            bool stepId,
            bool pageId,
            bool decalId,
            bool replacedById,
            bool linkedPlacementId,
            bool decalPlacementColoursRefs,
          })
        > {
  $$DecalPlacementsTableTableManager(
    _$AppDatabase db,
    $DecalPlacementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecalPlacementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecalPlacementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecalPlacementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> kitId = const Value.absent(),
                Value<int> stepId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<int> decalId = const Value.absent(),
                Value<String?> scheme = const Value.absent(),
                Value<double> left = const Value.absent(),
                Value<double> top = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<DecalState> state = const Value.absent(),
                Value<DecalDamageOutcome?> damageOutcome = const Value.absent(),
                Value<int?> replacedById = const Value.absent(),
                Value<int?> linkedPlacementId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DecalPlacementsCompanion(
                id: id,
                kitId: kitId,
                stepId: stepId,
                pageId: pageId,
                decalId: decalId,
                scheme: scheme,
                left: left,
                top: top,
                width: width,
                height: height,
                state: state,
                damageOutcome: damageOutcome,
                replacedById: replacedById,
                linkedPlacementId: linkedPlacementId,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int kitId,
                required int stepId,
                required int pageId,
                required int decalId,
                Value<String?> scheme = const Value.absent(),
                required double left,
                required double top,
                required double width,
                required double height,
                Value<DecalState> state = const Value.absent(),
                Value<DecalDamageOutcome?> damageOutcome = const Value.absent(),
                Value<int?> replacedById = const Value.absent(),
                Value<int?> linkedPlacementId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DecalPlacementsCompanion.insert(
                id: id,
                kitId: kitId,
                stepId: stepId,
                pageId: pageId,
                decalId: decalId,
                scheme: scheme,
                left: left,
                top: top,
                width: width,
                height: height,
                state: state,
                damageOutcome: damageOutcome,
                replacedById: replacedById,
                linkedPlacementId: linkedPlacementId,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecalPlacementsTable, DecalPlacement>(table),
                  $$DecalPlacementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                kitId = false,
                stepId = false,
                pageId = false,
                decalId = false,
                replacedById = false,
                linkedPlacementId = false,
                decalPlacementColoursRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (decalPlacementColoursRefs) db.decalPlacementColours,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (kitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.kitId,
                            referencedTable: $$DecalPlacementsTableReferences
                                ._kitIdTable(db),
                            referencedColumn: $$DecalPlacementsTableReferences
                                ._kitIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (stepId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.stepId,
                            referencedTable: $$DecalPlacementsTableReferences
                                ._stepIdTable(db),
                            referencedColumn: $$DecalPlacementsTableReferences
                                ._stepIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (pageId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.pageId,
                            referencedTable: $$DecalPlacementsTableReferences
                                ._pageIdTable(db),
                            referencedColumn: $$DecalPlacementsTableReferences
                                ._pageIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (decalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.decalId,
                            referencedTable: $$DecalPlacementsTableReferences
                                ._decalIdTable(db),
                            referencedColumn: $$DecalPlacementsTableReferences
                                ._decalIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (replacedById) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.replacedById,
                            referencedTable: $$DecalPlacementsTableReferences
                                ._replacedByIdTable(db),
                            referencedColumn: $$DecalPlacementsTableReferences
                                ._replacedByIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (linkedPlacementId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.linkedPlacementId,
                            referencedTable: $$DecalPlacementsTableReferences
                                ._linkedPlacementIdTable(db),
                            referencedColumn: $$DecalPlacementsTableReferences
                                ._linkedPlacementIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (decalPlacementColoursRefs)
                        await $_getPrefetchedDataByColumns<
                          DecalPlacement,
                          $DecalPlacementsTable,
                          DecalPlacementColour,
                          $DecalPlacementColoursTable
                        >(
                          currentTable: table,
                          referencedTable: $$DecalPlacementsTableReferences
                              ._decalPlacementColoursRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DecalPlacementsTableReferences(
                                db,
                                table,
                                p0,
                              ).decalPlacementColoursRefs,
                          currentColumn: 'id',
                          referencedColumn: 'placement_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DecalPlacementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecalPlacementsTable,
      DecalPlacement,
      $$DecalPlacementsTableFilterComposer,
      $$DecalPlacementsTableOrderingComposer,
      $$DecalPlacementsTableAnnotationComposer,
      $$DecalPlacementsTableCreateCompanionBuilder,
      $$DecalPlacementsTableUpdateCompanionBuilder,
      (DecalPlacement, $$DecalPlacementsTableReferences),
      DecalPlacement,
      PrefetchHooks Function({
        bool kitId,
        bool stepId,
        bool pageId,
        bool decalId,
        bool replacedById,
        bool linkedPlacementId,
        bool decalPlacementColoursRefs,
      })
    >;
typedef $$DecalPlacementColoursTableCreateCompanionBuilder =
    DecalPlacementColoursCompanion Function({
      Value<int> id,
      required int placementId,
      required int swatchId,
    });
typedef $$DecalPlacementColoursTableUpdateCompanionBuilder =
    DecalPlacementColoursCompanion Function({
      Value<int> id,
      Value<int> placementId,
      Value<int> swatchId,
    });

final class $$DecalPlacementColoursTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $DecalPlacementColoursTable,
          DecalPlacementColour
        > {
  $$DecalPlacementColoursTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DecalPlacementsTable _placementIdTable(_$AppDatabase db) =>
      db.decalPlacements.createAlias(
        'decal_placement_colours__placement_id__decal_placements__id',
      );

  $$DecalPlacementsTableProcessedTableManager get placementId {
    final $_column = $_itemColumn<int>('placement_id')!;

    final manager = $$DecalPlacementsTableTableManager(
      $_db,
      $_db.decalPlacements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_placementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaletteSwatchesTable _swatchIdTable(_$AppDatabase db) => db
      .paletteSwatches
      .createAlias('decal_placement_colours__swatch_id__palette_swatches__id');

  $$PaletteSwatchesTableProcessedTableManager get swatchId {
    final $_column = $_itemColumn<int>('swatch_id')!;

    final manager = $$PaletteSwatchesTableTableManager(
      $_db,
      $_db.paletteSwatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_swatchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DecalPlacementColoursTableFilterComposer
    extends Composer<_$AppDatabase, $DecalPlacementColoursTable> {
  $$DecalPlacementColoursTableFilterComposer({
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

  $$DecalPlacementsTableFilterComposer get placementId {
    final $$DecalPlacementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableFilterComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableFilterComposer get swatchId {
    final $$PaletteSwatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableFilterComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalPlacementColoursTableOrderingComposer
    extends Composer<_$AppDatabase, $DecalPlacementColoursTable> {
  $$DecalPlacementColoursTableOrderingComposer({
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

  $$DecalPlacementsTableOrderingComposer get placementId {
    final $$DecalPlacementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableOrderingComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableOrderingComposer get swatchId {
    final $$PaletteSwatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableOrderingComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalPlacementColoursTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecalPlacementColoursTable> {
  $$DecalPlacementColoursTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  $$DecalPlacementsTableAnnotationComposer get placementId {
    final $$DecalPlacementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placementId,
      referencedTable: $db.decalPlacements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecalPlacementsTableAnnotationComposer(
            $db: $db,
            $table: $db.decalPlacements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaletteSwatchesTableAnnotationComposer get swatchId {
    final $$PaletteSwatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.swatchId,
      referencedTable: $db.paletteSwatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaletteSwatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.paletteSwatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecalPlacementColoursTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecalPlacementColoursTable,
          DecalPlacementColour,
          $$DecalPlacementColoursTableFilterComposer,
          $$DecalPlacementColoursTableOrderingComposer,
          $$DecalPlacementColoursTableAnnotationComposer,
          $$DecalPlacementColoursTableCreateCompanionBuilder,
          $$DecalPlacementColoursTableUpdateCompanionBuilder,
          (DecalPlacementColour, $$DecalPlacementColoursTableReferences),
          DecalPlacementColour,
          PrefetchHooks Function({bool placementId, bool swatchId})
        > {
  $$DecalPlacementColoursTableTableManager(
    _$AppDatabase db,
    $DecalPlacementColoursTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecalPlacementColoursTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$DecalPlacementColoursTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DecalPlacementColoursTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> placementId = const Value.absent(),
                Value<int> swatchId = const Value.absent(),
              }) => DecalPlacementColoursCompanion(
                id: id,
                placementId: placementId,
                swatchId: swatchId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int placementId,
                required int swatchId,
              }) => DecalPlacementColoursCompanion.insert(
                id: id,
                placementId: placementId,
                swatchId: swatchId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $DecalPlacementColoursTable,
                    DecalPlacementColour
                  >(table),
                  $$DecalPlacementColoursTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({placementId = false, swatchId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (placementId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.placementId,
                        referencedTable: $$DecalPlacementColoursTableReferences
                            ._placementIdTable(db),
                        referencedColumn: $$DecalPlacementColoursTableReferences
                            ._placementIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (swatchId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.swatchId,
                        referencedTable: $$DecalPlacementColoursTableReferences
                            ._swatchIdTable(db),
                        referencedColumn: $$DecalPlacementColoursTableReferences
                            ._swatchIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DecalPlacementColoursTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecalPlacementColoursTable,
      DecalPlacementColour,
      $$DecalPlacementColoursTableFilterComposer,
      $$DecalPlacementColoursTableOrderingComposer,
      $$DecalPlacementColoursTableAnnotationComposer,
      $$DecalPlacementColoursTableCreateCompanionBuilder,
      $$DecalPlacementColoursTableUpdateCompanionBuilder,
      (DecalPlacementColour, $$DecalPlacementColoursTableReferences),
      DecalPlacementColour,
      PrefetchHooks Function({bool placementId, bool swatchId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BrandsTableTableManager get brands =>
      $$BrandsTableTableManager(_db, _db.brands);
  $$PaintsTableTableManager get paints =>
      $$PaintsTableTableManager(_db, _db.paints);
  $$PaintMatchesTableTableManager get paintMatches =>
      $$PaintMatchesTableTableManager(_db, _db.paintMatches);
  $$StockItemsTableTableManager get stockItems =>
      $$StockItemsTableTableManager(_db, _db.stockItems);
  $$KitsTableTableManager get kits => $$KitsTableTableManager(_db, _db.kits);
  $$DecalSheetsTableTableManager get decalSheets =>
      $$DecalSheetsTableTableManager(_db, _db.decalSheets);
  $$PurchaseMarksTableTableManager get purchaseMarks =>
      $$PurchaseMarksTableTableManager(_db, _db.purchaseMarks);
  $$KitBrandsTableTableManager get kitBrands =>
      $$KitBrandsTableTableManager(_db, _db.kitBrands);
  $$ManualPagesTableTableManager get manualPages =>
      $$ManualPagesTableTableManager(_db, _db.manualPages);
  $$BuildStepsTableTableManager get buildSteps =>
      $$BuildStepsTableTableManager(_db, _db.buildSteps);
  $$StepZonesTableTableManager get stepZones =>
      $$StepZonesTableTableManager(_db, _db.stepZones);
  $$StepLinksTableTableManager get stepLinks =>
      $$StepLinksTableTableManager(_db, _db.stepLinks);
  $$SpruesTableTableManager get sprues =>
      $$SpruesTableTableManager(_db, _db.sprues);
  $$PartsTableTableManager get parts =>
      $$PartsTableTableManager(_db, _db.parts);
  $$PaletteSwatchesTableTableManager get paletteSwatches =>
      $$PaletteSwatchesTableTableManager(_db, _db.paletteSwatches);
  $$PlacementsTableTableManager get placements =>
      $$PlacementsTableTableManager(_db, _db.placements);
  $$PlacementColoursTableTableManager get placementColours =>
      $$PlacementColoursTableTableManager(_db, _db.placementColours);
  $$PlacementLabelsTableTableManager get placementLabels =>
      $$PlacementLabelsTableTableManager(_db, _db.placementLabels);
  $$KitExtraNeedsTableTableManager get kitExtraNeeds =>
      $$KitExtraNeedsTableTableManager(_db, _db.kitExtraNeeds);
  $$ColourMarksTableTableManager get colourMarks =>
      $$ColourMarksTableTableManager(_db, _db.colourMarks);
  $$PageReadingsTableTableManager get pageReadings =>
      $$PageReadingsTableTableManager(_db, _db.pageReadings);
  $$ColourTableRowsTableTableManager get colourTableRows =>
      $$ColourTableRowsTableTableManager(_db, _db.colourTableRows);
  $$PageMarkersTableTableManager get pageMarkers =>
      $$PageMarkersTableTableManager(_db, _db.pageMarkers);
  $$DecalsTableTableManager get decals =>
      $$DecalsTableTableManager(_db, _db.decals);
  $$DecalPlacementsTableTableManager get decalPlacements =>
      $$DecalPlacementsTableTableManager(_db, _db.decalPlacements);
  $$DecalPlacementColoursTableTableManager get decalPlacementColours =>
      $$DecalPlacementColoursTableTableManager(_db, _db.decalPlacementColours);
}
