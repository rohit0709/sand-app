// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $DailyCyclesTable extends DailyCycles
    with TableInfo<$DailyCyclesTable, CycleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyCyclesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<int> startUtc = GeneratedColumn<int>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offsetMinMeta = const VerificationMeta(
    'offsetMin',
  );
  @override
  late final GeneratedColumn<int> offsetMin = GeneratedColumn<int>(
    'offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<int> endUtc = GeneratedColumn<int>(
    'end_utc',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recoveryPctMeta = const VerificationMeta(
    'recoveryPct',
  );
  @override
  late final GeneratedColumn<double> recoveryPct = GeneratedColumn<double>(
    'recovery_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _restingHrMeta = const VerificationMeta(
    'restingHr',
  );
  @override
  late final GeneratedColumn<double> restingHr = GeneratedColumn<double>(
    'resting_hr',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hrvMsMeta = const VerificationMeta('hrvMs');
  @override
  late final GeneratedColumn<double> hrvMs = GeneratedColumn<double>(
    'hrv_ms',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skinTempCMeta = const VerificationMeta(
    'skinTempC',
  );
  @override
  late final GeneratedColumn<double> skinTempC = GeneratedColumn<double>(
    'skin_temp_c',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spo2PctMeta = const VerificationMeta(
    'spo2Pct',
  );
  @override
  late final GeneratedColumn<double> spo2Pct = GeneratedColumn<double>(
    'spo2_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayStrainMeta = const VerificationMeta(
    'dayStrain',
  );
  @override
  late final GeneratedColumn<double> dayStrain = GeneratedColumn<double>(
    'day_strain',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _energyKcalMeta = const VerificationMeta(
    'energyKcal',
  );
  @override
  late final GeneratedColumn<double> energyKcal = GeneratedColumn<double>(
    'energy_kcal',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxHrMeta = const VerificationMeta('maxHr');
  @override
  late final GeneratedColumn<double> maxHr = GeneratedColumn<double>(
    'max_hr',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _avgHrMeta = const VerificationMeta('avgHr');
  @override
  late final GeneratedColumn<double> avgHr = GeneratedColumn<double>(
    'avg_hr',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    day,
    startUtc,
    offsetMin,
    endUtc,
    recoveryPct,
    restingHr,
    hrvMs,
    skinTempC,
    spo2Pct,
    dayStrain,
    energyKcal,
    maxHr,
    avgHr,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_cycles';
  @override
  VerificationContext validateIntegrity(
    Insertable<CycleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_startUtcMeta);
    }
    if (data.containsKey('offset_min')) {
      context.handle(
        _offsetMinMeta,
        offsetMin.isAcceptableOrUnknown(data['offset_min']!, _offsetMinMeta),
      );
    } else if (isInserting) {
      context.missing(_offsetMinMeta);
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    }
    if (data.containsKey('recovery_pct')) {
      context.handle(
        _recoveryPctMeta,
        recoveryPct.isAcceptableOrUnknown(
          data['recovery_pct']!,
          _recoveryPctMeta,
        ),
      );
    }
    if (data.containsKey('resting_hr')) {
      context.handle(
        _restingHrMeta,
        restingHr.isAcceptableOrUnknown(data['resting_hr']!, _restingHrMeta),
      );
    }
    if (data.containsKey('hrv_ms')) {
      context.handle(
        _hrvMsMeta,
        hrvMs.isAcceptableOrUnknown(data['hrv_ms']!, _hrvMsMeta),
      );
    }
    if (data.containsKey('skin_temp_c')) {
      context.handle(
        _skinTempCMeta,
        skinTempC.isAcceptableOrUnknown(data['skin_temp_c']!, _skinTempCMeta),
      );
    }
    if (data.containsKey('spo2_pct')) {
      context.handle(
        _spo2PctMeta,
        spo2Pct.isAcceptableOrUnknown(data['spo2_pct']!, _spo2PctMeta),
      );
    }
    if (data.containsKey('day_strain')) {
      context.handle(
        _dayStrainMeta,
        dayStrain.isAcceptableOrUnknown(data['day_strain']!, _dayStrainMeta),
      );
    }
    if (data.containsKey('energy_kcal')) {
      context.handle(
        _energyKcalMeta,
        energyKcal.isAcceptableOrUnknown(data['energy_kcal']!, _energyKcalMeta),
      );
    }
    if (data.containsKey('max_hr')) {
      context.handle(
        _maxHrMeta,
        maxHr.isAcceptableOrUnknown(data['max_hr']!, _maxHrMeta),
      );
    }
    if (data.containsKey('avg_hr')) {
      context.handle(
        _avgHrMeta,
        avgHr.isAcceptableOrUnknown(data['avg_hr']!, _avgHrMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {source, startUtc},
  ];
  @override
  CycleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CycleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_utc'],
      )!,
      offsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_min'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_utc'],
      ),
      recoveryPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}recovery_pct'],
      ),
      restingHr: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}resting_hr'],
      ),
      hrvMs: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}hrv_ms'],
      ),
      skinTempC: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}skin_temp_c'],
      ),
      spo2Pct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}spo2_pct'],
      ),
      dayStrain: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}day_strain'],
      ),
      energyKcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}energy_kcal'],
      ),
      maxHr: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_hr'],
      ),
      avgHr: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}avg_hr'],
      ),
    );
  }

  @override
  $DailyCyclesTable createAlias(String alias) {
    return $DailyCyclesTable(attachedDatabase, alias);
  }
}

class CycleRow extends DataClass implements Insertable<CycleRow> {
  final int id;
  final String source;
  final String day;
  final int startUtc;
  final int offsetMin;
  final int? endUtc;
  final double? recoveryPct;
  final double? restingHr;
  final double? hrvMs;
  final double? skinTempC;
  final double? spo2Pct;
  final double? dayStrain;
  final double? energyKcal;
  final double? maxHr;
  final double? avgHr;
  const CycleRow({
    required this.id,
    required this.source,
    required this.day,
    required this.startUtc,
    required this.offsetMin,
    this.endUtc,
    this.recoveryPct,
    this.restingHr,
    this.hrvMs,
    this.skinTempC,
    this.spo2Pct,
    this.dayStrain,
    this.energyKcal,
    this.maxHr,
    this.avgHr,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source'] = Variable<String>(source);
    map['day'] = Variable<String>(day);
    map['start_utc'] = Variable<int>(startUtc);
    map['offset_min'] = Variable<int>(offsetMin);
    if (!nullToAbsent || endUtc != null) {
      map['end_utc'] = Variable<int>(endUtc);
    }
    if (!nullToAbsent || recoveryPct != null) {
      map['recovery_pct'] = Variable<double>(recoveryPct);
    }
    if (!nullToAbsent || restingHr != null) {
      map['resting_hr'] = Variable<double>(restingHr);
    }
    if (!nullToAbsent || hrvMs != null) {
      map['hrv_ms'] = Variable<double>(hrvMs);
    }
    if (!nullToAbsent || skinTempC != null) {
      map['skin_temp_c'] = Variable<double>(skinTempC);
    }
    if (!nullToAbsent || spo2Pct != null) {
      map['spo2_pct'] = Variable<double>(spo2Pct);
    }
    if (!nullToAbsent || dayStrain != null) {
      map['day_strain'] = Variable<double>(dayStrain);
    }
    if (!nullToAbsent || energyKcal != null) {
      map['energy_kcal'] = Variable<double>(energyKcal);
    }
    if (!nullToAbsent || maxHr != null) {
      map['max_hr'] = Variable<double>(maxHr);
    }
    if (!nullToAbsent || avgHr != null) {
      map['avg_hr'] = Variable<double>(avgHr);
    }
    return map;
  }

  DailyCyclesCompanion toCompanion(bool nullToAbsent) {
    return DailyCyclesCompanion(
      id: Value(id),
      source: Value(source),
      day: Value(day),
      startUtc: Value(startUtc),
      offsetMin: Value(offsetMin),
      endUtc: endUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(endUtc),
      recoveryPct: recoveryPct == null && nullToAbsent
          ? const Value.absent()
          : Value(recoveryPct),
      restingHr: restingHr == null && nullToAbsent
          ? const Value.absent()
          : Value(restingHr),
      hrvMs: hrvMs == null && nullToAbsent
          ? const Value.absent()
          : Value(hrvMs),
      skinTempC: skinTempC == null && nullToAbsent
          ? const Value.absent()
          : Value(skinTempC),
      spo2Pct: spo2Pct == null && nullToAbsent
          ? const Value.absent()
          : Value(spo2Pct),
      dayStrain: dayStrain == null && nullToAbsent
          ? const Value.absent()
          : Value(dayStrain),
      energyKcal: energyKcal == null && nullToAbsent
          ? const Value.absent()
          : Value(energyKcal),
      maxHr: maxHr == null && nullToAbsent
          ? const Value.absent()
          : Value(maxHr),
      avgHr: avgHr == null && nullToAbsent
          ? const Value.absent()
          : Value(avgHr),
    );
  }

  factory CycleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CycleRow(
      id: serializer.fromJson<int>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      day: serializer.fromJson<String>(json['day']),
      startUtc: serializer.fromJson<int>(json['startUtc']),
      offsetMin: serializer.fromJson<int>(json['offsetMin']),
      endUtc: serializer.fromJson<int?>(json['endUtc']),
      recoveryPct: serializer.fromJson<double?>(json['recoveryPct']),
      restingHr: serializer.fromJson<double?>(json['restingHr']),
      hrvMs: serializer.fromJson<double?>(json['hrvMs']),
      skinTempC: serializer.fromJson<double?>(json['skinTempC']),
      spo2Pct: serializer.fromJson<double?>(json['spo2Pct']),
      dayStrain: serializer.fromJson<double?>(json['dayStrain']),
      energyKcal: serializer.fromJson<double?>(json['energyKcal']),
      maxHr: serializer.fromJson<double?>(json['maxHr']),
      avgHr: serializer.fromJson<double?>(json['avgHr']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(source),
      'day': serializer.toJson<String>(day),
      'startUtc': serializer.toJson<int>(startUtc),
      'offsetMin': serializer.toJson<int>(offsetMin),
      'endUtc': serializer.toJson<int?>(endUtc),
      'recoveryPct': serializer.toJson<double?>(recoveryPct),
      'restingHr': serializer.toJson<double?>(restingHr),
      'hrvMs': serializer.toJson<double?>(hrvMs),
      'skinTempC': serializer.toJson<double?>(skinTempC),
      'spo2Pct': serializer.toJson<double?>(spo2Pct),
      'dayStrain': serializer.toJson<double?>(dayStrain),
      'energyKcal': serializer.toJson<double?>(energyKcal),
      'maxHr': serializer.toJson<double?>(maxHr),
      'avgHr': serializer.toJson<double?>(avgHr),
    };
  }

  CycleRow copyWith({
    int? id,
    String? source,
    String? day,
    int? startUtc,
    int? offsetMin,
    Value<int?> endUtc = const Value.absent(),
    Value<double?> recoveryPct = const Value.absent(),
    Value<double?> restingHr = const Value.absent(),
    Value<double?> hrvMs = const Value.absent(),
    Value<double?> skinTempC = const Value.absent(),
    Value<double?> spo2Pct = const Value.absent(),
    Value<double?> dayStrain = const Value.absent(),
    Value<double?> energyKcal = const Value.absent(),
    Value<double?> maxHr = const Value.absent(),
    Value<double?> avgHr = const Value.absent(),
  }) => CycleRow(
    id: id ?? this.id,
    source: source ?? this.source,
    day: day ?? this.day,
    startUtc: startUtc ?? this.startUtc,
    offsetMin: offsetMin ?? this.offsetMin,
    endUtc: endUtc.present ? endUtc.value : this.endUtc,
    recoveryPct: recoveryPct.present ? recoveryPct.value : this.recoveryPct,
    restingHr: restingHr.present ? restingHr.value : this.restingHr,
    hrvMs: hrvMs.present ? hrvMs.value : this.hrvMs,
    skinTempC: skinTempC.present ? skinTempC.value : this.skinTempC,
    spo2Pct: spo2Pct.present ? spo2Pct.value : this.spo2Pct,
    dayStrain: dayStrain.present ? dayStrain.value : this.dayStrain,
    energyKcal: energyKcal.present ? energyKcal.value : this.energyKcal,
    maxHr: maxHr.present ? maxHr.value : this.maxHr,
    avgHr: avgHr.present ? avgHr.value : this.avgHr,
  );
  CycleRow copyWithCompanion(DailyCyclesCompanion data) {
    return CycleRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      day: data.day.present ? data.day.value : this.day,
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      offsetMin: data.offsetMin.present ? data.offsetMin.value : this.offsetMin,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      recoveryPct: data.recoveryPct.present
          ? data.recoveryPct.value
          : this.recoveryPct,
      restingHr: data.restingHr.present ? data.restingHr.value : this.restingHr,
      hrvMs: data.hrvMs.present ? data.hrvMs.value : this.hrvMs,
      skinTempC: data.skinTempC.present ? data.skinTempC.value : this.skinTempC,
      spo2Pct: data.spo2Pct.present ? data.spo2Pct.value : this.spo2Pct,
      dayStrain: data.dayStrain.present ? data.dayStrain.value : this.dayStrain,
      energyKcal: data.energyKcal.present
          ? data.energyKcal.value
          : this.energyKcal,
      maxHr: data.maxHr.present ? data.maxHr.value : this.maxHr,
      avgHr: data.avgHr.present ? data.avgHr.value : this.avgHr,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CycleRow(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('day: $day, ')
          ..write('startUtc: $startUtc, ')
          ..write('offsetMin: $offsetMin, ')
          ..write('endUtc: $endUtc, ')
          ..write('recoveryPct: $recoveryPct, ')
          ..write('restingHr: $restingHr, ')
          ..write('hrvMs: $hrvMs, ')
          ..write('skinTempC: $skinTempC, ')
          ..write('spo2Pct: $spo2Pct, ')
          ..write('dayStrain: $dayStrain, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('maxHr: $maxHr, ')
          ..write('avgHr: $avgHr')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    source,
    day,
    startUtc,
    offsetMin,
    endUtc,
    recoveryPct,
    restingHr,
    hrvMs,
    skinTempC,
    spo2Pct,
    dayStrain,
    energyKcal,
    maxHr,
    avgHr,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CycleRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.day == this.day &&
          other.startUtc == this.startUtc &&
          other.offsetMin == this.offsetMin &&
          other.endUtc == this.endUtc &&
          other.recoveryPct == this.recoveryPct &&
          other.restingHr == this.restingHr &&
          other.hrvMs == this.hrvMs &&
          other.skinTempC == this.skinTempC &&
          other.spo2Pct == this.spo2Pct &&
          other.dayStrain == this.dayStrain &&
          other.energyKcal == this.energyKcal &&
          other.maxHr == this.maxHr &&
          other.avgHr == this.avgHr);
}

class DailyCyclesCompanion extends UpdateCompanion<CycleRow> {
  final Value<int> id;
  final Value<String> source;
  final Value<String> day;
  final Value<int> startUtc;
  final Value<int> offsetMin;
  final Value<int?> endUtc;
  final Value<double?> recoveryPct;
  final Value<double?> restingHr;
  final Value<double?> hrvMs;
  final Value<double?> skinTempC;
  final Value<double?> spo2Pct;
  final Value<double?> dayStrain;
  final Value<double?> energyKcal;
  final Value<double?> maxHr;
  final Value<double?> avgHr;
  const DailyCyclesCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.day = const Value.absent(),
    this.startUtc = const Value.absent(),
    this.offsetMin = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.recoveryPct = const Value.absent(),
    this.restingHr = const Value.absent(),
    this.hrvMs = const Value.absent(),
    this.skinTempC = const Value.absent(),
    this.spo2Pct = const Value.absent(),
    this.dayStrain = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.maxHr = const Value.absent(),
    this.avgHr = const Value.absent(),
  });
  DailyCyclesCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required String day,
    required int startUtc,
    required int offsetMin,
    this.endUtc = const Value.absent(),
    this.recoveryPct = const Value.absent(),
    this.restingHr = const Value.absent(),
    this.hrvMs = const Value.absent(),
    this.skinTempC = const Value.absent(),
    this.spo2Pct = const Value.absent(),
    this.dayStrain = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.maxHr = const Value.absent(),
    this.avgHr = const Value.absent(),
  }) : source = Value(source),
       day = Value(day),
       startUtc = Value(startUtc),
       offsetMin = Value(offsetMin);
  static Insertable<CycleRow> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<String>? day,
    Expression<int>? startUtc,
    Expression<int>? offsetMin,
    Expression<int>? endUtc,
    Expression<double>? recoveryPct,
    Expression<double>? restingHr,
    Expression<double>? hrvMs,
    Expression<double>? skinTempC,
    Expression<double>? spo2Pct,
    Expression<double>? dayStrain,
    Expression<double>? energyKcal,
    Expression<double>? maxHr,
    Expression<double>? avgHr,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (day != null) 'day': day,
      if (startUtc != null) 'start_utc': startUtc,
      if (offsetMin != null) 'offset_min': offsetMin,
      if (endUtc != null) 'end_utc': endUtc,
      if (recoveryPct != null) 'recovery_pct': recoveryPct,
      if (restingHr != null) 'resting_hr': restingHr,
      if (hrvMs != null) 'hrv_ms': hrvMs,
      if (skinTempC != null) 'skin_temp_c': skinTempC,
      if (spo2Pct != null) 'spo2_pct': spo2Pct,
      if (dayStrain != null) 'day_strain': dayStrain,
      if (energyKcal != null) 'energy_kcal': energyKcal,
      if (maxHr != null) 'max_hr': maxHr,
      if (avgHr != null) 'avg_hr': avgHr,
    });
  }

  DailyCyclesCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<String>? day,
    Value<int>? startUtc,
    Value<int>? offsetMin,
    Value<int?>? endUtc,
    Value<double?>? recoveryPct,
    Value<double?>? restingHr,
    Value<double?>? hrvMs,
    Value<double?>? skinTempC,
    Value<double?>? spo2Pct,
    Value<double?>? dayStrain,
    Value<double?>? energyKcal,
    Value<double?>? maxHr,
    Value<double?>? avgHr,
  }) {
    return DailyCyclesCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      day: day ?? this.day,
      startUtc: startUtc ?? this.startUtc,
      offsetMin: offsetMin ?? this.offsetMin,
      endUtc: endUtc ?? this.endUtc,
      recoveryPct: recoveryPct ?? this.recoveryPct,
      restingHr: restingHr ?? this.restingHr,
      hrvMs: hrvMs ?? this.hrvMs,
      skinTempC: skinTempC ?? this.skinTempC,
      spo2Pct: spo2Pct ?? this.spo2Pct,
      dayStrain: dayStrain ?? this.dayStrain,
      energyKcal: energyKcal ?? this.energyKcal,
      maxHr: maxHr ?? this.maxHr,
      avgHr: avgHr ?? this.avgHr,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (startUtc.present) {
      map['start_utc'] = Variable<int>(startUtc.value);
    }
    if (offsetMin.present) {
      map['offset_min'] = Variable<int>(offsetMin.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<int>(endUtc.value);
    }
    if (recoveryPct.present) {
      map['recovery_pct'] = Variable<double>(recoveryPct.value);
    }
    if (restingHr.present) {
      map['resting_hr'] = Variable<double>(restingHr.value);
    }
    if (hrvMs.present) {
      map['hrv_ms'] = Variable<double>(hrvMs.value);
    }
    if (skinTempC.present) {
      map['skin_temp_c'] = Variable<double>(skinTempC.value);
    }
    if (spo2Pct.present) {
      map['spo2_pct'] = Variable<double>(spo2Pct.value);
    }
    if (dayStrain.present) {
      map['day_strain'] = Variable<double>(dayStrain.value);
    }
    if (energyKcal.present) {
      map['energy_kcal'] = Variable<double>(energyKcal.value);
    }
    if (maxHr.present) {
      map['max_hr'] = Variable<double>(maxHr.value);
    }
    if (avgHr.present) {
      map['avg_hr'] = Variable<double>(avgHr.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyCyclesCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('day: $day, ')
          ..write('startUtc: $startUtc, ')
          ..write('offsetMin: $offsetMin, ')
          ..write('endUtc: $endUtc, ')
          ..write('recoveryPct: $recoveryPct, ')
          ..write('restingHr: $restingHr, ')
          ..write('hrvMs: $hrvMs, ')
          ..write('skinTempC: $skinTempC, ')
          ..write('spo2Pct: $spo2Pct, ')
          ..write('dayStrain: $dayStrain, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('maxHr: $maxHr, ')
          ..write('avgHr: $avgHr')
          ..write(')'))
        .toString();
  }
}

class $SleepsTable extends Sleeps with TableInfo<$SleepsTable, SleepRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _onsetUtcMeta = const VerificationMeta(
    'onsetUtc',
  );
  @override
  late final GeneratedColumn<int> onsetUtc = GeneratedColumn<int>(
    'onset_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wakeUtcMeta = const VerificationMeta(
    'wakeUtc',
  );
  @override
  late final GeneratedColumn<int> wakeUtc = GeneratedColumn<int>(
    'wake_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offsetMinMeta = const VerificationMeta(
    'offsetMin',
  );
  @override
  late final GeneratedColumn<int> offsetMin = GeneratedColumn<int>(
    'offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isNapMeta = const VerificationMeta('isNap');
  @override
  late final GeneratedColumn<bool> isNap = GeneratedColumn<bool>(
    'is_nap',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_nap" IN (0, 1))',
    ),
  );
  static const VerificationMeta _performancePctMeta = const VerificationMeta(
    'performancePct',
  );
  @override
  late final GeneratedColumn<double> performancePct = GeneratedColumn<double>(
    'performance_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _respiratoryRateMeta = const VerificationMeta(
    'respiratoryRate',
  );
  @override
  late final GeneratedColumn<double> respiratoryRate = GeneratedColumn<double>(
    'respiratory_rate',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _asleepMinMeta = const VerificationMeta(
    'asleepMin',
  );
  @override
  late final GeneratedColumn<double> asleepMin = GeneratedColumn<double>(
    'asleep_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inBedMinMeta = const VerificationMeta(
    'inBedMin',
  );
  @override
  late final GeneratedColumn<double> inBedMin = GeneratedColumn<double>(
    'in_bed_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lightMinMeta = const VerificationMeta(
    'lightMin',
  );
  @override
  late final GeneratedColumn<double> lightMin = GeneratedColumn<double>(
    'light_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deepMinMeta = const VerificationMeta(
    'deepMin',
  );
  @override
  late final GeneratedColumn<double> deepMin = GeneratedColumn<double>(
    'deep_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remMinMeta = const VerificationMeta('remMin');
  @override
  late final GeneratedColumn<double> remMin = GeneratedColumn<double>(
    'rem_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _awakeMinMeta = const VerificationMeta(
    'awakeMin',
  );
  @override
  late final GeneratedColumn<double> awakeMin = GeneratedColumn<double>(
    'awake_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _needMinMeta = const VerificationMeta(
    'needMin',
  );
  @override
  late final GeneratedColumn<double> needMin = GeneratedColumn<double>(
    'need_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _debtMinMeta = const VerificationMeta(
    'debtMin',
  );
  @override
  late final GeneratedColumn<double> debtMin = GeneratedColumn<double>(
    'debt_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _efficiencyPctMeta = const VerificationMeta(
    'efficiencyPct',
  );
  @override
  late final GeneratedColumn<double> efficiencyPct = GeneratedColumn<double>(
    'efficiency_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _consistencyPctMeta = const VerificationMeta(
    'consistencyPct',
  );
  @override
  late final GeneratedColumn<double> consistencyPct = GeneratedColumn<double>(
    'consistency_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    onsetUtc,
    wakeUtc,
    offsetMin,
    isNap,
    performancePct,
    respiratoryRate,
    asleepMin,
    inBedMin,
    lightMin,
    deepMin,
    remMin,
    awakeMin,
    needMin,
    debtMin,
    efficiencyPct,
    consistencyPct,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleeps';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('onset_utc')) {
      context.handle(
        _onsetUtcMeta,
        onsetUtc.isAcceptableOrUnknown(data['onset_utc']!, _onsetUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_onsetUtcMeta);
    }
    if (data.containsKey('wake_utc')) {
      context.handle(
        _wakeUtcMeta,
        wakeUtc.isAcceptableOrUnknown(data['wake_utc']!, _wakeUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_wakeUtcMeta);
    }
    if (data.containsKey('offset_min')) {
      context.handle(
        _offsetMinMeta,
        offsetMin.isAcceptableOrUnknown(data['offset_min']!, _offsetMinMeta),
      );
    } else if (isInserting) {
      context.missing(_offsetMinMeta);
    }
    if (data.containsKey('is_nap')) {
      context.handle(
        _isNapMeta,
        isNap.isAcceptableOrUnknown(data['is_nap']!, _isNapMeta),
      );
    } else if (isInserting) {
      context.missing(_isNapMeta);
    }
    if (data.containsKey('performance_pct')) {
      context.handle(
        _performancePctMeta,
        performancePct.isAcceptableOrUnknown(
          data['performance_pct']!,
          _performancePctMeta,
        ),
      );
    }
    if (data.containsKey('respiratory_rate')) {
      context.handle(
        _respiratoryRateMeta,
        respiratoryRate.isAcceptableOrUnknown(
          data['respiratory_rate']!,
          _respiratoryRateMeta,
        ),
      );
    }
    if (data.containsKey('asleep_min')) {
      context.handle(
        _asleepMinMeta,
        asleepMin.isAcceptableOrUnknown(data['asleep_min']!, _asleepMinMeta),
      );
    }
    if (data.containsKey('in_bed_min')) {
      context.handle(
        _inBedMinMeta,
        inBedMin.isAcceptableOrUnknown(data['in_bed_min']!, _inBedMinMeta),
      );
    }
    if (data.containsKey('light_min')) {
      context.handle(
        _lightMinMeta,
        lightMin.isAcceptableOrUnknown(data['light_min']!, _lightMinMeta),
      );
    }
    if (data.containsKey('deep_min')) {
      context.handle(
        _deepMinMeta,
        deepMin.isAcceptableOrUnknown(data['deep_min']!, _deepMinMeta),
      );
    }
    if (data.containsKey('rem_min')) {
      context.handle(
        _remMinMeta,
        remMin.isAcceptableOrUnknown(data['rem_min']!, _remMinMeta),
      );
    }
    if (data.containsKey('awake_min')) {
      context.handle(
        _awakeMinMeta,
        awakeMin.isAcceptableOrUnknown(data['awake_min']!, _awakeMinMeta),
      );
    }
    if (data.containsKey('need_min')) {
      context.handle(
        _needMinMeta,
        needMin.isAcceptableOrUnknown(data['need_min']!, _needMinMeta),
      );
    }
    if (data.containsKey('debt_min')) {
      context.handle(
        _debtMinMeta,
        debtMin.isAcceptableOrUnknown(data['debt_min']!, _debtMinMeta),
      );
    }
    if (data.containsKey('efficiency_pct')) {
      context.handle(
        _efficiencyPctMeta,
        efficiencyPct.isAcceptableOrUnknown(
          data['efficiency_pct']!,
          _efficiencyPctMeta,
        ),
      );
    }
    if (data.containsKey('consistency_pct')) {
      context.handle(
        _consistencyPctMeta,
        consistencyPct.isAcceptableOrUnknown(
          data['consistency_pct']!,
          _consistencyPctMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {source, onsetUtc},
  ];
  @override
  SleepRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      onsetUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}onset_utc'],
      )!,
      wakeUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wake_utc'],
      )!,
      offsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_min'],
      )!,
      isNap: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_nap'],
      )!,
      performancePct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}performance_pct'],
      ),
      respiratoryRate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}respiratory_rate'],
      ),
      asleepMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}asleep_min'],
      ),
      inBedMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}in_bed_min'],
      ),
      lightMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}light_min'],
      ),
      deepMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}deep_min'],
      ),
      remMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rem_min'],
      ),
      awakeMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}awake_min'],
      ),
      needMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}need_min'],
      ),
      debtMin: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}debt_min'],
      ),
      efficiencyPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}efficiency_pct'],
      ),
      consistencyPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}consistency_pct'],
      ),
    );
  }

  @override
  $SleepsTable createAlias(String alias) {
    return $SleepsTable(attachedDatabase, alias);
  }
}

class SleepRow extends DataClass implements Insertable<SleepRow> {
  final int id;
  final String source;
  final int onsetUtc;
  final int wakeUtc;
  final int offsetMin;
  final bool isNap;
  final double? performancePct;
  final double? respiratoryRate;
  final double? asleepMin;
  final double? inBedMin;
  final double? lightMin;
  final double? deepMin;
  final double? remMin;
  final double? awakeMin;
  final double? needMin;
  final double? debtMin;
  final double? efficiencyPct;
  final double? consistencyPct;
  const SleepRow({
    required this.id,
    required this.source,
    required this.onsetUtc,
    required this.wakeUtc,
    required this.offsetMin,
    required this.isNap,
    this.performancePct,
    this.respiratoryRate,
    this.asleepMin,
    this.inBedMin,
    this.lightMin,
    this.deepMin,
    this.remMin,
    this.awakeMin,
    this.needMin,
    this.debtMin,
    this.efficiencyPct,
    this.consistencyPct,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source'] = Variable<String>(source);
    map['onset_utc'] = Variable<int>(onsetUtc);
    map['wake_utc'] = Variable<int>(wakeUtc);
    map['offset_min'] = Variable<int>(offsetMin);
    map['is_nap'] = Variable<bool>(isNap);
    if (!nullToAbsent || performancePct != null) {
      map['performance_pct'] = Variable<double>(performancePct);
    }
    if (!nullToAbsent || respiratoryRate != null) {
      map['respiratory_rate'] = Variable<double>(respiratoryRate);
    }
    if (!nullToAbsent || asleepMin != null) {
      map['asleep_min'] = Variable<double>(asleepMin);
    }
    if (!nullToAbsent || inBedMin != null) {
      map['in_bed_min'] = Variable<double>(inBedMin);
    }
    if (!nullToAbsent || lightMin != null) {
      map['light_min'] = Variable<double>(lightMin);
    }
    if (!nullToAbsent || deepMin != null) {
      map['deep_min'] = Variable<double>(deepMin);
    }
    if (!nullToAbsent || remMin != null) {
      map['rem_min'] = Variable<double>(remMin);
    }
    if (!nullToAbsent || awakeMin != null) {
      map['awake_min'] = Variable<double>(awakeMin);
    }
    if (!nullToAbsent || needMin != null) {
      map['need_min'] = Variable<double>(needMin);
    }
    if (!nullToAbsent || debtMin != null) {
      map['debt_min'] = Variable<double>(debtMin);
    }
    if (!nullToAbsent || efficiencyPct != null) {
      map['efficiency_pct'] = Variable<double>(efficiencyPct);
    }
    if (!nullToAbsent || consistencyPct != null) {
      map['consistency_pct'] = Variable<double>(consistencyPct);
    }
    return map;
  }

  SleepsCompanion toCompanion(bool nullToAbsent) {
    return SleepsCompanion(
      id: Value(id),
      source: Value(source),
      onsetUtc: Value(onsetUtc),
      wakeUtc: Value(wakeUtc),
      offsetMin: Value(offsetMin),
      isNap: Value(isNap),
      performancePct: performancePct == null && nullToAbsent
          ? const Value.absent()
          : Value(performancePct),
      respiratoryRate: respiratoryRate == null && nullToAbsent
          ? const Value.absent()
          : Value(respiratoryRate),
      asleepMin: asleepMin == null && nullToAbsent
          ? const Value.absent()
          : Value(asleepMin),
      inBedMin: inBedMin == null && nullToAbsent
          ? const Value.absent()
          : Value(inBedMin),
      lightMin: lightMin == null && nullToAbsent
          ? const Value.absent()
          : Value(lightMin),
      deepMin: deepMin == null && nullToAbsent
          ? const Value.absent()
          : Value(deepMin),
      remMin: remMin == null && nullToAbsent
          ? const Value.absent()
          : Value(remMin),
      awakeMin: awakeMin == null && nullToAbsent
          ? const Value.absent()
          : Value(awakeMin),
      needMin: needMin == null && nullToAbsent
          ? const Value.absent()
          : Value(needMin),
      debtMin: debtMin == null && nullToAbsent
          ? const Value.absent()
          : Value(debtMin),
      efficiencyPct: efficiencyPct == null && nullToAbsent
          ? const Value.absent()
          : Value(efficiencyPct),
      consistencyPct: consistencyPct == null && nullToAbsent
          ? const Value.absent()
          : Value(consistencyPct),
    );
  }

  factory SleepRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepRow(
      id: serializer.fromJson<int>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      onsetUtc: serializer.fromJson<int>(json['onsetUtc']),
      wakeUtc: serializer.fromJson<int>(json['wakeUtc']),
      offsetMin: serializer.fromJson<int>(json['offsetMin']),
      isNap: serializer.fromJson<bool>(json['isNap']),
      performancePct: serializer.fromJson<double?>(json['performancePct']),
      respiratoryRate: serializer.fromJson<double?>(json['respiratoryRate']),
      asleepMin: serializer.fromJson<double?>(json['asleepMin']),
      inBedMin: serializer.fromJson<double?>(json['inBedMin']),
      lightMin: serializer.fromJson<double?>(json['lightMin']),
      deepMin: serializer.fromJson<double?>(json['deepMin']),
      remMin: serializer.fromJson<double?>(json['remMin']),
      awakeMin: serializer.fromJson<double?>(json['awakeMin']),
      needMin: serializer.fromJson<double?>(json['needMin']),
      debtMin: serializer.fromJson<double?>(json['debtMin']),
      efficiencyPct: serializer.fromJson<double?>(json['efficiencyPct']),
      consistencyPct: serializer.fromJson<double?>(json['consistencyPct']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(source),
      'onsetUtc': serializer.toJson<int>(onsetUtc),
      'wakeUtc': serializer.toJson<int>(wakeUtc),
      'offsetMin': serializer.toJson<int>(offsetMin),
      'isNap': serializer.toJson<bool>(isNap),
      'performancePct': serializer.toJson<double?>(performancePct),
      'respiratoryRate': serializer.toJson<double?>(respiratoryRate),
      'asleepMin': serializer.toJson<double?>(asleepMin),
      'inBedMin': serializer.toJson<double?>(inBedMin),
      'lightMin': serializer.toJson<double?>(lightMin),
      'deepMin': serializer.toJson<double?>(deepMin),
      'remMin': serializer.toJson<double?>(remMin),
      'awakeMin': serializer.toJson<double?>(awakeMin),
      'needMin': serializer.toJson<double?>(needMin),
      'debtMin': serializer.toJson<double?>(debtMin),
      'efficiencyPct': serializer.toJson<double?>(efficiencyPct),
      'consistencyPct': serializer.toJson<double?>(consistencyPct),
    };
  }

  SleepRow copyWith({
    int? id,
    String? source,
    int? onsetUtc,
    int? wakeUtc,
    int? offsetMin,
    bool? isNap,
    Value<double?> performancePct = const Value.absent(),
    Value<double?> respiratoryRate = const Value.absent(),
    Value<double?> asleepMin = const Value.absent(),
    Value<double?> inBedMin = const Value.absent(),
    Value<double?> lightMin = const Value.absent(),
    Value<double?> deepMin = const Value.absent(),
    Value<double?> remMin = const Value.absent(),
    Value<double?> awakeMin = const Value.absent(),
    Value<double?> needMin = const Value.absent(),
    Value<double?> debtMin = const Value.absent(),
    Value<double?> efficiencyPct = const Value.absent(),
    Value<double?> consistencyPct = const Value.absent(),
  }) => SleepRow(
    id: id ?? this.id,
    source: source ?? this.source,
    onsetUtc: onsetUtc ?? this.onsetUtc,
    wakeUtc: wakeUtc ?? this.wakeUtc,
    offsetMin: offsetMin ?? this.offsetMin,
    isNap: isNap ?? this.isNap,
    performancePct: performancePct.present
        ? performancePct.value
        : this.performancePct,
    respiratoryRate: respiratoryRate.present
        ? respiratoryRate.value
        : this.respiratoryRate,
    asleepMin: asleepMin.present ? asleepMin.value : this.asleepMin,
    inBedMin: inBedMin.present ? inBedMin.value : this.inBedMin,
    lightMin: lightMin.present ? lightMin.value : this.lightMin,
    deepMin: deepMin.present ? deepMin.value : this.deepMin,
    remMin: remMin.present ? remMin.value : this.remMin,
    awakeMin: awakeMin.present ? awakeMin.value : this.awakeMin,
    needMin: needMin.present ? needMin.value : this.needMin,
    debtMin: debtMin.present ? debtMin.value : this.debtMin,
    efficiencyPct: efficiencyPct.present
        ? efficiencyPct.value
        : this.efficiencyPct,
    consistencyPct: consistencyPct.present
        ? consistencyPct.value
        : this.consistencyPct,
  );
  SleepRow copyWithCompanion(SleepsCompanion data) {
    return SleepRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      onsetUtc: data.onsetUtc.present ? data.onsetUtc.value : this.onsetUtc,
      wakeUtc: data.wakeUtc.present ? data.wakeUtc.value : this.wakeUtc,
      offsetMin: data.offsetMin.present ? data.offsetMin.value : this.offsetMin,
      isNap: data.isNap.present ? data.isNap.value : this.isNap,
      performancePct: data.performancePct.present
          ? data.performancePct.value
          : this.performancePct,
      respiratoryRate: data.respiratoryRate.present
          ? data.respiratoryRate.value
          : this.respiratoryRate,
      asleepMin: data.asleepMin.present ? data.asleepMin.value : this.asleepMin,
      inBedMin: data.inBedMin.present ? data.inBedMin.value : this.inBedMin,
      lightMin: data.lightMin.present ? data.lightMin.value : this.lightMin,
      deepMin: data.deepMin.present ? data.deepMin.value : this.deepMin,
      remMin: data.remMin.present ? data.remMin.value : this.remMin,
      awakeMin: data.awakeMin.present ? data.awakeMin.value : this.awakeMin,
      needMin: data.needMin.present ? data.needMin.value : this.needMin,
      debtMin: data.debtMin.present ? data.debtMin.value : this.debtMin,
      efficiencyPct: data.efficiencyPct.present
          ? data.efficiencyPct.value
          : this.efficiencyPct,
      consistencyPct: data.consistencyPct.present
          ? data.consistencyPct.value
          : this.consistencyPct,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepRow(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('onsetUtc: $onsetUtc, ')
          ..write('wakeUtc: $wakeUtc, ')
          ..write('offsetMin: $offsetMin, ')
          ..write('isNap: $isNap, ')
          ..write('performancePct: $performancePct, ')
          ..write('respiratoryRate: $respiratoryRate, ')
          ..write('asleepMin: $asleepMin, ')
          ..write('inBedMin: $inBedMin, ')
          ..write('lightMin: $lightMin, ')
          ..write('deepMin: $deepMin, ')
          ..write('remMin: $remMin, ')
          ..write('awakeMin: $awakeMin, ')
          ..write('needMin: $needMin, ')
          ..write('debtMin: $debtMin, ')
          ..write('efficiencyPct: $efficiencyPct, ')
          ..write('consistencyPct: $consistencyPct')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    source,
    onsetUtc,
    wakeUtc,
    offsetMin,
    isNap,
    performancePct,
    respiratoryRate,
    asleepMin,
    inBedMin,
    lightMin,
    deepMin,
    remMin,
    awakeMin,
    needMin,
    debtMin,
    efficiencyPct,
    consistencyPct,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.onsetUtc == this.onsetUtc &&
          other.wakeUtc == this.wakeUtc &&
          other.offsetMin == this.offsetMin &&
          other.isNap == this.isNap &&
          other.performancePct == this.performancePct &&
          other.respiratoryRate == this.respiratoryRate &&
          other.asleepMin == this.asleepMin &&
          other.inBedMin == this.inBedMin &&
          other.lightMin == this.lightMin &&
          other.deepMin == this.deepMin &&
          other.remMin == this.remMin &&
          other.awakeMin == this.awakeMin &&
          other.needMin == this.needMin &&
          other.debtMin == this.debtMin &&
          other.efficiencyPct == this.efficiencyPct &&
          other.consistencyPct == this.consistencyPct);
}

class SleepsCompanion extends UpdateCompanion<SleepRow> {
  final Value<int> id;
  final Value<String> source;
  final Value<int> onsetUtc;
  final Value<int> wakeUtc;
  final Value<int> offsetMin;
  final Value<bool> isNap;
  final Value<double?> performancePct;
  final Value<double?> respiratoryRate;
  final Value<double?> asleepMin;
  final Value<double?> inBedMin;
  final Value<double?> lightMin;
  final Value<double?> deepMin;
  final Value<double?> remMin;
  final Value<double?> awakeMin;
  final Value<double?> needMin;
  final Value<double?> debtMin;
  final Value<double?> efficiencyPct;
  final Value<double?> consistencyPct;
  const SleepsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.onsetUtc = const Value.absent(),
    this.wakeUtc = const Value.absent(),
    this.offsetMin = const Value.absent(),
    this.isNap = const Value.absent(),
    this.performancePct = const Value.absent(),
    this.respiratoryRate = const Value.absent(),
    this.asleepMin = const Value.absent(),
    this.inBedMin = const Value.absent(),
    this.lightMin = const Value.absent(),
    this.deepMin = const Value.absent(),
    this.remMin = const Value.absent(),
    this.awakeMin = const Value.absent(),
    this.needMin = const Value.absent(),
    this.debtMin = const Value.absent(),
    this.efficiencyPct = const Value.absent(),
    this.consistencyPct = const Value.absent(),
  });
  SleepsCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required int onsetUtc,
    required int wakeUtc,
    required int offsetMin,
    required bool isNap,
    this.performancePct = const Value.absent(),
    this.respiratoryRate = const Value.absent(),
    this.asleepMin = const Value.absent(),
    this.inBedMin = const Value.absent(),
    this.lightMin = const Value.absent(),
    this.deepMin = const Value.absent(),
    this.remMin = const Value.absent(),
    this.awakeMin = const Value.absent(),
    this.needMin = const Value.absent(),
    this.debtMin = const Value.absent(),
    this.efficiencyPct = const Value.absent(),
    this.consistencyPct = const Value.absent(),
  }) : source = Value(source),
       onsetUtc = Value(onsetUtc),
       wakeUtc = Value(wakeUtc),
       offsetMin = Value(offsetMin),
       isNap = Value(isNap);
  static Insertable<SleepRow> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<int>? onsetUtc,
    Expression<int>? wakeUtc,
    Expression<int>? offsetMin,
    Expression<bool>? isNap,
    Expression<double>? performancePct,
    Expression<double>? respiratoryRate,
    Expression<double>? asleepMin,
    Expression<double>? inBedMin,
    Expression<double>? lightMin,
    Expression<double>? deepMin,
    Expression<double>? remMin,
    Expression<double>? awakeMin,
    Expression<double>? needMin,
    Expression<double>? debtMin,
    Expression<double>? efficiencyPct,
    Expression<double>? consistencyPct,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (onsetUtc != null) 'onset_utc': onsetUtc,
      if (wakeUtc != null) 'wake_utc': wakeUtc,
      if (offsetMin != null) 'offset_min': offsetMin,
      if (isNap != null) 'is_nap': isNap,
      if (performancePct != null) 'performance_pct': performancePct,
      if (respiratoryRate != null) 'respiratory_rate': respiratoryRate,
      if (asleepMin != null) 'asleep_min': asleepMin,
      if (inBedMin != null) 'in_bed_min': inBedMin,
      if (lightMin != null) 'light_min': lightMin,
      if (deepMin != null) 'deep_min': deepMin,
      if (remMin != null) 'rem_min': remMin,
      if (awakeMin != null) 'awake_min': awakeMin,
      if (needMin != null) 'need_min': needMin,
      if (debtMin != null) 'debt_min': debtMin,
      if (efficiencyPct != null) 'efficiency_pct': efficiencyPct,
      if (consistencyPct != null) 'consistency_pct': consistencyPct,
    });
  }

  SleepsCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<int>? onsetUtc,
    Value<int>? wakeUtc,
    Value<int>? offsetMin,
    Value<bool>? isNap,
    Value<double?>? performancePct,
    Value<double?>? respiratoryRate,
    Value<double?>? asleepMin,
    Value<double?>? inBedMin,
    Value<double?>? lightMin,
    Value<double?>? deepMin,
    Value<double?>? remMin,
    Value<double?>? awakeMin,
    Value<double?>? needMin,
    Value<double?>? debtMin,
    Value<double?>? efficiencyPct,
    Value<double?>? consistencyPct,
  }) {
    return SleepsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      onsetUtc: onsetUtc ?? this.onsetUtc,
      wakeUtc: wakeUtc ?? this.wakeUtc,
      offsetMin: offsetMin ?? this.offsetMin,
      isNap: isNap ?? this.isNap,
      performancePct: performancePct ?? this.performancePct,
      respiratoryRate: respiratoryRate ?? this.respiratoryRate,
      asleepMin: asleepMin ?? this.asleepMin,
      inBedMin: inBedMin ?? this.inBedMin,
      lightMin: lightMin ?? this.lightMin,
      deepMin: deepMin ?? this.deepMin,
      remMin: remMin ?? this.remMin,
      awakeMin: awakeMin ?? this.awakeMin,
      needMin: needMin ?? this.needMin,
      debtMin: debtMin ?? this.debtMin,
      efficiencyPct: efficiencyPct ?? this.efficiencyPct,
      consistencyPct: consistencyPct ?? this.consistencyPct,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (onsetUtc.present) {
      map['onset_utc'] = Variable<int>(onsetUtc.value);
    }
    if (wakeUtc.present) {
      map['wake_utc'] = Variable<int>(wakeUtc.value);
    }
    if (offsetMin.present) {
      map['offset_min'] = Variable<int>(offsetMin.value);
    }
    if (isNap.present) {
      map['is_nap'] = Variable<bool>(isNap.value);
    }
    if (performancePct.present) {
      map['performance_pct'] = Variable<double>(performancePct.value);
    }
    if (respiratoryRate.present) {
      map['respiratory_rate'] = Variable<double>(respiratoryRate.value);
    }
    if (asleepMin.present) {
      map['asleep_min'] = Variable<double>(asleepMin.value);
    }
    if (inBedMin.present) {
      map['in_bed_min'] = Variable<double>(inBedMin.value);
    }
    if (lightMin.present) {
      map['light_min'] = Variable<double>(lightMin.value);
    }
    if (deepMin.present) {
      map['deep_min'] = Variable<double>(deepMin.value);
    }
    if (remMin.present) {
      map['rem_min'] = Variable<double>(remMin.value);
    }
    if (awakeMin.present) {
      map['awake_min'] = Variable<double>(awakeMin.value);
    }
    if (needMin.present) {
      map['need_min'] = Variable<double>(needMin.value);
    }
    if (debtMin.present) {
      map['debt_min'] = Variable<double>(debtMin.value);
    }
    if (efficiencyPct.present) {
      map['efficiency_pct'] = Variable<double>(efficiencyPct.value);
    }
    if (consistencyPct.present) {
      map['consistency_pct'] = Variable<double>(consistencyPct.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepsCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('onsetUtc: $onsetUtc, ')
          ..write('wakeUtc: $wakeUtc, ')
          ..write('offsetMin: $offsetMin, ')
          ..write('isNap: $isNap, ')
          ..write('performancePct: $performancePct, ')
          ..write('respiratoryRate: $respiratoryRate, ')
          ..write('asleepMin: $asleepMin, ')
          ..write('inBedMin: $inBedMin, ')
          ..write('lightMin: $lightMin, ')
          ..write('deepMin: $deepMin, ')
          ..write('remMin: $remMin, ')
          ..write('awakeMin: $awakeMin, ')
          ..write('needMin: $needMin, ')
          ..write('debtMin: $debtMin, ')
          ..write('efficiencyPct: $efficiencyPct, ')
          ..write('consistencyPct: $consistencyPct')
          ..write(')'))
        .toString();
  }
}

class $WorkoutsTable extends Workouts
    with TableInfo<$WorkoutsTable, WorkoutRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkoutsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<int> startUtc = GeneratedColumn<int>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<int> endUtc = GeneratedColumn<int>(
    'end_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offsetMinMeta = const VerificationMeta(
    'offsetMin',
  );
  @override
  late final GeneratedColumn<int> offsetMin = GeneratedColumn<int>(
    'offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activityNameMeta = const VerificationMeta(
    'activityName',
  );
  @override
  late final GeneratedColumn<String> activityName = GeneratedColumn<String>(
    'activity_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _strainMeta = const VerificationMeta('strain');
  @override
  late final GeneratedColumn<double> strain = GeneratedColumn<double>(
    'strain',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _energyKcalMeta = const VerificationMeta(
    'energyKcal',
  );
  @override
  late final GeneratedColumn<double> energyKcal = GeneratedColumn<double>(
    'energy_kcal',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxHrMeta = const VerificationMeta('maxHr');
  @override
  late final GeneratedColumn<double> maxHr = GeneratedColumn<double>(
    'max_hr',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _avgHrMeta = const VerificationMeta('avgHr');
  @override
  late final GeneratedColumn<double> avgHr = GeneratedColumn<double>(
    'avg_hr',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hrZonePctMeta = const VerificationMeta(
    'hrZonePct',
  );
  @override
  late final GeneratedColumn<String> hrZonePct = GeneratedColumn<String>(
    'hr_zone_pct',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _gpsEnabledMeta = const VerificationMeta(
    'gpsEnabled',
  );
  @override
  late final GeneratedColumn<bool> gpsEnabled = GeneratedColumn<bool>(
    'gps_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("gps_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    startUtc,
    endUtc,
    offsetMin,
    activityName,
    strain,
    energyKcal,
    maxHr,
    avgHr,
    hrZonePct,
    gpsEnabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_startUtcMeta);
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_endUtcMeta);
    }
    if (data.containsKey('offset_min')) {
      context.handle(
        _offsetMinMeta,
        offsetMin.isAcceptableOrUnknown(data['offset_min']!, _offsetMinMeta),
      );
    } else if (isInserting) {
      context.missing(_offsetMinMeta);
    }
    if (data.containsKey('activity_name')) {
      context.handle(
        _activityNameMeta,
        activityName.isAcceptableOrUnknown(
          data['activity_name']!,
          _activityNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_activityNameMeta);
    }
    if (data.containsKey('strain')) {
      context.handle(
        _strainMeta,
        strain.isAcceptableOrUnknown(data['strain']!, _strainMeta),
      );
    }
    if (data.containsKey('energy_kcal')) {
      context.handle(
        _energyKcalMeta,
        energyKcal.isAcceptableOrUnknown(data['energy_kcal']!, _energyKcalMeta),
      );
    }
    if (data.containsKey('max_hr')) {
      context.handle(
        _maxHrMeta,
        maxHr.isAcceptableOrUnknown(data['max_hr']!, _maxHrMeta),
      );
    }
    if (data.containsKey('avg_hr')) {
      context.handle(
        _avgHrMeta,
        avgHr.isAcceptableOrUnknown(data['avg_hr']!, _avgHrMeta),
      );
    }
    if (data.containsKey('hr_zone_pct')) {
      context.handle(
        _hrZonePctMeta,
        hrZonePct.isAcceptableOrUnknown(data['hr_zone_pct']!, _hrZonePctMeta),
      );
    }
    if (data.containsKey('gps_enabled')) {
      context.handle(
        _gpsEnabledMeta,
        gpsEnabled.isAcceptableOrUnknown(data['gps_enabled']!, _gpsEnabledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {source, startUtc},
  ];
  @override
  WorkoutRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_utc'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_utc'],
      )!,
      offsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_min'],
      )!,
      activityName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_name'],
      )!,
      strain: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}strain'],
      ),
      energyKcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}energy_kcal'],
      ),
      maxHr: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_hr'],
      ),
      avgHr: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}avg_hr'],
      ),
      hrZonePct: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hr_zone_pct'],
      )!,
      gpsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}gps_enabled'],
      )!,
    );
  }

  @override
  $WorkoutsTable createAlias(String alias) {
    return $WorkoutsTable(attachedDatabase, alias);
  }
}

class WorkoutRow extends DataClass implements Insertable<WorkoutRow> {
  final int id;
  final String source;
  final int startUtc;
  final int endUtc;
  final int offsetMin;
  final String activityName;
  final double? strain;
  final double? energyKcal;
  final double? maxHr;
  final double? avgHr;

  /// Percent of time in HR zones 1–5, comma separated.
  final String hrZonePct;
  final bool gpsEnabled;
  const WorkoutRow({
    required this.id,
    required this.source,
    required this.startUtc,
    required this.endUtc,
    required this.offsetMin,
    required this.activityName,
    this.strain,
    this.energyKcal,
    this.maxHr,
    this.avgHr,
    required this.hrZonePct,
    required this.gpsEnabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source'] = Variable<String>(source);
    map['start_utc'] = Variable<int>(startUtc);
    map['end_utc'] = Variable<int>(endUtc);
    map['offset_min'] = Variable<int>(offsetMin);
    map['activity_name'] = Variable<String>(activityName);
    if (!nullToAbsent || strain != null) {
      map['strain'] = Variable<double>(strain);
    }
    if (!nullToAbsent || energyKcal != null) {
      map['energy_kcal'] = Variable<double>(energyKcal);
    }
    if (!nullToAbsent || maxHr != null) {
      map['max_hr'] = Variable<double>(maxHr);
    }
    if (!nullToAbsent || avgHr != null) {
      map['avg_hr'] = Variable<double>(avgHr);
    }
    map['hr_zone_pct'] = Variable<String>(hrZonePct);
    map['gps_enabled'] = Variable<bool>(gpsEnabled);
    return map;
  }

  WorkoutsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutsCompanion(
      id: Value(id),
      source: Value(source),
      startUtc: Value(startUtc),
      endUtc: Value(endUtc),
      offsetMin: Value(offsetMin),
      activityName: Value(activityName),
      strain: strain == null && nullToAbsent
          ? const Value.absent()
          : Value(strain),
      energyKcal: energyKcal == null && nullToAbsent
          ? const Value.absent()
          : Value(energyKcal),
      maxHr: maxHr == null && nullToAbsent
          ? const Value.absent()
          : Value(maxHr),
      avgHr: avgHr == null && nullToAbsent
          ? const Value.absent()
          : Value(avgHr),
      hrZonePct: Value(hrZonePct),
      gpsEnabled: Value(gpsEnabled),
    );
  }

  factory WorkoutRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutRow(
      id: serializer.fromJson<int>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      startUtc: serializer.fromJson<int>(json['startUtc']),
      endUtc: serializer.fromJson<int>(json['endUtc']),
      offsetMin: serializer.fromJson<int>(json['offsetMin']),
      activityName: serializer.fromJson<String>(json['activityName']),
      strain: serializer.fromJson<double?>(json['strain']),
      energyKcal: serializer.fromJson<double?>(json['energyKcal']),
      maxHr: serializer.fromJson<double?>(json['maxHr']),
      avgHr: serializer.fromJson<double?>(json['avgHr']),
      hrZonePct: serializer.fromJson<String>(json['hrZonePct']),
      gpsEnabled: serializer.fromJson<bool>(json['gpsEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(source),
      'startUtc': serializer.toJson<int>(startUtc),
      'endUtc': serializer.toJson<int>(endUtc),
      'offsetMin': serializer.toJson<int>(offsetMin),
      'activityName': serializer.toJson<String>(activityName),
      'strain': serializer.toJson<double?>(strain),
      'energyKcal': serializer.toJson<double?>(energyKcal),
      'maxHr': serializer.toJson<double?>(maxHr),
      'avgHr': serializer.toJson<double?>(avgHr),
      'hrZonePct': serializer.toJson<String>(hrZonePct),
      'gpsEnabled': serializer.toJson<bool>(gpsEnabled),
    };
  }

  WorkoutRow copyWith({
    int? id,
    String? source,
    int? startUtc,
    int? endUtc,
    int? offsetMin,
    String? activityName,
    Value<double?> strain = const Value.absent(),
    Value<double?> energyKcal = const Value.absent(),
    Value<double?> maxHr = const Value.absent(),
    Value<double?> avgHr = const Value.absent(),
    String? hrZonePct,
    bool? gpsEnabled,
  }) => WorkoutRow(
    id: id ?? this.id,
    source: source ?? this.source,
    startUtc: startUtc ?? this.startUtc,
    endUtc: endUtc ?? this.endUtc,
    offsetMin: offsetMin ?? this.offsetMin,
    activityName: activityName ?? this.activityName,
    strain: strain.present ? strain.value : this.strain,
    energyKcal: energyKcal.present ? energyKcal.value : this.energyKcal,
    maxHr: maxHr.present ? maxHr.value : this.maxHr,
    avgHr: avgHr.present ? avgHr.value : this.avgHr,
    hrZonePct: hrZonePct ?? this.hrZonePct,
    gpsEnabled: gpsEnabled ?? this.gpsEnabled,
  );
  WorkoutRow copyWithCompanion(WorkoutsCompanion data) {
    return WorkoutRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      offsetMin: data.offsetMin.present ? data.offsetMin.value : this.offsetMin,
      activityName: data.activityName.present
          ? data.activityName.value
          : this.activityName,
      strain: data.strain.present ? data.strain.value : this.strain,
      energyKcal: data.energyKcal.present
          ? data.energyKcal.value
          : this.energyKcal,
      maxHr: data.maxHr.present ? data.maxHr.value : this.maxHr,
      avgHr: data.avgHr.present ? data.avgHr.value : this.avgHr,
      hrZonePct: data.hrZonePct.present ? data.hrZonePct.value : this.hrZonePct,
      gpsEnabled: data.gpsEnabled.present
          ? data.gpsEnabled.value
          : this.gpsEnabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutRow(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('offsetMin: $offsetMin, ')
          ..write('activityName: $activityName, ')
          ..write('strain: $strain, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('maxHr: $maxHr, ')
          ..write('avgHr: $avgHr, ')
          ..write('hrZonePct: $hrZonePct, ')
          ..write('gpsEnabled: $gpsEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    source,
    startUtc,
    endUtc,
    offsetMin,
    activityName,
    strain,
    energyKcal,
    maxHr,
    avgHr,
    hrZonePct,
    gpsEnabled,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.startUtc == this.startUtc &&
          other.endUtc == this.endUtc &&
          other.offsetMin == this.offsetMin &&
          other.activityName == this.activityName &&
          other.strain == this.strain &&
          other.energyKcal == this.energyKcal &&
          other.maxHr == this.maxHr &&
          other.avgHr == this.avgHr &&
          other.hrZonePct == this.hrZonePct &&
          other.gpsEnabled == this.gpsEnabled);
}

class WorkoutsCompanion extends UpdateCompanion<WorkoutRow> {
  final Value<int> id;
  final Value<String> source;
  final Value<int> startUtc;
  final Value<int> endUtc;
  final Value<int> offsetMin;
  final Value<String> activityName;
  final Value<double?> strain;
  final Value<double?> energyKcal;
  final Value<double?> maxHr;
  final Value<double?> avgHr;
  final Value<String> hrZonePct;
  final Value<bool> gpsEnabled;
  const WorkoutsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.startUtc = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.offsetMin = const Value.absent(),
    this.activityName = const Value.absent(),
    this.strain = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.maxHr = const Value.absent(),
    this.avgHr = const Value.absent(),
    this.hrZonePct = const Value.absent(),
    this.gpsEnabled = const Value.absent(),
  });
  WorkoutsCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required int startUtc,
    required int endUtc,
    required int offsetMin,
    required String activityName,
    this.strain = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.maxHr = const Value.absent(),
    this.avgHr = const Value.absent(),
    this.hrZonePct = const Value.absent(),
    this.gpsEnabled = const Value.absent(),
  }) : source = Value(source),
       startUtc = Value(startUtc),
       endUtc = Value(endUtc),
       offsetMin = Value(offsetMin),
       activityName = Value(activityName);
  static Insertable<WorkoutRow> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<int>? startUtc,
    Expression<int>? endUtc,
    Expression<int>? offsetMin,
    Expression<String>? activityName,
    Expression<double>? strain,
    Expression<double>? energyKcal,
    Expression<double>? maxHr,
    Expression<double>? avgHr,
    Expression<String>? hrZonePct,
    Expression<bool>? gpsEnabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (startUtc != null) 'start_utc': startUtc,
      if (endUtc != null) 'end_utc': endUtc,
      if (offsetMin != null) 'offset_min': offsetMin,
      if (activityName != null) 'activity_name': activityName,
      if (strain != null) 'strain': strain,
      if (energyKcal != null) 'energy_kcal': energyKcal,
      if (maxHr != null) 'max_hr': maxHr,
      if (avgHr != null) 'avg_hr': avgHr,
      if (hrZonePct != null) 'hr_zone_pct': hrZonePct,
      if (gpsEnabled != null) 'gps_enabled': gpsEnabled,
    });
  }

  WorkoutsCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<int>? startUtc,
    Value<int>? endUtc,
    Value<int>? offsetMin,
    Value<String>? activityName,
    Value<double?>? strain,
    Value<double?>? energyKcal,
    Value<double?>? maxHr,
    Value<double?>? avgHr,
    Value<String>? hrZonePct,
    Value<bool>? gpsEnabled,
  }) {
    return WorkoutsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      startUtc: startUtc ?? this.startUtc,
      endUtc: endUtc ?? this.endUtc,
      offsetMin: offsetMin ?? this.offsetMin,
      activityName: activityName ?? this.activityName,
      strain: strain ?? this.strain,
      energyKcal: energyKcal ?? this.energyKcal,
      maxHr: maxHr ?? this.maxHr,
      avgHr: avgHr ?? this.avgHr,
      hrZonePct: hrZonePct ?? this.hrZonePct,
      gpsEnabled: gpsEnabled ?? this.gpsEnabled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (startUtc.present) {
      map['start_utc'] = Variable<int>(startUtc.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<int>(endUtc.value);
    }
    if (offsetMin.present) {
      map['offset_min'] = Variable<int>(offsetMin.value);
    }
    if (activityName.present) {
      map['activity_name'] = Variable<String>(activityName.value);
    }
    if (strain.present) {
      map['strain'] = Variable<double>(strain.value);
    }
    if (energyKcal.present) {
      map['energy_kcal'] = Variable<double>(energyKcal.value);
    }
    if (maxHr.present) {
      map['max_hr'] = Variable<double>(maxHr.value);
    }
    if (avgHr.present) {
      map['avg_hr'] = Variable<double>(avgHr.value);
    }
    if (hrZonePct.present) {
      map['hr_zone_pct'] = Variable<String>(hrZonePct.value);
    }
    if (gpsEnabled.present) {
      map['gps_enabled'] = Variable<bool>(gpsEnabled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutsCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('offsetMin: $offsetMin, ')
          ..write('activityName: $activityName, ')
          ..write('strain: $strain, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('maxHr: $maxHr, ')
          ..write('avgHr: $avgHr, ')
          ..write('hrZonePct: $hrZonePct, ')
          ..write('gpsEnabled: $gpsEnabled')
          ..write(')'))
        .toString();
  }
}

class $JournalAnswersTable extends JournalAnswers
    with TableInfo<$JournalAnswersTable, JournalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalAnswersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answeredYesMeta = const VerificationMeta(
    'answeredYes',
  );
  @override
  late final GeneratedColumn<bool> answeredYes = GeneratedColumn<bool>(
    'answered_yes',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("answered_yes" IN (0, 1))',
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
    source,
    day,
    question,
    answeredYes,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_answers';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('answered_yes')) {
      context.handle(
        _answeredYesMeta,
        answeredYes.isAcceptableOrUnknown(
          data['answered_yes']!,
          _answeredYesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_answeredYesMeta);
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {source, day, question},
  ];
  @override
  JournalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      answeredYes: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}answered_yes'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $JournalAnswersTable createAlias(String alias) {
    return $JournalAnswersTable(attachedDatabase, alias);
  }
}

class JournalRow extends DataClass implements Insertable<JournalRow> {
  final int id;
  final String source;
  final String day;
  final String question;
  final bool answeredYes;
  final String? notes;
  const JournalRow({
    required this.id,
    required this.source,
    required this.day,
    required this.question,
    required this.answeredYes,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source'] = Variable<String>(source);
    map['day'] = Variable<String>(day);
    map['question'] = Variable<String>(question);
    map['answered_yes'] = Variable<bool>(answeredYes);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  JournalAnswersCompanion toCompanion(bool nullToAbsent) {
    return JournalAnswersCompanion(
      id: Value(id),
      source: Value(source),
      day: Value(day),
      question: Value(question),
      answeredYes: Value(answeredYes),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory JournalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalRow(
      id: serializer.fromJson<int>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      day: serializer.fromJson<String>(json['day']),
      question: serializer.fromJson<String>(json['question']),
      answeredYes: serializer.fromJson<bool>(json['answeredYes']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(source),
      'day': serializer.toJson<String>(day),
      'question': serializer.toJson<String>(question),
      'answeredYes': serializer.toJson<bool>(answeredYes),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  JournalRow copyWith({
    int? id,
    String? source,
    String? day,
    String? question,
    bool? answeredYes,
    Value<String?> notes = const Value.absent(),
  }) => JournalRow(
    id: id ?? this.id,
    source: source ?? this.source,
    day: day ?? this.day,
    question: question ?? this.question,
    answeredYes: answeredYes ?? this.answeredYes,
    notes: notes.present ? notes.value : this.notes,
  );
  JournalRow copyWithCompanion(JournalAnswersCompanion data) {
    return JournalRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      day: data.day.present ? data.day.value : this.day,
      question: data.question.present ? data.question.value : this.question,
      answeredYes: data.answeredYes.present
          ? data.answeredYes.value
          : this.answeredYes,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalRow(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('day: $day, ')
          ..write('question: $question, ')
          ..write('answeredYes: $answeredYes, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, source, day, question, answeredYes, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.day == this.day &&
          other.question == this.question &&
          other.answeredYes == this.answeredYes &&
          other.notes == this.notes);
}

class JournalAnswersCompanion extends UpdateCompanion<JournalRow> {
  final Value<int> id;
  final Value<String> source;
  final Value<String> day;
  final Value<String> question;
  final Value<bool> answeredYes;
  final Value<String?> notes;
  const JournalAnswersCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.day = const Value.absent(),
    this.question = const Value.absent(),
    this.answeredYes = const Value.absent(),
    this.notes = const Value.absent(),
  });
  JournalAnswersCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required String day,
    required String question,
    required bool answeredYes,
    this.notes = const Value.absent(),
  }) : source = Value(source),
       day = Value(day),
       question = Value(question),
       answeredYes = Value(answeredYes);
  static Insertable<JournalRow> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<String>? day,
    Expression<String>? question,
    Expression<bool>? answeredYes,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (day != null) 'day': day,
      if (question != null) 'question': question,
      if (answeredYes != null) 'answered_yes': answeredYes,
      if (notes != null) 'notes': notes,
    });
  }

  JournalAnswersCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<String>? day,
    Value<String>? question,
    Value<bool>? answeredYes,
    Value<String?>? notes,
  }) {
    return JournalAnswersCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      day: day ?? this.day,
      question: question ?? this.question,
      answeredYes: answeredYes ?? this.answeredYes,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (answeredYes.present) {
      map['answered_yes'] = Variable<bool>(answeredYes.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalAnswersCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('day: $day, ')
          ..write('question: $question, ')
          ..write('answeredYes: $answeredYes, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $StrapSamplesTable extends StrapSamples
    with TableInfo<$StrapSamplesTable, StrapSampleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrapSamplesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _tsEpochMeta = const VerificationMeta(
    'tsEpoch',
  );
  @override
  late final GeneratedColumn<int> tsEpoch = GeneratedColumn<int>(
    'ts_epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hrMeta = const VerificationMeta('hr');
  @override
  late final GeneratedColumn<int> hr = GeneratedColumn<int>(
    'hr',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rrMsMeta = const VerificationMeta('rrMs');
  @override
  late final GeneratedColumn<String> rrMs = GeneratedColumn<String>(
    'rr_ms',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _accelXMeta = const VerificationMeta('accelX');
  @override
  late final GeneratedColumn<double> accelX = GeneratedColumn<double>(
    'accel_x',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accelYMeta = const VerificationMeta('accelY');
  @override
  late final GeneratedColumn<double> accelY = GeneratedColumn<double>(
    'accel_y',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accelZMeta = const VerificationMeta('accelZ');
  @override
  late final GeneratedColumn<double> accelZ = GeneratedColumn<double>(
    'accel_z',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ppgGreenMeta = const VerificationMeta(
    'ppgGreen',
  );
  @override
  late final GeneratedColumn<int> ppgGreen = GeneratedColumn<int>(
    'ppg_green',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _opticalRawMeta = const VerificationMeta(
    'opticalRaw',
  );
  @override
  late final GeneratedColumn<int> opticalRaw = GeneratedColumn<int>(
    'optical_raw',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ambientRawMeta = const VerificationMeta(
    'ambientRaw',
  );
  @override
  late final GeneratedColumn<int> ambientRaw = GeneratedColumn<int>(
    'ambient_raw',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skinTempCMeta = const VerificationMeta(
    'skinTempC',
  );
  @override
  late final GeneratedColumn<double> skinTempC = GeneratedColumn<double>(
    'skin_temp_c',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _layoutVersionMeta = const VerificationMeta(
    'layoutVersion',
  );
  @override
  late final GeneratedColumn<int> layoutVersion = GeneratedColumn<int>(
    'layout_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    tsEpoch,
    hr,
    rrMs,
    accelX,
    accelY,
    accelZ,
    ppgGreen,
    opticalRaw,
    ambientRaw,
    skinTempC,
    layoutVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strap_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<StrapSampleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('ts_epoch')) {
      context.handle(
        _tsEpochMeta,
        tsEpoch.isAcceptableOrUnknown(data['ts_epoch']!, _tsEpochMeta),
      );
    } else if (isInserting) {
      context.missing(_tsEpochMeta);
    }
    if (data.containsKey('hr')) {
      context.handle(_hrMeta, hr.isAcceptableOrUnknown(data['hr']!, _hrMeta));
    }
    if (data.containsKey('rr_ms')) {
      context.handle(
        _rrMsMeta,
        rrMs.isAcceptableOrUnknown(data['rr_ms']!, _rrMsMeta),
      );
    }
    if (data.containsKey('accel_x')) {
      context.handle(
        _accelXMeta,
        accelX.isAcceptableOrUnknown(data['accel_x']!, _accelXMeta),
      );
    }
    if (data.containsKey('accel_y')) {
      context.handle(
        _accelYMeta,
        accelY.isAcceptableOrUnknown(data['accel_y']!, _accelYMeta),
      );
    }
    if (data.containsKey('accel_z')) {
      context.handle(
        _accelZMeta,
        accelZ.isAcceptableOrUnknown(data['accel_z']!, _accelZMeta),
      );
    }
    if (data.containsKey('ppg_green')) {
      context.handle(
        _ppgGreenMeta,
        ppgGreen.isAcceptableOrUnknown(data['ppg_green']!, _ppgGreenMeta),
      );
    }
    if (data.containsKey('optical_raw')) {
      context.handle(
        _opticalRawMeta,
        opticalRaw.isAcceptableOrUnknown(data['optical_raw']!, _opticalRawMeta),
      );
    }
    if (data.containsKey('ambient_raw')) {
      context.handle(
        _ambientRawMeta,
        ambientRaw.isAcceptableOrUnknown(data['ambient_raw']!, _ambientRawMeta),
      );
    }
    if (data.containsKey('skin_temp_c')) {
      context.handle(
        _skinTempCMeta,
        skinTempC.isAcceptableOrUnknown(data['skin_temp_c']!, _skinTempCMeta),
      );
    }
    if (data.containsKey('layout_version')) {
      context.handle(
        _layoutVersionMeta,
        layoutVersion.isAcceptableOrUnknown(
          data['layout_version']!,
          _layoutVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_layoutVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId, tsEpoch};
  @override
  StrapSampleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StrapSampleRow(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      tsEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ts_epoch'],
      )!,
      hr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hr'],
      ),
      rrMs: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rr_ms'],
      )!,
      accelX: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accel_x'],
      ),
      accelY: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accel_y'],
      ),
      accelZ: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accel_z'],
      ),
      ppgGreen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ppg_green'],
      ),
      opticalRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}optical_raw'],
      ),
      ambientRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ambient_raw'],
      ),
      skinTempC: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}skin_temp_c'],
      ),
      layoutVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}layout_version'],
      )!,
    );
  }

  @override
  $StrapSamplesTable createAlias(String alias) {
    return $StrapSamplesTable(attachedDatabase, alias);
  }
}

class StrapSampleRow extends DataClass implements Insertable<StrapSampleRow> {
  final String deviceId;
  final int tsEpoch;
  final int? hr;

  /// Beat-to-beat intervals in ms, comma separated.
  final String rrMs;
  final double? accelX;
  final double? accelY;
  final double? accelZ;
  final int? ppgGreen;
  final int? opticalRaw;
  final int? ambientRaw;

  /// °C, on straps that measure it (WHOOP 5.0).
  final double? skinTempC;
  final int layoutVersion;
  const StrapSampleRow({
    required this.deviceId,
    required this.tsEpoch,
    this.hr,
    required this.rrMs,
    this.accelX,
    this.accelY,
    this.accelZ,
    this.ppgGreen,
    this.opticalRaw,
    this.ambientRaw,
    this.skinTempC,
    required this.layoutVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['ts_epoch'] = Variable<int>(tsEpoch);
    if (!nullToAbsent || hr != null) {
      map['hr'] = Variable<int>(hr);
    }
    map['rr_ms'] = Variable<String>(rrMs);
    if (!nullToAbsent || accelX != null) {
      map['accel_x'] = Variable<double>(accelX);
    }
    if (!nullToAbsent || accelY != null) {
      map['accel_y'] = Variable<double>(accelY);
    }
    if (!nullToAbsent || accelZ != null) {
      map['accel_z'] = Variable<double>(accelZ);
    }
    if (!nullToAbsent || ppgGreen != null) {
      map['ppg_green'] = Variable<int>(ppgGreen);
    }
    if (!nullToAbsent || opticalRaw != null) {
      map['optical_raw'] = Variable<int>(opticalRaw);
    }
    if (!nullToAbsent || ambientRaw != null) {
      map['ambient_raw'] = Variable<int>(ambientRaw);
    }
    if (!nullToAbsent || skinTempC != null) {
      map['skin_temp_c'] = Variable<double>(skinTempC);
    }
    map['layout_version'] = Variable<int>(layoutVersion);
    return map;
  }

  StrapSamplesCompanion toCompanion(bool nullToAbsent) {
    return StrapSamplesCompanion(
      deviceId: Value(deviceId),
      tsEpoch: Value(tsEpoch),
      hr: hr == null && nullToAbsent ? const Value.absent() : Value(hr),
      rrMs: Value(rrMs),
      accelX: accelX == null && nullToAbsent
          ? const Value.absent()
          : Value(accelX),
      accelY: accelY == null && nullToAbsent
          ? const Value.absent()
          : Value(accelY),
      accelZ: accelZ == null && nullToAbsent
          ? const Value.absent()
          : Value(accelZ),
      ppgGreen: ppgGreen == null && nullToAbsent
          ? const Value.absent()
          : Value(ppgGreen),
      opticalRaw: opticalRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(opticalRaw),
      ambientRaw: ambientRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(ambientRaw),
      skinTempC: skinTempC == null && nullToAbsent
          ? const Value.absent()
          : Value(skinTempC),
      layoutVersion: Value(layoutVersion),
    );
  }

  factory StrapSampleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StrapSampleRow(
      deviceId: serializer.fromJson<String>(json['deviceId']),
      tsEpoch: serializer.fromJson<int>(json['tsEpoch']),
      hr: serializer.fromJson<int?>(json['hr']),
      rrMs: serializer.fromJson<String>(json['rrMs']),
      accelX: serializer.fromJson<double?>(json['accelX']),
      accelY: serializer.fromJson<double?>(json['accelY']),
      accelZ: serializer.fromJson<double?>(json['accelZ']),
      ppgGreen: serializer.fromJson<int?>(json['ppgGreen']),
      opticalRaw: serializer.fromJson<int?>(json['opticalRaw']),
      ambientRaw: serializer.fromJson<int?>(json['ambientRaw']),
      skinTempC: serializer.fromJson<double?>(json['skinTempC']),
      layoutVersion: serializer.fromJson<int>(json['layoutVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceId': serializer.toJson<String>(deviceId),
      'tsEpoch': serializer.toJson<int>(tsEpoch),
      'hr': serializer.toJson<int?>(hr),
      'rrMs': serializer.toJson<String>(rrMs),
      'accelX': serializer.toJson<double?>(accelX),
      'accelY': serializer.toJson<double?>(accelY),
      'accelZ': serializer.toJson<double?>(accelZ),
      'ppgGreen': serializer.toJson<int?>(ppgGreen),
      'opticalRaw': serializer.toJson<int?>(opticalRaw),
      'ambientRaw': serializer.toJson<int?>(ambientRaw),
      'skinTempC': serializer.toJson<double?>(skinTempC),
      'layoutVersion': serializer.toJson<int>(layoutVersion),
    };
  }

  StrapSampleRow copyWith({
    String? deviceId,
    int? tsEpoch,
    Value<int?> hr = const Value.absent(),
    String? rrMs,
    Value<double?> accelX = const Value.absent(),
    Value<double?> accelY = const Value.absent(),
    Value<double?> accelZ = const Value.absent(),
    Value<int?> ppgGreen = const Value.absent(),
    Value<int?> opticalRaw = const Value.absent(),
    Value<int?> ambientRaw = const Value.absent(),
    Value<double?> skinTempC = const Value.absent(),
    int? layoutVersion,
  }) => StrapSampleRow(
    deviceId: deviceId ?? this.deviceId,
    tsEpoch: tsEpoch ?? this.tsEpoch,
    hr: hr.present ? hr.value : this.hr,
    rrMs: rrMs ?? this.rrMs,
    accelX: accelX.present ? accelX.value : this.accelX,
    accelY: accelY.present ? accelY.value : this.accelY,
    accelZ: accelZ.present ? accelZ.value : this.accelZ,
    ppgGreen: ppgGreen.present ? ppgGreen.value : this.ppgGreen,
    opticalRaw: opticalRaw.present ? opticalRaw.value : this.opticalRaw,
    ambientRaw: ambientRaw.present ? ambientRaw.value : this.ambientRaw,
    skinTempC: skinTempC.present ? skinTempC.value : this.skinTempC,
    layoutVersion: layoutVersion ?? this.layoutVersion,
  );
  StrapSampleRow copyWithCompanion(StrapSamplesCompanion data) {
    return StrapSampleRow(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      tsEpoch: data.tsEpoch.present ? data.tsEpoch.value : this.tsEpoch,
      hr: data.hr.present ? data.hr.value : this.hr,
      rrMs: data.rrMs.present ? data.rrMs.value : this.rrMs,
      accelX: data.accelX.present ? data.accelX.value : this.accelX,
      accelY: data.accelY.present ? data.accelY.value : this.accelY,
      accelZ: data.accelZ.present ? data.accelZ.value : this.accelZ,
      ppgGreen: data.ppgGreen.present ? data.ppgGreen.value : this.ppgGreen,
      opticalRaw: data.opticalRaw.present
          ? data.opticalRaw.value
          : this.opticalRaw,
      ambientRaw: data.ambientRaw.present
          ? data.ambientRaw.value
          : this.ambientRaw,
      skinTempC: data.skinTempC.present ? data.skinTempC.value : this.skinTempC,
      layoutVersion: data.layoutVersion.present
          ? data.layoutVersion.value
          : this.layoutVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StrapSampleRow(')
          ..write('deviceId: $deviceId, ')
          ..write('tsEpoch: $tsEpoch, ')
          ..write('hr: $hr, ')
          ..write('rrMs: $rrMs, ')
          ..write('accelX: $accelX, ')
          ..write('accelY: $accelY, ')
          ..write('accelZ: $accelZ, ')
          ..write('ppgGreen: $ppgGreen, ')
          ..write('opticalRaw: $opticalRaw, ')
          ..write('ambientRaw: $ambientRaw, ')
          ..write('skinTempC: $skinTempC, ')
          ..write('layoutVersion: $layoutVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceId,
    tsEpoch,
    hr,
    rrMs,
    accelX,
    accelY,
    accelZ,
    ppgGreen,
    opticalRaw,
    ambientRaw,
    skinTempC,
    layoutVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StrapSampleRow &&
          other.deviceId == this.deviceId &&
          other.tsEpoch == this.tsEpoch &&
          other.hr == this.hr &&
          other.rrMs == this.rrMs &&
          other.accelX == this.accelX &&
          other.accelY == this.accelY &&
          other.accelZ == this.accelZ &&
          other.ppgGreen == this.ppgGreen &&
          other.opticalRaw == this.opticalRaw &&
          other.ambientRaw == this.ambientRaw &&
          other.skinTempC == this.skinTempC &&
          other.layoutVersion == this.layoutVersion);
}

class StrapSamplesCompanion extends UpdateCompanion<StrapSampleRow> {
  final Value<String> deviceId;
  final Value<int> tsEpoch;
  final Value<int?> hr;
  final Value<String> rrMs;
  final Value<double?> accelX;
  final Value<double?> accelY;
  final Value<double?> accelZ;
  final Value<int?> ppgGreen;
  final Value<int?> opticalRaw;
  final Value<int?> ambientRaw;
  final Value<double?> skinTempC;
  final Value<int> layoutVersion;
  final Value<int> rowid;
  const StrapSamplesCompanion({
    this.deviceId = const Value.absent(),
    this.tsEpoch = const Value.absent(),
    this.hr = const Value.absent(),
    this.rrMs = const Value.absent(),
    this.accelX = const Value.absent(),
    this.accelY = const Value.absent(),
    this.accelZ = const Value.absent(),
    this.ppgGreen = const Value.absent(),
    this.opticalRaw = const Value.absent(),
    this.ambientRaw = const Value.absent(),
    this.skinTempC = const Value.absent(),
    this.layoutVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StrapSamplesCompanion.insert({
    required String deviceId,
    required int tsEpoch,
    this.hr = const Value.absent(),
    this.rrMs = const Value.absent(),
    this.accelX = const Value.absent(),
    this.accelY = const Value.absent(),
    this.accelZ = const Value.absent(),
    this.ppgGreen = const Value.absent(),
    this.opticalRaw = const Value.absent(),
    this.ambientRaw = const Value.absent(),
    this.skinTempC = const Value.absent(),
    required int layoutVersion,
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId),
       tsEpoch = Value(tsEpoch),
       layoutVersion = Value(layoutVersion);
  static Insertable<StrapSampleRow> custom({
    Expression<String>? deviceId,
    Expression<int>? tsEpoch,
    Expression<int>? hr,
    Expression<String>? rrMs,
    Expression<double>? accelX,
    Expression<double>? accelY,
    Expression<double>? accelZ,
    Expression<int>? ppgGreen,
    Expression<int>? opticalRaw,
    Expression<int>? ambientRaw,
    Expression<double>? skinTempC,
    Expression<int>? layoutVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (tsEpoch != null) 'ts_epoch': tsEpoch,
      if (hr != null) 'hr': hr,
      if (rrMs != null) 'rr_ms': rrMs,
      if (accelX != null) 'accel_x': accelX,
      if (accelY != null) 'accel_y': accelY,
      if (accelZ != null) 'accel_z': accelZ,
      if (ppgGreen != null) 'ppg_green': ppgGreen,
      if (opticalRaw != null) 'optical_raw': opticalRaw,
      if (ambientRaw != null) 'ambient_raw': ambientRaw,
      if (skinTempC != null) 'skin_temp_c': skinTempC,
      if (layoutVersion != null) 'layout_version': layoutVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StrapSamplesCompanion copyWith({
    Value<String>? deviceId,
    Value<int>? tsEpoch,
    Value<int?>? hr,
    Value<String>? rrMs,
    Value<double?>? accelX,
    Value<double?>? accelY,
    Value<double?>? accelZ,
    Value<int?>? ppgGreen,
    Value<int?>? opticalRaw,
    Value<int?>? ambientRaw,
    Value<double?>? skinTempC,
    Value<int>? layoutVersion,
    Value<int>? rowid,
  }) {
    return StrapSamplesCompanion(
      deviceId: deviceId ?? this.deviceId,
      tsEpoch: tsEpoch ?? this.tsEpoch,
      hr: hr ?? this.hr,
      rrMs: rrMs ?? this.rrMs,
      accelX: accelX ?? this.accelX,
      accelY: accelY ?? this.accelY,
      accelZ: accelZ ?? this.accelZ,
      ppgGreen: ppgGreen ?? this.ppgGreen,
      opticalRaw: opticalRaw ?? this.opticalRaw,
      ambientRaw: ambientRaw ?? this.ambientRaw,
      skinTempC: skinTempC ?? this.skinTempC,
      layoutVersion: layoutVersion ?? this.layoutVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (tsEpoch.present) {
      map['ts_epoch'] = Variable<int>(tsEpoch.value);
    }
    if (hr.present) {
      map['hr'] = Variable<int>(hr.value);
    }
    if (rrMs.present) {
      map['rr_ms'] = Variable<String>(rrMs.value);
    }
    if (accelX.present) {
      map['accel_x'] = Variable<double>(accelX.value);
    }
    if (accelY.present) {
      map['accel_y'] = Variable<double>(accelY.value);
    }
    if (accelZ.present) {
      map['accel_z'] = Variable<double>(accelZ.value);
    }
    if (ppgGreen.present) {
      map['ppg_green'] = Variable<int>(ppgGreen.value);
    }
    if (opticalRaw.present) {
      map['optical_raw'] = Variable<int>(opticalRaw.value);
    }
    if (ambientRaw.present) {
      map['ambient_raw'] = Variable<int>(ambientRaw.value);
    }
    if (skinTempC.present) {
      map['skin_temp_c'] = Variable<double>(skinTempC.value);
    }
    if (layoutVersion.present) {
      map['layout_version'] = Variable<int>(layoutVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrapSamplesCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('tsEpoch: $tsEpoch, ')
          ..write('hr: $hr, ')
          ..write('rrMs: $rrMs, ')
          ..write('accelX: $accelX, ')
          ..write('accelY: $accelY, ')
          ..write('accelZ: $accelZ, ')
          ..write('ppgGreen: $ppgGreen, ')
          ..write('opticalRaw: $opticalRaw, ')
          ..write('ambientRaw: $ambientRaw, ')
          ..write('skinTempC: $skinTempC, ')
          ..write('layoutVersion: $layoutVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RawStrapRecordsTable extends RawStrapRecords
    with TableInfo<$RawStrapRecordsTable, RawStrapRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawStrapRecordsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packetTypeMeta = const VerificationMeta(
    'packetType',
  );
  @override
  late final GeneratedColumn<int> packetType = GeneratedColumn<int>(
    'packet_type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtUtcMeta = const VerificationMeta(
    'receivedAtUtc',
  );
  @override
  late final GeneratedColumn<int> receivedAtUtc = GeneratedColumn<int>(
    'received_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tsEpochMeta = const VerificationMeta(
    'tsEpoch',
  );
  @override
  late final GeneratedColumn<int> tsEpoch = GeneratedColumn<int>(
    'ts_epoch',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _decodedMeta = const VerificationMeta(
    'decoded',
  );
  @override
  late final GeneratedColumn<bool> decoded = GeneratedColumn<bool>(
    'decoded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("decoded" IN (0, 1))',
    ),
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    key,
    packetType,
    receivedAtUtc,
    tsEpoch,
    decoded,
    bytes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_strap_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawStrapRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('packet_type')) {
      context.handle(
        _packetTypeMeta,
        packetType.isAcceptableOrUnknown(data['packet_type']!, _packetTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_packetTypeMeta);
    }
    if (data.containsKey('received_at_utc')) {
      context.handle(
        _receivedAtUtcMeta,
        receivedAtUtc.isAcceptableOrUnknown(
          data['received_at_utc']!,
          _receivedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_receivedAtUtcMeta);
    }
    if (data.containsKey('ts_epoch')) {
      context.handle(
        _tsEpochMeta,
        tsEpoch.isAcceptableOrUnknown(data['ts_epoch']!, _tsEpochMeta),
      );
    }
    if (data.containsKey('decoded')) {
      context.handle(
        _decodedMeta,
        decoded.isAcceptableOrUnknown(data['decoded']!, _decodedMeta),
      );
    } else if (isInserting) {
      context.missing(_decodedMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId, key};
  @override
  RawStrapRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawStrapRow(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      packetType: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}packet_type'],
      )!,
      receivedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at_utc'],
      )!,
      tsEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ts_epoch'],
      ),
      decoded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}decoded'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
    );
  }

  @override
  $RawStrapRecordsTable createAlias(String alias) {
    return $RawStrapRecordsTable(attachedDatabase, alias);
  }
}

class RawStrapRow extends DataClass implements Insertable<RawStrapRow> {
  final String deviceId;
  final String key;
  final int packetType;
  final int receivedAtUtc;
  final int? tsEpoch;
  final bool decoded;
  final Uint8List bytes;
  const RawStrapRow({
    required this.deviceId,
    required this.key,
    required this.packetType,
    required this.receivedAtUtc,
    this.tsEpoch,
    required this.decoded,
    required this.bytes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['key'] = Variable<String>(key);
    map['packet_type'] = Variable<int>(packetType);
    map['received_at_utc'] = Variable<int>(receivedAtUtc);
    if (!nullToAbsent || tsEpoch != null) {
      map['ts_epoch'] = Variable<int>(tsEpoch);
    }
    map['decoded'] = Variable<bool>(decoded);
    map['bytes'] = Variable<Uint8List>(bytes);
    return map;
  }

  RawStrapRecordsCompanion toCompanion(bool nullToAbsent) {
    return RawStrapRecordsCompanion(
      deviceId: Value(deviceId),
      key: Value(key),
      packetType: Value(packetType),
      receivedAtUtc: Value(receivedAtUtc),
      tsEpoch: tsEpoch == null && nullToAbsent
          ? const Value.absent()
          : Value(tsEpoch),
      decoded: Value(decoded),
      bytes: Value(bytes),
    );
  }

  factory RawStrapRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawStrapRow(
      deviceId: serializer.fromJson<String>(json['deviceId']),
      key: serializer.fromJson<String>(json['key']),
      packetType: serializer.fromJson<int>(json['packetType']),
      receivedAtUtc: serializer.fromJson<int>(json['receivedAtUtc']),
      tsEpoch: serializer.fromJson<int?>(json['tsEpoch']),
      decoded: serializer.fromJson<bool>(json['decoded']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceId': serializer.toJson<String>(deviceId),
      'key': serializer.toJson<String>(key),
      'packetType': serializer.toJson<int>(packetType),
      'receivedAtUtc': serializer.toJson<int>(receivedAtUtc),
      'tsEpoch': serializer.toJson<int?>(tsEpoch),
      'decoded': serializer.toJson<bool>(decoded),
      'bytes': serializer.toJson<Uint8List>(bytes),
    };
  }

  RawStrapRow copyWith({
    String? deviceId,
    String? key,
    int? packetType,
    int? receivedAtUtc,
    Value<int?> tsEpoch = const Value.absent(),
    bool? decoded,
    Uint8List? bytes,
  }) => RawStrapRow(
    deviceId: deviceId ?? this.deviceId,
    key: key ?? this.key,
    packetType: packetType ?? this.packetType,
    receivedAtUtc: receivedAtUtc ?? this.receivedAtUtc,
    tsEpoch: tsEpoch.present ? tsEpoch.value : this.tsEpoch,
    decoded: decoded ?? this.decoded,
    bytes: bytes ?? this.bytes,
  );
  RawStrapRow copyWithCompanion(RawStrapRecordsCompanion data) {
    return RawStrapRow(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      key: data.key.present ? data.key.value : this.key,
      packetType: data.packetType.present
          ? data.packetType.value
          : this.packetType,
      receivedAtUtc: data.receivedAtUtc.present
          ? data.receivedAtUtc.value
          : this.receivedAtUtc,
      tsEpoch: data.tsEpoch.present ? data.tsEpoch.value : this.tsEpoch,
      decoded: data.decoded.present ? data.decoded.value : this.decoded,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawStrapRow(')
          ..write('deviceId: $deviceId, ')
          ..write('key: $key, ')
          ..write('packetType: $packetType, ')
          ..write('receivedAtUtc: $receivedAtUtc, ')
          ..write('tsEpoch: $tsEpoch, ')
          ..write('decoded: $decoded, ')
          ..write('bytes: $bytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceId,
    key,
    packetType,
    receivedAtUtc,
    tsEpoch,
    decoded,
    $driftBlobEquality.hash(bytes),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawStrapRow &&
          other.deviceId == this.deviceId &&
          other.key == this.key &&
          other.packetType == this.packetType &&
          other.receivedAtUtc == this.receivedAtUtc &&
          other.tsEpoch == this.tsEpoch &&
          other.decoded == this.decoded &&
          $driftBlobEquality.equals(other.bytes, this.bytes));
}

class RawStrapRecordsCompanion extends UpdateCompanion<RawStrapRow> {
  final Value<String> deviceId;
  final Value<String> key;
  final Value<int> packetType;
  final Value<int> receivedAtUtc;
  final Value<int?> tsEpoch;
  final Value<bool> decoded;
  final Value<Uint8List> bytes;
  final Value<int> rowid;
  const RawStrapRecordsCompanion({
    this.deviceId = const Value.absent(),
    this.key = const Value.absent(),
    this.packetType = const Value.absent(),
    this.receivedAtUtc = const Value.absent(),
    this.tsEpoch = const Value.absent(),
    this.decoded = const Value.absent(),
    this.bytes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RawStrapRecordsCompanion.insert({
    required String deviceId,
    required String key,
    required int packetType,
    required int receivedAtUtc,
    this.tsEpoch = const Value.absent(),
    required bool decoded,
    required Uint8List bytes,
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId),
       key = Value(key),
       packetType = Value(packetType),
       receivedAtUtc = Value(receivedAtUtc),
       decoded = Value(decoded),
       bytes = Value(bytes);
  static Insertable<RawStrapRow> custom({
    Expression<String>? deviceId,
    Expression<String>? key,
    Expression<int>? packetType,
    Expression<int>? receivedAtUtc,
    Expression<int>? tsEpoch,
    Expression<bool>? decoded,
    Expression<Uint8List>? bytes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (key != null) 'key': key,
      if (packetType != null) 'packet_type': packetType,
      if (receivedAtUtc != null) 'received_at_utc': receivedAtUtc,
      if (tsEpoch != null) 'ts_epoch': tsEpoch,
      if (decoded != null) 'decoded': decoded,
      if (bytes != null) 'bytes': bytes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RawStrapRecordsCompanion copyWith({
    Value<String>? deviceId,
    Value<String>? key,
    Value<int>? packetType,
    Value<int>? receivedAtUtc,
    Value<int?>? tsEpoch,
    Value<bool>? decoded,
    Value<Uint8List>? bytes,
    Value<int>? rowid,
  }) {
    return RawStrapRecordsCompanion(
      deviceId: deviceId ?? this.deviceId,
      key: key ?? this.key,
      packetType: packetType ?? this.packetType,
      receivedAtUtc: receivedAtUtc ?? this.receivedAtUtc,
      tsEpoch: tsEpoch ?? this.tsEpoch,
      decoded: decoded ?? this.decoded,
      bytes: bytes ?? this.bytes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (packetType.present) {
      map['packet_type'] = Variable<int>(packetType.value);
    }
    if (receivedAtUtc.present) {
      map['received_at_utc'] = Variable<int>(receivedAtUtc.value);
    }
    if (tsEpoch.present) {
      map['ts_epoch'] = Variable<int>(tsEpoch.value);
    }
    if (decoded.present) {
      map['decoded'] = Variable<bool>(decoded.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawStrapRecordsCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('key: $key, ')
          ..write('packetType: $packetType, ')
          ..write('receivedAtUtc: $receivedAtUtc, ')
          ..write('tsEpoch: $tsEpoch, ')
          ..write('decoded: $decoded, ')
          ..write('bytes: $bytes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SleepNightsTable extends SleepNights
    with TableInfo<$SleepNightsTable, SleepNightRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepNightsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayStartMeta = const VerificationMeta(
    'dayStart',
  );
  @override
  late final GeneratedColumn<int> dayStart = GeneratedColumn<int>(
    'day_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onsetMeta = const VerificationMeta('onset');
  @override
  late final GeneratedColumn<int> onset = GeneratedColumn<int>(
    'onset',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wakeMeta = const VerificationMeta('wake');
  @override
  late final GeneratedColumn<int> wake = GeneratedColumn<int>(
    'wake',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asleepSecondsMeta = const VerificationMeta(
    'asleepSeconds',
  );
  @override
  late final GeneratedColumn<int> asleepSeconds = GeneratedColumn<int>(
    'asleep_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _algorithmVersionMeta = const VerificationMeta(
    'algorithmVersion',
  );
  @override
  late final GeneratedColumn<String> algorithmVersion = GeneratedColumn<String>(
    'algorithm_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _computedAtUtcMeta = const VerificationMeta(
    'computedAtUtc',
  );
  @override
  late final GeneratedColumn<int> computedAtUtc = GeneratedColumn<int>(
    'computed_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    dayStart,
    onset,
    wake,
    asleepSeconds,
    payload,
    algorithmVersion,
    computedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_nights';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepNightRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day_start')) {
      context.handle(
        _dayStartMeta,
        dayStart.isAcceptableOrUnknown(data['day_start']!, _dayStartMeta),
      );
    }
    if (data.containsKey('onset')) {
      context.handle(
        _onsetMeta,
        onset.isAcceptableOrUnknown(data['onset']!, _onsetMeta),
      );
    } else if (isInserting) {
      context.missing(_onsetMeta);
    }
    if (data.containsKey('wake')) {
      context.handle(
        _wakeMeta,
        wake.isAcceptableOrUnknown(data['wake']!, _wakeMeta),
      );
    } else if (isInserting) {
      context.missing(_wakeMeta);
    }
    if (data.containsKey('asleep_seconds')) {
      context.handle(
        _asleepSecondsMeta,
        asleepSeconds.isAcceptableOrUnknown(
          data['asleep_seconds']!,
          _asleepSecondsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asleepSecondsMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('algorithm_version')) {
      context.handle(
        _algorithmVersionMeta,
        algorithmVersion.isAcceptableOrUnknown(
          data['algorithm_version']!,
          _algorithmVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_algorithmVersionMeta);
    }
    if (data.containsKey('computed_at_utc')) {
      context.handle(
        _computedAtUtcMeta,
        computedAtUtc.isAcceptableOrUnknown(
          data['computed_at_utc']!,
          _computedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_computedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dayStart};
  @override
  SleepNightRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepNightRow(
      dayStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_start'],
      )!,
      onset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}onset'],
      )!,
      wake: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wake'],
      )!,
      asleepSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}asleep_seconds'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      algorithmVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm_version'],
      )!,
      computedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}computed_at_utc'],
      )!,
    );
  }

  @override
  $SleepNightsTable createAlias(String alias) {
    return $SleepNightsTable(attachedDatabase, alias);
  }
}

class SleepNightRow extends DataClass implements Insertable<SleepNightRow> {
  /// Local noon that starts the analysis day (unix seconds).
  final int dayStart;
  final int onset;
  final int wake;
  final int asleepSeconds;
  final String payload;
  final String algorithmVersion;
  final int computedAtUtc;
  const SleepNightRow({
    required this.dayStart,
    required this.onset,
    required this.wake,
    required this.asleepSeconds,
    required this.payload,
    required this.algorithmVersion,
    required this.computedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day_start'] = Variable<int>(dayStart);
    map['onset'] = Variable<int>(onset);
    map['wake'] = Variable<int>(wake);
    map['asleep_seconds'] = Variable<int>(asleepSeconds);
    map['payload'] = Variable<String>(payload);
    map['algorithm_version'] = Variable<String>(algorithmVersion);
    map['computed_at_utc'] = Variable<int>(computedAtUtc);
    return map;
  }

  SleepNightsCompanion toCompanion(bool nullToAbsent) {
    return SleepNightsCompanion(
      dayStart: Value(dayStart),
      onset: Value(onset),
      wake: Value(wake),
      asleepSeconds: Value(asleepSeconds),
      payload: Value(payload),
      algorithmVersion: Value(algorithmVersion),
      computedAtUtc: Value(computedAtUtc),
    );
  }

  factory SleepNightRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepNightRow(
      dayStart: serializer.fromJson<int>(json['dayStart']),
      onset: serializer.fromJson<int>(json['onset']),
      wake: serializer.fromJson<int>(json['wake']),
      asleepSeconds: serializer.fromJson<int>(json['asleepSeconds']),
      payload: serializer.fromJson<String>(json['payload']),
      algorithmVersion: serializer.fromJson<String>(json['algorithmVersion']),
      computedAtUtc: serializer.fromJson<int>(json['computedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dayStart': serializer.toJson<int>(dayStart),
      'onset': serializer.toJson<int>(onset),
      'wake': serializer.toJson<int>(wake),
      'asleepSeconds': serializer.toJson<int>(asleepSeconds),
      'payload': serializer.toJson<String>(payload),
      'algorithmVersion': serializer.toJson<String>(algorithmVersion),
      'computedAtUtc': serializer.toJson<int>(computedAtUtc),
    };
  }

  SleepNightRow copyWith({
    int? dayStart,
    int? onset,
    int? wake,
    int? asleepSeconds,
    String? payload,
    String? algorithmVersion,
    int? computedAtUtc,
  }) => SleepNightRow(
    dayStart: dayStart ?? this.dayStart,
    onset: onset ?? this.onset,
    wake: wake ?? this.wake,
    asleepSeconds: asleepSeconds ?? this.asleepSeconds,
    payload: payload ?? this.payload,
    algorithmVersion: algorithmVersion ?? this.algorithmVersion,
    computedAtUtc: computedAtUtc ?? this.computedAtUtc,
  );
  SleepNightRow copyWithCompanion(SleepNightsCompanion data) {
    return SleepNightRow(
      dayStart: data.dayStart.present ? data.dayStart.value : this.dayStart,
      onset: data.onset.present ? data.onset.value : this.onset,
      wake: data.wake.present ? data.wake.value : this.wake,
      asleepSeconds: data.asleepSeconds.present
          ? data.asleepSeconds.value
          : this.asleepSeconds,
      payload: data.payload.present ? data.payload.value : this.payload,
      algorithmVersion: data.algorithmVersion.present
          ? data.algorithmVersion.value
          : this.algorithmVersion,
      computedAtUtc: data.computedAtUtc.present
          ? data.computedAtUtc.value
          : this.computedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepNightRow(')
          ..write('dayStart: $dayStart, ')
          ..write('onset: $onset, ')
          ..write('wake: $wake, ')
          ..write('asleepSeconds: $asleepSeconds, ')
          ..write('payload: $payload, ')
          ..write('algorithmVersion: $algorithmVersion, ')
          ..write('computedAtUtc: $computedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    dayStart,
    onset,
    wake,
    asleepSeconds,
    payload,
    algorithmVersion,
    computedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepNightRow &&
          other.dayStart == this.dayStart &&
          other.onset == this.onset &&
          other.wake == this.wake &&
          other.asleepSeconds == this.asleepSeconds &&
          other.payload == this.payload &&
          other.algorithmVersion == this.algorithmVersion &&
          other.computedAtUtc == this.computedAtUtc);
}

class SleepNightsCompanion extends UpdateCompanion<SleepNightRow> {
  final Value<int> dayStart;
  final Value<int> onset;
  final Value<int> wake;
  final Value<int> asleepSeconds;
  final Value<String> payload;
  final Value<String> algorithmVersion;
  final Value<int> computedAtUtc;
  const SleepNightsCompanion({
    this.dayStart = const Value.absent(),
    this.onset = const Value.absent(),
    this.wake = const Value.absent(),
    this.asleepSeconds = const Value.absent(),
    this.payload = const Value.absent(),
    this.algorithmVersion = const Value.absent(),
    this.computedAtUtc = const Value.absent(),
  });
  SleepNightsCompanion.insert({
    this.dayStart = const Value.absent(),
    required int onset,
    required int wake,
    required int asleepSeconds,
    required String payload,
    required String algorithmVersion,
    required int computedAtUtc,
  }) : onset = Value(onset),
       wake = Value(wake),
       asleepSeconds = Value(asleepSeconds),
       payload = Value(payload),
       algorithmVersion = Value(algorithmVersion),
       computedAtUtc = Value(computedAtUtc);
  static Insertable<SleepNightRow> custom({
    Expression<int>? dayStart,
    Expression<int>? onset,
    Expression<int>? wake,
    Expression<int>? asleepSeconds,
    Expression<String>? payload,
    Expression<String>? algorithmVersion,
    Expression<int>? computedAtUtc,
  }) {
    return RawValuesInsertable({
      if (dayStart != null) 'day_start': dayStart,
      if (onset != null) 'onset': onset,
      if (wake != null) 'wake': wake,
      if (asleepSeconds != null) 'asleep_seconds': asleepSeconds,
      if (payload != null) 'payload': payload,
      if (algorithmVersion != null) 'algorithm_version': algorithmVersion,
      if (computedAtUtc != null) 'computed_at_utc': computedAtUtc,
    });
  }

  SleepNightsCompanion copyWith({
    Value<int>? dayStart,
    Value<int>? onset,
    Value<int>? wake,
    Value<int>? asleepSeconds,
    Value<String>? payload,
    Value<String>? algorithmVersion,
    Value<int>? computedAtUtc,
  }) {
    return SleepNightsCompanion(
      dayStart: dayStart ?? this.dayStart,
      onset: onset ?? this.onset,
      wake: wake ?? this.wake,
      asleepSeconds: asleepSeconds ?? this.asleepSeconds,
      payload: payload ?? this.payload,
      algorithmVersion: algorithmVersion ?? this.algorithmVersion,
      computedAtUtc: computedAtUtc ?? this.computedAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dayStart.present) {
      map['day_start'] = Variable<int>(dayStart.value);
    }
    if (onset.present) {
      map['onset'] = Variable<int>(onset.value);
    }
    if (wake.present) {
      map['wake'] = Variable<int>(wake.value);
    }
    if (asleepSeconds.present) {
      map['asleep_seconds'] = Variable<int>(asleepSeconds.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (algorithmVersion.present) {
      map['algorithm_version'] = Variable<String>(algorithmVersion.value);
    }
    if (computedAtUtc.present) {
      map['computed_at_utc'] = Variable<int>(computedAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepNightsCompanion(')
          ..write('dayStart: $dayStart, ')
          ..write('onset: $onset, ')
          ..write('wake: $wake, ')
          ..write('asleepSeconds: $asleepSeconds, ')
          ..write('payload: $payload, ')
          ..write('algorithmVersion: $algorithmVersion, ')
          ..write('computedAtUtc: $computedAtUtc')
          ..write(')'))
        .toString();
  }
}

class $PlacesTable extends Places with TableInfo<$PlacesTable, PlaceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _radiusMMeta = const VerificationMeta(
    'radiusM',
  );
  @override
  late final GeneratedColumn<double> radiusM = GeneratedColumn<double>(
    'radius_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(150),
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    lat,
    lon,
    radiusM,
    createdAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'places';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaceRow> instance, {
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
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('radius_m')) {
      context.handle(
        _radiusMMeta,
        radiusM.isAcceptableOrUnknown(data['radius_m']!, _radiusMMeta),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      radiusM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}radius_m'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $PlacesTable createAlias(String alias) {
    return $PlacesTable(attachedDatabase, alias);
  }
}

class PlaceRow extends DataClass implements Insertable<PlaceRow> {
  final int id;
  final String name;

  /// One of home, office, gym, academy, pool, pitch, other.
  final String kind;
  final double lat;
  final double lon;
  final double radiusM;
  final int createdAtUtc;
  const PlaceRow({
    required this.id,
    required this.name,
    required this.kind,
    required this.lat,
    required this.lon,
    required this.radiusM,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['radius_m'] = Variable<double>(radiusM);
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    return map;
  }

  PlacesCompanion toCompanion(bool nullToAbsent) {
    return PlacesCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      lat: Value(lat),
      lon: Value(lon),
      radiusM: Value(radiusM),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory PlaceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaceRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      radiusM: serializer.fromJson<double>(json['radiusM']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'radiusM': serializer.toJson<double>(radiusM),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
    };
  }

  PlaceRow copyWith({
    int? id,
    String? name,
    String? kind,
    double? lat,
    double? lon,
    double? radiusM,
    int? createdAtUtc,
  }) => PlaceRow(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    radiusM: radiusM ?? this.radiusM,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  PlaceRow copyWithCompanion(PlacesCompanion data) {
    return PlaceRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      radiusM: data.radiusM.present ? data.radiusM.value : this.radiusM,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaceRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('radiusM: $radiusM, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, kind, lat, lon, radiusM, createdAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaceRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.radiusM == this.radiusM &&
          other.createdAtUtc == this.createdAtUtc);
}

class PlacesCompanion extends UpdateCompanion<PlaceRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> kind;
  final Value<double> lat;
  final Value<double> lon;
  final Value<double> radiusM;
  final Value<int> createdAtUtc;
  const PlacesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.radiusM = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
  });
  PlacesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String kind,
    required double lat,
    required double lon,
    this.radiusM = const Value.absent(),
    required int createdAtUtc,
  }) : name = Value(name),
       kind = Value(kind),
       lat = Value(lat),
       lon = Value(lon),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<PlaceRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<double>? radiusM,
    Expression<int>? createdAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (radiusM != null) 'radius_m': radiusM,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
    });
  }

  PlacesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? kind,
    Value<double>? lat,
    Value<double>? lon,
    Value<double>? radiusM,
    Value<int>? createdAtUtc,
  }) {
    return PlacesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      radiusM: radiusM ?? this.radiusM,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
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
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (radiusM.present) {
      map['radius_m'] = Variable<double>(radiusM.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('radiusM: $radiusM, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }
}

class $VisitsTable extends Visits with TableInfo<$VisitsTable, VisitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VisitsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _arriveUtcMeta = const VerificationMeta(
    'arriveUtc',
  );
  @override
  late final GeneratedColumn<int> arriveUtc = GeneratedColumn<int>(
    'arrive_utc',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _departUtcMeta = const VerificationMeta(
    'departUtc',
  );
  @override
  late final GeneratedColumn<int> departUtc = GeneratedColumn<int>(
    'depart_utc',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accuracyMMeta = const VerificationMeta(
    'accuracyM',
  );
  @override
  late final GeneratedColumn<double> accuracyM = GeneratedColumn<double>(
    'accuracy_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    arriveUtc,
    departUtc,
    lat,
    lon,
    accuracyM,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visits';
  @override
  VerificationContext validateIntegrity(
    Insertable<VisitRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('arrive_utc')) {
      context.handle(
        _arriveUtcMeta,
        arriveUtc.isAcceptableOrUnknown(data['arrive_utc']!, _arriveUtcMeta),
      );
    }
    if (data.containsKey('depart_utc')) {
      context.handle(
        _departUtcMeta,
        departUtc.isAcceptableOrUnknown(data['depart_utc']!, _departUtcMeta),
      );
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('accuracy_m')) {
      context.handle(
        _accuracyMMeta,
        accuracyM.isAcceptableOrUnknown(data['accuracy_m']!, _accuracyMMeta),
      );
    } else if (isInserting) {
      context.missing(_accuracyMMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {arriveUtc, lat, lon},
  ];
  @override
  VisitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VisitRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      arriveUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}arrive_utc'],
      ),
      departUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}depart_utc'],
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      accuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accuracy_m'],
      )!,
    );
  }

  @override
  $VisitsTable createAlias(String alias) {
    return $VisitsTable(attachedDatabase, alias);
  }
}

class VisitRow extends DataClass implements Insertable<VisitRow> {
  final int id;

  /// Null when iOS did not see the arrival (or departure) itself.
  final int? arriveUtc;
  final int? departUtc;
  final double lat;
  final double lon;
  final double accuracyM;
  const VisitRow({
    required this.id,
    this.arriveUtc,
    this.departUtc,
    required this.lat,
    required this.lon,
    required this.accuracyM,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || arriveUtc != null) {
      map['arrive_utc'] = Variable<int>(arriveUtc);
    }
    if (!nullToAbsent || departUtc != null) {
      map['depart_utc'] = Variable<int>(departUtc);
    }
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['accuracy_m'] = Variable<double>(accuracyM);
    return map;
  }

  VisitsCompanion toCompanion(bool nullToAbsent) {
    return VisitsCompanion(
      id: Value(id),
      arriveUtc: arriveUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(arriveUtc),
      departUtc: departUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(departUtc),
      lat: Value(lat),
      lon: Value(lon),
      accuracyM: Value(accuracyM),
    );
  }

  factory VisitRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VisitRow(
      id: serializer.fromJson<int>(json['id']),
      arriveUtc: serializer.fromJson<int?>(json['arriveUtc']),
      departUtc: serializer.fromJson<int?>(json['departUtc']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      accuracyM: serializer.fromJson<double>(json['accuracyM']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'arriveUtc': serializer.toJson<int?>(arriveUtc),
      'departUtc': serializer.toJson<int?>(departUtc),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'accuracyM': serializer.toJson<double>(accuracyM),
    };
  }

  VisitRow copyWith({
    int? id,
    Value<int?> arriveUtc = const Value.absent(),
    Value<int?> departUtc = const Value.absent(),
    double? lat,
    double? lon,
    double? accuracyM,
  }) => VisitRow(
    id: id ?? this.id,
    arriveUtc: arriveUtc.present ? arriveUtc.value : this.arriveUtc,
    departUtc: departUtc.present ? departUtc.value : this.departUtc,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    accuracyM: accuracyM ?? this.accuracyM,
  );
  VisitRow copyWithCompanion(VisitsCompanion data) {
    return VisitRow(
      id: data.id.present ? data.id.value : this.id,
      arriveUtc: data.arriveUtc.present ? data.arriveUtc.value : this.arriveUtc,
      departUtc: data.departUtc.present ? data.departUtc.value : this.departUtc,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      accuracyM: data.accuracyM.present ? data.accuracyM.value : this.accuracyM,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VisitRow(')
          ..write('id: $id, ')
          ..write('arriveUtc: $arriveUtc, ')
          ..write('departUtc: $departUtc, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('accuracyM: $accuracyM')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, arriveUtc, departUtc, lat, lon, accuracyM);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VisitRow &&
          other.id == this.id &&
          other.arriveUtc == this.arriveUtc &&
          other.departUtc == this.departUtc &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.accuracyM == this.accuracyM);
}

class VisitsCompanion extends UpdateCompanion<VisitRow> {
  final Value<int> id;
  final Value<int?> arriveUtc;
  final Value<int?> departUtc;
  final Value<double> lat;
  final Value<double> lon;
  final Value<double> accuracyM;
  const VisitsCompanion({
    this.id = const Value.absent(),
    this.arriveUtc = const Value.absent(),
    this.departUtc = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.accuracyM = const Value.absent(),
  });
  VisitsCompanion.insert({
    this.id = const Value.absent(),
    this.arriveUtc = const Value.absent(),
    this.departUtc = const Value.absent(),
    required double lat,
    required double lon,
    required double accuracyM,
  }) : lat = Value(lat),
       lon = Value(lon),
       accuracyM = Value(accuracyM);
  static Insertable<VisitRow> custom({
    Expression<int>? id,
    Expression<int>? arriveUtc,
    Expression<int>? departUtc,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<double>? accuracyM,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (arriveUtc != null) 'arrive_utc': arriveUtc,
      if (departUtc != null) 'depart_utc': departUtc,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (accuracyM != null) 'accuracy_m': accuracyM,
    });
  }

  VisitsCompanion copyWith({
    Value<int>? id,
    Value<int?>? arriveUtc,
    Value<int?>? departUtc,
    Value<double>? lat,
    Value<double>? lon,
    Value<double>? accuracyM,
  }) {
    return VisitsCompanion(
      id: id ?? this.id,
      arriveUtc: arriveUtc ?? this.arriveUtc,
      departUtc: departUtc ?? this.departUtc,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      accuracyM: accuracyM ?? this.accuracyM,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (arriveUtc.present) {
      map['arrive_utc'] = Variable<int>(arriveUtc.value);
    }
    if (departUtc.present) {
      map['depart_utc'] = Variable<int>(departUtc.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (accuracyM.present) {
      map['accuracy_m'] = Variable<double>(accuracyM.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VisitsCompanion(')
          ..write('id: $id, ')
          ..write('arriveUtc: $arriveUtc, ')
          ..write('departUtc: $departUtc, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('accuracyM: $accuracyM')
          ..write(')'))
        .toString();
  }
}

class $ActivityLabelsTable extends ActivityLabels
    with TableInfo<$ActivityLabelsTable, ActivityLabelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityLabelsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<int> startUtc = GeneratedColumn<int>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<int> endUtc = GeneratedColumn<int>(
    'end_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _trainingMeta = const VerificationMeta(
    'training',
  );
  @override
  late final GeneratedColumn<bool> training = GeneratedColumn<bool>(
    'training',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("training" IN (0, 1))',
    ),
  );
  static const VerificationMeta _featuresMeta = const VerificationMeta(
    'features',
  );
  @override
  late final GeneratedColumn<String> features = GeneratedColumn<String>(
    'features',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guessedMeta = const VerificationMeta(
    'guessed',
  );
  @override
  late final GeneratedColumn<String> guessed = GeneratedColumn<String>(
    'guessed',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _guessedConfidenceMeta = const VerificationMeta(
    'guessedConfidence',
  );
  @override
  late final GeneratedColumn<double> guessedConfidence =
      GeneratedColumn<double>(
        'guessed_confidence',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _labelledAtUtcMeta = const VerificationMeta(
    'labelledAtUtc',
  );
  @override
  late final GeneratedColumn<int> labelledAtUtc = GeneratedColumn<int>(
    'labelled_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startUtc,
    endUtc,
    label,
    training,
    features,
    guessed,
    guessedConfidence,
    labelledAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity_labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActivityLabelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_startUtcMeta);
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_endUtcMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('training')) {
      context.handle(
        _trainingMeta,
        training.isAcceptableOrUnknown(data['training']!, _trainingMeta),
      );
    } else if (isInserting) {
      context.missing(_trainingMeta);
    }
    if (data.containsKey('features')) {
      context.handle(
        _featuresMeta,
        features.isAcceptableOrUnknown(data['features']!, _featuresMeta),
      );
    } else if (isInserting) {
      context.missing(_featuresMeta);
    }
    if (data.containsKey('guessed')) {
      context.handle(
        _guessedMeta,
        guessed.isAcceptableOrUnknown(data['guessed']!, _guessedMeta),
      );
    }
    if (data.containsKey('guessed_confidence')) {
      context.handle(
        _guessedConfidenceMeta,
        guessedConfidence.isAcceptableOrUnknown(
          data['guessed_confidence']!,
          _guessedConfidenceMeta,
        ),
      );
    }
    if (data.containsKey('labelled_at_utc')) {
      context.handle(
        _labelledAtUtcMeta,
        labelledAtUtc.isAcceptableOrUnknown(
          data['labelled_at_utc']!,
          _labelledAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_labelledAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActivityLabelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityLabelRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_utc'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_utc'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      training: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}training'],
      )!,
      features: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}features'],
      )!,
      guessed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guessed'],
      ),
      guessedConfidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}guessed_confidence'],
      ),
      labelledAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}labelled_at_utc'],
      )!,
    );
  }

  @override
  $ActivityLabelsTable createAlias(String alias) {
    return $ActivityLabelsTable(attachedDatabase, alias);
  }
}

class ActivityLabelRow extends DataClass
    implements Insertable<ActivityLabelRow> {
  final int id;
  final int startUtc;
  final int endUtc;

  /// An ActivityLabel name: lift, bjj, football, walk, …
  final String label;

  /// Whether it counts as training (your choice, or the label's default).
  final bool training;

  /// ActivityFeatures as JSON, at the time you labelled it.
  final String features;

  /// What the app had guessed, and how sure it was, for validation.
  final String? guessed;
  final double? guessedConfidence;
  final int labelledAtUtc;
  const ActivityLabelRow({
    required this.id,
    required this.startUtc,
    required this.endUtc,
    required this.label,
    required this.training,
    required this.features,
    this.guessed,
    this.guessedConfidence,
    required this.labelledAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['start_utc'] = Variable<int>(startUtc);
    map['end_utc'] = Variable<int>(endUtc);
    map['label'] = Variable<String>(label);
    map['training'] = Variable<bool>(training);
    map['features'] = Variable<String>(features);
    if (!nullToAbsent || guessed != null) {
      map['guessed'] = Variable<String>(guessed);
    }
    if (!nullToAbsent || guessedConfidence != null) {
      map['guessed_confidence'] = Variable<double>(guessedConfidence);
    }
    map['labelled_at_utc'] = Variable<int>(labelledAtUtc);
    return map;
  }

  ActivityLabelsCompanion toCompanion(bool nullToAbsent) {
    return ActivityLabelsCompanion(
      id: Value(id),
      startUtc: Value(startUtc),
      endUtc: Value(endUtc),
      label: Value(label),
      training: Value(training),
      features: Value(features),
      guessed: guessed == null && nullToAbsent
          ? const Value.absent()
          : Value(guessed),
      guessedConfidence: guessedConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(guessedConfidence),
      labelledAtUtc: Value(labelledAtUtc),
    );
  }

  factory ActivityLabelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityLabelRow(
      id: serializer.fromJson<int>(json['id']),
      startUtc: serializer.fromJson<int>(json['startUtc']),
      endUtc: serializer.fromJson<int>(json['endUtc']),
      label: serializer.fromJson<String>(json['label']),
      training: serializer.fromJson<bool>(json['training']),
      features: serializer.fromJson<String>(json['features']),
      guessed: serializer.fromJson<String?>(json['guessed']),
      guessedConfidence: serializer.fromJson<double?>(
        json['guessedConfidence'],
      ),
      labelledAtUtc: serializer.fromJson<int>(json['labelledAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startUtc': serializer.toJson<int>(startUtc),
      'endUtc': serializer.toJson<int>(endUtc),
      'label': serializer.toJson<String>(label),
      'training': serializer.toJson<bool>(training),
      'features': serializer.toJson<String>(features),
      'guessed': serializer.toJson<String?>(guessed),
      'guessedConfidence': serializer.toJson<double?>(guessedConfidence),
      'labelledAtUtc': serializer.toJson<int>(labelledAtUtc),
    };
  }

  ActivityLabelRow copyWith({
    int? id,
    int? startUtc,
    int? endUtc,
    String? label,
    bool? training,
    String? features,
    Value<String?> guessed = const Value.absent(),
    Value<double?> guessedConfidence = const Value.absent(),
    int? labelledAtUtc,
  }) => ActivityLabelRow(
    id: id ?? this.id,
    startUtc: startUtc ?? this.startUtc,
    endUtc: endUtc ?? this.endUtc,
    label: label ?? this.label,
    training: training ?? this.training,
    features: features ?? this.features,
    guessed: guessed.present ? guessed.value : this.guessed,
    guessedConfidence: guessedConfidence.present
        ? guessedConfidence.value
        : this.guessedConfidence,
    labelledAtUtc: labelledAtUtc ?? this.labelledAtUtc,
  );
  ActivityLabelRow copyWithCompanion(ActivityLabelsCompanion data) {
    return ActivityLabelRow(
      id: data.id.present ? data.id.value : this.id,
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      label: data.label.present ? data.label.value : this.label,
      training: data.training.present ? data.training.value : this.training,
      features: data.features.present ? data.features.value : this.features,
      guessed: data.guessed.present ? data.guessed.value : this.guessed,
      guessedConfidence: data.guessedConfidence.present
          ? data.guessedConfidence.value
          : this.guessedConfidence,
      labelledAtUtc: data.labelledAtUtc.present
          ? data.labelledAtUtc.value
          : this.labelledAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLabelRow(')
          ..write('id: $id, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('label: $label, ')
          ..write('training: $training, ')
          ..write('features: $features, ')
          ..write('guessed: $guessed, ')
          ..write('guessedConfidence: $guessedConfidence, ')
          ..write('labelledAtUtc: $labelledAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    startUtc,
    endUtc,
    label,
    training,
    features,
    guessed,
    guessedConfidence,
    labelledAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityLabelRow &&
          other.id == this.id &&
          other.startUtc == this.startUtc &&
          other.endUtc == this.endUtc &&
          other.label == this.label &&
          other.training == this.training &&
          other.features == this.features &&
          other.guessed == this.guessed &&
          other.guessedConfidence == this.guessedConfidence &&
          other.labelledAtUtc == this.labelledAtUtc);
}

class ActivityLabelsCompanion extends UpdateCompanion<ActivityLabelRow> {
  final Value<int> id;
  final Value<int> startUtc;
  final Value<int> endUtc;
  final Value<String> label;
  final Value<bool> training;
  final Value<String> features;
  final Value<String?> guessed;
  final Value<double?> guessedConfidence;
  final Value<int> labelledAtUtc;
  const ActivityLabelsCompanion({
    this.id = const Value.absent(),
    this.startUtc = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.label = const Value.absent(),
    this.training = const Value.absent(),
    this.features = const Value.absent(),
    this.guessed = const Value.absent(),
    this.guessedConfidence = const Value.absent(),
    this.labelledAtUtc = const Value.absent(),
  });
  ActivityLabelsCompanion.insert({
    this.id = const Value.absent(),
    required int startUtc,
    required int endUtc,
    required String label,
    required bool training,
    required String features,
    this.guessed = const Value.absent(),
    this.guessedConfidence = const Value.absent(),
    required int labelledAtUtc,
  }) : startUtc = Value(startUtc),
       endUtc = Value(endUtc),
       label = Value(label),
       training = Value(training),
       features = Value(features),
       labelledAtUtc = Value(labelledAtUtc);
  static Insertable<ActivityLabelRow> custom({
    Expression<int>? id,
    Expression<int>? startUtc,
    Expression<int>? endUtc,
    Expression<String>? label,
    Expression<bool>? training,
    Expression<String>? features,
    Expression<String>? guessed,
    Expression<double>? guessedConfidence,
    Expression<int>? labelledAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startUtc != null) 'start_utc': startUtc,
      if (endUtc != null) 'end_utc': endUtc,
      if (label != null) 'label': label,
      if (training != null) 'training': training,
      if (features != null) 'features': features,
      if (guessed != null) 'guessed': guessed,
      if (guessedConfidence != null) 'guessed_confidence': guessedConfidence,
      if (labelledAtUtc != null) 'labelled_at_utc': labelledAtUtc,
    });
  }

  ActivityLabelsCompanion copyWith({
    Value<int>? id,
    Value<int>? startUtc,
    Value<int>? endUtc,
    Value<String>? label,
    Value<bool>? training,
    Value<String>? features,
    Value<String?>? guessed,
    Value<double?>? guessedConfidence,
    Value<int>? labelledAtUtc,
  }) {
    return ActivityLabelsCompanion(
      id: id ?? this.id,
      startUtc: startUtc ?? this.startUtc,
      endUtc: endUtc ?? this.endUtc,
      label: label ?? this.label,
      training: training ?? this.training,
      features: features ?? this.features,
      guessed: guessed ?? this.guessed,
      guessedConfidence: guessedConfidence ?? this.guessedConfidence,
      labelledAtUtc: labelledAtUtc ?? this.labelledAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startUtc.present) {
      map['start_utc'] = Variable<int>(startUtc.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<int>(endUtc.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (training.present) {
      map['training'] = Variable<bool>(training.value);
    }
    if (features.present) {
      map['features'] = Variable<String>(features.value);
    }
    if (guessed.present) {
      map['guessed'] = Variable<String>(guessed.value);
    }
    if (guessedConfidence.present) {
      map['guessed_confidence'] = Variable<double>(guessedConfidence.value);
    }
    if (labelledAtUtc.present) {
      map['labelled_at_utc'] = Variable<int>(labelledAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLabelsCompanion(')
          ..write('id: $id, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('label: $label, ')
          ..write('training: $training, ')
          ..write('features: $features, ')
          ..write('guessed: $guessed, ')
          ..write('guessedConfidence: $guessedConfidence, ')
          ..write('labelledAtUtc: $labelledAtUtc')
          ..write(')'))
        .toString();
  }
}

class $DailySummariesTable extends DailySummaries
    with TableInfo<$DailySummariesTable, DailySummaryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailySummariesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wakeUtcMeta = const VerificationMeta(
    'wakeUtc',
  );
  @override
  late final GeneratedColumn<int> wakeUtc = GeneratedColumn<int>(
    'wake_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _algorithmVersionMeta = const VerificationMeta(
    'algorithmVersion',
  );
  @override
  late final GeneratedColumn<String> algorithmVersion = GeneratedColumn<String>(
    'algorithm_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isFinalMeta = const VerificationMeta(
    'isFinal',
  );
  @override
  late final GeneratedColumn<bool> isFinal = GeneratedColumn<bool>(
    'is_final',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_final" IN (0, 1))',
    ),
  );
  static const VerificationMeta _computedAtUtcMeta = const VerificationMeta(
    'computedAtUtc',
  );
  @override
  late final GeneratedColumn<int> computedAtUtc = GeneratedColumn<int>(
    'computed_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    day,
    wakeUtc,
    payload,
    algorithmVersion,
    isFinal,
    computedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_summaries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailySummaryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('wake_utc')) {
      context.handle(
        _wakeUtcMeta,
        wakeUtc.isAcceptableOrUnknown(data['wake_utc']!, _wakeUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_wakeUtcMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('algorithm_version')) {
      context.handle(
        _algorithmVersionMeta,
        algorithmVersion.isAcceptableOrUnknown(
          data['algorithm_version']!,
          _algorithmVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_algorithmVersionMeta);
    }
    if (data.containsKey('is_final')) {
      context.handle(
        _isFinalMeta,
        isFinal.isAcceptableOrUnknown(data['is_final']!, _isFinalMeta),
      );
    } else if (isInserting) {
      context.missing(_isFinalMeta);
    }
    if (data.containsKey('computed_at_utc')) {
      context.handle(
        _computedAtUtcMeta,
        computedAtUtc.isAcceptableOrUnknown(
          data['computed_at_utc']!,
          _computedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_computedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  DailySummaryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailySummaryRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      wakeUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wake_utc'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      algorithmVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm_version'],
      )!,
      isFinal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_final'],
      )!,
      computedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}computed_at_utc'],
      )!,
    );
  }

  @override
  $DailySummariesTable createAlias(String alias) {
    return $DailySummariesTable(attachedDatabase, alias);
  }
}

class DailySummaryRow extends DataClass implements Insertable<DailySummaryRow> {
  /// Local date of waking, 'YYYY-MM-DD'.
  final String day;
  final int wakeUtc;
  final String payload;
  final String algorithmVersion;
  final bool isFinal;
  final int computedAtUtc;
  const DailySummaryRow({
    required this.day,
    required this.wakeUtc,
    required this.payload,
    required this.algorithmVersion,
    required this.isFinal,
    required this.computedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['wake_utc'] = Variable<int>(wakeUtc);
    map['payload'] = Variable<String>(payload);
    map['algorithm_version'] = Variable<String>(algorithmVersion);
    map['is_final'] = Variable<bool>(isFinal);
    map['computed_at_utc'] = Variable<int>(computedAtUtc);
    return map;
  }

  DailySummariesCompanion toCompanion(bool nullToAbsent) {
    return DailySummariesCompanion(
      day: Value(day),
      wakeUtc: Value(wakeUtc),
      payload: Value(payload),
      algorithmVersion: Value(algorithmVersion),
      isFinal: Value(isFinal),
      computedAtUtc: Value(computedAtUtc),
    );
  }

  factory DailySummaryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailySummaryRow(
      day: serializer.fromJson<String>(json['day']),
      wakeUtc: serializer.fromJson<int>(json['wakeUtc']),
      payload: serializer.fromJson<String>(json['payload']),
      algorithmVersion: serializer.fromJson<String>(json['algorithmVersion']),
      isFinal: serializer.fromJson<bool>(json['isFinal']),
      computedAtUtc: serializer.fromJson<int>(json['computedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'wakeUtc': serializer.toJson<int>(wakeUtc),
      'payload': serializer.toJson<String>(payload),
      'algorithmVersion': serializer.toJson<String>(algorithmVersion),
      'isFinal': serializer.toJson<bool>(isFinal),
      'computedAtUtc': serializer.toJson<int>(computedAtUtc),
    };
  }

  DailySummaryRow copyWith({
    String? day,
    int? wakeUtc,
    String? payload,
    String? algorithmVersion,
    bool? isFinal,
    int? computedAtUtc,
  }) => DailySummaryRow(
    day: day ?? this.day,
    wakeUtc: wakeUtc ?? this.wakeUtc,
    payload: payload ?? this.payload,
    algorithmVersion: algorithmVersion ?? this.algorithmVersion,
    isFinal: isFinal ?? this.isFinal,
    computedAtUtc: computedAtUtc ?? this.computedAtUtc,
  );
  DailySummaryRow copyWithCompanion(DailySummariesCompanion data) {
    return DailySummaryRow(
      day: data.day.present ? data.day.value : this.day,
      wakeUtc: data.wakeUtc.present ? data.wakeUtc.value : this.wakeUtc,
      payload: data.payload.present ? data.payload.value : this.payload,
      algorithmVersion: data.algorithmVersion.present
          ? data.algorithmVersion.value
          : this.algorithmVersion,
      isFinal: data.isFinal.present ? data.isFinal.value : this.isFinal,
      computedAtUtc: data.computedAtUtc.present
          ? data.computedAtUtc.value
          : this.computedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailySummaryRow(')
          ..write('day: $day, ')
          ..write('wakeUtc: $wakeUtc, ')
          ..write('payload: $payload, ')
          ..write('algorithmVersion: $algorithmVersion, ')
          ..write('isFinal: $isFinal, ')
          ..write('computedAtUtc: $computedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    day,
    wakeUtc,
    payload,
    algorithmVersion,
    isFinal,
    computedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailySummaryRow &&
          other.day == this.day &&
          other.wakeUtc == this.wakeUtc &&
          other.payload == this.payload &&
          other.algorithmVersion == this.algorithmVersion &&
          other.isFinal == this.isFinal &&
          other.computedAtUtc == this.computedAtUtc);
}

class DailySummariesCompanion extends UpdateCompanion<DailySummaryRow> {
  final Value<String> day;
  final Value<int> wakeUtc;
  final Value<String> payload;
  final Value<String> algorithmVersion;
  final Value<bool> isFinal;
  final Value<int> computedAtUtc;
  final Value<int> rowid;
  const DailySummariesCompanion({
    this.day = const Value.absent(),
    this.wakeUtc = const Value.absent(),
    this.payload = const Value.absent(),
    this.algorithmVersion = const Value.absent(),
    this.isFinal = const Value.absent(),
    this.computedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailySummariesCompanion.insert({
    required String day,
    required int wakeUtc,
    required String payload,
    required String algorithmVersion,
    required bool isFinal,
    required int computedAtUtc,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       wakeUtc = Value(wakeUtc),
       payload = Value(payload),
       algorithmVersion = Value(algorithmVersion),
       isFinal = Value(isFinal),
       computedAtUtc = Value(computedAtUtc);
  static Insertable<DailySummaryRow> custom({
    Expression<String>? day,
    Expression<int>? wakeUtc,
    Expression<String>? payload,
    Expression<String>? algorithmVersion,
    Expression<bool>? isFinal,
    Expression<int>? computedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (wakeUtc != null) 'wake_utc': wakeUtc,
      if (payload != null) 'payload': payload,
      if (algorithmVersion != null) 'algorithm_version': algorithmVersion,
      if (isFinal != null) 'is_final': isFinal,
      if (computedAtUtc != null) 'computed_at_utc': computedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailySummariesCompanion copyWith({
    Value<String>? day,
    Value<int>? wakeUtc,
    Value<String>? payload,
    Value<String>? algorithmVersion,
    Value<bool>? isFinal,
    Value<int>? computedAtUtc,
    Value<int>? rowid,
  }) {
    return DailySummariesCompanion(
      day: day ?? this.day,
      wakeUtc: wakeUtc ?? this.wakeUtc,
      payload: payload ?? this.payload,
      algorithmVersion: algorithmVersion ?? this.algorithmVersion,
      isFinal: isFinal ?? this.isFinal,
      computedAtUtc: computedAtUtc ?? this.computedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (wakeUtc.present) {
      map['wake_utc'] = Variable<int>(wakeUtc.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (algorithmVersion.present) {
      map['algorithm_version'] = Variable<String>(algorithmVersion.value);
    }
    if (isFinal.present) {
      map['is_final'] = Variable<bool>(isFinal.value);
    }
    if (computedAtUtc.present) {
      map['computed_at_utc'] = Variable<int>(computedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailySummariesCompanion(')
          ..write('day: $day, ')
          ..write('wakeUtc: $wakeUtc, ')
          ..write('payload: $payload, ')
          ..write('algorithmVersion: $algorithmVersion, ')
          ..write('isFinal: $isFinal, ')
          ..write('computedAtUtc: $computedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomExercisesTable extends CustomExercises
    with TableInfo<$CustomExercisesTable, CustomExerciseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomExercisesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _detailsMeta = const VerificationMeta(
    'details',
  );
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, details, createdAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_exercises';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomExerciseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('details')) {
      context.handle(
        _detailsMeta,
        details.isAcceptableOrUnknown(data['details']!, _detailsMeta),
      );
    } else if (isInserting) {
      context.missing(_detailsMeta);
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomExerciseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomExerciseRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      details: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}details'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $CustomExercisesTable createAlias(String alias) {
    return $CustomExercisesTable(attachedDatabase, alias);
  }
}

class CustomExerciseRow extends DataClass
    implements Insertable<CustomExerciseRow> {
  final String id;
  final String name;

  /// JSON: primary, secondary, equipment, pattern, qualities, notes, link.
  final String details;
  final int createdAtUtc;
  const CustomExerciseRow({
    required this.id,
    required this.name,
    required this.details,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['details'] = Variable<String>(details);
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    return map;
  }

  CustomExercisesCompanion toCompanion(bool nullToAbsent) {
    return CustomExercisesCompanion(
      id: Value(id),
      name: Value(name),
      details: Value(details),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory CustomExerciseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomExerciseRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      details: serializer.fromJson<String>(json['details']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'details': serializer.toJson<String>(details),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
    };
  }

  CustomExerciseRow copyWith({
    String? id,
    String? name,
    String? details,
    int? createdAtUtc,
  }) => CustomExerciseRow(
    id: id ?? this.id,
    name: name ?? this.name,
    details: details ?? this.details,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  CustomExerciseRow copyWithCompanion(CustomExercisesCompanion data) {
    return CustomExerciseRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      details: data.details.present ? data.details.value : this.details,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomExerciseRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('details: $details, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, details, createdAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomExerciseRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.details == this.details &&
          other.createdAtUtc == this.createdAtUtc);
}

class CustomExercisesCompanion extends UpdateCompanion<CustomExerciseRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> details;
  final Value<int> createdAtUtc;
  final Value<int> rowid;
  const CustomExercisesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.details = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomExercisesCompanion.insert({
    required String id,
    required String name,
    required String details,
    required int createdAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       details = Value(details),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<CustomExerciseRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? details,
    Expression<int>? createdAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (details != null) 'details': details,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomExercisesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? details,
    Value<int>? createdAtUtc,
    Value<int>? rowid,
  }) {
    return CustomExercisesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      details: details ?? this.details,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomExercisesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('details: $details, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProgramsTable extends Programs
    with TableInfo<$ProgramsTable, ProgramRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProgramsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _goalMeta = const VerificationMeta('goal');
  @override
  late final GeneratedColumn<String> goal = GeneratedColumn<String>(
    'goal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<String> startDay = GeneratedColumn<String>(
    'start_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weeksMeta = const VerificationMeta('weeks');
  @override
  late final GeneratedColumn<int> weeks = GeneratedColumn<int>(
    'weeks',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _fixedMeta = const VerificationMeta('fixed');
  @override
  late final GeneratedColumn<bool> fixed = GeneratedColumn<bool>(
    'fixed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fixed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    goal,
    startDay,
    weeks,
    active,
    fixed,
    createdAtUtc,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'programs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProgramRow> instance, {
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
    if (data.containsKey('goal')) {
      context.handle(
        _goalMeta,
        goal.isAcceptableOrUnknown(data['goal']!, _goalMeta),
      );
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    } else if (isInserting) {
      context.missing(_startDayMeta);
    }
    if (data.containsKey('weeks')) {
      context.handle(
        _weeksMeta,
        weeks.isAcceptableOrUnknown(data['weeks']!, _weeksMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    }
    if (data.containsKey('fixed')) {
      context.handle(
        _fixedMeta,
        fixed.isAcceptableOrUnknown(data['fixed']!, _fixedMeta),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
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
  ProgramRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProgramRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      goal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal'],
      )!,
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_day'],
      )!,
      weeks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weeks'],
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      fixed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fixed'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  $ProgramsTable createAlias(String alias) {
    return $ProgramsTable(attachedDatabase, alias);
  }
}

class ProgramRow extends DataClass implements Insertable<ProgramRow> {
  final int id;
  final String name;
  final String goal;

  /// 'YYYY-MM-DD'.
  final String startDay;

  /// Null = open-ended.
  final int? weeks;
  final bool active;

  /// A fixed commitment (a class, a match): planned around, not built.
  final bool fixed;
  final int createdAtUtc;

  /// The program's own rules and notes, shown with it.
  final String notes;
  const ProgramRow({
    required this.id,
    required this.name,
    required this.goal,
    required this.startDay,
    this.weeks,
    required this.active,
    required this.fixed,
    required this.createdAtUtc,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['goal'] = Variable<String>(goal);
    map['start_day'] = Variable<String>(startDay);
    if (!nullToAbsent || weeks != null) {
      map['weeks'] = Variable<int>(weeks);
    }
    map['active'] = Variable<bool>(active);
    map['fixed'] = Variable<bool>(fixed);
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    map['notes'] = Variable<String>(notes);
    return map;
  }

  ProgramsCompanion toCompanion(bool nullToAbsent) {
    return ProgramsCompanion(
      id: Value(id),
      name: Value(name),
      goal: Value(goal),
      startDay: Value(startDay),
      weeks: weeks == null && nullToAbsent
          ? const Value.absent()
          : Value(weeks),
      active: Value(active),
      fixed: Value(fixed),
      createdAtUtc: Value(createdAtUtc),
      notes: Value(notes),
    );
  }

  factory ProgramRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProgramRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      goal: serializer.fromJson<String>(json['goal']),
      startDay: serializer.fromJson<String>(json['startDay']),
      weeks: serializer.fromJson<int?>(json['weeks']),
      active: serializer.fromJson<bool>(json['active']),
      fixed: serializer.fromJson<bool>(json['fixed']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'goal': serializer.toJson<String>(goal),
      'startDay': serializer.toJson<String>(startDay),
      'weeks': serializer.toJson<int?>(weeks),
      'active': serializer.toJson<bool>(active),
      'fixed': serializer.toJson<bool>(fixed),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
      'notes': serializer.toJson<String>(notes),
    };
  }

  ProgramRow copyWith({
    int? id,
    String? name,
    String? goal,
    String? startDay,
    Value<int?> weeks = const Value.absent(),
    bool? active,
    bool? fixed,
    int? createdAtUtc,
    String? notes,
  }) => ProgramRow(
    id: id ?? this.id,
    name: name ?? this.name,
    goal: goal ?? this.goal,
    startDay: startDay ?? this.startDay,
    weeks: weeks.present ? weeks.value : this.weeks,
    active: active ?? this.active,
    fixed: fixed ?? this.fixed,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    notes: notes ?? this.notes,
  );
  ProgramRow copyWithCompanion(ProgramsCompanion data) {
    return ProgramRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      goal: data.goal.present ? data.goal.value : this.goal,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      weeks: data.weeks.present ? data.weeks.value : this.weeks,
      active: data.active.present ? data.active.value : this.active,
      fixed: data.fixed.present ? data.fixed.value : this.fixed,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProgramRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('goal: $goal, ')
          ..write('startDay: $startDay, ')
          ..write('weeks: $weeks, ')
          ..write('active: $active, ')
          ..write('fixed: $fixed, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    goal,
    startDay,
    weeks,
    active,
    fixed,
    createdAtUtc,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProgramRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.goal == this.goal &&
          other.startDay == this.startDay &&
          other.weeks == this.weeks &&
          other.active == this.active &&
          other.fixed == this.fixed &&
          other.createdAtUtc == this.createdAtUtc &&
          other.notes == this.notes);
}

class ProgramsCompanion extends UpdateCompanion<ProgramRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> goal;
  final Value<String> startDay;
  final Value<int?> weeks;
  final Value<bool> active;
  final Value<bool> fixed;
  final Value<int> createdAtUtc;
  final Value<String> notes;
  const ProgramsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.goal = const Value.absent(),
    this.startDay = const Value.absent(),
    this.weeks = const Value.absent(),
    this.active = const Value.absent(),
    this.fixed = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.notes = const Value.absent(),
  });
  ProgramsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.goal = const Value.absent(),
    required String startDay,
    this.weeks = const Value.absent(),
    this.active = const Value.absent(),
    this.fixed = const Value.absent(),
    required int createdAtUtc,
    this.notes = const Value.absent(),
  }) : name = Value(name),
       startDay = Value(startDay),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<ProgramRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? goal,
    Expression<String>? startDay,
    Expression<int>? weeks,
    Expression<bool>? active,
    Expression<bool>? fixed,
    Expression<int>? createdAtUtc,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (goal != null) 'goal': goal,
      if (startDay != null) 'start_day': startDay,
      if (weeks != null) 'weeks': weeks,
      if (active != null) 'active': active,
      if (fixed != null) 'fixed': fixed,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (notes != null) 'notes': notes,
    });
  }

  ProgramsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? goal,
    Value<String>? startDay,
    Value<int?>? weeks,
    Value<bool>? active,
    Value<bool>? fixed,
    Value<int>? createdAtUtc,
    Value<String>? notes,
  }) {
    return ProgramsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      goal: goal ?? this.goal,
      startDay: startDay ?? this.startDay,
      weeks: weeks ?? this.weeks,
      active: active ?? this.active,
      fixed: fixed ?? this.fixed,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      notes: notes ?? this.notes,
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
    if (goal.present) {
      map['goal'] = Variable<String>(goal.value);
    }
    if (startDay.present) {
      map['start_day'] = Variable<String>(startDay.value);
    }
    if (weeks.present) {
      map['weeks'] = Variable<int>(weeks.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (fixed.present) {
      map['fixed'] = Variable<bool>(fixed.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgramsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('goal: $goal, ')
          ..write('startDay: $startDay, ')
          ..write('weeks: $weeks, ')
          ..write('active: $active, ')
          ..write('fixed: $fixed, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $PlannedSessionsTable extends PlannedSessions
    with TableInfo<$PlannedSessionsTable, PlannedSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlannedSessionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _programIdMeta = const VerificationMeta(
    'programId',
  );
  @override
  late final GeneratedColumn<int> programId = GeneratedColumn<int>(
    'program_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _sportMeta = const VerificationMeta('sport');
  @override
  late final GeneratedColumn<String> sport = GeneratedColumn<String>(
    'sport',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduleMeta = const VerificationMeta(
    'schedule',
  );
  @override
  late final GeneratedColumn<String> schedule = GeneratedColumn<String>(
    'schedule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    programId,
    name,
    sport,
    schedule,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'planned_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlannedSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('program_id')) {
      context.handle(
        _programIdMeta,
        programId.isAcceptableOrUnknown(data['program_id']!, _programIdMeta),
      );
    } else if (isInserting) {
      context.missing(_programIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sport')) {
      context.handle(
        _sportMeta,
        sport.isAcceptableOrUnknown(data['sport']!, _sportMeta),
      );
    } else if (isInserting) {
      context.missing(_sportMeta);
    }
    if (data.containsKey('schedule')) {
      context.handle(
        _scheduleMeta,
        schedule.isAcceptableOrUnknown(data['schedule']!, _scheduleMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlannedSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlannedSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      programId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}program_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sport: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sport'],
      )!,
      schedule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PlannedSessionsTable createAlias(String alias) {
    return $PlannedSessionsTable(attachedDatabase, alias);
  }
}

class PlannedSessionRow extends DataClass
    implements Insertable<PlannedSessionRow> {
  final int id;
  final int programId;
  final String name;

  /// lift, bjj, run, swim, football, mobility, other.
  final String sport;

  /// JSON: {kind: weekdays|perWeek|everyNDays, days: [1..7], times: n, n: n, at: 'HH:MM'}.
  final String schedule;
  final int position;
  const PlannedSessionRow({
    required this.id,
    required this.programId,
    required this.name,
    required this.sport,
    required this.schedule,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['program_id'] = Variable<int>(programId);
    map['name'] = Variable<String>(name);
    map['sport'] = Variable<String>(sport);
    map['schedule'] = Variable<String>(schedule);
    map['position'] = Variable<int>(position);
    return map;
  }

  PlannedSessionsCompanion toCompanion(bool nullToAbsent) {
    return PlannedSessionsCompanion(
      id: Value(id),
      programId: Value(programId),
      name: Value(name),
      sport: Value(sport),
      schedule: Value(schedule),
      position: Value(position),
    );
  }

  factory PlannedSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlannedSessionRow(
      id: serializer.fromJson<int>(json['id']),
      programId: serializer.fromJson<int>(json['programId']),
      name: serializer.fromJson<String>(json['name']),
      sport: serializer.fromJson<String>(json['sport']),
      schedule: serializer.fromJson<String>(json['schedule']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'programId': serializer.toJson<int>(programId),
      'name': serializer.toJson<String>(name),
      'sport': serializer.toJson<String>(sport),
      'schedule': serializer.toJson<String>(schedule),
      'position': serializer.toJson<int>(position),
    };
  }

  PlannedSessionRow copyWith({
    int? id,
    int? programId,
    String? name,
    String? sport,
    String? schedule,
    int? position,
  }) => PlannedSessionRow(
    id: id ?? this.id,
    programId: programId ?? this.programId,
    name: name ?? this.name,
    sport: sport ?? this.sport,
    schedule: schedule ?? this.schedule,
    position: position ?? this.position,
  );
  PlannedSessionRow copyWithCompanion(PlannedSessionsCompanion data) {
    return PlannedSessionRow(
      id: data.id.present ? data.id.value : this.id,
      programId: data.programId.present ? data.programId.value : this.programId,
      name: data.name.present ? data.name.value : this.name,
      sport: data.sport.present ? data.sport.value : this.sport,
      schedule: data.schedule.present ? data.schedule.value : this.schedule,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlannedSessionRow(')
          ..write('id: $id, ')
          ..write('programId: $programId, ')
          ..write('name: $name, ')
          ..write('sport: $sport, ')
          ..write('schedule: $schedule, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, programId, name, sport, schedule, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlannedSessionRow &&
          other.id == this.id &&
          other.programId == this.programId &&
          other.name == this.name &&
          other.sport == this.sport &&
          other.schedule == this.schedule &&
          other.position == this.position);
}

class PlannedSessionsCompanion extends UpdateCompanion<PlannedSessionRow> {
  final Value<int> id;
  final Value<int> programId;
  final Value<String> name;
  final Value<String> sport;
  final Value<String> schedule;
  final Value<int> position;
  const PlannedSessionsCompanion({
    this.id = const Value.absent(),
    this.programId = const Value.absent(),
    this.name = const Value.absent(),
    this.sport = const Value.absent(),
    this.schedule = const Value.absent(),
    this.position = const Value.absent(),
  });
  PlannedSessionsCompanion.insert({
    this.id = const Value.absent(),
    required int programId,
    required String name,
    required String sport,
    required String schedule,
    this.position = const Value.absent(),
  }) : programId = Value(programId),
       name = Value(name),
       sport = Value(sport),
       schedule = Value(schedule);
  static Insertable<PlannedSessionRow> custom({
    Expression<int>? id,
    Expression<int>? programId,
    Expression<String>? name,
    Expression<String>? sport,
    Expression<String>? schedule,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (programId != null) 'program_id': programId,
      if (name != null) 'name': name,
      if (sport != null) 'sport': sport,
      if (schedule != null) 'schedule': schedule,
      if (position != null) 'position': position,
    });
  }

  PlannedSessionsCompanion copyWith({
    Value<int>? id,
    Value<int>? programId,
    Value<String>? name,
    Value<String>? sport,
    Value<String>? schedule,
    Value<int>? position,
  }) {
    return PlannedSessionsCompanion(
      id: id ?? this.id,
      programId: programId ?? this.programId,
      name: name ?? this.name,
      sport: sport ?? this.sport,
      schedule: schedule ?? this.schedule,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (programId.present) {
      map['program_id'] = Variable<int>(programId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sport.present) {
      map['sport'] = Variable<String>(sport.value);
    }
    if (schedule.present) {
      map['schedule'] = Variable<String>(schedule.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlannedSessionsCompanion(')
          ..write('id: $id, ')
          ..write('programId: $programId, ')
          ..write('name: $name, ')
          ..write('sport: $sport, ')
          ..write('schedule: $schedule, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $PlannedItemsTable extends PlannedItems
    with TableInfo<$PlannedItemsTable, PlannedItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlannedItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta(
    'exerciseId',
  );
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _progressionMeta = const VerificationMeta(
    'progression',
  );
  @override
  late final GeneratedColumn<String> progression = GeneratedColumn<String>(
    'progression',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _byWeekMeta = const VerificationMeta('byWeek');
  @override
  late final GeneratedColumn<String> byWeek = GeneratedColumn<String>(
    'by_week',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    position,
    exerciseId,
    title,
    target,
    progression,
    byWeek,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'planned_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlannedItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(
        _exerciseIdMeta,
        exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('progression')) {
      context.handle(
        _progressionMeta,
        progression.isAcceptableOrUnknown(
          data['progression']!,
          _progressionMeta,
        ),
      );
    }
    if (data.containsKey('by_week')) {
      context.handle(
        _byWeekMeta,
        byWeek.isAcceptableOrUnknown(data['by_week']!, _byWeekMeta),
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
  PlannedItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlannedItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      exerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      )!,
      progression: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}progression'],
      ),
      byWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}by_week'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  $PlannedItemsTable createAlias(String alias) {
    return $PlannedItemsTable(attachedDatabase, alias);
  }
}

class PlannedItemRow extends DataClass implements Insertable<PlannedItemRow> {
  final int id;
  final int sessionId;
  final int position;

  /// An exercise id, or null for a free item (a drill, a class).
  final String? exerciseId;
  final String title;

  /// JSON target: {kind: sets|time|distance|rounds|done, sets, reps, kg, rpe,
  /// seconds, meters, rounds, roundSeconds, restSeconds}.
  final String target;

  /// JSON progression or null: {what: kg|reps|sets|seconds|meters, step,
  /// everySessions, onlyIfCompleted, deloadEvery, deloadPct}.
  final String? progression;

  /// JSON list of targets, one per program week (null = not that week), for
  /// plans written week by week; overrides [target] and [progression].
  final String? byWeek;

  /// A coaching tip shown while doing it.
  final String notes;
  const PlannedItemRow({
    required this.id,
    required this.sessionId,
    required this.position,
    this.exerciseId,
    required this.title,
    required this.target,
    this.progression,
    this.byWeek,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<int>(sessionId);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || exerciseId != null) {
      map['exercise_id'] = Variable<String>(exerciseId);
    }
    map['title'] = Variable<String>(title);
    map['target'] = Variable<String>(target);
    if (!nullToAbsent || progression != null) {
      map['progression'] = Variable<String>(progression);
    }
    if (!nullToAbsent || byWeek != null) {
      map['by_week'] = Variable<String>(byWeek);
    }
    map['notes'] = Variable<String>(notes);
    return map;
  }

  PlannedItemsCompanion toCompanion(bool nullToAbsent) {
    return PlannedItemsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      position: Value(position),
      exerciseId: exerciseId == null && nullToAbsent
          ? const Value.absent()
          : Value(exerciseId),
      title: Value(title),
      target: Value(target),
      progression: progression == null && nullToAbsent
          ? const Value.absent()
          : Value(progression),
      byWeek: byWeek == null && nullToAbsent
          ? const Value.absent()
          : Value(byWeek),
      notes: Value(notes),
    );
  }

  factory PlannedItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlannedItemRow(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<int>(json['sessionId']),
      position: serializer.fromJson<int>(json['position']),
      exerciseId: serializer.fromJson<String?>(json['exerciseId']),
      title: serializer.fromJson<String>(json['title']),
      target: serializer.fromJson<String>(json['target']),
      progression: serializer.fromJson<String?>(json['progression']),
      byWeek: serializer.fromJson<String?>(json['byWeek']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<int>(sessionId),
      'position': serializer.toJson<int>(position),
      'exerciseId': serializer.toJson<String?>(exerciseId),
      'title': serializer.toJson<String>(title),
      'target': serializer.toJson<String>(target),
      'progression': serializer.toJson<String?>(progression),
      'byWeek': serializer.toJson<String?>(byWeek),
      'notes': serializer.toJson<String>(notes),
    };
  }

  PlannedItemRow copyWith({
    int? id,
    int? sessionId,
    int? position,
    Value<String?> exerciseId = const Value.absent(),
    String? title,
    String? target,
    Value<String?> progression = const Value.absent(),
    Value<String?> byWeek = const Value.absent(),
    String? notes,
  }) => PlannedItemRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    position: position ?? this.position,
    exerciseId: exerciseId.present ? exerciseId.value : this.exerciseId,
    title: title ?? this.title,
    target: target ?? this.target,
    progression: progression.present ? progression.value : this.progression,
    byWeek: byWeek.present ? byWeek.value : this.byWeek,
    notes: notes ?? this.notes,
  );
  PlannedItemRow copyWithCompanion(PlannedItemsCompanion data) {
    return PlannedItemRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      position: data.position.present ? data.position.value : this.position,
      exerciseId: data.exerciseId.present
          ? data.exerciseId.value
          : this.exerciseId,
      title: data.title.present ? data.title.value : this.title,
      target: data.target.present ? data.target.value : this.target,
      progression: data.progression.present
          ? data.progression.value
          : this.progression,
      byWeek: data.byWeek.present ? data.byWeek.value : this.byWeek,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlannedItemRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('title: $title, ')
          ..write('target: $target, ')
          ..write('progression: $progression, ')
          ..write('byWeek: $byWeek, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    position,
    exerciseId,
    title,
    target,
    progression,
    byWeek,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlannedItemRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.position == this.position &&
          other.exerciseId == this.exerciseId &&
          other.title == this.title &&
          other.target == this.target &&
          other.progression == this.progression &&
          other.byWeek == this.byWeek &&
          other.notes == this.notes);
}

class PlannedItemsCompanion extends UpdateCompanion<PlannedItemRow> {
  final Value<int> id;
  final Value<int> sessionId;
  final Value<int> position;
  final Value<String?> exerciseId;
  final Value<String> title;
  final Value<String> target;
  final Value<String?> progression;
  final Value<String?> byWeek;
  final Value<String> notes;
  const PlannedItemsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.position = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.title = const Value.absent(),
    this.target = const Value.absent(),
    this.progression = const Value.absent(),
    this.byWeek = const Value.absent(),
    this.notes = const Value.absent(),
  });
  PlannedItemsCompanion.insert({
    this.id = const Value.absent(),
    required int sessionId,
    required int position,
    this.exerciseId = const Value.absent(),
    required String title,
    required String target,
    this.progression = const Value.absent(),
    this.byWeek = const Value.absent(),
    this.notes = const Value.absent(),
  }) : sessionId = Value(sessionId),
       position = Value(position),
       title = Value(title),
       target = Value(target);
  static Insertable<PlannedItemRow> custom({
    Expression<int>? id,
    Expression<int>? sessionId,
    Expression<int>? position,
    Expression<String>? exerciseId,
    Expression<String>? title,
    Expression<String>? target,
    Expression<String>? progression,
    Expression<String>? byWeek,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (position != null) 'position': position,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (title != null) 'title': title,
      if (target != null) 'target': target,
      if (progression != null) 'progression': progression,
      if (byWeek != null) 'by_week': byWeek,
      if (notes != null) 'notes': notes,
    });
  }

  PlannedItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? sessionId,
    Value<int>? position,
    Value<String?>? exerciseId,
    Value<String>? title,
    Value<String>? target,
    Value<String?>? progression,
    Value<String?>? byWeek,
    Value<String>? notes,
  }) {
    return PlannedItemsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      position: position ?? this.position,
      exerciseId: exerciseId ?? this.exerciseId,
      title: title ?? this.title,
      target: target ?? this.target,
      progression: progression ?? this.progression,
      byWeek: byWeek ?? this.byWeek,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (progression.present) {
      map['progression'] = Variable<String>(progression.value);
    }
    if (byWeek.present) {
      map['by_week'] = Variable<String>(byWeek.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlannedItemsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('title: $title, ')
          ..write('target: $target, ')
          ..write('progression: $progression, ')
          ..write('byWeek: $byWeek, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $TrainingSessionsTable extends TrainingSessions
    with TableInfo<$TrainingSessionsTable, TrainingSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrainingSessionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _plannedIdMeta = const VerificationMeta(
    'plannedId',
  );
  @override
  late final GeneratedColumn<int> plannedId = GeneratedColumn<int>(
    'planned_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sportMeta = const VerificationMeta('sport');
  @override
  late final GeneratedColumn<String> sport = GeneratedColumn<String>(
    'sport',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<int> startUtc = GeneratedColumn<int>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<int> endUtc = GeneratedColumn<int>(
    'end_utc',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rpeMeta = const VerificationMeta('rpe');
  @override
  late final GeneratedColumn<double> rpe = GeneratedColumn<double>(
    'rpe',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
  static const VerificationMeta _extraMeta = const VerificationMeta('extra');
  @override
  late final GeneratedColumn<String> extra = GeneratedColumn<String>(
    'extra',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plannedId,
    sport,
    title,
    startUtc,
    endUtc,
    rpe,
    notes,
    extra,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'training_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrainingSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('planned_id')) {
      context.handle(
        _plannedIdMeta,
        plannedId.isAcceptableOrUnknown(data['planned_id']!, _plannedIdMeta),
      );
    }
    if (data.containsKey('sport')) {
      context.handle(
        _sportMeta,
        sport.isAcceptableOrUnknown(data['sport']!, _sportMeta),
      );
    } else if (isInserting) {
      context.missing(_sportMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_startUtcMeta);
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    }
    if (data.containsKey('rpe')) {
      context.handle(
        _rpeMeta,
        rpe.isAcceptableOrUnknown(data['rpe']!, _rpeMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('extra')) {
      context.handle(
        _extraMeta,
        extra.isAcceptableOrUnknown(data['extra']!, _extraMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrainingSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrainingSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      plannedId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_id'],
      ),
      sport: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sport'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_utc'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_utc'],
      ),
      rpe: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rpe'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      extra: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extra'],
      )!,
    );
  }

  @override
  $TrainingSessionsTable createAlias(String alias) {
    return $TrainingSessionsTable(attachedDatabase, alias);
  }
}

class TrainingSessionRow extends DataClass
    implements Insertable<TrainingSessionRow> {
  final int id;
  final int? plannedId;
  final String sport;
  final String title;
  final int startUtc;
  final int? endUtc;

  /// Session RPE 0–10 (Foster), asked at the end.
  final double? rpe;
  final String notes;

  /// Sport-specific JSON (rounds, route, laps, ...).
  final String extra;
  const TrainingSessionRow({
    required this.id,
    this.plannedId,
    required this.sport,
    required this.title,
    required this.startUtc,
    this.endUtc,
    this.rpe,
    required this.notes,
    required this.extra,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || plannedId != null) {
      map['planned_id'] = Variable<int>(plannedId);
    }
    map['sport'] = Variable<String>(sport);
    map['title'] = Variable<String>(title);
    map['start_utc'] = Variable<int>(startUtc);
    if (!nullToAbsent || endUtc != null) {
      map['end_utc'] = Variable<int>(endUtc);
    }
    if (!nullToAbsent || rpe != null) {
      map['rpe'] = Variable<double>(rpe);
    }
    map['notes'] = Variable<String>(notes);
    map['extra'] = Variable<String>(extra);
    return map;
  }

  TrainingSessionsCompanion toCompanion(bool nullToAbsent) {
    return TrainingSessionsCompanion(
      id: Value(id),
      plannedId: plannedId == null && nullToAbsent
          ? const Value.absent()
          : Value(plannedId),
      sport: Value(sport),
      title: Value(title),
      startUtc: Value(startUtc),
      endUtc: endUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(endUtc),
      rpe: rpe == null && nullToAbsent ? const Value.absent() : Value(rpe),
      notes: Value(notes),
      extra: Value(extra),
    );
  }

  factory TrainingSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrainingSessionRow(
      id: serializer.fromJson<int>(json['id']),
      plannedId: serializer.fromJson<int?>(json['plannedId']),
      sport: serializer.fromJson<String>(json['sport']),
      title: serializer.fromJson<String>(json['title']),
      startUtc: serializer.fromJson<int>(json['startUtc']),
      endUtc: serializer.fromJson<int?>(json['endUtc']),
      rpe: serializer.fromJson<double?>(json['rpe']),
      notes: serializer.fromJson<String>(json['notes']),
      extra: serializer.fromJson<String>(json['extra']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'plannedId': serializer.toJson<int?>(plannedId),
      'sport': serializer.toJson<String>(sport),
      'title': serializer.toJson<String>(title),
      'startUtc': serializer.toJson<int>(startUtc),
      'endUtc': serializer.toJson<int?>(endUtc),
      'rpe': serializer.toJson<double?>(rpe),
      'notes': serializer.toJson<String>(notes),
      'extra': serializer.toJson<String>(extra),
    };
  }

  TrainingSessionRow copyWith({
    int? id,
    Value<int?> plannedId = const Value.absent(),
    String? sport,
    String? title,
    int? startUtc,
    Value<int?> endUtc = const Value.absent(),
    Value<double?> rpe = const Value.absent(),
    String? notes,
    String? extra,
  }) => TrainingSessionRow(
    id: id ?? this.id,
    plannedId: plannedId.present ? plannedId.value : this.plannedId,
    sport: sport ?? this.sport,
    title: title ?? this.title,
    startUtc: startUtc ?? this.startUtc,
    endUtc: endUtc.present ? endUtc.value : this.endUtc,
    rpe: rpe.present ? rpe.value : this.rpe,
    notes: notes ?? this.notes,
    extra: extra ?? this.extra,
  );
  TrainingSessionRow copyWithCompanion(TrainingSessionsCompanion data) {
    return TrainingSessionRow(
      id: data.id.present ? data.id.value : this.id,
      plannedId: data.plannedId.present ? data.plannedId.value : this.plannedId,
      sport: data.sport.present ? data.sport.value : this.sport,
      title: data.title.present ? data.title.value : this.title,
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      rpe: data.rpe.present ? data.rpe.value : this.rpe,
      notes: data.notes.present ? data.notes.value : this.notes,
      extra: data.extra.present ? data.extra.value : this.extra,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrainingSessionRow(')
          ..write('id: $id, ')
          ..write('plannedId: $plannedId, ')
          ..write('sport: $sport, ')
          ..write('title: $title, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('rpe: $rpe, ')
          ..write('notes: $notes, ')
          ..write('extra: $extra')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    plannedId,
    sport,
    title,
    startUtc,
    endUtc,
    rpe,
    notes,
    extra,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrainingSessionRow &&
          other.id == this.id &&
          other.plannedId == this.plannedId &&
          other.sport == this.sport &&
          other.title == this.title &&
          other.startUtc == this.startUtc &&
          other.endUtc == this.endUtc &&
          other.rpe == this.rpe &&
          other.notes == this.notes &&
          other.extra == this.extra);
}

class TrainingSessionsCompanion extends UpdateCompanion<TrainingSessionRow> {
  final Value<int> id;
  final Value<int?> plannedId;
  final Value<String> sport;
  final Value<String> title;
  final Value<int> startUtc;
  final Value<int?> endUtc;
  final Value<double?> rpe;
  final Value<String> notes;
  final Value<String> extra;
  const TrainingSessionsCompanion({
    this.id = const Value.absent(),
    this.plannedId = const Value.absent(),
    this.sport = const Value.absent(),
    this.title = const Value.absent(),
    this.startUtc = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.rpe = const Value.absent(),
    this.notes = const Value.absent(),
    this.extra = const Value.absent(),
  });
  TrainingSessionsCompanion.insert({
    this.id = const Value.absent(),
    this.plannedId = const Value.absent(),
    required String sport,
    required String title,
    required int startUtc,
    this.endUtc = const Value.absent(),
    this.rpe = const Value.absent(),
    this.notes = const Value.absent(),
    this.extra = const Value.absent(),
  }) : sport = Value(sport),
       title = Value(title),
       startUtc = Value(startUtc);
  static Insertable<TrainingSessionRow> custom({
    Expression<int>? id,
    Expression<int>? plannedId,
    Expression<String>? sport,
    Expression<String>? title,
    Expression<int>? startUtc,
    Expression<int>? endUtc,
    Expression<double>? rpe,
    Expression<String>? notes,
    Expression<String>? extra,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plannedId != null) 'planned_id': plannedId,
      if (sport != null) 'sport': sport,
      if (title != null) 'title': title,
      if (startUtc != null) 'start_utc': startUtc,
      if (endUtc != null) 'end_utc': endUtc,
      if (rpe != null) 'rpe': rpe,
      if (notes != null) 'notes': notes,
      if (extra != null) 'extra': extra,
    });
  }

  TrainingSessionsCompanion copyWith({
    Value<int>? id,
    Value<int?>? plannedId,
    Value<String>? sport,
    Value<String>? title,
    Value<int>? startUtc,
    Value<int?>? endUtc,
    Value<double?>? rpe,
    Value<String>? notes,
    Value<String>? extra,
  }) {
    return TrainingSessionsCompanion(
      id: id ?? this.id,
      plannedId: plannedId ?? this.plannedId,
      sport: sport ?? this.sport,
      title: title ?? this.title,
      startUtc: startUtc ?? this.startUtc,
      endUtc: endUtc ?? this.endUtc,
      rpe: rpe ?? this.rpe,
      notes: notes ?? this.notes,
      extra: extra ?? this.extra,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (plannedId.present) {
      map['planned_id'] = Variable<int>(plannedId.value);
    }
    if (sport.present) {
      map['sport'] = Variable<String>(sport.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startUtc.present) {
      map['start_utc'] = Variable<int>(startUtc.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<int>(endUtc.value);
    }
    if (rpe.present) {
      map['rpe'] = Variable<double>(rpe.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (extra.present) {
      map['extra'] = Variable<String>(extra.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrainingSessionsCompanion(')
          ..write('id: $id, ')
          ..write('plannedId: $plannedId, ')
          ..write('sport: $sport, ')
          ..write('title: $title, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('rpe: $rpe, ')
          ..write('notes: $notes, ')
          ..write('extra: $extra')
          ..write(')'))
        .toString();
  }
}

class $SetLogsTable extends SetLogs with TableInfo<$SetLogsTable, SetLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SetLogsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta(
    'exerciseId',
  );
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _setIndexMeta = const VerificationMeta(
    'setIndex',
  );
  @override
  late final GeneratedColumn<int> setIndex = GeneratedColumn<int>(
    'set_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kgMeta = const VerificationMeta('kg');
  @override
  late final GeneratedColumn<double> kg = GeneratedColumn<double>(
    'kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secondsMeta = const VerificationMeta(
    'seconds',
  );
  @override
  late final GeneratedColumn<int> seconds = GeneratedColumn<int>(
    'seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metersMeta = const VerificationMeta('meters');
  @override
  late final GeneratedColumn<double> meters = GeneratedColumn<double>(
    'meters',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rpeMeta = const VerificationMeta('rpe');
  @override
  late final GeneratedColumn<double> rpe = GeneratedColumn<double>(
    'rpe',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _warmupMeta = const VerificationMeta('warmup');
  @override
  late final GeneratedColumn<bool> warmup = GeneratedColumn<bool>(
    'warmup',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("warmup" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _loggedAtUtcMeta = const VerificationMeta(
    'loggedAtUtc',
  );
  @override
  late final GeneratedColumn<int> loggedAtUtc = GeneratedColumn<int>(
    'logged_at_utc',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    itemId,
    exerciseId,
    title,
    position,
    setIndex,
    reps,
    kg,
    seconds,
    meters,
    rpe,
    warmup,
    done,
    loggedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'set_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SetLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    }
    if (data.containsKey('exercise_id')) {
      context.handle(
        _exerciseIdMeta,
        exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('set_index')) {
      context.handle(
        _setIndexMeta,
        setIndex.isAcceptableOrUnknown(data['set_index']!, _setIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_setIndexMeta);
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    }
    if (data.containsKey('kg')) {
      context.handle(_kgMeta, kg.isAcceptableOrUnknown(data['kg']!, _kgMeta));
    }
    if (data.containsKey('seconds')) {
      context.handle(
        _secondsMeta,
        seconds.isAcceptableOrUnknown(data['seconds']!, _secondsMeta),
      );
    }
    if (data.containsKey('meters')) {
      context.handle(
        _metersMeta,
        meters.isAcceptableOrUnknown(data['meters']!, _metersMeta),
      );
    }
    if (data.containsKey('rpe')) {
      context.handle(
        _rpeMeta,
        rpe.isAcceptableOrUnknown(data['rpe']!, _rpeMeta),
      );
    }
    if (data.containsKey('warmup')) {
      context.handle(
        _warmupMeta,
        warmup.isAcceptableOrUnknown(data['warmup']!, _warmupMeta),
      );
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('logged_at_utc')) {
      context.handle(
        _loggedAtUtcMeta,
        loggedAtUtc.isAcceptableOrUnknown(
          data['logged_at_utc']!,
          _loggedAtUtcMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SetLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SetLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_id'],
      ),
      exerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      setIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}set_index'],
      )!,
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      ),
      kg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kg'],
      ),
      seconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seconds'],
      ),
      meters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}meters'],
      ),
      rpe: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rpe'],
      ),
      warmup: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}warmup'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      loggedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}logged_at_utc'],
      ),
    );
  }

  @override
  $SetLogsTable createAlias(String alias) {
    return $SetLogsTable(attachedDatabase, alias);
  }
}

class SetLogRow extends DataClass implements Insertable<SetLogRow> {
  final int id;
  final int sessionId;
  final int? itemId;
  final String? exerciseId;
  final String title;
  final int position;
  final int setIndex;
  final int? reps;
  final double? kg;
  final int? seconds;
  final double? meters;
  final double? rpe;
  final bool warmup;
  final bool done;
  final int? loggedAtUtc;
  const SetLogRow({
    required this.id,
    required this.sessionId,
    this.itemId,
    this.exerciseId,
    required this.title,
    required this.position,
    required this.setIndex,
    this.reps,
    this.kg,
    this.seconds,
    this.meters,
    this.rpe,
    required this.warmup,
    required this.done,
    this.loggedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<int>(sessionId);
    if (!nullToAbsent || itemId != null) {
      map['item_id'] = Variable<int>(itemId);
    }
    if (!nullToAbsent || exerciseId != null) {
      map['exercise_id'] = Variable<String>(exerciseId);
    }
    map['title'] = Variable<String>(title);
    map['position'] = Variable<int>(position);
    map['set_index'] = Variable<int>(setIndex);
    if (!nullToAbsent || reps != null) {
      map['reps'] = Variable<int>(reps);
    }
    if (!nullToAbsent || kg != null) {
      map['kg'] = Variable<double>(kg);
    }
    if (!nullToAbsent || seconds != null) {
      map['seconds'] = Variable<int>(seconds);
    }
    if (!nullToAbsent || meters != null) {
      map['meters'] = Variable<double>(meters);
    }
    if (!nullToAbsent || rpe != null) {
      map['rpe'] = Variable<double>(rpe);
    }
    map['warmup'] = Variable<bool>(warmup);
    map['done'] = Variable<bool>(done);
    if (!nullToAbsent || loggedAtUtc != null) {
      map['logged_at_utc'] = Variable<int>(loggedAtUtc);
    }
    return map;
  }

  SetLogsCompanion toCompanion(bool nullToAbsent) {
    return SetLogsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      itemId: itemId == null && nullToAbsent
          ? const Value.absent()
          : Value(itemId),
      exerciseId: exerciseId == null && nullToAbsent
          ? const Value.absent()
          : Value(exerciseId),
      title: Value(title),
      position: Value(position),
      setIndex: Value(setIndex),
      reps: reps == null && nullToAbsent ? const Value.absent() : Value(reps),
      kg: kg == null && nullToAbsent ? const Value.absent() : Value(kg),
      seconds: seconds == null && nullToAbsent
          ? const Value.absent()
          : Value(seconds),
      meters: meters == null && nullToAbsent
          ? const Value.absent()
          : Value(meters),
      rpe: rpe == null && nullToAbsent ? const Value.absent() : Value(rpe),
      warmup: Value(warmup),
      done: Value(done),
      loggedAtUtc: loggedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAtUtc),
    );
  }

  factory SetLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SetLogRow(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<int>(json['sessionId']),
      itemId: serializer.fromJson<int?>(json['itemId']),
      exerciseId: serializer.fromJson<String?>(json['exerciseId']),
      title: serializer.fromJson<String>(json['title']),
      position: serializer.fromJson<int>(json['position']),
      setIndex: serializer.fromJson<int>(json['setIndex']),
      reps: serializer.fromJson<int?>(json['reps']),
      kg: serializer.fromJson<double?>(json['kg']),
      seconds: serializer.fromJson<int?>(json['seconds']),
      meters: serializer.fromJson<double?>(json['meters']),
      rpe: serializer.fromJson<double?>(json['rpe']),
      warmup: serializer.fromJson<bool>(json['warmup']),
      done: serializer.fromJson<bool>(json['done']),
      loggedAtUtc: serializer.fromJson<int?>(json['loggedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<int>(sessionId),
      'itemId': serializer.toJson<int?>(itemId),
      'exerciseId': serializer.toJson<String?>(exerciseId),
      'title': serializer.toJson<String>(title),
      'position': serializer.toJson<int>(position),
      'setIndex': serializer.toJson<int>(setIndex),
      'reps': serializer.toJson<int?>(reps),
      'kg': serializer.toJson<double?>(kg),
      'seconds': serializer.toJson<int?>(seconds),
      'meters': serializer.toJson<double?>(meters),
      'rpe': serializer.toJson<double?>(rpe),
      'warmup': serializer.toJson<bool>(warmup),
      'done': serializer.toJson<bool>(done),
      'loggedAtUtc': serializer.toJson<int?>(loggedAtUtc),
    };
  }

  SetLogRow copyWith({
    int? id,
    int? sessionId,
    Value<int?> itemId = const Value.absent(),
    Value<String?> exerciseId = const Value.absent(),
    String? title,
    int? position,
    int? setIndex,
    Value<int?> reps = const Value.absent(),
    Value<double?> kg = const Value.absent(),
    Value<int?> seconds = const Value.absent(),
    Value<double?> meters = const Value.absent(),
    Value<double?> rpe = const Value.absent(),
    bool? warmup,
    bool? done,
    Value<int?> loggedAtUtc = const Value.absent(),
  }) => SetLogRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    itemId: itemId.present ? itemId.value : this.itemId,
    exerciseId: exerciseId.present ? exerciseId.value : this.exerciseId,
    title: title ?? this.title,
    position: position ?? this.position,
    setIndex: setIndex ?? this.setIndex,
    reps: reps.present ? reps.value : this.reps,
    kg: kg.present ? kg.value : this.kg,
    seconds: seconds.present ? seconds.value : this.seconds,
    meters: meters.present ? meters.value : this.meters,
    rpe: rpe.present ? rpe.value : this.rpe,
    warmup: warmup ?? this.warmup,
    done: done ?? this.done,
    loggedAtUtc: loggedAtUtc.present ? loggedAtUtc.value : this.loggedAtUtc,
  );
  SetLogRow copyWithCompanion(SetLogsCompanion data) {
    return SetLogRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      exerciseId: data.exerciseId.present
          ? data.exerciseId.value
          : this.exerciseId,
      title: data.title.present ? data.title.value : this.title,
      position: data.position.present ? data.position.value : this.position,
      setIndex: data.setIndex.present ? data.setIndex.value : this.setIndex,
      reps: data.reps.present ? data.reps.value : this.reps,
      kg: data.kg.present ? data.kg.value : this.kg,
      seconds: data.seconds.present ? data.seconds.value : this.seconds,
      meters: data.meters.present ? data.meters.value : this.meters,
      rpe: data.rpe.present ? data.rpe.value : this.rpe,
      warmup: data.warmup.present ? data.warmup.value : this.warmup,
      done: data.done.present ? data.done.value : this.done,
      loggedAtUtc: data.loggedAtUtc.present
          ? data.loggedAtUtc.value
          : this.loggedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SetLogRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('itemId: $itemId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('setIndex: $setIndex, ')
          ..write('reps: $reps, ')
          ..write('kg: $kg, ')
          ..write('seconds: $seconds, ')
          ..write('meters: $meters, ')
          ..write('rpe: $rpe, ')
          ..write('warmup: $warmup, ')
          ..write('done: $done, ')
          ..write('loggedAtUtc: $loggedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    itemId,
    exerciseId,
    title,
    position,
    setIndex,
    reps,
    kg,
    seconds,
    meters,
    rpe,
    warmup,
    done,
    loggedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SetLogRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.itemId == this.itemId &&
          other.exerciseId == this.exerciseId &&
          other.title == this.title &&
          other.position == this.position &&
          other.setIndex == this.setIndex &&
          other.reps == this.reps &&
          other.kg == this.kg &&
          other.seconds == this.seconds &&
          other.meters == this.meters &&
          other.rpe == this.rpe &&
          other.warmup == this.warmup &&
          other.done == this.done &&
          other.loggedAtUtc == this.loggedAtUtc);
}

class SetLogsCompanion extends UpdateCompanion<SetLogRow> {
  final Value<int> id;
  final Value<int> sessionId;
  final Value<int?> itemId;
  final Value<String?> exerciseId;
  final Value<String> title;
  final Value<int> position;
  final Value<int> setIndex;
  final Value<int?> reps;
  final Value<double?> kg;
  final Value<int?> seconds;
  final Value<double?> meters;
  final Value<double?> rpe;
  final Value<bool> warmup;
  final Value<bool> done;
  final Value<int?> loggedAtUtc;
  const SetLogsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.title = const Value.absent(),
    this.position = const Value.absent(),
    this.setIndex = const Value.absent(),
    this.reps = const Value.absent(),
    this.kg = const Value.absent(),
    this.seconds = const Value.absent(),
    this.meters = const Value.absent(),
    this.rpe = const Value.absent(),
    this.warmup = const Value.absent(),
    this.done = const Value.absent(),
    this.loggedAtUtc = const Value.absent(),
  });
  SetLogsCompanion.insert({
    this.id = const Value.absent(),
    required int sessionId,
    this.itemId = const Value.absent(),
    this.exerciseId = const Value.absent(),
    required String title,
    required int position,
    required int setIndex,
    this.reps = const Value.absent(),
    this.kg = const Value.absent(),
    this.seconds = const Value.absent(),
    this.meters = const Value.absent(),
    this.rpe = const Value.absent(),
    this.warmup = const Value.absent(),
    this.done = const Value.absent(),
    this.loggedAtUtc = const Value.absent(),
  }) : sessionId = Value(sessionId),
       title = Value(title),
       position = Value(position),
       setIndex = Value(setIndex);
  static Insertable<SetLogRow> custom({
    Expression<int>? id,
    Expression<int>? sessionId,
    Expression<int>? itemId,
    Expression<String>? exerciseId,
    Expression<String>? title,
    Expression<int>? position,
    Expression<int>? setIndex,
    Expression<int>? reps,
    Expression<double>? kg,
    Expression<int>? seconds,
    Expression<double>? meters,
    Expression<double>? rpe,
    Expression<bool>? warmup,
    Expression<bool>? done,
    Expression<int>? loggedAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (itemId != null) 'item_id': itemId,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (title != null) 'title': title,
      if (position != null) 'position': position,
      if (setIndex != null) 'set_index': setIndex,
      if (reps != null) 'reps': reps,
      if (kg != null) 'kg': kg,
      if (seconds != null) 'seconds': seconds,
      if (meters != null) 'meters': meters,
      if (rpe != null) 'rpe': rpe,
      if (warmup != null) 'warmup': warmup,
      if (done != null) 'done': done,
      if (loggedAtUtc != null) 'logged_at_utc': loggedAtUtc,
    });
  }

  SetLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? sessionId,
    Value<int?>? itemId,
    Value<String?>? exerciseId,
    Value<String>? title,
    Value<int>? position,
    Value<int>? setIndex,
    Value<int?>? reps,
    Value<double?>? kg,
    Value<int?>? seconds,
    Value<double?>? meters,
    Value<double?>? rpe,
    Value<bool>? warmup,
    Value<bool>? done,
    Value<int?>? loggedAtUtc,
  }) {
    return SetLogsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      itemId: itemId ?? this.itemId,
      exerciseId: exerciseId ?? this.exerciseId,
      title: title ?? this.title,
      position: position ?? this.position,
      setIndex: setIndex ?? this.setIndex,
      reps: reps ?? this.reps,
      kg: kg ?? this.kg,
      seconds: seconds ?? this.seconds,
      meters: meters ?? this.meters,
      rpe: rpe ?? this.rpe,
      warmup: warmup ?? this.warmup,
      done: done ?? this.done,
      loggedAtUtc: loggedAtUtc ?? this.loggedAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (setIndex.present) {
      map['set_index'] = Variable<int>(setIndex.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (kg.present) {
      map['kg'] = Variable<double>(kg.value);
    }
    if (seconds.present) {
      map['seconds'] = Variable<int>(seconds.value);
    }
    if (meters.present) {
      map['meters'] = Variable<double>(meters.value);
    }
    if (rpe.present) {
      map['rpe'] = Variable<double>(rpe.value);
    }
    if (warmup.present) {
      map['warmup'] = Variable<bool>(warmup.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (loggedAtUtc.present) {
      map['logged_at_utc'] = Variable<int>(loggedAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SetLogsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('itemId: $itemId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('setIndex: $setIndex, ')
          ..write('reps: $reps, ')
          ..write('kg: $kg, ')
          ..write('seconds: $seconds, ')
          ..write('meters: $meters, ')
          ..write('rpe: $rpe, ')
          ..write('warmup: $warmup, ')
          ..write('done: $done, ')
          ..write('loggedAtUtc: $loggedAtUtc')
          ..write(')'))
        .toString();
  }
}

class $RoutesTable extends Routes with TableInfo<$RoutesTable, RouteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoutesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sportMeta = const VerificationMeta('sport');
  @override
  late final GeneratedColumn<String> sport = GeneratedColumn<String>(
    'sport',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _pointsMeta = const VerificationMeta('points');
  @override
  late final GeneratedColumn<String> points = GeneratedColumn<String>(
    'points',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metersMeta = const VerificationMeta('meters');
  @override
  late final GeneratedColumn<double> meters = GeneratedColumn<double>(
    'meters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('drawn'),
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    sport,
    points,
    meters,
    source,
    createdAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<RouteRow> instance, {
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
    if (data.containsKey('sport')) {
      context.handle(
        _sportMeta,
        sport.isAcceptableOrUnknown(data['sport']!, _sportMeta),
      );
    }
    if (data.containsKey('points')) {
      context.handle(
        _pointsMeta,
        points.isAcceptableOrUnknown(data['points']!, _pointsMeta),
      );
    } else if (isInserting) {
      context.missing(_pointsMeta);
    }
    if (data.containsKey('meters')) {
      context.handle(
        _metersMeta,
        meters.isAcceptableOrUnknown(data['meters']!, _metersMeta),
      );
    } else if (isInserting) {
      context.missing(_metersMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RouteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RouteRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sport: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sport'],
      )!,
      points: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}points'],
      )!,
      meters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}meters'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $RoutesTable createAlias(String alias) {
    return $RoutesTable(attachedDatabase, alias);
  }
}

class RouteRow extends DataClass implements Insertable<RouteRow> {
  final int id;
  final String name;

  /// run, walk, ride, or '' for any.
  final String sport;

  /// JSON list of [lat, lon] pairs, in order.
  final String points;

  /// Length along the points, metres.
  final double meters;

  /// drawn or gpx.
  final String source;
  final int createdAtUtc;
  const RouteRow({
    required this.id,
    required this.name,
    required this.sport,
    required this.points,
    required this.meters,
    required this.source,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['sport'] = Variable<String>(sport);
    map['points'] = Variable<String>(points);
    map['meters'] = Variable<double>(meters);
    map['source'] = Variable<String>(source);
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    return map;
  }

  RoutesCompanion toCompanion(bool nullToAbsent) {
    return RoutesCompanion(
      id: Value(id),
      name: Value(name),
      sport: Value(sport),
      points: Value(points),
      meters: Value(meters),
      source: Value(source),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory RouteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RouteRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      sport: serializer.fromJson<String>(json['sport']),
      points: serializer.fromJson<String>(json['points']),
      meters: serializer.fromJson<double>(json['meters']),
      source: serializer.fromJson<String>(json['source']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'sport': serializer.toJson<String>(sport),
      'points': serializer.toJson<String>(points),
      'meters': serializer.toJson<double>(meters),
      'source': serializer.toJson<String>(source),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
    };
  }

  RouteRow copyWith({
    int? id,
    String? name,
    String? sport,
    String? points,
    double? meters,
    String? source,
    int? createdAtUtc,
  }) => RouteRow(
    id: id ?? this.id,
    name: name ?? this.name,
    sport: sport ?? this.sport,
    points: points ?? this.points,
    meters: meters ?? this.meters,
    source: source ?? this.source,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  RouteRow copyWithCompanion(RoutesCompanion data) {
    return RouteRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      sport: data.sport.present ? data.sport.value : this.sport,
      points: data.points.present ? data.points.value : this.points,
      meters: data.meters.present ? data.meters.value : this.meters,
      source: data.source.present ? data.source.value : this.source,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RouteRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sport: $sport, ')
          ..write('points: $points, ')
          ..write('meters: $meters, ')
          ..write('source: $source, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, sport, points, meters, source, createdAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RouteRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.sport == this.sport &&
          other.points == this.points &&
          other.meters == this.meters &&
          other.source == this.source &&
          other.createdAtUtc == this.createdAtUtc);
}

class RoutesCompanion extends UpdateCompanion<RouteRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> sport;
  final Value<String> points;
  final Value<double> meters;
  final Value<String> source;
  final Value<int> createdAtUtc;
  const RoutesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.sport = const Value.absent(),
    this.points = const Value.absent(),
    this.meters = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
  });
  RoutesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.sport = const Value.absent(),
    required String points,
    required double meters,
    this.source = const Value.absent(),
    required int createdAtUtc,
  }) : name = Value(name),
       points = Value(points),
       meters = Value(meters),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<RouteRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? sport,
    Expression<String>? points,
    Expression<double>? meters,
    Expression<String>? source,
    Expression<int>? createdAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (sport != null) 'sport': sport,
      if (points != null) 'points': points,
      if (meters != null) 'meters': meters,
      if (source != null) 'source': source,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
    });
  }

  RoutesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? sport,
    Value<String>? points,
    Value<double>? meters,
    Value<String>? source,
    Value<int>? createdAtUtc,
  }) {
    return RoutesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      sport: sport ?? this.sport,
      points: points ?? this.points,
      meters: meters ?? this.meters,
      source: source ?? this.source,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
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
    if (sport.present) {
      map['sport'] = Variable<String>(sport.value);
    }
    if (points.present) {
      map['points'] = Variable<String>(points.value);
    }
    if (meters.present) {
      map['meters'] = Variable<double>(meters.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sport: $sport, ')
          ..write('points: $points, ')
          ..write('meters: $meters, ')
          ..write('source: $source, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }
}

class $MotionSecondsTable extends MotionSeconds
    with TableInfo<$MotionSecondsTable, MotionSecondRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MotionSecondsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _tsEpochMeta = const VerificationMeta(
    'tsEpoch',
  );
  @override
  late final GeneratedColumn<int> tsEpoch = GeneratedColumn<int>(
    'ts_epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countsPerGMeta = const VerificationMeta(
    'countsPerG',
  );
  @override
  late final GeneratedColumn<double> countsPerG = GeneratedColumn<double>(
    'counts_per_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _samplesMeta = const VerificationMeta(
    'samples',
  );
  @override
  late final GeneratedColumn<Uint8List> samples = GeneratedColumn<Uint8List>(
    'samples',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    tsEpoch,
    count,
    countsPerG,
    samples,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'motion_seconds';
  @override
  VerificationContext validateIntegrity(
    Insertable<MotionSecondRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('ts_epoch')) {
      context.handle(
        _tsEpochMeta,
        tsEpoch.isAcceptableOrUnknown(data['ts_epoch']!, _tsEpochMeta),
      );
    } else if (isInserting) {
      context.missing(_tsEpochMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    if (data.containsKey('counts_per_g')) {
      context.handle(
        _countsPerGMeta,
        countsPerG.isAcceptableOrUnknown(
          data['counts_per_g']!,
          _countsPerGMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countsPerGMeta);
    }
    if (data.containsKey('samples')) {
      context.handle(
        _samplesMeta,
        samples.isAcceptableOrUnknown(data['samples']!, _samplesMeta),
      );
    } else if (isInserting) {
      context.missing(_samplesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId, tsEpoch};
  @override
  MotionSecondRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MotionSecondRow(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      tsEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ts_epoch'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      countsPerG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}counts_per_g'],
      )!,
      samples: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}samples'],
      )!,
    );
  }

  @override
  $MotionSecondsTable createAlias(String alias) {
    return $MotionSecondsTable(attachedDatabase, alias);
  }
}

class MotionSecondRow extends DataClass implements Insertable<MotionSecondRow> {
  final String deviceId;

  /// The strap's own second (unix seconds).
  final int tsEpoch;

  /// Samples per axis in [samples] (100 on WHOOP 4.0).
  final int count;

  /// Raw counts per g (4096 on both generations).
  final double countsPerG;
  final Uint8List samples;
  const MotionSecondRow({
    required this.deviceId,
    required this.tsEpoch,
    required this.count,
    required this.countsPerG,
    required this.samples,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['ts_epoch'] = Variable<int>(tsEpoch);
    map['count'] = Variable<int>(count);
    map['counts_per_g'] = Variable<double>(countsPerG);
    map['samples'] = Variable<Uint8List>(samples);
    return map;
  }

  MotionSecondsCompanion toCompanion(bool nullToAbsent) {
    return MotionSecondsCompanion(
      deviceId: Value(deviceId),
      tsEpoch: Value(tsEpoch),
      count: Value(count),
      countsPerG: Value(countsPerG),
      samples: Value(samples),
    );
  }

  factory MotionSecondRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MotionSecondRow(
      deviceId: serializer.fromJson<String>(json['deviceId']),
      tsEpoch: serializer.fromJson<int>(json['tsEpoch']),
      count: serializer.fromJson<int>(json['count']),
      countsPerG: serializer.fromJson<double>(json['countsPerG']),
      samples: serializer.fromJson<Uint8List>(json['samples']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceId': serializer.toJson<String>(deviceId),
      'tsEpoch': serializer.toJson<int>(tsEpoch),
      'count': serializer.toJson<int>(count),
      'countsPerG': serializer.toJson<double>(countsPerG),
      'samples': serializer.toJson<Uint8List>(samples),
    };
  }

  MotionSecondRow copyWith({
    String? deviceId,
    int? tsEpoch,
    int? count,
    double? countsPerG,
    Uint8List? samples,
  }) => MotionSecondRow(
    deviceId: deviceId ?? this.deviceId,
    tsEpoch: tsEpoch ?? this.tsEpoch,
    count: count ?? this.count,
    countsPerG: countsPerG ?? this.countsPerG,
    samples: samples ?? this.samples,
  );
  MotionSecondRow copyWithCompanion(MotionSecondsCompanion data) {
    return MotionSecondRow(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      tsEpoch: data.tsEpoch.present ? data.tsEpoch.value : this.tsEpoch,
      count: data.count.present ? data.count.value : this.count,
      countsPerG: data.countsPerG.present
          ? data.countsPerG.value
          : this.countsPerG,
      samples: data.samples.present ? data.samples.value : this.samples,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MotionSecondRow(')
          ..write('deviceId: $deviceId, ')
          ..write('tsEpoch: $tsEpoch, ')
          ..write('count: $count, ')
          ..write('countsPerG: $countsPerG, ')
          ..write('samples: $samples')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceId,
    tsEpoch,
    count,
    countsPerG,
    $driftBlobEquality.hash(samples),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MotionSecondRow &&
          other.deviceId == this.deviceId &&
          other.tsEpoch == this.tsEpoch &&
          other.count == this.count &&
          other.countsPerG == this.countsPerG &&
          $driftBlobEquality.equals(other.samples, this.samples));
}

class MotionSecondsCompanion extends UpdateCompanion<MotionSecondRow> {
  final Value<String> deviceId;
  final Value<int> tsEpoch;
  final Value<int> count;
  final Value<double> countsPerG;
  final Value<Uint8List> samples;
  final Value<int> rowid;
  const MotionSecondsCompanion({
    this.deviceId = const Value.absent(),
    this.tsEpoch = const Value.absent(),
    this.count = const Value.absent(),
    this.countsPerG = const Value.absent(),
    this.samples = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MotionSecondsCompanion.insert({
    required String deviceId,
    required int tsEpoch,
    required int count,
    required double countsPerG,
    required Uint8List samples,
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId),
       tsEpoch = Value(tsEpoch),
       count = Value(count),
       countsPerG = Value(countsPerG),
       samples = Value(samples);
  static Insertable<MotionSecondRow> custom({
    Expression<String>? deviceId,
    Expression<int>? tsEpoch,
    Expression<int>? count,
    Expression<double>? countsPerG,
    Expression<Uint8List>? samples,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (tsEpoch != null) 'ts_epoch': tsEpoch,
      if (count != null) 'count': count,
      if (countsPerG != null) 'counts_per_g': countsPerG,
      if (samples != null) 'samples': samples,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MotionSecondsCompanion copyWith({
    Value<String>? deviceId,
    Value<int>? tsEpoch,
    Value<int>? count,
    Value<double>? countsPerG,
    Value<Uint8List>? samples,
    Value<int>? rowid,
  }) {
    return MotionSecondsCompanion(
      deviceId: deviceId ?? this.deviceId,
      tsEpoch: tsEpoch ?? this.tsEpoch,
      count: count ?? this.count,
      countsPerG: countsPerG ?? this.countsPerG,
      samples: samples ?? this.samples,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (tsEpoch.present) {
      map['ts_epoch'] = Variable<int>(tsEpoch.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (countsPerG.present) {
      map['counts_per_g'] = Variable<double>(countsPerG.value);
    }
    if (samples.present) {
      map['samples'] = Variable<Uint8List>(samples.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MotionSecondsCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('tsEpoch: $tsEpoch, ')
          ..write('count: $count, ')
          ..write('countsPerG: $countsPerG, ')
          ..write('samples: $samples, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MotionCapturesTable extends MotionCaptures
    with TableInfo<$MotionCapturesTable, MotionCaptureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MotionCapturesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<int> startUtc = GeneratedColumn<int>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<int> endUtc = GeneratedColumn<int>(
    'end_utc',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stopReasonMeta = const VerificationMeta(
    'stopReason',
  );
  @override
  late final GeneratedColumn<String> stopReason = GeneratedColumn<String>(
    'stop_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secondsMeta = const VerificationMeta(
    'seconds',
  );
  @override
  late final GeneratedColumn<int> seconds = GeneratedColumn<int>(
    'seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deviceId,
    startUtc,
    endUtc,
    stopReason,
    seconds,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'motion_captures';
  @override
  VerificationContext validateIntegrity(
    Insertable<MotionCaptureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_startUtcMeta);
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    }
    if (data.containsKey('stop_reason')) {
      context.handle(
        _stopReasonMeta,
        stopReason.isAcceptableOrUnknown(data['stop_reason']!, _stopReasonMeta),
      );
    }
    if (data.containsKey('seconds')) {
      context.handle(
        _secondsMeta,
        seconds.isAcceptableOrUnknown(data['seconds']!, _secondsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MotionCaptureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MotionCaptureRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_utc'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_utc'],
      ),
      stopReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stop_reason'],
      ),
      seconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seconds'],
      )!,
    );
  }

  @override
  $MotionCapturesTable createAlias(String alias) {
    return $MotionCapturesTable(attachedDatabase, alias);
  }
}

class MotionCaptureRow extends DataClass
    implements Insertable<MotionCaptureRow> {
  final int id;
  final String deviceId;
  final int startUtc;
  final int? endUtc;

  /// Why it ended: settled, cap, disconnected, off.
  final String? stopReason;
  final int seconds;
  const MotionCaptureRow({
    required this.id,
    required this.deviceId,
    required this.startUtc,
    this.endUtc,
    this.stopReason,
    required this.seconds,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['device_id'] = Variable<String>(deviceId);
    map['start_utc'] = Variable<int>(startUtc);
    if (!nullToAbsent || endUtc != null) {
      map['end_utc'] = Variable<int>(endUtc);
    }
    if (!nullToAbsent || stopReason != null) {
      map['stop_reason'] = Variable<String>(stopReason);
    }
    map['seconds'] = Variable<int>(seconds);
    return map;
  }

  MotionCapturesCompanion toCompanion(bool nullToAbsent) {
    return MotionCapturesCompanion(
      id: Value(id),
      deviceId: Value(deviceId),
      startUtc: Value(startUtc),
      endUtc: endUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(endUtc),
      stopReason: stopReason == null && nullToAbsent
          ? const Value.absent()
          : Value(stopReason),
      seconds: Value(seconds),
    );
  }

  factory MotionCaptureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MotionCaptureRow(
      id: serializer.fromJson<int>(json['id']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      startUtc: serializer.fromJson<int>(json['startUtc']),
      endUtc: serializer.fromJson<int?>(json['endUtc']),
      stopReason: serializer.fromJson<String?>(json['stopReason']),
      seconds: serializer.fromJson<int>(json['seconds']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deviceId': serializer.toJson<String>(deviceId),
      'startUtc': serializer.toJson<int>(startUtc),
      'endUtc': serializer.toJson<int?>(endUtc),
      'stopReason': serializer.toJson<String?>(stopReason),
      'seconds': serializer.toJson<int>(seconds),
    };
  }

  MotionCaptureRow copyWith({
    int? id,
    String? deviceId,
    int? startUtc,
    Value<int?> endUtc = const Value.absent(),
    Value<String?> stopReason = const Value.absent(),
    int? seconds,
  }) => MotionCaptureRow(
    id: id ?? this.id,
    deviceId: deviceId ?? this.deviceId,
    startUtc: startUtc ?? this.startUtc,
    endUtc: endUtc.present ? endUtc.value : this.endUtc,
    stopReason: stopReason.present ? stopReason.value : this.stopReason,
    seconds: seconds ?? this.seconds,
  );
  MotionCaptureRow copyWithCompanion(MotionCapturesCompanion data) {
    return MotionCaptureRow(
      id: data.id.present ? data.id.value : this.id,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      stopReason: data.stopReason.present
          ? data.stopReason.value
          : this.stopReason,
      seconds: data.seconds.present ? data.seconds.value : this.seconds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MotionCaptureRow(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('stopReason: $stopReason, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deviceId, startUtc, endUtc, stopReason, seconds);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MotionCaptureRow &&
          other.id == this.id &&
          other.deviceId == this.deviceId &&
          other.startUtc == this.startUtc &&
          other.endUtc == this.endUtc &&
          other.stopReason == this.stopReason &&
          other.seconds == this.seconds);
}

class MotionCapturesCompanion extends UpdateCompanion<MotionCaptureRow> {
  final Value<int> id;
  final Value<String> deviceId;
  final Value<int> startUtc;
  final Value<int?> endUtc;
  final Value<String?> stopReason;
  final Value<int> seconds;
  const MotionCapturesCompanion({
    this.id = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.startUtc = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.stopReason = const Value.absent(),
    this.seconds = const Value.absent(),
  });
  MotionCapturesCompanion.insert({
    this.id = const Value.absent(),
    required String deviceId,
    required int startUtc,
    this.endUtc = const Value.absent(),
    this.stopReason = const Value.absent(),
    this.seconds = const Value.absent(),
  }) : deviceId = Value(deviceId),
       startUtc = Value(startUtc);
  static Insertable<MotionCaptureRow> custom({
    Expression<int>? id,
    Expression<String>? deviceId,
    Expression<int>? startUtc,
    Expression<int>? endUtc,
    Expression<String>? stopReason,
    Expression<int>? seconds,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (startUtc != null) 'start_utc': startUtc,
      if (endUtc != null) 'end_utc': endUtc,
      if (stopReason != null) 'stop_reason': stopReason,
      if (seconds != null) 'seconds': seconds,
    });
  }

  MotionCapturesCompanion copyWith({
    Value<int>? id,
    Value<String>? deviceId,
    Value<int>? startUtc,
    Value<int?>? endUtc,
    Value<String?>? stopReason,
    Value<int>? seconds,
  }) {
    return MotionCapturesCompanion(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      startUtc: startUtc ?? this.startUtc,
      endUtc: endUtc ?? this.endUtc,
      stopReason: stopReason ?? this.stopReason,
      seconds: seconds ?? this.seconds,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (startUtc.present) {
      map['start_utc'] = Variable<int>(startUtc.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<int>(endUtc.value);
    }
    if (stopReason.present) {
      map['stop_reason'] = Variable<String>(stopReason.value);
    }
    if (seconds.present) {
      map['seconds'] = Variable<int>(seconds.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MotionCapturesCompanion(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('stopReason: $stopReason, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }
}

class $StrapDevicesTable extends StrapDevices
    with TableInfo<$StrapDevicesTable, StrapDeviceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrapDevicesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, uuid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strap_devices';
  @override
  VerificationContext validateIntegrity(
    Insertable<StrapDeviceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StrapDeviceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StrapDeviceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
    );
  }

  @override
  $StrapDevicesTable createAlias(String alias) {
    return $StrapDevicesTable(attachedDatabase, alias);
  }
}

class StrapDeviceRow extends DataClass implements Insertable<StrapDeviceRow> {
  final int id;
  final String uuid;
  const StrapDeviceRow({required this.id, required this.uuid});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uuid'] = Variable<String>(uuid);
    return map;
  }

  StrapDevicesCompanion toCompanion(bool nullToAbsent) {
    return StrapDevicesCompanion(id: Value(id), uuid: Value(uuid));
  }

  factory StrapDeviceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StrapDeviceRow(
      id: serializer.fromJson<int>(json['id']),
      uuid: serializer.fromJson<String>(json['uuid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uuid': serializer.toJson<String>(uuid),
    };
  }

  StrapDeviceRow copyWith({int? id, String? uuid}) =>
      StrapDeviceRow(id: id ?? this.id, uuid: uuid ?? this.uuid);
  StrapDeviceRow copyWithCompanion(StrapDevicesCompanion data) {
    return StrapDeviceRow(
      id: data.id.present ? data.id.value : this.id,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StrapDeviceRow(')
          ..write('id: $id, ')
          ..write('uuid: $uuid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, uuid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StrapDeviceRow &&
          other.id == this.id &&
          other.uuid == this.uuid);
}

class StrapDevicesCompanion extends UpdateCompanion<StrapDeviceRow> {
  final Value<int> id;
  final Value<String> uuid;
  const StrapDevicesCompanion({
    this.id = const Value.absent(),
    this.uuid = const Value.absent(),
  });
  StrapDevicesCompanion.insert({
    this.id = const Value.absent(),
    required String uuid,
  }) : uuid = Value(uuid);
  static Insertable<StrapDeviceRow> custom({
    Expression<int>? id,
    Expression<String>? uuid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uuid != null) 'uuid': uuid,
    });
  }

  StrapDevicesCompanion copyWith({Value<int>? id, Value<String>? uuid}) {
    return StrapDevicesCompanion(id: id ?? this.id, uuid: uuid ?? this.uuid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrapDevicesCompanion(')
          ..write('id: $id, ')
          ..write('uuid: $uuid')
          ..write(')'))
        .toString();
  }
}

class $StrapHoursTable extends StrapHours
    with TableInfo<$StrapHoursTable, StrapHourRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrapHoursTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceMeta = const VerificationMeta('device');
  @override
  late final GeneratedColumn<int> device = GeneratedColumn<int>(
    'device',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<int> format = GeneratedColumn<int>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstTsMeta = const VerificationMeta(
    'firstTs',
  );
  @override
  late final GeneratedColumn<int> firstTs = GeneratedColumn<int>(
    'first_ts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastTsMeta = const VerificationMeta('lastTs');
  @override
  late final GeneratedColumn<int> lastTs = GeneratedColumn<int>(
    'last_ts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _secondsMeta = const VerificationMeta(
    'seconds',
  );
  @override
  late final GeneratedColumn<Uint8List> seconds = GeneratedColumn<Uint8List>(
    'seconds',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    device,
    hour,
    format,
    count,
    firstTs,
    lastTs,
    seconds,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strap_hours';
  @override
  VerificationContext validateIntegrity(
    Insertable<StrapHourRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device')) {
      context.handle(
        _deviceMeta,
        device.isAcceptableOrUnknown(data['device']!, _deviceMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceMeta);
    }
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    } else if (isInserting) {
      context.missing(_hourMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    if (data.containsKey('first_ts')) {
      context.handle(
        _firstTsMeta,
        firstTs.isAcceptableOrUnknown(data['first_ts']!, _firstTsMeta),
      );
    } else if (isInserting) {
      context.missing(_firstTsMeta);
    }
    if (data.containsKey('last_ts')) {
      context.handle(
        _lastTsMeta,
        lastTs.isAcceptableOrUnknown(data['last_ts']!, _lastTsMeta),
      );
    } else if (isInserting) {
      context.missing(_lastTsMeta);
    }
    if (data.containsKey('seconds')) {
      context.handle(
        _secondsMeta,
        seconds.isAcceptableOrUnknown(data['seconds']!, _secondsMeta),
      );
    } else if (isInserting) {
      context.missing(_secondsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {device, hour};
  @override
  StrapHourRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StrapHourRow(
      device: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device'],
      )!,
      hour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hour'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}format'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      firstTs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_ts'],
      )!,
      lastTs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_ts'],
      )!,
      seconds: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}seconds'],
      )!,
    );
  }

  @override
  $StrapHoursTable createAlias(String alias) {
    return $StrapHoursTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class StrapHourRow extends DataClass implements Insertable<StrapHourRow> {
  final int device;

  /// Unix seconds at the start of the hour.
  final int hour;
  final int format;
  final int count;
  final int firstTs;
  final int lastTs;
  final Uint8List seconds;
  const StrapHourRow({
    required this.device,
    required this.hour,
    required this.format,
    required this.count,
    required this.firstTs,
    required this.lastTs,
    required this.seconds,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device'] = Variable<int>(device);
    map['hour'] = Variable<int>(hour);
    map['format'] = Variable<int>(format);
    map['count'] = Variable<int>(count);
    map['first_ts'] = Variable<int>(firstTs);
    map['last_ts'] = Variable<int>(lastTs);
    map['seconds'] = Variable<Uint8List>(seconds);
    return map;
  }

  StrapHoursCompanion toCompanion(bool nullToAbsent) {
    return StrapHoursCompanion(
      device: Value(device),
      hour: Value(hour),
      format: Value(format),
      count: Value(count),
      firstTs: Value(firstTs),
      lastTs: Value(lastTs),
      seconds: Value(seconds),
    );
  }

  factory StrapHourRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StrapHourRow(
      device: serializer.fromJson<int>(json['device']),
      hour: serializer.fromJson<int>(json['hour']),
      format: serializer.fromJson<int>(json['format']),
      count: serializer.fromJson<int>(json['count']),
      firstTs: serializer.fromJson<int>(json['firstTs']),
      lastTs: serializer.fromJson<int>(json['lastTs']),
      seconds: serializer.fromJson<Uint8List>(json['seconds']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'device': serializer.toJson<int>(device),
      'hour': serializer.toJson<int>(hour),
      'format': serializer.toJson<int>(format),
      'count': serializer.toJson<int>(count),
      'firstTs': serializer.toJson<int>(firstTs),
      'lastTs': serializer.toJson<int>(lastTs),
      'seconds': serializer.toJson<Uint8List>(seconds),
    };
  }

  StrapHourRow copyWith({
    int? device,
    int? hour,
    int? format,
    int? count,
    int? firstTs,
    int? lastTs,
    Uint8List? seconds,
  }) => StrapHourRow(
    device: device ?? this.device,
    hour: hour ?? this.hour,
    format: format ?? this.format,
    count: count ?? this.count,
    firstTs: firstTs ?? this.firstTs,
    lastTs: lastTs ?? this.lastTs,
    seconds: seconds ?? this.seconds,
  );
  StrapHourRow copyWithCompanion(StrapHoursCompanion data) {
    return StrapHourRow(
      device: data.device.present ? data.device.value : this.device,
      hour: data.hour.present ? data.hour.value : this.hour,
      format: data.format.present ? data.format.value : this.format,
      count: data.count.present ? data.count.value : this.count,
      firstTs: data.firstTs.present ? data.firstTs.value : this.firstTs,
      lastTs: data.lastTs.present ? data.lastTs.value : this.lastTs,
      seconds: data.seconds.present ? data.seconds.value : this.seconds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StrapHourRow(')
          ..write('device: $device, ')
          ..write('hour: $hour, ')
          ..write('format: $format, ')
          ..write('count: $count, ')
          ..write('firstTs: $firstTs, ')
          ..write('lastTs: $lastTs, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    device,
    hour,
    format,
    count,
    firstTs,
    lastTs,
    $driftBlobEquality.hash(seconds),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StrapHourRow &&
          other.device == this.device &&
          other.hour == this.hour &&
          other.format == this.format &&
          other.count == this.count &&
          other.firstTs == this.firstTs &&
          other.lastTs == this.lastTs &&
          $driftBlobEquality.equals(other.seconds, this.seconds));
}

class StrapHoursCompanion extends UpdateCompanion<StrapHourRow> {
  final Value<int> device;
  final Value<int> hour;
  final Value<int> format;
  final Value<int> count;
  final Value<int> firstTs;
  final Value<int> lastTs;
  final Value<Uint8List> seconds;
  const StrapHoursCompanion({
    this.device = const Value.absent(),
    this.hour = const Value.absent(),
    this.format = const Value.absent(),
    this.count = const Value.absent(),
    this.firstTs = const Value.absent(),
    this.lastTs = const Value.absent(),
    this.seconds = const Value.absent(),
  });
  StrapHoursCompanion.insert({
    required int device,
    required int hour,
    required int format,
    required int count,
    required int firstTs,
    required int lastTs,
    required Uint8List seconds,
  }) : device = Value(device),
       hour = Value(hour),
       format = Value(format),
       count = Value(count),
       firstTs = Value(firstTs),
       lastTs = Value(lastTs),
       seconds = Value(seconds);
  static Insertable<StrapHourRow> custom({
    Expression<int>? device,
    Expression<int>? hour,
    Expression<int>? format,
    Expression<int>? count,
    Expression<int>? firstTs,
    Expression<int>? lastTs,
    Expression<Uint8List>? seconds,
  }) {
    return RawValuesInsertable({
      if (device != null) 'device': device,
      if (hour != null) 'hour': hour,
      if (format != null) 'format': format,
      if (count != null) 'count': count,
      if (firstTs != null) 'first_ts': firstTs,
      if (lastTs != null) 'last_ts': lastTs,
      if (seconds != null) 'seconds': seconds,
    });
  }

  StrapHoursCompanion copyWith({
    Value<int>? device,
    Value<int>? hour,
    Value<int>? format,
    Value<int>? count,
    Value<int>? firstTs,
    Value<int>? lastTs,
    Value<Uint8List>? seconds,
  }) {
    return StrapHoursCompanion(
      device: device ?? this.device,
      hour: hour ?? this.hour,
      format: format ?? this.format,
      count: count ?? this.count,
      firstTs: firstTs ?? this.firstTs,
      lastTs: lastTs ?? this.lastTs,
      seconds: seconds ?? this.seconds,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (device.present) {
      map['device'] = Variable<int>(device.value);
    }
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (format.present) {
      map['format'] = Variable<int>(format.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (firstTs.present) {
      map['first_ts'] = Variable<int>(firstTs.value);
    }
    if (lastTs.present) {
      map['last_ts'] = Variable<int>(lastTs.value);
    }
    if (seconds.present) {
      map['seconds'] = Variable<Uint8List>(seconds.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrapHoursCompanion(')
          ..write('device: $device, ')
          ..write('hour: $hour, ')
          ..write('format: $format, ')
          ..write('count: $count, ')
          ..write('firstTs: $firstTs, ')
          ..write('lastTs: $lastTs, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }
}

class $RawHoursTable extends RawHours
    with TableInfo<$RawHoursTable, RawHourRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawHoursTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceMeta = const VerificationMeta('device');
  @override
  late final GeneratedColumn<int> device = GeneratedColumn<int>(
    'device',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<int> format = GeneratedColumn<int>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packetsMeta = const VerificationMeta(
    'packets',
  );
  @override
  late final GeneratedColumn<Uint8List> packets = GeneratedColumn<Uint8List>(
    'packets',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [device, hour, format, count, packets];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_hours';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawHourRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device')) {
      context.handle(
        _deviceMeta,
        device.isAcceptableOrUnknown(data['device']!, _deviceMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceMeta);
    }
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    } else if (isInserting) {
      context.missing(_hourMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    if (data.containsKey('packets')) {
      context.handle(
        _packetsMeta,
        packets.isAcceptableOrUnknown(data['packets']!, _packetsMeta),
      );
    } else if (isInserting) {
      context.missing(_packetsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {device, hour};
  @override
  RawHourRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawHourRow(
      device: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device'],
      )!,
      hour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hour'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}format'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      packets: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}packets'],
      )!,
    );
  }

  @override
  $RawHoursTable createAlias(String alias) {
    return $RawHoursTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class RawHourRow extends DataClass implements Insertable<RawHourRow> {
  final int device;
  final int hour;
  final int format;
  final int count;
  final Uint8List packets;
  const RawHourRow({
    required this.device,
    required this.hour,
    required this.format,
    required this.count,
    required this.packets,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device'] = Variable<int>(device);
    map['hour'] = Variable<int>(hour);
    map['format'] = Variable<int>(format);
    map['count'] = Variable<int>(count);
    map['packets'] = Variable<Uint8List>(packets);
    return map;
  }

  RawHoursCompanion toCompanion(bool nullToAbsent) {
    return RawHoursCompanion(
      device: Value(device),
      hour: Value(hour),
      format: Value(format),
      count: Value(count),
      packets: Value(packets),
    );
  }

  factory RawHourRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawHourRow(
      device: serializer.fromJson<int>(json['device']),
      hour: serializer.fromJson<int>(json['hour']),
      format: serializer.fromJson<int>(json['format']),
      count: serializer.fromJson<int>(json['count']),
      packets: serializer.fromJson<Uint8List>(json['packets']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'device': serializer.toJson<int>(device),
      'hour': serializer.toJson<int>(hour),
      'format': serializer.toJson<int>(format),
      'count': serializer.toJson<int>(count),
      'packets': serializer.toJson<Uint8List>(packets),
    };
  }

  RawHourRow copyWith({
    int? device,
    int? hour,
    int? format,
    int? count,
    Uint8List? packets,
  }) => RawHourRow(
    device: device ?? this.device,
    hour: hour ?? this.hour,
    format: format ?? this.format,
    count: count ?? this.count,
    packets: packets ?? this.packets,
  );
  RawHourRow copyWithCompanion(RawHoursCompanion data) {
    return RawHourRow(
      device: data.device.present ? data.device.value : this.device,
      hour: data.hour.present ? data.hour.value : this.hour,
      format: data.format.present ? data.format.value : this.format,
      count: data.count.present ? data.count.value : this.count,
      packets: data.packets.present ? data.packets.value : this.packets,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawHourRow(')
          ..write('device: $device, ')
          ..write('hour: $hour, ')
          ..write('format: $format, ')
          ..write('count: $count, ')
          ..write('packets: $packets')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    device,
    hour,
    format,
    count,
    $driftBlobEquality.hash(packets),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawHourRow &&
          other.device == this.device &&
          other.hour == this.hour &&
          other.format == this.format &&
          other.count == this.count &&
          $driftBlobEquality.equals(other.packets, this.packets));
}

class RawHoursCompanion extends UpdateCompanion<RawHourRow> {
  final Value<int> device;
  final Value<int> hour;
  final Value<int> format;
  final Value<int> count;
  final Value<Uint8List> packets;
  const RawHoursCompanion({
    this.device = const Value.absent(),
    this.hour = const Value.absent(),
    this.format = const Value.absent(),
    this.count = const Value.absent(),
    this.packets = const Value.absent(),
  });
  RawHoursCompanion.insert({
    required int device,
    required int hour,
    required int format,
    required int count,
    required Uint8List packets,
  }) : device = Value(device),
       hour = Value(hour),
       format = Value(format),
       count = Value(count),
       packets = Value(packets);
  static Insertable<RawHourRow> custom({
    Expression<int>? device,
    Expression<int>? hour,
    Expression<int>? format,
    Expression<int>? count,
    Expression<Uint8List>? packets,
  }) {
    return RawValuesInsertable({
      if (device != null) 'device': device,
      if (hour != null) 'hour': hour,
      if (format != null) 'format': format,
      if (count != null) 'count': count,
      if (packets != null) 'packets': packets,
    });
  }

  RawHoursCompanion copyWith({
    Value<int>? device,
    Value<int>? hour,
    Value<int>? format,
    Value<int>? count,
    Value<Uint8List>? packets,
  }) {
    return RawHoursCompanion(
      device: device ?? this.device,
      hour: hour ?? this.hour,
      format: format ?? this.format,
      count: count ?? this.count,
      packets: packets ?? this.packets,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (device.present) {
      map['device'] = Variable<int>(device.value);
    }
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (format.present) {
      map['format'] = Variable<int>(format.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (packets.present) {
      map['packets'] = Variable<Uint8List>(packets.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawHoursCompanion(')
          ..write('device: $device, ')
          ..write('hour: $hour, ')
          ..write('format: $format, ')
          ..write('count: $count, ')
          ..write('packets: $packets')
          ..write(')'))
        .toString();
  }
}

class $PlanChangesTable extends PlanChanges
    with TableInfo<$PlanChangesTable, PlanChangeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanChangesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _plannedIdMeta = const VerificationMeta(
    'plannedId',
  );
  @override
  late final GeneratedColumn<int> plannedId = GeneratedColumn<int>(
    'planned_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toDayMeta = const VerificationMeta('toDay');
  @override
  late final GeneratedColumn<String> toDay = GeneratedColumn<String>(
    'to_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plannedId,
    day,
    action,
    toDay,
    createdAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanChangeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('planned_id')) {
      context.handle(
        _plannedIdMeta,
        plannedId.isAcceptableOrUnknown(data['planned_id']!, _plannedIdMeta),
      );
    } else if (isInserting) {
      context.missing(_plannedIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('to_day')) {
      context.handle(
        _toDayMeta,
        toDay.isAcceptableOrUnknown(data['to_day']!, _toDayMeta),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {plannedId, day},
  ];
  @override
  PlanChangeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanChangeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      plannedId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      toDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_day'],
      ),
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $PlanChangesTable createAlias(String alias) {
    return $PlanChangesTable(attachedDatabase, alias);
  }
}

class PlanChangeRow extends DataClass implements Insertable<PlanChangeRow> {
  final int id;
  final int plannedId;

  /// 'YYYY-MM-DD': the day the session was due.
  final String day;

  /// skip, later or move.
  final String action;

  /// 'YYYY-MM-DD' for a move.
  final String? toDay;
  final int createdAtUtc;
  const PlanChangeRow({
    required this.id,
    required this.plannedId,
    required this.day,
    required this.action,
    this.toDay,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['planned_id'] = Variable<int>(plannedId);
    map['day'] = Variable<String>(day);
    map['action'] = Variable<String>(action);
    if (!nullToAbsent || toDay != null) {
      map['to_day'] = Variable<String>(toDay);
    }
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    return map;
  }

  PlanChangesCompanion toCompanion(bool nullToAbsent) {
    return PlanChangesCompanion(
      id: Value(id),
      plannedId: Value(plannedId),
      day: Value(day),
      action: Value(action),
      toDay: toDay == null && nullToAbsent
          ? const Value.absent()
          : Value(toDay),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory PlanChangeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanChangeRow(
      id: serializer.fromJson<int>(json['id']),
      plannedId: serializer.fromJson<int>(json['plannedId']),
      day: serializer.fromJson<String>(json['day']),
      action: serializer.fromJson<String>(json['action']),
      toDay: serializer.fromJson<String?>(json['toDay']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'plannedId': serializer.toJson<int>(plannedId),
      'day': serializer.toJson<String>(day),
      'action': serializer.toJson<String>(action),
      'toDay': serializer.toJson<String?>(toDay),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
    };
  }

  PlanChangeRow copyWith({
    int? id,
    int? plannedId,
    String? day,
    String? action,
    Value<String?> toDay = const Value.absent(),
    int? createdAtUtc,
  }) => PlanChangeRow(
    id: id ?? this.id,
    plannedId: plannedId ?? this.plannedId,
    day: day ?? this.day,
    action: action ?? this.action,
    toDay: toDay.present ? toDay.value : this.toDay,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  PlanChangeRow copyWithCompanion(PlanChangesCompanion data) {
    return PlanChangeRow(
      id: data.id.present ? data.id.value : this.id,
      plannedId: data.plannedId.present ? data.plannedId.value : this.plannedId,
      day: data.day.present ? data.day.value : this.day,
      action: data.action.present ? data.action.value : this.action,
      toDay: data.toDay.present ? data.toDay.value : this.toDay,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanChangeRow(')
          ..write('id: $id, ')
          ..write('plannedId: $plannedId, ')
          ..write('day: $day, ')
          ..write('action: $action, ')
          ..write('toDay: $toDay, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, plannedId, day, action, toDay, createdAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanChangeRow &&
          other.id == this.id &&
          other.plannedId == this.plannedId &&
          other.day == this.day &&
          other.action == this.action &&
          other.toDay == this.toDay &&
          other.createdAtUtc == this.createdAtUtc);
}

class PlanChangesCompanion extends UpdateCompanion<PlanChangeRow> {
  final Value<int> id;
  final Value<int> plannedId;
  final Value<String> day;
  final Value<String> action;
  final Value<String?> toDay;
  final Value<int> createdAtUtc;
  const PlanChangesCompanion({
    this.id = const Value.absent(),
    this.plannedId = const Value.absent(),
    this.day = const Value.absent(),
    this.action = const Value.absent(),
    this.toDay = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
  });
  PlanChangesCompanion.insert({
    this.id = const Value.absent(),
    required int plannedId,
    required String day,
    required String action,
    this.toDay = const Value.absent(),
    required int createdAtUtc,
  }) : plannedId = Value(plannedId),
       day = Value(day),
       action = Value(action),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<PlanChangeRow> custom({
    Expression<int>? id,
    Expression<int>? plannedId,
    Expression<String>? day,
    Expression<String>? action,
    Expression<String>? toDay,
    Expression<int>? createdAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plannedId != null) 'planned_id': plannedId,
      if (day != null) 'day': day,
      if (action != null) 'action': action,
      if (toDay != null) 'to_day': toDay,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
    });
  }

  PlanChangesCompanion copyWith({
    Value<int>? id,
    Value<int>? plannedId,
    Value<String>? day,
    Value<String>? action,
    Value<String?>? toDay,
    Value<int>? createdAtUtc,
  }) {
    return PlanChangesCompanion(
      id: id ?? this.id,
      plannedId: plannedId ?? this.plannedId,
      day: day ?? this.day,
      action: action ?? this.action,
      toDay: toDay ?? this.toDay,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (plannedId.present) {
      map['planned_id'] = Variable<int>(plannedId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (toDay.present) {
      map['to_day'] = Variable<String>(toDay.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanChangesCompanion(')
          ..write('id: $id, ')
          ..write('plannedId: $plannedId, ')
          ..write('day: $day, ')
          ..write('action: $action, ')
          ..write('toDay: $toDay, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }
}

class $SpeedSamplesTable extends SpeedSamples
    with TableInfo<$SpeedSamplesTable, SpeedSampleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpeedSamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _tMeta = const VerificationMeta('t');
  @override
  late final GeneratedColumn<int> t = GeneratedColumn<int>(
    't',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speedMpsMeta = const VerificationMeta(
    'speedMps',
  );
  @override
  late final GeneratedColumn<double> speedMps = GeneratedColumn<double>(
    'speed_mps',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accuracyMMeta = const VerificationMeta(
    'accuracyM',
  );
  @override
  late final GeneratedColumn<double> accuracyM = GeneratedColumn<double>(
    'accuracy_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [t, speedMps, accuracyM];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'speed_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpeedSampleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('t')) {
      context.handle(_tMeta, t.isAcceptableOrUnknown(data['t']!, _tMeta));
    }
    if (data.containsKey('speed_mps')) {
      context.handle(
        _speedMpsMeta,
        speedMps.isAcceptableOrUnknown(data['speed_mps']!, _speedMpsMeta),
      );
    }
    if (data.containsKey('accuracy_m')) {
      context.handle(
        _accuracyMMeta,
        accuracyM.isAcceptableOrUnknown(data['accuracy_m']!, _accuracyMMeta),
      );
    } else if (isInserting) {
      context.missing(_accuracyMMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {t};
  @override
  SpeedSampleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpeedSampleRow(
      t: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}t'],
      )!,
      speedMps: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed_mps'],
      ),
      accuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accuracy_m'],
      )!,
    );
  }

  @override
  $SpeedSamplesTable createAlias(String alias) {
    return $SpeedSamplesTable(attachedDatabase, alias);
  }
}

class SpeedSampleRow extends DataClass implements Insertable<SpeedSampleRow> {
  /// When iOS measured it (unix seconds).
  final int t;

  /// Metres per second; null when iOS reports a negative (unknown) speed.
  final double? speedMps;

  /// Horizontal accuracy of the fix, metres.
  final double accuracyM;
  const SpeedSampleRow({
    required this.t,
    this.speedMps,
    required this.accuracyM,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['t'] = Variable<int>(t);
    if (!nullToAbsent || speedMps != null) {
      map['speed_mps'] = Variable<double>(speedMps);
    }
    map['accuracy_m'] = Variable<double>(accuracyM);
    return map;
  }

  SpeedSamplesCompanion toCompanion(bool nullToAbsent) {
    return SpeedSamplesCompanion(
      t: Value(t),
      speedMps: speedMps == null && nullToAbsent
          ? const Value.absent()
          : Value(speedMps),
      accuracyM: Value(accuracyM),
    );
  }

  factory SpeedSampleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpeedSampleRow(
      t: serializer.fromJson<int>(json['t']),
      speedMps: serializer.fromJson<double?>(json['speedMps']),
      accuracyM: serializer.fromJson<double>(json['accuracyM']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      't': serializer.toJson<int>(t),
      'speedMps': serializer.toJson<double?>(speedMps),
      'accuracyM': serializer.toJson<double>(accuracyM),
    };
  }

  SpeedSampleRow copyWith({
    int? t,
    Value<double?> speedMps = const Value.absent(),
    double? accuracyM,
  }) => SpeedSampleRow(
    t: t ?? this.t,
    speedMps: speedMps.present ? speedMps.value : this.speedMps,
    accuracyM: accuracyM ?? this.accuracyM,
  );
  SpeedSampleRow copyWithCompanion(SpeedSamplesCompanion data) {
    return SpeedSampleRow(
      t: data.t.present ? data.t.value : this.t,
      speedMps: data.speedMps.present ? data.speedMps.value : this.speedMps,
      accuracyM: data.accuracyM.present ? data.accuracyM.value : this.accuracyM,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpeedSampleRow(')
          ..write('t: $t, ')
          ..write('speedMps: $speedMps, ')
          ..write('accuracyM: $accuracyM')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(t, speedMps, accuracyM);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpeedSampleRow &&
          other.t == this.t &&
          other.speedMps == this.speedMps &&
          other.accuracyM == this.accuracyM);
}

class SpeedSamplesCompanion extends UpdateCompanion<SpeedSampleRow> {
  final Value<int> t;
  final Value<double?> speedMps;
  final Value<double> accuracyM;
  const SpeedSamplesCompanion({
    this.t = const Value.absent(),
    this.speedMps = const Value.absent(),
    this.accuracyM = const Value.absent(),
  });
  SpeedSamplesCompanion.insert({
    this.t = const Value.absent(),
    this.speedMps = const Value.absent(),
    required double accuracyM,
  }) : accuracyM = Value(accuracyM);
  static Insertable<SpeedSampleRow> custom({
    Expression<int>? t,
    Expression<double>? speedMps,
    Expression<double>? accuracyM,
  }) {
    return RawValuesInsertable({
      if (t != null) 't': t,
      if (speedMps != null) 'speed_mps': speedMps,
      if (accuracyM != null) 'accuracy_m': accuracyM,
    });
  }

  SpeedSamplesCompanion copyWith({
    Value<int>? t,
    Value<double?>? speedMps,
    Value<double>? accuracyM,
  }) {
    return SpeedSamplesCompanion(
      t: t ?? this.t,
      speedMps: speedMps ?? this.speedMps,
      accuracyM: accuracyM ?? this.accuracyM,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (t.present) {
      map['t'] = Variable<int>(t.value);
    }
    if (speedMps.present) {
      map['speed_mps'] = Variable<double>(speedMps.value);
    }
    if (accuracyM.present) {
      map['accuracy_m'] = Variable<double>(accuracyM.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpeedSamplesCompanion(')
          ..write('t: $t, ')
          ..write('speedMps: $speedMps, ')
          ..write('accuracyM: $accuracyM')
          ..write(')'))
        .toString();
  }
}

class $StrapMinutesTable extends StrapMinutes
    with TableInfo<$StrapMinutesTable, StrapMinuteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrapMinutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedMeta = const VerificationMeta(
    'recorded',
  );
  @override
  late final GeneratedColumn<int> recorded = GeneratedColumn<int>(
    'recorded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wornMeta = const VerificationMeta('worn');
  @override
  late final GeneratedColumn<int> worn = GeneratedColumn<int>(
    'worn',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hour, recorded, worn];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strap_minutes';
  @override
  VerificationContext validateIntegrity(
    Insertable<StrapMinuteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    } else if (isInserting) {
      context.missing(_hourMeta);
    }
    if (data.containsKey('recorded')) {
      context.handle(
        _recordedMeta,
        recorded.isAcceptableOrUnknown(data['recorded']!, _recordedMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedMeta);
    }
    if (data.containsKey('worn')) {
      context.handle(
        _wornMeta,
        worn.isAcceptableOrUnknown(data['worn']!, _wornMeta),
      );
    } else if (isInserting) {
      context.missing(_wornMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hour};
  @override
  StrapMinuteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StrapMinuteRow(
      hour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hour'],
      )!,
      recorded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded'],
      )!,
      worn: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}worn'],
      )!,
    );
  }

  @override
  $StrapMinutesTable createAlias(String alias) {
    return $StrapMinutesTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class StrapMinuteRow extends DataClass implements Insertable<StrapMinuteRow> {
  /// UTC hour start, unix seconds.
  final int hour;
  final int recorded;
  final int worn;
  const StrapMinuteRow({
    required this.hour,
    required this.recorded,
    required this.worn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['hour'] = Variable<int>(hour);
    map['recorded'] = Variable<int>(recorded);
    map['worn'] = Variable<int>(worn);
    return map;
  }

  StrapMinutesCompanion toCompanion(bool nullToAbsent) {
    return StrapMinutesCompanion(
      hour: Value(hour),
      recorded: Value(recorded),
      worn: Value(worn),
    );
  }

  factory StrapMinuteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StrapMinuteRow(
      hour: serializer.fromJson<int>(json['hour']),
      recorded: serializer.fromJson<int>(json['recorded']),
      worn: serializer.fromJson<int>(json['worn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hour': serializer.toJson<int>(hour),
      'recorded': serializer.toJson<int>(recorded),
      'worn': serializer.toJson<int>(worn),
    };
  }

  StrapMinuteRow copyWith({int? hour, int? recorded, int? worn}) =>
      StrapMinuteRow(
        hour: hour ?? this.hour,
        recorded: recorded ?? this.recorded,
        worn: worn ?? this.worn,
      );
  StrapMinuteRow copyWithCompanion(StrapMinutesCompanion data) {
    return StrapMinuteRow(
      hour: data.hour.present ? data.hour.value : this.hour,
      recorded: data.recorded.present ? data.recorded.value : this.recorded,
      worn: data.worn.present ? data.worn.value : this.worn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StrapMinuteRow(')
          ..write('hour: $hour, ')
          ..write('recorded: $recorded, ')
          ..write('worn: $worn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hour, recorded, worn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StrapMinuteRow &&
          other.hour == this.hour &&
          other.recorded == this.recorded &&
          other.worn == this.worn);
}

class StrapMinutesCompanion extends UpdateCompanion<StrapMinuteRow> {
  final Value<int> hour;
  final Value<int> recorded;
  final Value<int> worn;
  const StrapMinutesCompanion({
    this.hour = const Value.absent(),
    this.recorded = const Value.absent(),
    this.worn = const Value.absent(),
  });
  StrapMinutesCompanion.insert({
    required int hour,
    required int recorded,
    required int worn,
  }) : hour = Value(hour),
       recorded = Value(recorded),
       worn = Value(worn);
  static Insertable<StrapMinuteRow> custom({
    Expression<int>? hour,
    Expression<int>? recorded,
    Expression<int>? worn,
  }) {
    return RawValuesInsertable({
      if (hour != null) 'hour': hour,
      if (recorded != null) 'recorded': recorded,
      if (worn != null) 'worn': worn,
    });
  }

  StrapMinutesCompanion copyWith({
    Value<int>? hour,
    Value<int>? recorded,
    Value<int>? worn,
  }) {
    return StrapMinutesCompanion(
      hour: hour ?? this.hour,
      recorded: recorded ?? this.recorded,
      worn: worn ?? this.worn,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (recorded.present) {
      map['recorded'] = Variable<int>(recorded.value);
    }
    if (worn.present) {
      map['worn'] = Variable<int>(worn.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrapMinutesCompanion(')
          ..write('hour: $hour, ')
          ..write('recorded: $recorded, ')
          ..write('worn: $worn')
          ..write(')'))
        .toString();
  }
}

class $StrapGapsTable extends StrapGaps
    with TableInfo<$StrapGapsTable, StrapGapRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrapGapsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<int> startUtc = GeneratedColumn<int>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<int> endUtc = GeneratedColumn<int>(
    'end_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GapCause, String> cause =
      GeneratedColumn<String>(
        'cause',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GapCause>($StrapGapsTable.$convertercause);
  static const VerificationMeta _confirmedMeta = const VerificationMeta(
    'confirmed',
  );
  @override
  late final GeneratedColumn<bool> confirmed = GeneratedColumn<bool>(
    'confirmed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirmed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [startUtc, endUtc, cause, confirmed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strap_gaps';
  @override
  VerificationContext validateIntegrity(
    Insertable<StrapGapRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_endUtcMeta);
    }
    if (data.containsKey('confirmed')) {
      context.handle(
        _confirmedMeta,
        confirmed.isAcceptableOrUnknown(data['confirmed']!, _confirmedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {startUtc};
  @override
  StrapGapRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StrapGapRow(
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_utc'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_utc'],
      )!,
      cause: $StrapGapsTable.$convertercause.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}cause'],
        )!,
      ),
      confirmed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirmed'],
      )!,
    );
  }

  @override
  $StrapGapsTable createAlias(String alias) {
    return $StrapGapsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GapCause, String, String> $convertercause =
      const EnumNameConverter<GapCause>(GapCause.values);
}

class StrapGapRow extends DataClass implements Insertable<StrapGapRow> {
  final int startUtc;
  final int endUtc;
  final GapCause cause;
  final bool confirmed;
  const StrapGapRow({
    required this.startUtc,
    required this.endUtc,
    required this.cause,
    required this.confirmed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start_utc'] = Variable<int>(startUtc);
    map['end_utc'] = Variable<int>(endUtc);
    {
      map['cause'] = Variable<String>(
        $StrapGapsTable.$convertercause.toSql(cause),
      );
    }
    map['confirmed'] = Variable<bool>(confirmed);
    return map;
  }

  StrapGapsCompanion toCompanion(bool nullToAbsent) {
    return StrapGapsCompanion(
      startUtc: Value(startUtc),
      endUtc: Value(endUtc),
      cause: Value(cause),
      confirmed: Value(confirmed),
    );
  }

  factory StrapGapRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StrapGapRow(
      startUtc: serializer.fromJson<int>(json['startUtc']),
      endUtc: serializer.fromJson<int>(json['endUtc']),
      cause: $StrapGapsTable.$convertercause.fromJson(
        serializer.fromJson<String>(json['cause']),
      ),
      confirmed: serializer.fromJson<bool>(json['confirmed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'startUtc': serializer.toJson<int>(startUtc),
      'endUtc': serializer.toJson<int>(endUtc),
      'cause': serializer.toJson<String>(
        $StrapGapsTable.$convertercause.toJson(cause),
      ),
      'confirmed': serializer.toJson<bool>(confirmed),
    };
  }

  StrapGapRow copyWith({
    int? startUtc,
    int? endUtc,
    GapCause? cause,
    bool? confirmed,
  }) => StrapGapRow(
    startUtc: startUtc ?? this.startUtc,
    endUtc: endUtc ?? this.endUtc,
    cause: cause ?? this.cause,
    confirmed: confirmed ?? this.confirmed,
  );
  StrapGapRow copyWithCompanion(StrapGapsCompanion data) {
    return StrapGapRow(
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      cause: data.cause.present ? data.cause.value : this.cause,
      confirmed: data.confirmed.present ? data.confirmed.value : this.confirmed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StrapGapRow(')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('cause: $cause, ')
          ..write('confirmed: $confirmed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(startUtc, endUtc, cause, confirmed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StrapGapRow &&
          other.startUtc == this.startUtc &&
          other.endUtc == this.endUtc &&
          other.cause == this.cause &&
          other.confirmed == this.confirmed);
}

class StrapGapsCompanion extends UpdateCompanion<StrapGapRow> {
  final Value<int> startUtc;
  final Value<int> endUtc;
  final Value<GapCause> cause;
  final Value<bool> confirmed;
  const StrapGapsCompanion({
    this.startUtc = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.cause = const Value.absent(),
    this.confirmed = const Value.absent(),
  });
  StrapGapsCompanion.insert({
    this.startUtc = const Value.absent(),
    required int endUtc,
    required GapCause cause,
    this.confirmed = const Value.absent(),
  }) : endUtc = Value(endUtc),
       cause = Value(cause);
  static Insertable<StrapGapRow> custom({
    Expression<int>? startUtc,
    Expression<int>? endUtc,
    Expression<String>? cause,
    Expression<bool>? confirmed,
  }) {
    return RawValuesInsertable({
      if (startUtc != null) 'start_utc': startUtc,
      if (endUtc != null) 'end_utc': endUtc,
      if (cause != null) 'cause': cause,
      if (confirmed != null) 'confirmed': confirmed,
    });
  }

  StrapGapsCompanion copyWith({
    Value<int>? startUtc,
    Value<int>? endUtc,
    Value<GapCause>? cause,
    Value<bool>? confirmed,
  }) {
    return StrapGapsCompanion(
      startUtc: startUtc ?? this.startUtc,
      endUtc: endUtc ?? this.endUtc,
      cause: cause ?? this.cause,
      confirmed: confirmed ?? this.confirmed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (startUtc.present) {
      map['start_utc'] = Variable<int>(startUtc.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<int>(endUtc.value);
    }
    if (cause.present) {
      map['cause'] = Variable<String>(
        $StrapGapsTable.$convertercause.toSql(cause.value),
      );
    }
    if (confirmed.present) {
      map['confirmed'] = Variable<bool>(confirmed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrapGapsCompanion(')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('cause: $cause, ')
          ..write('confirmed: $confirmed')
          ..write(')'))
        .toString();
  }
}

class $StrapWristTable extends StrapWrist
    with TableInfo<$StrapWristTable, StrapWristRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrapWristTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _tsMeta = const VerificationMeta('ts');
  @override
  late final GeneratedColumn<int> ts = GeneratedColumn<int>(
    'ts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isOnMeta = const VerificationMeta('isOn');
  @override
  late final GeneratedColumn<bool> isOn = GeneratedColumn<bool>(
    'is_on',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_on" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [ts, isOn];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strap_wrist';
  @override
  VerificationContext validateIntegrity(
    Insertable<StrapWristRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ts')) {
      context.handle(_tsMeta, ts.isAcceptableOrUnknown(data['ts']!, _tsMeta));
    } else if (isInserting) {
      context.missing(_tsMeta);
    }
    if (data.containsKey('is_on')) {
      context.handle(
        _isOnMeta,
        isOn.isAcceptableOrUnknown(data['is_on']!, _isOnMeta),
      );
    } else if (isInserting) {
      context.missing(_isOnMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ts, isOn};
  @override
  StrapWristRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StrapWristRow(
      ts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ts'],
      )!,
      isOn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_on'],
      )!,
    );
  }

  @override
  $StrapWristTable createAlias(String alias) {
    return $StrapWristTable(attachedDatabase, alias);
  }
}

class StrapWristRow extends DataClass implements Insertable<StrapWristRow> {
  final int ts;
  final bool isOn;
  const StrapWristRow({required this.ts, required this.isOn});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ts'] = Variable<int>(ts);
    map['is_on'] = Variable<bool>(isOn);
    return map;
  }

  StrapWristCompanion toCompanion(bool nullToAbsent) {
    return StrapWristCompanion(ts: Value(ts), isOn: Value(isOn));
  }

  factory StrapWristRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StrapWristRow(
      ts: serializer.fromJson<int>(json['ts']),
      isOn: serializer.fromJson<bool>(json['isOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ts': serializer.toJson<int>(ts),
      'isOn': serializer.toJson<bool>(isOn),
    };
  }

  StrapWristRow copyWith({int? ts, bool? isOn}) =>
      StrapWristRow(ts: ts ?? this.ts, isOn: isOn ?? this.isOn);
  StrapWristRow copyWithCompanion(StrapWristCompanion data) {
    return StrapWristRow(
      ts: data.ts.present ? data.ts.value : this.ts,
      isOn: data.isOn.present ? data.isOn.value : this.isOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StrapWristRow(')
          ..write('ts: $ts, ')
          ..write('isOn: $isOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(ts, isOn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StrapWristRow &&
          other.ts == this.ts &&
          other.isOn == this.isOn);
}

class StrapWristCompanion extends UpdateCompanion<StrapWristRow> {
  final Value<int> ts;
  final Value<bool> isOn;
  final Value<int> rowid;
  const StrapWristCompanion({
    this.ts = const Value.absent(),
    this.isOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StrapWristCompanion.insert({
    required int ts,
    required bool isOn,
    this.rowid = const Value.absent(),
  }) : ts = Value(ts),
       isOn = Value(isOn);
  static Insertable<StrapWristRow> custom({
    Expression<int>? ts,
    Expression<bool>? isOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ts != null) 'ts': ts,
      if (isOn != null) 'is_on': isOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StrapWristCompanion copyWith({
    Value<int>? ts,
    Value<bool>? isOn,
    Value<int>? rowid,
  }) {
    return StrapWristCompanion(
      ts: ts ?? this.ts,
      isOn: isOn ?? this.isOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ts.present) {
      map['ts'] = Variable<int>(ts.value);
    }
    if (isOn.present) {
      map['is_on'] = Variable<bool>(isOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrapWristCompanion(')
          ..write('ts: $ts, ')
          ..write('isOn: $isOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WeightEntriesTable extends WeightEntries
    with TableInfo<$WeightEntriesTable, WeightRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeightEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _atUtcMeta = const VerificationMeta('atUtc');
  @override
  late final GeneratedColumn<int> atUtc = GeneratedColumn<int>(
    'at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kgMeta = const VerificationMeta('kg');
  @override
  late final GeneratedColumn<double> kg = GeneratedColumn<double>(
    'kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carriedMeta = const VerificationMeta(
    'carried',
  );
  @override
  late final GeneratedColumn<bool> carried = GeneratedColumn<bool>(
    'carried',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("carried" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, atUtc, kg, carried];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weight_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeightRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at_utc')) {
      context.handle(
        _atUtcMeta,
        atUtc.isAcceptableOrUnknown(data['at_utc']!, _atUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_atUtcMeta);
    }
    if (data.containsKey('kg')) {
      context.handle(_kgMeta, kg.isAcceptableOrUnknown(data['kg']!, _kgMeta));
    } else if (isInserting) {
      context.missing(_kgMeta);
    }
    if (data.containsKey('carried')) {
      context.handle(
        _carriedMeta,
        carried.isAcceptableOrUnknown(data['carried']!, _carriedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeightRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeightRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      atUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at_utc'],
      )!,
      kg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kg'],
      )!,
      carried: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}carried'],
      )!,
    );
  }

  @override
  $WeightEntriesTable createAlias(String alias) {
    return $WeightEntriesTable(attachedDatabase, alias);
  }
}

class WeightRow extends DataClass implements Insertable<WeightRow> {
  final int id;
  final int atUtc;
  final double kg;

  /// Copied from the profile's one value when the log began: [atUtc] is when
  /// it was copied, not when it was weighed, so it is not a weigh-in.
  final bool carried;
  const WeightRow({
    required this.id,
    required this.atUtc,
    required this.kg,
    required this.carried,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at_utc'] = Variable<int>(atUtc);
    map['kg'] = Variable<double>(kg);
    map['carried'] = Variable<bool>(carried);
    return map;
  }

  WeightEntriesCompanion toCompanion(bool nullToAbsent) {
    return WeightEntriesCompanion(
      id: Value(id),
      atUtc: Value(atUtc),
      kg: Value(kg),
      carried: Value(carried),
    );
  }

  factory WeightRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeightRow(
      id: serializer.fromJson<int>(json['id']),
      atUtc: serializer.fromJson<int>(json['atUtc']),
      kg: serializer.fromJson<double>(json['kg']),
      carried: serializer.fromJson<bool>(json['carried']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'atUtc': serializer.toJson<int>(atUtc),
      'kg': serializer.toJson<double>(kg),
      'carried': serializer.toJson<bool>(carried),
    };
  }

  WeightRow copyWith({int? id, int? atUtc, double? kg, bool? carried}) =>
      WeightRow(
        id: id ?? this.id,
        atUtc: atUtc ?? this.atUtc,
        kg: kg ?? this.kg,
        carried: carried ?? this.carried,
      );
  WeightRow copyWithCompanion(WeightEntriesCompanion data) {
    return WeightRow(
      id: data.id.present ? data.id.value : this.id,
      atUtc: data.atUtc.present ? data.atUtc.value : this.atUtc,
      kg: data.kg.present ? data.kg.value : this.kg,
      carried: data.carried.present ? data.carried.value : this.carried,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeightRow(')
          ..write('id: $id, ')
          ..write('atUtc: $atUtc, ')
          ..write('kg: $kg, ')
          ..write('carried: $carried')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, atUtc, kg, carried);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeightRow &&
          other.id == this.id &&
          other.atUtc == this.atUtc &&
          other.kg == this.kg &&
          other.carried == this.carried);
}

class WeightEntriesCompanion extends UpdateCompanion<WeightRow> {
  final Value<int> id;
  final Value<int> atUtc;
  final Value<double> kg;
  final Value<bool> carried;
  const WeightEntriesCompanion({
    this.id = const Value.absent(),
    this.atUtc = const Value.absent(),
    this.kg = const Value.absent(),
    this.carried = const Value.absent(),
  });
  WeightEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int atUtc,
    required double kg,
    this.carried = const Value.absent(),
  }) : atUtc = Value(atUtc),
       kg = Value(kg);
  static Insertable<WeightRow> custom({
    Expression<int>? id,
    Expression<int>? atUtc,
    Expression<double>? kg,
    Expression<bool>? carried,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (atUtc != null) 'at_utc': atUtc,
      if (kg != null) 'kg': kg,
      if (carried != null) 'carried': carried,
    });
  }

  WeightEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? atUtc,
    Value<double>? kg,
    Value<bool>? carried,
  }) {
    return WeightEntriesCompanion(
      id: id ?? this.id,
      atUtc: atUtc ?? this.atUtc,
      kg: kg ?? this.kg,
      carried: carried ?? this.carried,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (atUtc.present) {
      map['at_utc'] = Variable<int>(atUtc.value);
    }
    if (kg.present) {
      map['kg'] = Variable<double>(kg.value);
    }
    if (carried.present) {
      map['carried'] = Variable<bool>(carried.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeightEntriesCompanion(')
          ..write('id: $id, ')
          ..write('atUtc: $atUtc, ')
          ..write('kg: $kg, ')
          ..write('carried: $carried')
          ..write(')'))
        .toString();
  }
}

class $DayNotesTable extends DayNotes
    with TableInfo<$DayNotesTable, DayNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DayNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<NoteFor, String> forWhat =
      GeneratedColumn<String>(
        'for_what',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<NoteFor>($DayNotesTable.$converterforWhat);
  @override
  late final GeneratedColumnWithTypeConverter<Set<String>, String> tags =
      GeneratedColumn<String>(
        'tags',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Set<String>>($DayNotesTable.$convertertags);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [day, forWhat, tags, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'day_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<DayNoteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day, forWhat};
  @override
  DayNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DayNoteRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      forWhat: $DayNotesTable.$converterforWhat.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}for_what'],
        )!,
      ),
      tags: $DayNotesTable.$convertertags.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tags'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
    );
  }

  @override
  $DayNotesTable createAlias(String alias) {
    return $DayNotesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<NoteFor, String, String> $converterforWhat =
      const EnumNameConverter<NoteFor>(NoteFor.values);
  static TypeConverter<Set<String>, String> $convertertags =
      const TagSetConverter();
}

class DayNoteRow extends DataClass implements Insertable<DayNoteRow> {
  /// Local calendar day, 'YYYY-MM-DD'.
  final String day;
  final NoteFor forWhat;
  final Set<String> tags;
  final String note;
  const DayNoteRow({
    required this.day,
    required this.forWhat,
    required this.tags,
    required this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    {
      map['for_what'] = Variable<String>(
        $DayNotesTable.$converterforWhat.toSql(forWhat),
      );
    }
    {
      map['tags'] = Variable<String>($DayNotesTable.$convertertags.toSql(tags));
    }
    map['note'] = Variable<String>(note);
    return map;
  }

  DayNotesCompanion toCompanion(bool nullToAbsent) {
    return DayNotesCompanion(
      day: Value(day),
      forWhat: Value(forWhat),
      tags: Value(tags),
      note: Value(note),
    );
  }

  factory DayNoteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DayNoteRow(
      day: serializer.fromJson<String>(json['day']),
      forWhat: $DayNotesTable.$converterforWhat.fromJson(
        serializer.fromJson<String>(json['forWhat']),
      ),
      tags: serializer.fromJson<Set<String>>(json['tags']),
      note: serializer.fromJson<String>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'forWhat': serializer.toJson<String>(
        $DayNotesTable.$converterforWhat.toJson(forWhat),
      ),
      'tags': serializer.toJson<Set<String>>(tags),
      'note': serializer.toJson<String>(note),
    };
  }

  DayNoteRow copyWith({
    String? day,
    NoteFor? forWhat,
    Set<String>? tags,
    String? note,
  }) => DayNoteRow(
    day: day ?? this.day,
    forWhat: forWhat ?? this.forWhat,
    tags: tags ?? this.tags,
    note: note ?? this.note,
  );
  DayNoteRow copyWithCompanion(DayNotesCompanion data) {
    return DayNoteRow(
      day: data.day.present ? data.day.value : this.day,
      forWhat: data.forWhat.present ? data.forWhat.value : this.forWhat,
      tags: data.tags.present ? data.tags.value : this.tags,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DayNoteRow(')
          ..write('day: $day, ')
          ..write('forWhat: $forWhat, ')
          ..write('tags: $tags, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, forWhat, tags, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DayNoteRow &&
          other.day == this.day &&
          other.forWhat == this.forWhat &&
          other.tags == this.tags &&
          other.note == this.note);
}

class DayNotesCompanion extends UpdateCompanion<DayNoteRow> {
  final Value<String> day;
  final Value<NoteFor> forWhat;
  final Value<Set<String>> tags;
  final Value<String> note;
  final Value<int> rowid;
  const DayNotesCompanion({
    this.day = const Value.absent(),
    this.forWhat = const Value.absent(),
    this.tags = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DayNotesCompanion.insert({
    required String day,
    required NoteFor forWhat,
    required Set<String> tags,
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       forWhat = Value(forWhat),
       tags = Value(tags);
  static Insertable<DayNoteRow> custom({
    Expression<String>? day,
    Expression<String>? forWhat,
    Expression<String>? tags,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (forWhat != null) 'for_what': forWhat,
      if (tags != null) 'tags': tags,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DayNotesCompanion copyWith({
    Value<String>? day,
    Value<NoteFor>? forWhat,
    Value<Set<String>>? tags,
    Value<String>? note,
    Value<int>? rowid,
  }) {
    return DayNotesCompanion(
      day: day ?? this.day,
      forWhat: forWhat ?? this.forWhat,
      tags: tags ?? this.tags,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (forWhat.present) {
      map['for_what'] = Variable<String>(
        $DayNotesTable.$converterforWhat.toSql(forWhat.value),
      );
    }
    if (tags.present) {
      map['tags'] = Variable<String>(
        $DayNotesTable.$convertertags.toSql(tags.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DayNotesCompanion(')
          ..write('day: $day, ')
          ..write('forWhat: $forWhat, ')
          ..write('tags: $tags, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DailyCyclesTable dailyCycles = $DailyCyclesTable(this);
  late final $SleepsTable sleeps = $SleepsTable(this);
  late final $WorkoutsTable workouts = $WorkoutsTable(this);
  late final $JournalAnswersTable journalAnswers = $JournalAnswersTable(this);
  late final $StrapSamplesTable strapSamples = $StrapSamplesTable(this);
  late final $RawStrapRecordsTable rawStrapRecords = $RawStrapRecordsTable(
    this,
  );
  late final $SleepNightsTable sleepNights = $SleepNightsTable(this);
  late final $PlacesTable places = $PlacesTable(this);
  late final $VisitsTable visits = $VisitsTable(this);
  late final $ActivityLabelsTable activityLabels = $ActivityLabelsTable(this);
  late final $DailySummariesTable dailySummaries = $DailySummariesTable(this);
  late final $CustomExercisesTable customExercises = $CustomExercisesTable(
    this,
  );
  late final $ProgramsTable programs = $ProgramsTable(this);
  late final $PlannedSessionsTable plannedSessions = $PlannedSessionsTable(
    this,
  );
  late final $PlannedItemsTable plannedItems = $PlannedItemsTable(this);
  late final $TrainingSessionsTable trainingSessions = $TrainingSessionsTable(
    this,
  );
  late final $SetLogsTable setLogs = $SetLogsTable(this);
  late final $RoutesTable routes = $RoutesTable(this);
  late final $MotionSecondsTable motionSeconds = $MotionSecondsTable(this);
  late final $MotionCapturesTable motionCaptures = $MotionCapturesTable(this);
  late final $StrapDevicesTable strapDevices = $StrapDevicesTable(this);
  late final $StrapHoursTable strapHours = $StrapHoursTable(this);
  late final $RawHoursTable rawHours = $RawHoursTable(this);
  late final $PlanChangesTable planChanges = $PlanChangesTable(this);
  late final $SpeedSamplesTable speedSamples = $SpeedSamplesTable(this);
  late final $StrapMinutesTable strapMinutes = $StrapMinutesTable(this);
  late final $StrapGapsTable strapGaps = $StrapGapsTable(this);
  late final $StrapWristTable strapWrist = $StrapWristTable(this);
  late final $WeightEntriesTable weightEntries = $WeightEntriesTable(this);
  late final $DayNotesTable dayNotes = $DayNotesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    dailyCycles,
    sleeps,
    workouts,
    journalAnswers,
    strapSamples,
    rawStrapRecords,
    sleepNights,
    places,
    visits,
    activityLabels,
    dailySummaries,
    customExercises,
    programs,
    plannedSessions,
    plannedItems,
    trainingSessions,
    setLogs,
    routes,
    motionSeconds,
    motionCaptures,
    strapDevices,
    strapHours,
    rawHours,
    planChanges,
    speedSamples,
    strapMinutes,
    strapGaps,
    strapWrist,
    weightEntries,
    dayNotes,
  ];
}

typedef $$DailyCyclesTableCreateCompanionBuilder =
    DailyCyclesCompanion Function({
      Value<int> id,
      required String source,
      required String day,
      required int startUtc,
      required int offsetMin,
      Value<int?> endUtc,
      Value<double?> recoveryPct,
      Value<double?> restingHr,
      Value<double?> hrvMs,
      Value<double?> skinTempC,
      Value<double?> spo2Pct,
      Value<double?> dayStrain,
      Value<double?> energyKcal,
      Value<double?> maxHr,
      Value<double?> avgHr,
    });
typedef $$DailyCyclesTableUpdateCompanionBuilder =
    DailyCyclesCompanion Function({
      Value<int> id,
      Value<String> source,
      Value<String> day,
      Value<int> startUtc,
      Value<int> offsetMin,
      Value<int?> endUtc,
      Value<double?> recoveryPct,
      Value<double?> restingHr,
      Value<double?> hrvMs,
      Value<double?> skinTempC,
      Value<double?> spo2Pct,
      Value<double?> dayStrain,
      Value<double?> energyKcal,
      Value<double?> maxHr,
      Value<double?> avgHr,
    });

class $$DailyCyclesTableFilterComposer
    extends Composer<_$AppDatabase, $DailyCyclesTable> {
  $$DailyCyclesTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMin => $composableBuilder(
    column: $table.offsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get recoveryPct => $composableBuilder(
    column: $table.recoveryPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get restingHr => $composableBuilder(
    column: $table.restingHr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get hrvMs => $composableBuilder(
    column: $table.hrvMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get skinTempC => $composableBuilder(
    column: $table.skinTempC,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get spo2Pct => $composableBuilder(
    column: $table.spo2Pct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dayStrain => $composableBuilder(
    column: $table.dayStrain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxHr => $composableBuilder(
    column: $table.maxHr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get avgHr => $composableBuilder(
    column: $table.avgHr,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyCyclesTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyCyclesTable> {
  $$DailyCyclesTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMin => $composableBuilder(
    column: $table.offsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get recoveryPct => $composableBuilder(
    column: $table.recoveryPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get restingHr => $composableBuilder(
    column: $table.restingHr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get hrvMs => $composableBuilder(
    column: $table.hrvMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get skinTempC => $composableBuilder(
    column: $table.skinTempC,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get spo2Pct => $composableBuilder(
    column: $table.spo2Pct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dayStrain => $composableBuilder(
    column: $table.dayStrain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxHr => $composableBuilder(
    column: $table.maxHr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get avgHr => $composableBuilder(
    column: $table.avgHr,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyCyclesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyCyclesTable> {
  $$DailyCyclesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<int> get offsetMin =>
      $composableBuilder(column: $table.offsetMin, builder: (column) => column);

  GeneratedColumn<int> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumn<double> get recoveryPct => $composableBuilder(
    column: $table.recoveryPct,
    builder: (column) => column,
  );

  GeneratedColumn<double> get restingHr =>
      $composableBuilder(column: $table.restingHr, builder: (column) => column);

  GeneratedColumn<double> get hrvMs =>
      $composableBuilder(column: $table.hrvMs, builder: (column) => column);

  GeneratedColumn<double> get skinTempC =>
      $composableBuilder(column: $table.skinTempC, builder: (column) => column);

  GeneratedColumn<double> get spo2Pct =>
      $composableBuilder(column: $table.spo2Pct, builder: (column) => column);

  GeneratedColumn<double> get dayStrain =>
      $composableBuilder(column: $table.dayStrain, builder: (column) => column);

  GeneratedColumn<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxHr =>
      $composableBuilder(column: $table.maxHr, builder: (column) => column);

  GeneratedColumn<double> get avgHr =>
      $composableBuilder(column: $table.avgHr, builder: (column) => column);
}

class $$DailyCyclesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyCyclesTable,
          CycleRow,
          $$DailyCyclesTableFilterComposer,
          $$DailyCyclesTableOrderingComposer,
          $$DailyCyclesTableAnnotationComposer,
          $$DailyCyclesTableCreateCompanionBuilder,
          $$DailyCyclesTableUpdateCompanionBuilder,
          (
            CycleRow,
            BaseReferences<_$AppDatabase, $DailyCyclesTable, CycleRow>,
          ),
          CycleRow,
          PrefetchHooks Function()
        > {
  $$DailyCyclesTableTableManager(_$AppDatabase db, $DailyCyclesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyCyclesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyCyclesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyCyclesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<int> startUtc = const Value.absent(),
                Value<int> offsetMin = const Value.absent(),
                Value<int?> endUtc = const Value.absent(),
                Value<double?> recoveryPct = const Value.absent(),
                Value<double?> restingHr = const Value.absent(),
                Value<double?> hrvMs = const Value.absent(),
                Value<double?> skinTempC = const Value.absent(),
                Value<double?> spo2Pct = const Value.absent(),
                Value<double?> dayStrain = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<double?> maxHr = const Value.absent(),
                Value<double?> avgHr = const Value.absent(),
              }) => DailyCyclesCompanion(
                id: id,
                source: source,
                day: day,
                startUtc: startUtc,
                offsetMin: offsetMin,
                endUtc: endUtc,
                recoveryPct: recoveryPct,
                restingHr: restingHr,
                hrvMs: hrvMs,
                skinTempC: skinTempC,
                spo2Pct: spo2Pct,
                dayStrain: dayStrain,
                energyKcal: energyKcal,
                maxHr: maxHr,
                avgHr: avgHr,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required String day,
                required int startUtc,
                required int offsetMin,
                Value<int?> endUtc = const Value.absent(),
                Value<double?> recoveryPct = const Value.absent(),
                Value<double?> restingHr = const Value.absent(),
                Value<double?> hrvMs = const Value.absent(),
                Value<double?> skinTempC = const Value.absent(),
                Value<double?> spo2Pct = const Value.absent(),
                Value<double?> dayStrain = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<double?> maxHr = const Value.absent(),
                Value<double?> avgHr = const Value.absent(),
              }) => DailyCyclesCompanion.insert(
                id: id,
                source: source,
                day: day,
                startUtc: startUtc,
                offsetMin: offsetMin,
                endUtc: endUtc,
                recoveryPct: recoveryPct,
                restingHr: restingHr,
                hrvMs: hrvMs,
                skinTempC: skinTempC,
                spo2Pct: spo2Pct,
                dayStrain: dayStrain,
                energyKcal: energyKcal,
                maxHr: maxHr,
                avgHr: avgHr,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyCyclesTable, CycleRow>(table),
                  BaseReferences<_$AppDatabase, $DailyCyclesTable, CycleRow>(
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

typedef $$DailyCyclesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyCyclesTable,
      CycleRow,
      $$DailyCyclesTableFilterComposer,
      $$DailyCyclesTableOrderingComposer,
      $$DailyCyclesTableAnnotationComposer,
      $$DailyCyclesTableCreateCompanionBuilder,
      $$DailyCyclesTableUpdateCompanionBuilder,
      (CycleRow, BaseReferences<_$AppDatabase, $DailyCyclesTable, CycleRow>),
      CycleRow,
      PrefetchHooks Function()
    >;
typedef $$SleepsTableCreateCompanionBuilder =
    SleepsCompanion Function({
      Value<int> id,
      required String source,
      required int onsetUtc,
      required int wakeUtc,
      required int offsetMin,
      required bool isNap,
      Value<double?> performancePct,
      Value<double?> respiratoryRate,
      Value<double?> asleepMin,
      Value<double?> inBedMin,
      Value<double?> lightMin,
      Value<double?> deepMin,
      Value<double?> remMin,
      Value<double?> awakeMin,
      Value<double?> needMin,
      Value<double?> debtMin,
      Value<double?> efficiencyPct,
      Value<double?> consistencyPct,
    });
typedef $$SleepsTableUpdateCompanionBuilder =
    SleepsCompanion Function({
      Value<int> id,
      Value<String> source,
      Value<int> onsetUtc,
      Value<int> wakeUtc,
      Value<int> offsetMin,
      Value<bool> isNap,
      Value<double?> performancePct,
      Value<double?> respiratoryRate,
      Value<double?> asleepMin,
      Value<double?> inBedMin,
      Value<double?> lightMin,
      Value<double?> deepMin,
      Value<double?> remMin,
      Value<double?> awakeMin,
      Value<double?> needMin,
      Value<double?> debtMin,
      Value<double?> efficiencyPct,
      Value<double?> consistencyPct,
    });

class $$SleepsTableFilterComposer
    extends Composer<_$AppDatabase, $SleepsTable> {
  $$SleepsTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get onsetUtc => $composableBuilder(
    column: $table.onsetUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wakeUtc => $composableBuilder(
    column: $table.wakeUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMin => $composableBuilder(
    column: $table.offsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isNap => $composableBuilder(
    column: $table.isNap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get performancePct => $composableBuilder(
    column: $table.performancePct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get respiratoryRate => $composableBuilder(
    column: $table.respiratoryRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get asleepMin => $composableBuilder(
    column: $table.asleepMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get inBedMin => $composableBuilder(
    column: $table.inBedMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lightMin => $composableBuilder(
    column: $table.lightMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get deepMin => $composableBuilder(
    column: $table.deepMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get remMin => $composableBuilder(
    column: $table.remMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get awakeMin => $composableBuilder(
    column: $table.awakeMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get needMin => $composableBuilder(
    column: $table.needMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get debtMin => $composableBuilder(
    column: $table.debtMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get efficiencyPct => $composableBuilder(
    column: $table.efficiencyPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get consistencyPct => $composableBuilder(
    column: $table.consistencyPct,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepsTableOrderingComposer
    extends Composer<_$AppDatabase, $SleepsTable> {
  $$SleepsTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get onsetUtc => $composableBuilder(
    column: $table.onsetUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wakeUtc => $composableBuilder(
    column: $table.wakeUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMin => $composableBuilder(
    column: $table.offsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isNap => $composableBuilder(
    column: $table.isNap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get performancePct => $composableBuilder(
    column: $table.performancePct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get respiratoryRate => $composableBuilder(
    column: $table.respiratoryRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get asleepMin => $composableBuilder(
    column: $table.asleepMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get inBedMin => $composableBuilder(
    column: $table.inBedMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lightMin => $composableBuilder(
    column: $table.lightMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get deepMin => $composableBuilder(
    column: $table.deepMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get remMin => $composableBuilder(
    column: $table.remMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get awakeMin => $composableBuilder(
    column: $table.awakeMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get needMin => $composableBuilder(
    column: $table.needMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get debtMin => $composableBuilder(
    column: $table.debtMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get efficiencyPct => $composableBuilder(
    column: $table.efficiencyPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get consistencyPct => $composableBuilder(
    column: $table.consistencyPct,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SleepsTable> {
  $$SleepsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get onsetUtc =>
      $composableBuilder(column: $table.onsetUtc, builder: (column) => column);

  GeneratedColumn<int> get wakeUtc =>
      $composableBuilder(column: $table.wakeUtc, builder: (column) => column);

  GeneratedColumn<int> get offsetMin =>
      $composableBuilder(column: $table.offsetMin, builder: (column) => column);

  GeneratedColumn<bool> get isNap =>
      $composableBuilder(column: $table.isNap, builder: (column) => column);

  GeneratedColumn<double> get performancePct => $composableBuilder(
    column: $table.performancePct,
    builder: (column) => column,
  );

  GeneratedColumn<double> get respiratoryRate => $composableBuilder(
    column: $table.respiratoryRate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get asleepMin =>
      $composableBuilder(column: $table.asleepMin, builder: (column) => column);

  GeneratedColumn<double> get inBedMin =>
      $composableBuilder(column: $table.inBedMin, builder: (column) => column);

  GeneratedColumn<double> get lightMin =>
      $composableBuilder(column: $table.lightMin, builder: (column) => column);

  GeneratedColumn<double> get deepMin =>
      $composableBuilder(column: $table.deepMin, builder: (column) => column);

  GeneratedColumn<double> get remMin =>
      $composableBuilder(column: $table.remMin, builder: (column) => column);

  GeneratedColumn<double> get awakeMin =>
      $composableBuilder(column: $table.awakeMin, builder: (column) => column);

  GeneratedColumn<double> get needMin =>
      $composableBuilder(column: $table.needMin, builder: (column) => column);

  GeneratedColumn<double> get debtMin =>
      $composableBuilder(column: $table.debtMin, builder: (column) => column);

  GeneratedColumn<double> get efficiencyPct => $composableBuilder(
    column: $table.efficiencyPct,
    builder: (column) => column,
  );

  GeneratedColumn<double> get consistencyPct => $composableBuilder(
    column: $table.consistencyPct,
    builder: (column) => column,
  );
}

class $$SleepsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SleepsTable,
          SleepRow,
          $$SleepsTableFilterComposer,
          $$SleepsTableOrderingComposer,
          $$SleepsTableAnnotationComposer,
          $$SleepsTableCreateCompanionBuilder,
          $$SleepsTableUpdateCompanionBuilder,
          (SleepRow, BaseReferences<_$AppDatabase, $SleepsTable, SleepRow>),
          SleepRow,
          PrefetchHooks Function()
        > {
  $$SleepsTableTableManager(_$AppDatabase db, $SleepsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> onsetUtc = const Value.absent(),
                Value<int> wakeUtc = const Value.absent(),
                Value<int> offsetMin = const Value.absent(),
                Value<bool> isNap = const Value.absent(),
                Value<double?> performancePct = const Value.absent(),
                Value<double?> respiratoryRate = const Value.absent(),
                Value<double?> asleepMin = const Value.absent(),
                Value<double?> inBedMin = const Value.absent(),
                Value<double?> lightMin = const Value.absent(),
                Value<double?> deepMin = const Value.absent(),
                Value<double?> remMin = const Value.absent(),
                Value<double?> awakeMin = const Value.absent(),
                Value<double?> needMin = const Value.absent(),
                Value<double?> debtMin = const Value.absent(),
                Value<double?> efficiencyPct = const Value.absent(),
                Value<double?> consistencyPct = const Value.absent(),
              }) => SleepsCompanion(
                id: id,
                source: source,
                onsetUtc: onsetUtc,
                wakeUtc: wakeUtc,
                offsetMin: offsetMin,
                isNap: isNap,
                performancePct: performancePct,
                respiratoryRate: respiratoryRate,
                asleepMin: asleepMin,
                inBedMin: inBedMin,
                lightMin: lightMin,
                deepMin: deepMin,
                remMin: remMin,
                awakeMin: awakeMin,
                needMin: needMin,
                debtMin: debtMin,
                efficiencyPct: efficiencyPct,
                consistencyPct: consistencyPct,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required int onsetUtc,
                required int wakeUtc,
                required int offsetMin,
                required bool isNap,
                Value<double?> performancePct = const Value.absent(),
                Value<double?> respiratoryRate = const Value.absent(),
                Value<double?> asleepMin = const Value.absent(),
                Value<double?> inBedMin = const Value.absent(),
                Value<double?> lightMin = const Value.absent(),
                Value<double?> deepMin = const Value.absent(),
                Value<double?> remMin = const Value.absent(),
                Value<double?> awakeMin = const Value.absent(),
                Value<double?> needMin = const Value.absent(),
                Value<double?> debtMin = const Value.absent(),
                Value<double?> efficiencyPct = const Value.absent(),
                Value<double?> consistencyPct = const Value.absent(),
              }) => SleepsCompanion.insert(
                id: id,
                source: source,
                onsetUtc: onsetUtc,
                wakeUtc: wakeUtc,
                offsetMin: offsetMin,
                isNap: isNap,
                performancePct: performancePct,
                respiratoryRate: respiratoryRate,
                asleepMin: asleepMin,
                inBedMin: inBedMin,
                lightMin: lightMin,
                deepMin: deepMin,
                remMin: remMin,
                awakeMin: awakeMin,
                needMin: needMin,
                debtMin: debtMin,
                efficiencyPct: efficiencyPct,
                consistencyPct: consistencyPct,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SleepsTable, SleepRow>(table),
                  BaseReferences<_$AppDatabase, $SleepsTable, SleepRow>(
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

typedef $$SleepsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SleepsTable,
      SleepRow,
      $$SleepsTableFilterComposer,
      $$SleepsTableOrderingComposer,
      $$SleepsTableAnnotationComposer,
      $$SleepsTableCreateCompanionBuilder,
      $$SleepsTableUpdateCompanionBuilder,
      (SleepRow, BaseReferences<_$AppDatabase, $SleepsTable, SleepRow>),
      SleepRow,
      PrefetchHooks Function()
    >;
typedef $$WorkoutsTableCreateCompanionBuilder =
    WorkoutsCompanion Function({
      Value<int> id,
      required String source,
      required int startUtc,
      required int endUtc,
      required int offsetMin,
      required String activityName,
      Value<double?> strain,
      Value<double?> energyKcal,
      Value<double?> maxHr,
      Value<double?> avgHr,
      Value<String> hrZonePct,
      Value<bool> gpsEnabled,
    });
typedef $$WorkoutsTableUpdateCompanionBuilder =
    WorkoutsCompanion Function({
      Value<int> id,
      Value<String> source,
      Value<int> startUtc,
      Value<int> endUtc,
      Value<int> offsetMin,
      Value<String> activityName,
      Value<double?> strain,
      Value<double?> energyKcal,
      Value<double?> maxHr,
      Value<double?> avgHr,
      Value<String> hrZonePct,
      Value<bool> gpsEnabled,
    });

class $$WorkoutsTableFilterComposer
    extends Composer<_$AppDatabase, $WorkoutsTable> {
  $$WorkoutsTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMin => $composableBuilder(
    column: $table.offsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get strain => $composableBuilder(
    column: $table.strain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxHr => $composableBuilder(
    column: $table.maxHr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get avgHr => $composableBuilder(
    column: $table.avgHr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hrZonePct => $composableBuilder(
    column: $table.hrZonePct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get gpsEnabled => $composableBuilder(
    column: $table.gpsEnabled,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WorkoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $WorkoutsTable> {
  $$WorkoutsTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMin => $composableBuilder(
    column: $table.offsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get strain => $composableBuilder(
    column: $table.strain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxHr => $composableBuilder(
    column: $table.maxHr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get avgHr => $composableBuilder(
    column: $table.avgHr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hrZonePct => $composableBuilder(
    column: $table.hrZonePct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get gpsEnabled => $composableBuilder(
    column: $table.gpsEnabled,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WorkoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorkoutsTable> {
  $$WorkoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<int> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumn<int> get offsetMin =>
      $composableBuilder(column: $table.offsetMin, builder: (column) => column);

  GeneratedColumn<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get strain =>
      $composableBuilder(column: $table.strain, builder: (column) => column);

  GeneratedColumn<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxHr =>
      $composableBuilder(column: $table.maxHr, builder: (column) => column);

  GeneratedColumn<double> get avgHr =>
      $composableBuilder(column: $table.avgHr, builder: (column) => column);

  GeneratedColumn<String> get hrZonePct =>
      $composableBuilder(column: $table.hrZonePct, builder: (column) => column);

  GeneratedColumn<bool> get gpsEnabled => $composableBuilder(
    column: $table.gpsEnabled,
    builder: (column) => column,
  );
}

class $$WorkoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkoutsTable,
          WorkoutRow,
          $$WorkoutsTableFilterComposer,
          $$WorkoutsTableOrderingComposer,
          $$WorkoutsTableAnnotationComposer,
          $$WorkoutsTableCreateCompanionBuilder,
          $$WorkoutsTableUpdateCompanionBuilder,
          (
            WorkoutRow,
            BaseReferences<_$AppDatabase, $WorkoutsTable, WorkoutRow>,
          ),
          WorkoutRow,
          PrefetchHooks Function()
        > {
  $$WorkoutsTableTableManager(_$AppDatabase db, $WorkoutsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorkoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> startUtc = const Value.absent(),
                Value<int> endUtc = const Value.absent(),
                Value<int> offsetMin = const Value.absent(),
                Value<String> activityName = const Value.absent(),
                Value<double?> strain = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<double?> maxHr = const Value.absent(),
                Value<double?> avgHr = const Value.absent(),
                Value<String> hrZonePct = const Value.absent(),
                Value<bool> gpsEnabled = const Value.absent(),
              }) => WorkoutsCompanion(
                id: id,
                source: source,
                startUtc: startUtc,
                endUtc: endUtc,
                offsetMin: offsetMin,
                activityName: activityName,
                strain: strain,
                energyKcal: energyKcal,
                maxHr: maxHr,
                avgHr: avgHr,
                hrZonePct: hrZonePct,
                gpsEnabled: gpsEnabled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required int startUtc,
                required int endUtc,
                required int offsetMin,
                required String activityName,
                Value<double?> strain = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<double?> maxHr = const Value.absent(),
                Value<double?> avgHr = const Value.absent(),
                Value<String> hrZonePct = const Value.absent(),
                Value<bool> gpsEnabled = const Value.absent(),
              }) => WorkoutsCompanion.insert(
                id: id,
                source: source,
                startUtc: startUtc,
                endUtc: endUtc,
                offsetMin: offsetMin,
                activityName: activityName,
                strain: strain,
                energyKcal: energyKcal,
                maxHr: maxHr,
                avgHr: avgHr,
                hrZonePct: hrZonePct,
                gpsEnabled: gpsEnabled,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkoutsTable, WorkoutRow>(table),
                  BaseReferences<_$AppDatabase, $WorkoutsTable, WorkoutRow>(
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

typedef $$WorkoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkoutsTable,
      WorkoutRow,
      $$WorkoutsTableFilterComposer,
      $$WorkoutsTableOrderingComposer,
      $$WorkoutsTableAnnotationComposer,
      $$WorkoutsTableCreateCompanionBuilder,
      $$WorkoutsTableUpdateCompanionBuilder,
      (WorkoutRow, BaseReferences<_$AppDatabase, $WorkoutsTable, WorkoutRow>),
      WorkoutRow,
      PrefetchHooks Function()
    >;
typedef $$JournalAnswersTableCreateCompanionBuilder =
    JournalAnswersCompanion Function({
      Value<int> id,
      required String source,
      required String day,
      required String question,
      required bool answeredYes,
      Value<String?> notes,
    });
typedef $$JournalAnswersTableUpdateCompanionBuilder =
    JournalAnswersCompanion Function({
      Value<int> id,
      Value<String> source,
      Value<String> day,
      Value<String> question,
      Value<bool> answeredYes,
      Value<String?> notes,
    });

class $$JournalAnswersTableFilterComposer
    extends Composer<_$AppDatabase, $JournalAnswersTable> {
  $$JournalAnswersTableFilterComposer({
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

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get answeredYes => $composableBuilder(
    column: $table.answeredYes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$JournalAnswersTableOrderingComposer
    extends Composer<_$AppDatabase, $JournalAnswersTable> {
  $$JournalAnswersTableOrderingComposer({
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

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get answeredYes => $composableBuilder(
    column: $table.answeredYes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$JournalAnswersTableAnnotationComposer
    extends Composer<_$AppDatabase, $JournalAnswersTable> {
  $$JournalAnswersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<bool> get answeredYes => $composableBuilder(
    column: $table.answeredYes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);
}

class $$JournalAnswersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JournalAnswersTable,
          JournalRow,
          $$JournalAnswersTableFilterComposer,
          $$JournalAnswersTableOrderingComposer,
          $$JournalAnswersTableAnnotationComposer,
          $$JournalAnswersTableCreateCompanionBuilder,
          $$JournalAnswersTableUpdateCompanionBuilder,
          (
            JournalRow,
            BaseReferences<_$AppDatabase, $JournalAnswersTable, JournalRow>,
          ),
          JournalRow,
          PrefetchHooks Function()
        > {
  $$JournalAnswersTableTableManager(
    _$AppDatabase db,
    $JournalAnswersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalAnswersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalAnswersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalAnswersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<bool> answeredYes = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => JournalAnswersCompanion(
                id: id,
                source: source,
                day: day,
                question: question,
                answeredYes: answeredYes,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required String day,
                required String question,
                required bool answeredYes,
                Value<String?> notes = const Value.absent(),
              }) => JournalAnswersCompanion.insert(
                id: id,
                source: source,
                day: day,
                question: question,
                answeredYes: answeredYes,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JournalAnswersTable, JournalRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $JournalAnswersTable,
                    JournalRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JournalAnswersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JournalAnswersTable,
      JournalRow,
      $$JournalAnswersTableFilterComposer,
      $$JournalAnswersTableOrderingComposer,
      $$JournalAnswersTableAnnotationComposer,
      $$JournalAnswersTableCreateCompanionBuilder,
      $$JournalAnswersTableUpdateCompanionBuilder,
      (
        JournalRow,
        BaseReferences<_$AppDatabase, $JournalAnswersTable, JournalRow>,
      ),
      JournalRow,
      PrefetchHooks Function()
    >;
typedef $$StrapSamplesTableCreateCompanionBuilder =
    StrapSamplesCompanion Function({
      required String deviceId,
      required int tsEpoch,
      Value<int?> hr,
      Value<String> rrMs,
      Value<double?> accelX,
      Value<double?> accelY,
      Value<double?> accelZ,
      Value<int?> ppgGreen,
      Value<int?> opticalRaw,
      Value<int?> ambientRaw,
      Value<double?> skinTempC,
      required int layoutVersion,
      Value<int> rowid,
    });
typedef $$StrapSamplesTableUpdateCompanionBuilder =
    StrapSamplesCompanion Function({
      Value<String> deviceId,
      Value<int> tsEpoch,
      Value<int?> hr,
      Value<String> rrMs,
      Value<double?> accelX,
      Value<double?> accelY,
      Value<double?> accelZ,
      Value<int?> ppgGreen,
      Value<int?> opticalRaw,
      Value<int?> ambientRaw,
      Value<double?> skinTempC,
      Value<int> layoutVersion,
      Value<int> rowid,
    });

class $$StrapSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $StrapSamplesTable> {
  $$StrapSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tsEpoch => $composableBuilder(
    column: $table.tsEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hr => $composableBuilder(
    column: $table.hr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rrMs => $composableBuilder(
    column: $table.rrMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accelX => $composableBuilder(
    column: $table.accelX,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accelY => $composableBuilder(
    column: $table.accelY,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accelZ => $composableBuilder(
    column: $table.accelZ,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ppgGreen => $composableBuilder(
    column: $table.ppgGreen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get opticalRaw => $composableBuilder(
    column: $table.opticalRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ambientRaw => $composableBuilder(
    column: $table.ambientRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get skinTempC => $composableBuilder(
    column: $table.skinTempC,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get layoutVersion => $composableBuilder(
    column: $table.layoutVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrapSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $StrapSamplesTable> {
  $$StrapSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tsEpoch => $composableBuilder(
    column: $table.tsEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hr => $composableBuilder(
    column: $table.hr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rrMs => $composableBuilder(
    column: $table.rrMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accelX => $composableBuilder(
    column: $table.accelX,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accelY => $composableBuilder(
    column: $table.accelY,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accelZ => $composableBuilder(
    column: $table.accelZ,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ppgGreen => $composableBuilder(
    column: $table.ppgGreen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get opticalRaw => $composableBuilder(
    column: $table.opticalRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ambientRaw => $composableBuilder(
    column: $table.ambientRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get skinTempC => $composableBuilder(
    column: $table.skinTempC,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get layoutVersion => $composableBuilder(
    column: $table.layoutVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrapSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StrapSamplesTable> {
  $$StrapSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get tsEpoch =>
      $composableBuilder(column: $table.tsEpoch, builder: (column) => column);

  GeneratedColumn<int> get hr =>
      $composableBuilder(column: $table.hr, builder: (column) => column);

  GeneratedColumn<String> get rrMs =>
      $composableBuilder(column: $table.rrMs, builder: (column) => column);

  GeneratedColumn<double> get accelX =>
      $composableBuilder(column: $table.accelX, builder: (column) => column);

  GeneratedColumn<double> get accelY =>
      $composableBuilder(column: $table.accelY, builder: (column) => column);

  GeneratedColumn<double> get accelZ =>
      $composableBuilder(column: $table.accelZ, builder: (column) => column);

  GeneratedColumn<int> get ppgGreen =>
      $composableBuilder(column: $table.ppgGreen, builder: (column) => column);

  GeneratedColumn<int> get opticalRaw => $composableBuilder(
    column: $table.opticalRaw,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ambientRaw => $composableBuilder(
    column: $table.ambientRaw,
    builder: (column) => column,
  );

  GeneratedColumn<double> get skinTempC =>
      $composableBuilder(column: $table.skinTempC, builder: (column) => column);

  GeneratedColumn<int> get layoutVersion => $composableBuilder(
    column: $table.layoutVersion,
    builder: (column) => column,
  );
}

class $$StrapSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StrapSamplesTable,
          StrapSampleRow,
          $$StrapSamplesTableFilterComposer,
          $$StrapSamplesTableOrderingComposer,
          $$StrapSamplesTableAnnotationComposer,
          $$StrapSamplesTableCreateCompanionBuilder,
          $$StrapSamplesTableUpdateCompanionBuilder,
          (
            StrapSampleRow,
            BaseReferences<_$AppDatabase, $StrapSamplesTable, StrapSampleRow>,
          ),
          StrapSampleRow,
          PrefetchHooks Function()
        > {
  $$StrapSamplesTableTableManager(_$AppDatabase db, $StrapSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrapSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrapSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrapSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceId = const Value.absent(),
                Value<int> tsEpoch = const Value.absent(),
                Value<int?> hr = const Value.absent(),
                Value<String> rrMs = const Value.absent(),
                Value<double?> accelX = const Value.absent(),
                Value<double?> accelY = const Value.absent(),
                Value<double?> accelZ = const Value.absent(),
                Value<int?> ppgGreen = const Value.absent(),
                Value<int?> opticalRaw = const Value.absent(),
                Value<int?> ambientRaw = const Value.absent(),
                Value<double?> skinTempC = const Value.absent(),
                Value<int> layoutVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StrapSamplesCompanion(
                deviceId: deviceId,
                tsEpoch: tsEpoch,
                hr: hr,
                rrMs: rrMs,
                accelX: accelX,
                accelY: accelY,
                accelZ: accelZ,
                ppgGreen: ppgGreen,
                opticalRaw: opticalRaw,
                ambientRaw: ambientRaw,
                skinTempC: skinTempC,
                layoutVersion: layoutVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceId,
                required int tsEpoch,
                Value<int?> hr = const Value.absent(),
                Value<String> rrMs = const Value.absent(),
                Value<double?> accelX = const Value.absent(),
                Value<double?> accelY = const Value.absent(),
                Value<double?> accelZ = const Value.absent(),
                Value<int?> ppgGreen = const Value.absent(),
                Value<int?> opticalRaw = const Value.absent(),
                Value<int?> ambientRaw = const Value.absent(),
                Value<double?> skinTempC = const Value.absent(),
                required int layoutVersion,
                Value<int> rowid = const Value.absent(),
              }) => StrapSamplesCompanion.insert(
                deviceId: deviceId,
                tsEpoch: tsEpoch,
                hr: hr,
                rrMs: rrMs,
                accelX: accelX,
                accelY: accelY,
                accelZ: accelZ,
                ppgGreen: ppgGreen,
                opticalRaw: opticalRaw,
                ambientRaw: ambientRaw,
                skinTempC: skinTempC,
                layoutVersion: layoutVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrapSamplesTable, StrapSampleRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StrapSamplesTable,
                    StrapSampleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StrapSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StrapSamplesTable,
      StrapSampleRow,
      $$StrapSamplesTableFilterComposer,
      $$StrapSamplesTableOrderingComposer,
      $$StrapSamplesTableAnnotationComposer,
      $$StrapSamplesTableCreateCompanionBuilder,
      $$StrapSamplesTableUpdateCompanionBuilder,
      (
        StrapSampleRow,
        BaseReferences<_$AppDatabase, $StrapSamplesTable, StrapSampleRow>,
      ),
      StrapSampleRow,
      PrefetchHooks Function()
    >;
typedef $$RawStrapRecordsTableCreateCompanionBuilder =
    RawStrapRecordsCompanion Function({
      required String deviceId,
      required String key,
      required int packetType,
      required int receivedAtUtc,
      Value<int?> tsEpoch,
      required bool decoded,
      required Uint8List bytes,
      Value<int> rowid,
    });
typedef $$RawStrapRecordsTableUpdateCompanionBuilder =
    RawStrapRecordsCompanion Function({
      Value<String> deviceId,
      Value<String> key,
      Value<int> packetType,
      Value<int> receivedAtUtc,
      Value<int?> tsEpoch,
      Value<bool> decoded,
      Value<Uint8List> bytes,
      Value<int> rowid,
    });

class $$RawStrapRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $RawStrapRecordsTable> {
  $$RawStrapRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get packetType => $composableBuilder(
    column: $table.packetType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAtUtc => $composableBuilder(
    column: $table.receivedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tsEpoch => $composableBuilder(
    column: $table.tsEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get decoded => $composableBuilder(
    column: $table.decoded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RawStrapRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $RawStrapRecordsTable> {
  $$RawStrapRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get packetType => $composableBuilder(
    column: $table.packetType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAtUtc => $composableBuilder(
    column: $table.receivedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tsEpoch => $composableBuilder(
    column: $table.tsEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get decoded => $composableBuilder(
    column: $table.decoded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RawStrapRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawStrapRecordsTable> {
  $$RawStrapRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get packetType => $composableBuilder(
    column: $table.packetType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedAtUtc => $composableBuilder(
    column: $table.receivedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tsEpoch =>
      $composableBuilder(column: $table.tsEpoch, builder: (column) => column);

  GeneratedColumn<bool> get decoded =>
      $composableBuilder(column: $table.decoded, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);
}

class $$RawStrapRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawStrapRecordsTable,
          RawStrapRow,
          $$RawStrapRecordsTableFilterComposer,
          $$RawStrapRecordsTableOrderingComposer,
          $$RawStrapRecordsTableAnnotationComposer,
          $$RawStrapRecordsTableCreateCompanionBuilder,
          $$RawStrapRecordsTableUpdateCompanionBuilder,
          (
            RawStrapRow,
            BaseReferences<_$AppDatabase, $RawStrapRecordsTable, RawStrapRow>,
          ),
          RawStrapRow,
          PrefetchHooks Function()
        > {
  $$RawStrapRecordsTableTableManager(
    _$AppDatabase db,
    $RawStrapRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawStrapRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawStrapRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawStrapRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceId = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<int> packetType = const Value.absent(),
                Value<int> receivedAtUtc = const Value.absent(),
                Value<int?> tsEpoch = const Value.absent(),
                Value<bool> decoded = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RawStrapRecordsCompanion(
                deviceId: deviceId,
                key: key,
                packetType: packetType,
                receivedAtUtc: receivedAtUtc,
                tsEpoch: tsEpoch,
                decoded: decoded,
                bytes: bytes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceId,
                required String key,
                required int packetType,
                required int receivedAtUtc,
                Value<int?> tsEpoch = const Value.absent(),
                required bool decoded,
                required Uint8List bytes,
                Value<int> rowid = const Value.absent(),
              }) => RawStrapRecordsCompanion.insert(
                deviceId: deviceId,
                key: key,
                packetType: packetType,
                receivedAtUtc: receivedAtUtc,
                tsEpoch: tsEpoch,
                decoded: decoded,
                bytes: bytes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawStrapRecordsTable, RawStrapRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $RawStrapRecordsTable,
                    RawStrapRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RawStrapRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawStrapRecordsTable,
      RawStrapRow,
      $$RawStrapRecordsTableFilterComposer,
      $$RawStrapRecordsTableOrderingComposer,
      $$RawStrapRecordsTableAnnotationComposer,
      $$RawStrapRecordsTableCreateCompanionBuilder,
      $$RawStrapRecordsTableUpdateCompanionBuilder,
      (
        RawStrapRow,
        BaseReferences<_$AppDatabase, $RawStrapRecordsTable, RawStrapRow>,
      ),
      RawStrapRow,
      PrefetchHooks Function()
    >;
typedef $$SleepNightsTableCreateCompanionBuilder =
    SleepNightsCompanion Function({
      Value<int> dayStart,
      required int onset,
      required int wake,
      required int asleepSeconds,
      required String payload,
      required String algorithmVersion,
      required int computedAtUtc,
    });
typedef $$SleepNightsTableUpdateCompanionBuilder =
    SleepNightsCompanion Function({
      Value<int> dayStart,
      Value<int> onset,
      Value<int> wake,
      Value<int> asleepSeconds,
      Value<String> payload,
      Value<String> algorithmVersion,
      Value<int> computedAtUtc,
    });

class $$SleepNightsTableFilterComposer
    extends Composer<_$AppDatabase, $SleepNightsTable> {
  $$SleepNightsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get dayStart => $composableBuilder(
    column: $table.dayStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get onset => $composableBuilder(
    column: $table.onset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wake => $composableBuilder(
    column: $table.wake,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get asleepSeconds => $composableBuilder(
    column: $table.asleepSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algorithmVersion => $composableBuilder(
    column: $table.algorithmVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get computedAtUtc => $composableBuilder(
    column: $table.computedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepNightsTableOrderingComposer
    extends Composer<_$AppDatabase, $SleepNightsTable> {
  $$SleepNightsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get dayStart => $composableBuilder(
    column: $table.dayStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get onset => $composableBuilder(
    column: $table.onset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wake => $composableBuilder(
    column: $table.wake,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get asleepSeconds => $composableBuilder(
    column: $table.asleepSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algorithmVersion => $composableBuilder(
    column: $table.algorithmVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get computedAtUtc => $composableBuilder(
    column: $table.computedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepNightsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SleepNightsTable> {
  $$SleepNightsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get dayStart =>
      $composableBuilder(column: $table.dayStart, builder: (column) => column);

  GeneratedColumn<int> get onset =>
      $composableBuilder(column: $table.onset, builder: (column) => column);

  GeneratedColumn<int> get wake =>
      $composableBuilder(column: $table.wake, builder: (column) => column);

  GeneratedColumn<int> get asleepSeconds => $composableBuilder(
    column: $table.asleepSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get algorithmVersion => $composableBuilder(
    column: $table.algorithmVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get computedAtUtc => $composableBuilder(
    column: $table.computedAtUtc,
    builder: (column) => column,
  );
}

class $$SleepNightsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SleepNightsTable,
          SleepNightRow,
          $$SleepNightsTableFilterComposer,
          $$SleepNightsTableOrderingComposer,
          $$SleepNightsTableAnnotationComposer,
          $$SleepNightsTableCreateCompanionBuilder,
          $$SleepNightsTableUpdateCompanionBuilder,
          (
            SleepNightRow,
            BaseReferences<_$AppDatabase, $SleepNightsTable, SleepNightRow>,
          ),
          SleepNightRow,
          PrefetchHooks Function()
        > {
  $$SleepNightsTableTableManager(_$AppDatabase db, $SleepNightsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepNightsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepNightsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepNightsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> dayStart = const Value.absent(),
                Value<int> onset = const Value.absent(),
                Value<int> wake = const Value.absent(),
                Value<int> asleepSeconds = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> algorithmVersion = const Value.absent(),
                Value<int> computedAtUtc = const Value.absent(),
              }) => SleepNightsCompanion(
                dayStart: dayStart,
                onset: onset,
                wake: wake,
                asleepSeconds: asleepSeconds,
                payload: payload,
                algorithmVersion: algorithmVersion,
                computedAtUtc: computedAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> dayStart = const Value.absent(),
                required int onset,
                required int wake,
                required int asleepSeconds,
                required String payload,
                required String algorithmVersion,
                required int computedAtUtc,
              }) => SleepNightsCompanion.insert(
                dayStart: dayStart,
                onset: onset,
                wake: wake,
                asleepSeconds: asleepSeconds,
                payload: payload,
                algorithmVersion: algorithmVersion,
                computedAtUtc: computedAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SleepNightsTable, SleepNightRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SleepNightsTable,
                    SleepNightRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SleepNightsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SleepNightsTable,
      SleepNightRow,
      $$SleepNightsTableFilterComposer,
      $$SleepNightsTableOrderingComposer,
      $$SleepNightsTableAnnotationComposer,
      $$SleepNightsTableCreateCompanionBuilder,
      $$SleepNightsTableUpdateCompanionBuilder,
      (
        SleepNightRow,
        BaseReferences<_$AppDatabase, $SleepNightsTable, SleepNightRow>,
      ),
      SleepNightRow,
      PrefetchHooks Function()
    >;
typedef $$PlacesTableCreateCompanionBuilder =
    PlacesCompanion Function({
      Value<int> id,
      required String name,
      required String kind,
      required double lat,
      required double lon,
      Value<double> radiusM,
      required int createdAtUtc,
    });
typedef $$PlacesTableUpdateCompanionBuilder =
    PlacesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> kind,
      Value<double> lat,
      Value<double> lon,
      Value<double> radiusM,
      Value<int> createdAtUtc,
    });

class $$PlacesTableFilterComposer
    extends Composer<_$AppDatabase, $PlacesTable> {
  $$PlacesTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get radiusM => $composableBuilder(
    column: $table.radiusM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlacesTableOrderingComposer
    extends Composer<_$AppDatabase, $PlacesTable> {
  $$PlacesTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get radiusM => $composableBuilder(
    column: $table.radiusM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlacesTable> {
  $$PlacesTableAnnotationComposer({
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

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<double> get radiusM =>
      $composableBuilder(column: $table.radiusM, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$PlacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlacesTable,
          PlaceRow,
          $$PlacesTableFilterComposer,
          $$PlacesTableOrderingComposer,
          $$PlacesTableAnnotationComposer,
          $$PlacesTableCreateCompanionBuilder,
          $$PlacesTableUpdateCompanionBuilder,
          (PlaceRow, BaseReferences<_$AppDatabase, $PlacesTable, PlaceRow>),
          PlaceRow,
          PrefetchHooks Function()
        > {
  $$PlacesTableTableManager(_$AppDatabase db, $PlacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<double> radiusM = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
              }) => PlacesCompanion(
                id: id,
                name: name,
                kind: kind,
                lat: lat,
                lon: lon,
                radiusM: radiusM,
                createdAtUtc: createdAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String kind,
                required double lat,
                required double lon,
                Value<double> radiusM = const Value.absent(),
                required int createdAtUtc,
              }) => PlacesCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                lat: lat,
                lon: lon,
                radiusM: radiusM,
                createdAtUtc: createdAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacesTable, PlaceRow>(table),
                  BaseReferences<_$AppDatabase, $PlacesTable, PlaceRow>(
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

typedef $$PlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlacesTable,
      PlaceRow,
      $$PlacesTableFilterComposer,
      $$PlacesTableOrderingComposer,
      $$PlacesTableAnnotationComposer,
      $$PlacesTableCreateCompanionBuilder,
      $$PlacesTableUpdateCompanionBuilder,
      (PlaceRow, BaseReferences<_$AppDatabase, $PlacesTable, PlaceRow>),
      PlaceRow,
      PrefetchHooks Function()
    >;
typedef $$VisitsTableCreateCompanionBuilder =
    VisitsCompanion Function({
      Value<int> id,
      Value<int?> arriveUtc,
      Value<int?> departUtc,
      required double lat,
      required double lon,
      required double accuracyM,
    });
typedef $$VisitsTableUpdateCompanionBuilder =
    VisitsCompanion Function({
      Value<int> id,
      Value<int?> arriveUtc,
      Value<int?> departUtc,
      Value<double> lat,
      Value<double> lon,
      Value<double> accuracyM,
    });

class $$VisitsTableFilterComposer
    extends Composer<_$AppDatabase, $VisitsTable> {
  $$VisitsTableFilterComposer({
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

  ColumnFilters<int> get arriveUtc => $composableBuilder(
    column: $table.arriveUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get departUtc => $composableBuilder(
    column: $table.departUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accuracyM => $composableBuilder(
    column: $table.accuracyM,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VisitsTableOrderingComposer
    extends Composer<_$AppDatabase, $VisitsTable> {
  $$VisitsTableOrderingComposer({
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

  ColumnOrderings<int> get arriveUtc => $composableBuilder(
    column: $table.arriveUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get departUtc => $composableBuilder(
    column: $table.departUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accuracyM => $composableBuilder(
    column: $table.accuracyM,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VisitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VisitsTable> {
  $$VisitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get arriveUtc =>
      $composableBuilder(column: $table.arriveUtc, builder: (column) => column);

  GeneratedColumn<int> get departUtc =>
      $composableBuilder(column: $table.departUtc, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => column);
}

class $$VisitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VisitsTable,
          VisitRow,
          $$VisitsTableFilterComposer,
          $$VisitsTableOrderingComposer,
          $$VisitsTableAnnotationComposer,
          $$VisitsTableCreateCompanionBuilder,
          $$VisitsTableUpdateCompanionBuilder,
          (VisitRow, BaseReferences<_$AppDatabase, $VisitsTable, VisitRow>),
          VisitRow,
          PrefetchHooks Function()
        > {
  $$VisitsTableTableManager(_$AppDatabase db, $VisitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VisitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VisitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VisitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> arriveUtc = const Value.absent(),
                Value<int?> departUtc = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<double> accuracyM = const Value.absent(),
              }) => VisitsCompanion(
                id: id,
                arriveUtc: arriveUtc,
                departUtc: departUtc,
                lat: lat,
                lon: lon,
                accuracyM: accuracyM,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> arriveUtc = const Value.absent(),
                Value<int?> departUtc = const Value.absent(),
                required double lat,
                required double lon,
                required double accuracyM,
              }) => VisitsCompanion.insert(
                id: id,
                arriveUtc: arriveUtc,
                departUtc: departUtc,
                lat: lat,
                lon: lon,
                accuracyM: accuracyM,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VisitsTable, VisitRow>(table),
                  BaseReferences<_$AppDatabase, $VisitsTable, VisitRow>(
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

typedef $$VisitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VisitsTable,
      VisitRow,
      $$VisitsTableFilterComposer,
      $$VisitsTableOrderingComposer,
      $$VisitsTableAnnotationComposer,
      $$VisitsTableCreateCompanionBuilder,
      $$VisitsTableUpdateCompanionBuilder,
      (VisitRow, BaseReferences<_$AppDatabase, $VisitsTable, VisitRow>),
      VisitRow,
      PrefetchHooks Function()
    >;
typedef $$ActivityLabelsTableCreateCompanionBuilder =
    ActivityLabelsCompanion Function({
      Value<int> id,
      required int startUtc,
      required int endUtc,
      required String label,
      required bool training,
      required String features,
      Value<String?> guessed,
      Value<double?> guessedConfidence,
      required int labelledAtUtc,
    });
typedef $$ActivityLabelsTableUpdateCompanionBuilder =
    ActivityLabelsCompanion Function({
      Value<int> id,
      Value<int> startUtc,
      Value<int> endUtc,
      Value<String> label,
      Value<bool> training,
      Value<String> features,
      Value<String?> guessed,
      Value<double?> guessedConfidence,
      Value<int> labelledAtUtc,
    });

class $$ActivityLabelsTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityLabelsTable> {
  $$ActivityLabelsTableFilterComposer({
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

  ColumnFilters<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get training => $composableBuilder(
    column: $table.training,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get features => $composableBuilder(
    column: $table.features,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guessed => $composableBuilder(
    column: $table.guessed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get guessedConfidence => $composableBuilder(
    column: $table.guessedConfidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get labelledAtUtc => $composableBuilder(
    column: $table.labelledAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActivityLabelsTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityLabelsTable> {
  $$ActivityLabelsTableOrderingComposer({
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

  ColumnOrderings<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get training => $composableBuilder(
    column: $table.training,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get features => $composableBuilder(
    column: $table.features,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guessed => $composableBuilder(
    column: $table.guessed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get guessedConfidence => $composableBuilder(
    column: $table.guessedConfidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get labelledAtUtc => $composableBuilder(
    column: $table.labelledAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActivityLabelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityLabelsTable> {
  $$ActivityLabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<int> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<bool> get training =>
      $composableBuilder(column: $table.training, builder: (column) => column);

  GeneratedColumn<String> get features =>
      $composableBuilder(column: $table.features, builder: (column) => column);

  GeneratedColumn<String> get guessed =>
      $composableBuilder(column: $table.guessed, builder: (column) => column);

  GeneratedColumn<double> get guessedConfidence => $composableBuilder(
    column: $table.guessedConfidence,
    builder: (column) => column,
  );

  GeneratedColumn<int> get labelledAtUtc => $composableBuilder(
    column: $table.labelledAtUtc,
    builder: (column) => column,
  );
}

class $$ActivityLabelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActivityLabelsTable,
          ActivityLabelRow,
          $$ActivityLabelsTableFilterComposer,
          $$ActivityLabelsTableOrderingComposer,
          $$ActivityLabelsTableAnnotationComposer,
          $$ActivityLabelsTableCreateCompanionBuilder,
          $$ActivityLabelsTableUpdateCompanionBuilder,
          (
            ActivityLabelRow,
            BaseReferences<
              _$AppDatabase,
              $ActivityLabelsTable,
              ActivityLabelRow
            >,
          ),
          ActivityLabelRow,
          PrefetchHooks Function()
        > {
  $$ActivityLabelsTableTableManager(
    _$AppDatabase db,
    $ActivityLabelsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityLabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityLabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityLabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> startUtc = const Value.absent(),
                Value<int> endUtc = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<bool> training = const Value.absent(),
                Value<String> features = const Value.absent(),
                Value<String?> guessed = const Value.absent(),
                Value<double?> guessedConfidence = const Value.absent(),
                Value<int> labelledAtUtc = const Value.absent(),
              }) => ActivityLabelsCompanion(
                id: id,
                startUtc: startUtc,
                endUtc: endUtc,
                label: label,
                training: training,
                features: features,
                guessed: guessed,
                guessedConfidence: guessedConfidence,
                labelledAtUtc: labelledAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int startUtc,
                required int endUtc,
                required String label,
                required bool training,
                required String features,
                Value<String?> guessed = const Value.absent(),
                Value<double?> guessedConfidence = const Value.absent(),
                required int labelledAtUtc,
              }) => ActivityLabelsCompanion.insert(
                id: id,
                startUtc: startUtc,
                endUtc: endUtc,
                label: label,
                training: training,
                features: features,
                guessed: guessed,
                guessedConfidence: guessedConfidence,
                labelledAtUtc: labelledAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActivityLabelsTable, ActivityLabelRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ActivityLabelsTable,
                    ActivityLabelRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActivityLabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActivityLabelsTable,
      ActivityLabelRow,
      $$ActivityLabelsTableFilterComposer,
      $$ActivityLabelsTableOrderingComposer,
      $$ActivityLabelsTableAnnotationComposer,
      $$ActivityLabelsTableCreateCompanionBuilder,
      $$ActivityLabelsTableUpdateCompanionBuilder,
      (
        ActivityLabelRow,
        BaseReferences<_$AppDatabase, $ActivityLabelsTable, ActivityLabelRow>,
      ),
      ActivityLabelRow,
      PrefetchHooks Function()
    >;
typedef $$DailySummariesTableCreateCompanionBuilder =
    DailySummariesCompanion Function({
      required String day,
      required int wakeUtc,
      required String payload,
      required String algorithmVersion,
      required bool isFinal,
      required int computedAtUtc,
      Value<int> rowid,
    });
typedef $$DailySummariesTableUpdateCompanionBuilder =
    DailySummariesCompanion Function({
      Value<String> day,
      Value<int> wakeUtc,
      Value<String> payload,
      Value<String> algorithmVersion,
      Value<bool> isFinal,
      Value<int> computedAtUtc,
      Value<int> rowid,
    });

class $$DailySummariesTableFilterComposer
    extends Composer<_$AppDatabase, $DailySummariesTable> {
  $$DailySummariesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wakeUtc => $composableBuilder(
    column: $table.wakeUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algorithmVersion => $composableBuilder(
    column: $table.algorithmVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFinal => $composableBuilder(
    column: $table.isFinal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get computedAtUtc => $composableBuilder(
    column: $table.computedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailySummariesTableOrderingComposer
    extends Composer<_$AppDatabase, $DailySummariesTable> {
  $$DailySummariesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wakeUtc => $composableBuilder(
    column: $table.wakeUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algorithmVersion => $composableBuilder(
    column: $table.algorithmVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFinal => $composableBuilder(
    column: $table.isFinal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get computedAtUtc => $composableBuilder(
    column: $table.computedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailySummariesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailySummariesTable> {
  $$DailySummariesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get wakeUtc =>
      $composableBuilder(column: $table.wakeUtc, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get algorithmVersion => $composableBuilder(
    column: $table.algorithmVersion,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFinal =>
      $composableBuilder(column: $table.isFinal, builder: (column) => column);

  GeneratedColumn<int> get computedAtUtc => $composableBuilder(
    column: $table.computedAtUtc,
    builder: (column) => column,
  );
}

class $$DailySummariesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailySummariesTable,
          DailySummaryRow,
          $$DailySummariesTableFilterComposer,
          $$DailySummariesTableOrderingComposer,
          $$DailySummariesTableAnnotationComposer,
          $$DailySummariesTableCreateCompanionBuilder,
          $$DailySummariesTableUpdateCompanionBuilder,
          (
            DailySummaryRow,
            BaseReferences<
              _$AppDatabase,
              $DailySummariesTable,
              DailySummaryRow
            >,
          ),
          DailySummaryRow,
          PrefetchHooks Function()
        > {
  $$DailySummariesTableTableManager(
    _$AppDatabase db,
    $DailySummariesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailySummariesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailySummariesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailySummariesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int> wakeUtc = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> algorithmVersion = const Value.absent(),
                Value<bool> isFinal = const Value.absent(),
                Value<int> computedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailySummariesCompanion(
                day: day,
                wakeUtc: wakeUtc,
                payload: payload,
                algorithmVersion: algorithmVersion,
                isFinal: isFinal,
                computedAtUtc: computedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                required int wakeUtc,
                required String payload,
                required String algorithmVersion,
                required bool isFinal,
                required int computedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => DailySummariesCompanion.insert(
                day: day,
                wakeUtc: wakeUtc,
                payload: payload,
                algorithmVersion: algorithmVersion,
                isFinal: isFinal,
                computedAtUtc: computedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailySummariesTable, DailySummaryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DailySummariesTable,
                    DailySummaryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailySummariesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailySummariesTable,
      DailySummaryRow,
      $$DailySummariesTableFilterComposer,
      $$DailySummariesTableOrderingComposer,
      $$DailySummariesTableAnnotationComposer,
      $$DailySummariesTableCreateCompanionBuilder,
      $$DailySummariesTableUpdateCompanionBuilder,
      (
        DailySummaryRow,
        BaseReferences<_$AppDatabase, $DailySummariesTable, DailySummaryRow>,
      ),
      DailySummaryRow,
      PrefetchHooks Function()
    >;
typedef $$CustomExercisesTableCreateCompanionBuilder =
    CustomExercisesCompanion Function({
      required String id,
      required String name,
      required String details,
      required int createdAtUtc,
      Value<int> rowid,
    });
typedef $$CustomExercisesTableUpdateCompanionBuilder =
    CustomExercisesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> details,
      Value<int> createdAtUtc,
      Value<int> rowid,
    });

class $$CustomExercisesTableFilterComposer
    extends Composer<_$AppDatabase, $CustomExercisesTable> {
  $$CustomExercisesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomExercisesTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomExercisesTable> {
  $$CustomExercisesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomExercisesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomExercisesTable> {
  $$CustomExercisesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$CustomExercisesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomExercisesTable,
          CustomExerciseRow,
          $$CustomExercisesTableFilterComposer,
          $$CustomExercisesTableOrderingComposer,
          $$CustomExercisesTableAnnotationComposer,
          $$CustomExercisesTableCreateCompanionBuilder,
          $$CustomExercisesTableUpdateCompanionBuilder,
          (
            CustomExerciseRow,
            BaseReferences<
              _$AppDatabase,
              $CustomExercisesTable,
              CustomExerciseRow
            >,
          ),
          CustomExerciseRow,
          PrefetchHooks Function()
        > {
  $$CustomExercisesTableTableManager(
    _$AppDatabase db,
    $CustomExercisesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomExercisesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomExercisesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomExercisesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> details = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomExercisesCompanion(
                id: id,
                name: name,
                details: details,
                createdAtUtc: createdAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String details,
                required int createdAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => CustomExercisesCompanion.insert(
                id: id,
                name: name,
                details: details,
                createdAtUtc: createdAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomExercisesTable, CustomExerciseRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CustomExercisesTable,
                    CustomExerciseRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomExercisesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomExercisesTable,
      CustomExerciseRow,
      $$CustomExercisesTableFilterComposer,
      $$CustomExercisesTableOrderingComposer,
      $$CustomExercisesTableAnnotationComposer,
      $$CustomExercisesTableCreateCompanionBuilder,
      $$CustomExercisesTableUpdateCompanionBuilder,
      (
        CustomExerciseRow,
        BaseReferences<_$AppDatabase, $CustomExercisesTable, CustomExerciseRow>,
      ),
      CustomExerciseRow,
      PrefetchHooks Function()
    >;
typedef $$ProgramsTableCreateCompanionBuilder =
    ProgramsCompanion Function({
      Value<int> id,
      required String name,
      Value<String> goal,
      required String startDay,
      Value<int?> weeks,
      Value<bool> active,
      Value<bool> fixed,
      required int createdAtUtc,
      Value<String> notes,
    });
typedef $$ProgramsTableUpdateCompanionBuilder =
    ProgramsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> goal,
      Value<String> startDay,
      Value<int?> weeks,
      Value<bool> active,
      Value<bool> fixed,
      Value<int> createdAtUtc,
      Value<String> notes,
    });

class $$ProgramsTableFilterComposer
    extends Composer<_$AppDatabase, $ProgramsTable> {
  $$ProgramsTableFilterComposer({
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

  ColumnFilters<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weeks => $composableBuilder(
    column: $table.weeks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fixed => $composableBuilder(
    column: $table.fixed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProgramsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProgramsTable> {
  $$ProgramsTableOrderingComposer({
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

  ColumnOrderings<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weeks => $composableBuilder(
    column: $table.weeks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fixed => $composableBuilder(
    column: $table.fixed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProgramsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProgramsTable> {
  $$ProgramsTableAnnotationComposer({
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

  GeneratedColumn<String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => column);

  GeneratedColumn<String> get startDay =>
      $composableBuilder(column: $table.startDay, builder: (column) => column);

  GeneratedColumn<int> get weeks =>
      $composableBuilder(column: $table.weeks, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<bool> get fixed =>
      $composableBuilder(column: $table.fixed, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);
}

class $$ProgramsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProgramsTable,
          ProgramRow,
          $$ProgramsTableFilterComposer,
          $$ProgramsTableOrderingComposer,
          $$ProgramsTableAnnotationComposer,
          $$ProgramsTableCreateCompanionBuilder,
          $$ProgramsTableUpdateCompanionBuilder,
          (
            ProgramRow,
            BaseReferences<_$AppDatabase, $ProgramsTable, ProgramRow>,
          ),
          ProgramRow,
          PrefetchHooks Function()
        > {
  $$ProgramsTableTableManager(_$AppDatabase db, $ProgramsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProgramsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProgramsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProgramsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> goal = const Value.absent(),
                Value<String> startDay = const Value.absent(),
                Value<int?> weeks = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<bool> fixed = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => ProgramsCompanion(
                id: id,
                name: name,
                goal: goal,
                startDay: startDay,
                weeks: weeks,
                active: active,
                fixed: fixed,
                createdAtUtc: createdAtUtc,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> goal = const Value.absent(),
                required String startDay,
                Value<int?> weeks = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<bool> fixed = const Value.absent(),
                required int createdAtUtc,
                Value<String> notes = const Value.absent(),
              }) => ProgramsCompanion.insert(
                id: id,
                name: name,
                goal: goal,
                startDay: startDay,
                weeks: weeks,
                active: active,
                fixed: fixed,
                createdAtUtc: createdAtUtc,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProgramsTable, ProgramRow>(table),
                  BaseReferences<_$AppDatabase, $ProgramsTable, ProgramRow>(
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

typedef $$ProgramsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProgramsTable,
      ProgramRow,
      $$ProgramsTableFilterComposer,
      $$ProgramsTableOrderingComposer,
      $$ProgramsTableAnnotationComposer,
      $$ProgramsTableCreateCompanionBuilder,
      $$ProgramsTableUpdateCompanionBuilder,
      (ProgramRow, BaseReferences<_$AppDatabase, $ProgramsTable, ProgramRow>),
      ProgramRow,
      PrefetchHooks Function()
    >;
typedef $$PlannedSessionsTableCreateCompanionBuilder =
    PlannedSessionsCompanion Function({
      Value<int> id,
      required int programId,
      required String name,
      required String sport,
      required String schedule,
      Value<int> position,
    });
typedef $$PlannedSessionsTableUpdateCompanionBuilder =
    PlannedSessionsCompanion Function({
      Value<int> id,
      Value<int> programId,
      Value<String> name,
      Value<String> sport,
      Value<String> schedule,
      Value<int> position,
    });

class $$PlannedSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $PlannedSessionsTable> {
  $$PlannedSessionsTableFilterComposer({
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

  ColumnFilters<int> get programId => $composableBuilder(
    column: $table.programId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get schedule => $composableBuilder(
    column: $table.schedule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlannedSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlannedSessionsTable> {
  $$PlannedSessionsTableOrderingComposer({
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

  ColumnOrderings<int> get programId => $composableBuilder(
    column: $table.programId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get schedule => $composableBuilder(
    column: $table.schedule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlannedSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlannedSessionsTable> {
  $$PlannedSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get programId =>
      $composableBuilder(column: $table.programId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get sport =>
      $composableBuilder(column: $table.sport, builder: (column) => column);

  GeneratedColumn<String> get schedule =>
      $composableBuilder(column: $table.schedule, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$PlannedSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlannedSessionsTable,
          PlannedSessionRow,
          $$PlannedSessionsTableFilterComposer,
          $$PlannedSessionsTableOrderingComposer,
          $$PlannedSessionsTableAnnotationComposer,
          $$PlannedSessionsTableCreateCompanionBuilder,
          $$PlannedSessionsTableUpdateCompanionBuilder,
          (
            PlannedSessionRow,
            BaseReferences<
              _$AppDatabase,
              $PlannedSessionsTable,
              PlannedSessionRow
            >,
          ),
          PlannedSessionRow,
          PrefetchHooks Function()
        > {
  $$PlannedSessionsTableTableManager(
    _$AppDatabase db,
    $PlannedSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlannedSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlannedSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlannedSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> programId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> sport = const Value.absent(),
                Value<String> schedule = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => PlannedSessionsCompanion(
                id: id,
                programId: programId,
                name: name,
                sport: sport,
                schedule: schedule,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int programId,
                required String name,
                required String sport,
                required String schedule,
                Value<int> position = const Value.absent(),
              }) => PlannedSessionsCompanion.insert(
                id: id,
                programId: programId,
                name: name,
                sport: sport,
                schedule: schedule,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlannedSessionsTable, PlannedSessionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PlannedSessionsTable,
                    PlannedSessionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlannedSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlannedSessionsTable,
      PlannedSessionRow,
      $$PlannedSessionsTableFilterComposer,
      $$PlannedSessionsTableOrderingComposer,
      $$PlannedSessionsTableAnnotationComposer,
      $$PlannedSessionsTableCreateCompanionBuilder,
      $$PlannedSessionsTableUpdateCompanionBuilder,
      (
        PlannedSessionRow,
        BaseReferences<_$AppDatabase, $PlannedSessionsTable, PlannedSessionRow>,
      ),
      PlannedSessionRow,
      PrefetchHooks Function()
    >;
typedef $$PlannedItemsTableCreateCompanionBuilder =
    PlannedItemsCompanion Function({
      Value<int> id,
      required int sessionId,
      required int position,
      Value<String?> exerciseId,
      required String title,
      required String target,
      Value<String?> progression,
      Value<String?> byWeek,
      Value<String> notes,
    });
typedef $$PlannedItemsTableUpdateCompanionBuilder =
    PlannedItemsCompanion Function({
      Value<int> id,
      Value<int> sessionId,
      Value<int> position,
      Value<String?> exerciseId,
      Value<String> title,
      Value<String> target,
      Value<String?> progression,
      Value<String?> byWeek,
      Value<String> notes,
    });

class $$PlannedItemsTableFilterComposer
    extends Composer<_$AppDatabase, $PlannedItemsTable> {
  $$PlannedItemsTableFilterComposer({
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

  ColumnFilters<int> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get progression => $composableBuilder(
    column: $table.progression,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get byWeek => $composableBuilder(
    column: $table.byWeek,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlannedItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlannedItemsTable> {
  $$PlannedItemsTableOrderingComposer({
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

  ColumnOrderings<int> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get progression => $composableBuilder(
    column: $table.progression,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get byWeek => $composableBuilder(
    column: $table.byWeek,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlannedItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlannedItemsTable> {
  $$PlannedItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<String> get progression => $composableBuilder(
    column: $table.progression,
    builder: (column) => column,
  );

  GeneratedColumn<String> get byWeek =>
      $composableBuilder(column: $table.byWeek, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);
}

class $$PlannedItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlannedItemsTable,
          PlannedItemRow,
          $$PlannedItemsTableFilterComposer,
          $$PlannedItemsTableOrderingComposer,
          $$PlannedItemsTableAnnotationComposer,
          $$PlannedItemsTableCreateCompanionBuilder,
          $$PlannedItemsTableUpdateCompanionBuilder,
          (
            PlannedItemRow,
            BaseReferences<_$AppDatabase, $PlannedItemsTable, PlannedItemRow>,
          ),
          PlannedItemRow,
          PrefetchHooks Function()
        > {
  $$PlannedItemsTableTableManager(_$AppDatabase db, $PlannedItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlannedItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlannedItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlannedItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> sessionId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> exerciseId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> target = const Value.absent(),
                Value<String?> progression = const Value.absent(),
                Value<String?> byWeek = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => PlannedItemsCompanion(
                id: id,
                sessionId: sessionId,
                position: position,
                exerciseId: exerciseId,
                title: title,
                target: target,
                progression: progression,
                byWeek: byWeek,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int sessionId,
                required int position,
                Value<String?> exerciseId = const Value.absent(),
                required String title,
                required String target,
                Value<String?> progression = const Value.absent(),
                Value<String?> byWeek = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => PlannedItemsCompanion.insert(
                id: id,
                sessionId: sessionId,
                position: position,
                exerciseId: exerciseId,
                title: title,
                target: target,
                progression: progression,
                byWeek: byWeek,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlannedItemsTable, PlannedItemRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PlannedItemsTable,
                    PlannedItemRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlannedItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlannedItemsTable,
      PlannedItemRow,
      $$PlannedItemsTableFilterComposer,
      $$PlannedItemsTableOrderingComposer,
      $$PlannedItemsTableAnnotationComposer,
      $$PlannedItemsTableCreateCompanionBuilder,
      $$PlannedItemsTableUpdateCompanionBuilder,
      (
        PlannedItemRow,
        BaseReferences<_$AppDatabase, $PlannedItemsTable, PlannedItemRow>,
      ),
      PlannedItemRow,
      PrefetchHooks Function()
    >;
typedef $$TrainingSessionsTableCreateCompanionBuilder =
    TrainingSessionsCompanion Function({
      Value<int> id,
      Value<int?> plannedId,
      required String sport,
      required String title,
      required int startUtc,
      Value<int?> endUtc,
      Value<double?> rpe,
      Value<String> notes,
      Value<String> extra,
    });
typedef $$TrainingSessionsTableUpdateCompanionBuilder =
    TrainingSessionsCompanion Function({
      Value<int> id,
      Value<int?> plannedId,
      Value<String> sport,
      Value<String> title,
      Value<int> startUtc,
      Value<int?> endUtc,
      Value<double?> rpe,
      Value<String> notes,
      Value<String> extra,
    });

class $$TrainingSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $TrainingSessionsTable> {
  $$TrainingSessionsTableFilterComposer({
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

  ColumnFilters<int> get plannedId => $composableBuilder(
    column: $table.plannedId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rpe => $composableBuilder(
    column: $table.rpe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extra => $composableBuilder(
    column: $table.extra,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrainingSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TrainingSessionsTable> {
  $$TrainingSessionsTableOrderingComposer({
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

  ColumnOrderings<int> get plannedId => $composableBuilder(
    column: $table.plannedId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rpe => $composableBuilder(
    column: $table.rpe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extra => $composableBuilder(
    column: $table.extra,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrainingSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrainingSessionsTable> {
  $$TrainingSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get plannedId =>
      $composableBuilder(column: $table.plannedId, builder: (column) => column);

  GeneratedColumn<String> get sport =>
      $composableBuilder(column: $table.sport, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<int> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumn<double> get rpe =>
      $composableBuilder(column: $table.rpe, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get extra =>
      $composableBuilder(column: $table.extra, builder: (column) => column);
}

class $$TrainingSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrainingSessionsTable,
          TrainingSessionRow,
          $$TrainingSessionsTableFilterComposer,
          $$TrainingSessionsTableOrderingComposer,
          $$TrainingSessionsTableAnnotationComposer,
          $$TrainingSessionsTableCreateCompanionBuilder,
          $$TrainingSessionsTableUpdateCompanionBuilder,
          (
            TrainingSessionRow,
            BaseReferences<
              _$AppDatabase,
              $TrainingSessionsTable,
              TrainingSessionRow
            >,
          ),
          TrainingSessionRow,
          PrefetchHooks Function()
        > {
  $$TrainingSessionsTableTableManager(
    _$AppDatabase db,
    $TrainingSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrainingSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrainingSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrainingSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> plannedId = const Value.absent(),
                Value<String> sport = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> startUtc = const Value.absent(),
                Value<int?> endUtc = const Value.absent(),
                Value<double?> rpe = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> extra = const Value.absent(),
              }) => TrainingSessionsCompanion(
                id: id,
                plannedId: plannedId,
                sport: sport,
                title: title,
                startUtc: startUtc,
                endUtc: endUtc,
                rpe: rpe,
                notes: notes,
                extra: extra,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> plannedId = const Value.absent(),
                required String sport,
                required String title,
                required int startUtc,
                Value<int?> endUtc = const Value.absent(),
                Value<double?> rpe = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> extra = const Value.absent(),
              }) => TrainingSessionsCompanion.insert(
                id: id,
                plannedId: plannedId,
                sport: sport,
                title: title,
                startUtc: startUtc,
                endUtc: endUtc,
                rpe: rpe,
                notes: notes,
                extra: extra,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrainingSessionsTable, TrainingSessionRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $TrainingSessionsTable,
                    TrainingSessionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrainingSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrainingSessionsTable,
      TrainingSessionRow,
      $$TrainingSessionsTableFilterComposer,
      $$TrainingSessionsTableOrderingComposer,
      $$TrainingSessionsTableAnnotationComposer,
      $$TrainingSessionsTableCreateCompanionBuilder,
      $$TrainingSessionsTableUpdateCompanionBuilder,
      (
        TrainingSessionRow,
        BaseReferences<
          _$AppDatabase,
          $TrainingSessionsTable,
          TrainingSessionRow
        >,
      ),
      TrainingSessionRow,
      PrefetchHooks Function()
    >;
typedef $$SetLogsTableCreateCompanionBuilder =
    SetLogsCompanion Function({
      Value<int> id,
      required int sessionId,
      Value<int?> itemId,
      Value<String?> exerciseId,
      required String title,
      required int position,
      required int setIndex,
      Value<int?> reps,
      Value<double?> kg,
      Value<int?> seconds,
      Value<double?> meters,
      Value<double?> rpe,
      Value<bool> warmup,
      Value<bool> done,
      Value<int?> loggedAtUtc,
    });
typedef $$SetLogsTableUpdateCompanionBuilder =
    SetLogsCompanion Function({
      Value<int> id,
      Value<int> sessionId,
      Value<int?> itemId,
      Value<String?> exerciseId,
      Value<String> title,
      Value<int> position,
      Value<int> setIndex,
      Value<int?> reps,
      Value<double?> kg,
      Value<int?> seconds,
      Value<double?> meters,
      Value<double?> rpe,
      Value<bool> warmup,
      Value<bool> done,
      Value<int?> loggedAtUtc,
    });

class $$SetLogsTableFilterComposer
    extends Composer<_$AppDatabase, $SetLogsTable> {
  $$SetLogsTableFilterComposer({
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

  ColumnFilters<int> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get setIndex => $composableBuilder(
    column: $table.setIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get meters => $composableBuilder(
    column: $table.meters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rpe => $composableBuilder(
    column: $table.rpe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get warmup => $composableBuilder(
    column: $table.warmup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get loggedAtUtc => $composableBuilder(
    column: $table.loggedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SetLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $SetLogsTable> {
  $$SetLogsTableOrderingComposer({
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

  ColumnOrderings<int> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get setIndex => $composableBuilder(
    column: $table.setIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get meters => $composableBuilder(
    column: $table.meters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rpe => $composableBuilder(
    column: $table.rpe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get warmup => $composableBuilder(
    column: $table.warmup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get loggedAtUtc => $composableBuilder(
    column: $table.loggedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SetLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SetLogsTable> {
  $$SetLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get setIndex =>
      $composableBuilder(column: $table.setIndex, builder: (column) => column);

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<double> get kg =>
      $composableBuilder(column: $table.kg, builder: (column) => column);

  GeneratedColumn<int> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => column);

  GeneratedColumn<double> get meters =>
      $composableBuilder(column: $table.meters, builder: (column) => column);

  GeneratedColumn<double> get rpe =>
      $composableBuilder(column: $table.rpe, builder: (column) => column);

  GeneratedColumn<bool> get warmup =>
      $composableBuilder(column: $table.warmup, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<int> get loggedAtUtc => $composableBuilder(
    column: $table.loggedAtUtc,
    builder: (column) => column,
  );
}

class $$SetLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SetLogsTable,
          SetLogRow,
          $$SetLogsTableFilterComposer,
          $$SetLogsTableOrderingComposer,
          $$SetLogsTableAnnotationComposer,
          $$SetLogsTableCreateCompanionBuilder,
          $$SetLogsTableUpdateCompanionBuilder,
          (SetLogRow, BaseReferences<_$AppDatabase, $SetLogsTable, SetLogRow>),
          SetLogRow,
          PrefetchHooks Function()
        > {
  $$SetLogsTableTableManager(_$AppDatabase db, $SetLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SetLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SetLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SetLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> sessionId = const Value.absent(),
                Value<int?> itemId = const Value.absent(),
                Value<String?> exerciseId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> setIndex = const Value.absent(),
                Value<int?> reps = const Value.absent(),
                Value<double?> kg = const Value.absent(),
                Value<int?> seconds = const Value.absent(),
                Value<double?> meters = const Value.absent(),
                Value<double?> rpe = const Value.absent(),
                Value<bool> warmup = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<int?> loggedAtUtc = const Value.absent(),
              }) => SetLogsCompanion(
                id: id,
                sessionId: sessionId,
                itemId: itemId,
                exerciseId: exerciseId,
                title: title,
                position: position,
                setIndex: setIndex,
                reps: reps,
                kg: kg,
                seconds: seconds,
                meters: meters,
                rpe: rpe,
                warmup: warmup,
                done: done,
                loggedAtUtc: loggedAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int sessionId,
                Value<int?> itemId = const Value.absent(),
                Value<String?> exerciseId = const Value.absent(),
                required String title,
                required int position,
                required int setIndex,
                Value<int?> reps = const Value.absent(),
                Value<double?> kg = const Value.absent(),
                Value<int?> seconds = const Value.absent(),
                Value<double?> meters = const Value.absent(),
                Value<double?> rpe = const Value.absent(),
                Value<bool> warmup = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<int?> loggedAtUtc = const Value.absent(),
              }) => SetLogsCompanion.insert(
                id: id,
                sessionId: sessionId,
                itemId: itemId,
                exerciseId: exerciseId,
                title: title,
                position: position,
                setIndex: setIndex,
                reps: reps,
                kg: kg,
                seconds: seconds,
                meters: meters,
                rpe: rpe,
                warmup: warmup,
                done: done,
                loggedAtUtc: loggedAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SetLogsTable, SetLogRow>(table),
                  BaseReferences<_$AppDatabase, $SetLogsTable, SetLogRow>(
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

typedef $$SetLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SetLogsTable,
      SetLogRow,
      $$SetLogsTableFilterComposer,
      $$SetLogsTableOrderingComposer,
      $$SetLogsTableAnnotationComposer,
      $$SetLogsTableCreateCompanionBuilder,
      $$SetLogsTableUpdateCompanionBuilder,
      (SetLogRow, BaseReferences<_$AppDatabase, $SetLogsTable, SetLogRow>),
      SetLogRow,
      PrefetchHooks Function()
    >;
typedef $$RoutesTableCreateCompanionBuilder =
    RoutesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> sport,
      required String points,
      required double meters,
      Value<String> source,
      required int createdAtUtc,
    });
typedef $$RoutesTableUpdateCompanionBuilder =
    RoutesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> sport,
      Value<String> points,
      Value<double> meters,
      Value<String> source,
      Value<int> createdAtUtc,
    });

class $$RoutesTableFilterComposer
    extends Composer<_$AppDatabase, $RoutesTable> {
  $$RoutesTableFilterComposer({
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

  ColumnFilters<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get points => $composableBuilder(
    column: $table.points,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get meters => $composableBuilder(
    column: $table.meters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $RoutesTable> {
  $$RoutesTableOrderingComposer({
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

  ColumnOrderings<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get points => $composableBuilder(
    column: $table.points,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get meters => $composableBuilder(
    column: $table.meters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoutesTable> {
  $$RoutesTableAnnotationComposer({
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

  GeneratedColumn<String> get sport =>
      $composableBuilder(column: $table.sport, builder: (column) => column);

  GeneratedColumn<String> get points =>
      $composableBuilder(column: $table.points, builder: (column) => column);

  GeneratedColumn<double> get meters =>
      $composableBuilder(column: $table.meters, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$RoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoutesTable,
          RouteRow,
          $$RoutesTableFilterComposer,
          $$RoutesTableOrderingComposer,
          $$RoutesTableAnnotationComposer,
          $$RoutesTableCreateCompanionBuilder,
          $$RoutesTableUpdateCompanionBuilder,
          (RouteRow, BaseReferences<_$AppDatabase, $RoutesTable, RouteRow>),
          RouteRow,
          PrefetchHooks Function()
        > {
  $$RoutesTableTableManager(_$AppDatabase db, $RoutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> sport = const Value.absent(),
                Value<String> points = const Value.absent(),
                Value<double> meters = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
              }) => RoutesCompanion(
                id: id,
                name: name,
                sport: sport,
                points: points,
                meters: meters,
                source: source,
                createdAtUtc: createdAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> sport = const Value.absent(),
                required String points,
                required double meters,
                Value<String> source = const Value.absent(),
                required int createdAtUtc,
              }) => RoutesCompanion.insert(
                id: id,
                name: name,
                sport: sport,
                points: points,
                meters: meters,
                source: source,
                createdAtUtc: createdAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RoutesTable, RouteRow>(table),
                  BaseReferences<_$AppDatabase, $RoutesTable, RouteRow>(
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

typedef $$RoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoutesTable,
      RouteRow,
      $$RoutesTableFilterComposer,
      $$RoutesTableOrderingComposer,
      $$RoutesTableAnnotationComposer,
      $$RoutesTableCreateCompanionBuilder,
      $$RoutesTableUpdateCompanionBuilder,
      (RouteRow, BaseReferences<_$AppDatabase, $RoutesTable, RouteRow>),
      RouteRow,
      PrefetchHooks Function()
    >;
typedef $$MotionSecondsTableCreateCompanionBuilder =
    MotionSecondsCompanion Function({
      required String deviceId,
      required int tsEpoch,
      required int count,
      required double countsPerG,
      required Uint8List samples,
      Value<int> rowid,
    });
typedef $$MotionSecondsTableUpdateCompanionBuilder =
    MotionSecondsCompanion Function({
      Value<String> deviceId,
      Value<int> tsEpoch,
      Value<int> count,
      Value<double> countsPerG,
      Value<Uint8List> samples,
      Value<int> rowid,
    });

class $$MotionSecondsTableFilterComposer
    extends Composer<_$AppDatabase, $MotionSecondsTable> {
  $$MotionSecondsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tsEpoch => $composableBuilder(
    column: $table.tsEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get countsPerG => $composableBuilder(
    column: $table.countsPerG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get samples => $composableBuilder(
    column: $table.samples,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MotionSecondsTableOrderingComposer
    extends Composer<_$AppDatabase, $MotionSecondsTable> {
  $$MotionSecondsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tsEpoch => $composableBuilder(
    column: $table.tsEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get countsPerG => $composableBuilder(
    column: $table.countsPerG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get samples => $composableBuilder(
    column: $table.samples,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MotionSecondsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MotionSecondsTable> {
  $$MotionSecondsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get tsEpoch =>
      $composableBuilder(column: $table.tsEpoch, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<double> get countsPerG => $composableBuilder(
    column: $table.countsPerG,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get samples =>
      $composableBuilder(column: $table.samples, builder: (column) => column);
}

class $$MotionSecondsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MotionSecondsTable,
          MotionSecondRow,
          $$MotionSecondsTableFilterComposer,
          $$MotionSecondsTableOrderingComposer,
          $$MotionSecondsTableAnnotationComposer,
          $$MotionSecondsTableCreateCompanionBuilder,
          $$MotionSecondsTableUpdateCompanionBuilder,
          (
            MotionSecondRow,
            BaseReferences<_$AppDatabase, $MotionSecondsTable, MotionSecondRow>,
          ),
          MotionSecondRow,
          PrefetchHooks Function()
        > {
  $$MotionSecondsTableTableManager(_$AppDatabase db, $MotionSecondsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MotionSecondsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MotionSecondsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MotionSecondsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceId = const Value.absent(),
                Value<int> tsEpoch = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<double> countsPerG = const Value.absent(),
                Value<Uint8List> samples = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MotionSecondsCompanion(
                deviceId: deviceId,
                tsEpoch: tsEpoch,
                count: count,
                countsPerG: countsPerG,
                samples: samples,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceId,
                required int tsEpoch,
                required int count,
                required double countsPerG,
                required Uint8List samples,
                Value<int> rowid = const Value.absent(),
              }) => MotionSecondsCompanion.insert(
                deviceId: deviceId,
                tsEpoch: tsEpoch,
                count: count,
                countsPerG: countsPerG,
                samples: samples,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MotionSecondsTable, MotionSecondRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MotionSecondsTable,
                    MotionSecondRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MotionSecondsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MotionSecondsTable,
      MotionSecondRow,
      $$MotionSecondsTableFilterComposer,
      $$MotionSecondsTableOrderingComposer,
      $$MotionSecondsTableAnnotationComposer,
      $$MotionSecondsTableCreateCompanionBuilder,
      $$MotionSecondsTableUpdateCompanionBuilder,
      (
        MotionSecondRow,
        BaseReferences<_$AppDatabase, $MotionSecondsTable, MotionSecondRow>,
      ),
      MotionSecondRow,
      PrefetchHooks Function()
    >;
typedef $$MotionCapturesTableCreateCompanionBuilder =
    MotionCapturesCompanion Function({
      Value<int> id,
      required String deviceId,
      required int startUtc,
      Value<int?> endUtc,
      Value<String?> stopReason,
      Value<int> seconds,
    });
typedef $$MotionCapturesTableUpdateCompanionBuilder =
    MotionCapturesCompanion Function({
      Value<int> id,
      Value<String> deviceId,
      Value<int> startUtc,
      Value<int?> endUtc,
      Value<String?> stopReason,
      Value<int> seconds,
    });

class $$MotionCapturesTableFilterComposer
    extends Composer<_$AppDatabase, $MotionCapturesTable> {
  $$MotionCapturesTableFilterComposer({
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

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stopReason => $composableBuilder(
    column: $table.stopReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MotionCapturesTableOrderingComposer
    extends Composer<_$AppDatabase, $MotionCapturesTable> {
  $$MotionCapturesTableOrderingComposer({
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

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stopReason => $composableBuilder(
    column: $table.stopReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MotionCapturesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MotionCapturesTable> {
  $$MotionCapturesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<int> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumn<String> get stopReason => $composableBuilder(
    column: $table.stopReason,
    builder: (column) => column,
  );

  GeneratedColumn<int> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => column);
}

class $$MotionCapturesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MotionCapturesTable,
          MotionCaptureRow,
          $$MotionCapturesTableFilterComposer,
          $$MotionCapturesTableOrderingComposer,
          $$MotionCapturesTableAnnotationComposer,
          $$MotionCapturesTableCreateCompanionBuilder,
          $$MotionCapturesTableUpdateCompanionBuilder,
          (
            MotionCaptureRow,
            BaseReferences<
              _$AppDatabase,
              $MotionCapturesTable,
              MotionCaptureRow
            >,
          ),
          MotionCaptureRow,
          PrefetchHooks Function()
        > {
  $$MotionCapturesTableTableManager(
    _$AppDatabase db,
    $MotionCapturesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MotionCapturesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MotionCapturesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MotionCapturesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> startUtc = const Value.absent(),
                Value<int?> endUtc = const Value.absent(),
                Value<String?> stopReason = const Value.absent(),
                Value<int> seconds = const Value.absent(),
              }) => MotionCapturesCompanion(
                id: id,
                deviceId: deviceId,
                startUtc: startUtc,
                endUtc: endUtc,
                stopReason: stopReason,
                seconds: seconds,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String deviceId,
                required int startUtc,
                Value<int?> endUtc = const Value.absent(),
                Value<String?> stopReason = const Value.absent(),
                Value<int> seconds = const Value.absent(),
              }) => MotionCapturesCompanion.insert(
                id: id,
                deviceId: deviceId,
                startUtc: startUtc,
                endUtc: endUtc,
                stopReason: stopReason,
                seconds: seconds,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MotionCapturesTable, MotionCaptureRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MotionCapturesTable,
                    MotionCaptureRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MotionCapturesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MotionCapturesTable,
      MotionCaptureRow,
      $$MotionCapturesTableFilterComposer,
      $$MotionCapturesTableOrderingComposer,
      $$MotionCapturesTableAnnotationComposer,
      $$MotionCapturesTableCreateCompanionBuilder,
      $$MotionCapturesTableUpdateCompanionBuilder,
      (
        MotionCaptureRow,
        BaseReferences<_$AppDatabase, $MotionCapturesTable, MotionCaptureRow>,
      ),
      MotionCaptureRow,
      PrefetchHooks Function()
    >;
typedef $$StrapDevicesTableCreateCompanionBuilder =
    StrapDevicesCompanion Function({Value<int> id, required String uuid});
typedef $$StrapDevicesTableUpdateCompanionBuilder =
    StrapDevicesCompanion Function({Value<int> id, Value<String> uuid});

class $$StrapDevicesTableFilterComposer
    extends Composer<_$AppDatabase, $StrapDevicesTable> {
  $$StrapDevicesTableFilterComposer({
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

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrapDevicesTableOrderingComposer
    extends Composer<_$AppDatabase, $StrapDevicesTable> {
  $$StrapDevicesTableOrderingComposer({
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

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrapDevicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StrapDevicesTable> {
  $$StrapDevicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);
}

class $$StrapDevicesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StrapDevicesTable,
          StrapDeviceRow,
          $$StrapDevicesTableFilterComposer,
          $$StrapDevicesTableOrderingComposer,
          $$StrapDevicesTableAnnotationComposer,
          $$StrapDevicesTableCreateCompanionBuilder,
          $$StrapDevicesTableUpdateCompanionBuilder,
          (
            StrapDeviceRow,
            BaseReferences<_$AppDatabase, $StrapDevicesTable, StrapDeviceRow>,
          ),
          StrapDeviceRow,
          PrefetchHooks Function()
        > {
  $$StrapDevicesTableTableManager(_$AppDatabase db, $StrapDevicesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrapDevicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrapDevicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrapDevicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uuid = const Value.absent(),
              }) => StrapDevicesCompanion(id: id, uuid: uuid),
          createCompanionCallback:
              ({Value<int> id = const Value.absent(), required String uuid}) =>
                  StrapDevicesCompanion.insert(id: id, uuid: uuid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrapDevicesTable, StrapDeviceRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StrapDevicesTable,
                    StrapDeviceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StrapDevicesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StrapDevicesTable,
      StrapDeviceRow,
      $$StrapDevicesTableFilterComposer,
      $$StrapDevicesTableOrderingComposer,
      $$StrapDevicesTableAnnotationComposer,
      $$StrapDevicesTableCreateCompanionBuilder,
      $$StrapDevicesTableUpdateCompanionBuilder,
      (
        StrapDeviceRow,
        BaseReferences<_$AppDatabase, $StrapDevicesTable, StrapDeviceRow>,
      ),
      StrapDeviceRow,
      PrefetchHooks Function()
    >;
typedef $$StrapHoursTableCreateCompanionBuilder =
    StrapHoursCompanion Function({
      required int device,
      required int hour,
      required int format,
      required int count,
      required int firstTs,
      required int lastTs,
      required Uint8List seconds,
    });
typedef $$StrapHoursTableUpdateCompanionBuilder =
    StrapHoursCompanion Function({
      Value<int> device,
      Value<int> hour,
      Value<int> format,
      Value<int> count,
      Value<int> firstTs,
      Value<int> lastTs,
      Value<Uint8List> seconds,
    });

class $$StrapHoursTableFilterComposer
    extends Composer<_$AppDatabase, $StrapHoursTable> {
  $$StrapHoursTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstTs => $composableBuilder(
    column: $table.firstTs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastTs => $composableBuilder(
    column: $table.lastTs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrapHoursTableOrderingComposer
    extends Composer<_$AppDatabase, $StrapHoursTable> {
  $$StrapHoursTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstTs => $composableBuilder(
    column: $table.firstTs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastTs => $composableBuilder(
    column: $table.lastTs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrapHoursTableAnnotationComposer
    extends Composer<_$AppDatabase, $StrapHoursTable> {
  $$StrapHoursTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get device =>
      $composableBuilder(column: $table.device, builder: (column) => column);

  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<int> get firstTs =>
      $composableBuilder(column: $table.firstTs, builder: (column) => column);

  GeneratedColumn<int> get lastTs =>
      $composableBuilder(column: $table.lastTs, builder: (column) => column);

  GeneratedColumn<Uint8List> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => column);
}

class $$StrapHoursTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StrapHoursTable,
          StrapHourRow,
          $$StrapHoursTableFilterComposer,
          $$StrapHoursTableOrderingComposer,
          $$StrapHoursTableAnnotationComposer,
          $$StrapHoursTableCreateCompanionBuilder,
          $$StrapHoursTableUpdateCompanionBuilder,
          (
            StrapHourRow,
            BaseReferences<_$AppDatabase, $StrapHoursTable, StrapHourRow>,
          ),
          StrapHourRow,
          PrefetchHooks Function()
        > {
  $$StrapHoursTableTableManager(_$AppDatabase db, $StrapHoursTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrapHoursTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrapHoursTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrapHoursTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> device = const Value.absent(),
                Value<int> hour = const Value.absent(),
                Value<int> format = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<int> firstTs = const Value.absent(),
                Value<int> lastTs = const Value.absent(),
                Value<Uint8List> seconds = const Value.absent(),
              }) => StrapHoursCompanion(
                device: device,
                hour: hour,
                format: format,
                count: count,
                firstTs: firstTs,
                lastTs: lastTs,
                seconds: seconds,
              ),
          createCompanionCallback:
              ({
                required int device,
                required int hour,
                required int format,
                required int count,
                required int firstTs,
                required int lastTs,
                required Uint8List seconds,
              }) => StrapHoursCompanion.insert(
                device: device,
                hour: hour,
                format: format,
                count: count,
                firstTs: firstTs,
                lastTs: lastTs,
                seconds: seconds,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrapHoursTable, StrapHourRow>(table),
                  BaseReferences<_$AppDatabase, $StrapHoursTable, StrapHourRow>(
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

typedef $$StrapHoursTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StrapHoursTable,
      StrapHourRow,
      $$StrapHoursTableFilterComposer,
      $$StrapHoursTableOrderingComposer,
      $$StrapHoursTableAnnotationComposer,
      $$StrapHoursTableCreateCompanionBuilder,
      $$StrapHoursTableUpdateCompanionBuilder,
      (
        StrapHourRow,
        BaseReferences<_$AppDatabase, $StrapHoursTable, StrapHourRow>,
      ),
      StrapHourRow,
      PrefetchHooks Function()
    >;
typedef $$RawHoursTableCreateCompanionBuilder =
    RawHoursCompanion Function({
      required int device,
      required int hour,
      required int format,
      required int count,
      required Uint8List packets,
    });
typedef $$RawHoursTableUpdateCompanionBuilder =
    RawHoursCompanion Function({
      Value<int> device,
      Value<int> hour,
      Value<int> format,
      Value<int> count,
      Value<Uint8List> packets,
    });

class $$RawHoursTableFilterComposer
    extends Composer<_$AppDatabase, $RawHoursTable> {
  $$RawHoursTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get packets => $composableBuilder(
    column: $table.packets,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RawHoursTableOrderingComposer
    extends Composer<_$AppDatabase, $RawHoursTable> {
  $$RawHoursTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get packets => $composableBuilder(
    column: $table.packets,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RawHoursTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawHoursTable> {
  $$RawHoursTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get device =>
      $composableBuilder(column: $table.device, builder: (column) => column);

  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<Uint8List> get packets =>
      $composableBuilder(column: $table.packets, builder: (column) => column);
}

class $$RawHoursTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawHoursTable,
          RawHourRow,
          $$RawHoursTableFilterComposer,
          $$RawHoursTableOrderingComposer,
          $$RawHoursTableAnnotationComposer,
          $$RawHoursTableCreateCompanionBuilder,
          $$RawHoursTableUpdateCompanionBuilder,
          (
            RawHourRow,
            BaseReferences<_$AppDatabase, $RawHoursTable, RawHourRow>,
          ),
          RawHourRow,
          PrefetchHooks Function()
        > {
  $$RawHoursTableTableManager(_$AppDatabase db, $RawHoursTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawHoursTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawHoursTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawHoursTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> device = const Value.absent(),
                Value<int> hour = const Value.absent(),
                Value<int> format = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<Uint8List> packets = const Value.absent(),
              }) => RawHoursCompanion(
                device: device,
                hour: hour,
                format: format,
                count: count,
                packets: packets,
              ),
          createCompanionCallback:
              ({
                required int device,
                required int hour,
                required int format,
                required int count,
                required Uint8List packets,
              }) => RawHoursCompanion.insert(
                device: device,
                hour: hour,
                format: format,
                count: count,
                packets: packets,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawHoursTable, RawHourRow>(table),
                  BaseReferences<_$AppDatabase, $RawHoursTable, RawHourRow>(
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

typedef $$RawHoursTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawHoursTable,
      RawHourRow,
      $$RawHoursTableFilterComposer,
      $$RawHoursTableOrderingComposer,
      $$RawHoursTableAnnotationComposer,
      $$RawHoursTableCreateCompanionBuilder,
      $$RawHoursTableUpdateCompanionBuilder,
      (RawHourRow, BaseReferences<_$AppDatabase, $RawHoursTable, RawHourRow>),
      RawHourRow,
      PrefetchHooks Function()
    >;
typedef $$PlanChangesTableCreateCompanionBuilder =
    PlanChangesCompanion Function({
      Value<int> id,
      required int plannedId,
      required String day,
      required String action,
      Value<String?> toDay,
      required int createdAtUtc,
    });
typedef $$PlanChangesTableUpdateCompanionBuilder =
    PlanChangesCompanion Function({
      Value<int> id,
      Value<int> plannedId,
      Value<String> day,
      Value<String> action,
      Value<String?> toDay,
      Value<int> createdAtUtc,
    });

class $$PlanChangesTableFilterComposer
    extends Composer<_$AppDatabase, $PlanChangesTable> {
  $$PlanChangesTableFilterComposer({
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

  ColumnFilters<int> get plannedId => $composableBuilder(
    column: $table.plannedId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toDay => $composableBuilder(
    column: $table.toDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlanChangesTableOrderingComposer
    extends Composer<_$AppDatabase, $PlanChangesTable> {
  $$PlanChangesTableOrderingComposer({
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

  ColumnOrderings<int> get plannedId => $composableBuilder(
    column: $table.plannedId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toDay => $composableBuilder(
    column: $table.toDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlanChangesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlanChangesTable> {
  $$PlanChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get plannedId =>
      $composableBuilder(column: $table.plannedId, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get toDay =>
      $composableBuilder(column: $table.toDay, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$PlanChangesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlanChangesTable,
          PlanChangeRow,
          $$PlanChangesTableFilterComposer,
          $$PlanChangesTableOrderingComposer,
          $$PlanChangesTableAnnotationComposer,
          $$PlanChangesTableCreateCompanionBuilder,
          $$PlanChangesTableUpdateCompanionBuilder,
          (
            PlanChangeRow,
            BaseReferences<_$AppDatabase, $PlanChangesTable, PlanChangeRow>,
          ),
          PlanChangeRow,
          PrefetchHooks Function()
        > {
  $$PlanChangesTableTableManager(_$AppDatabase db, $PlanChangesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlanChangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlanChangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlanChangesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> plannedId = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String?> toDay = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
              }) => PlanChangesCompanion(
                id: id,
                plannedId: plannedId,
                day: day,
                action: action,
                toDay: toDay,
                createdAtUtc: createdAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int plannedId,
                required String day,
                required String action,
                Value<String?> toDay = const Value.absent(),
                required int createdAtUtc,
              }) => PlanChangesCompanion.insert(
                id: id,
                plannedId: plannedId,
                day: day,
                action: action,
                toDay: toDay,
                createdAtUtc: createdAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlanChangesTable, PlanChangeRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PlanChangesTable,
                    PlanChangeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlanChangesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlanChangesTable,
      PlanChangeRow,
      $$PlanChangesTableFilterComposer,
      $$PlanChangesTableOrderingComposer,
      $$PlanChangesTableAnnotationComposer,
      $$PlanChangesTableCreateCompanionBuilder,
      $$PlanChangesTableUpdateCompanionBuilder,
      (
        PlanChangeRow,
        BaseReferences<_$AppDatabase, $PlanChangesTable, PlanChangeRow>,
      ),
      PlanChangeRow,
      PrefetchHooks Function()
    >;
typedef $$SpeedSamplesTableCreateCompanionBuilder =
    SpeedSamplesCompanion Function({
      Value<int> t,
      Value<double?> speedMps,
      required double accuracyM,
    });
typedef $$SpeedSamplesTableUpdateCompanionBuilder =
    SpeedSamplesCompanion Function({
      Value<int> t,
      Value<double?> speedMps,
      Value<double> accuracyM,
    });

class $$SpeedSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $SpeedSamplesTable> {
  $$SpeedSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get t => $composableBuilder(
    column: $table.t,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speedMps => $composableBuilder(
    column: $table.speedMps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accuracyM => $composableBuilder(
    column: $table.accuracyM,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpeedSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $SpeedSamplesTable> {
  $$SpeedSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get t => $composableBuilder(
    column: $table.t,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speedMps => $composableBuilder(
    column: $table.speedMps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accuracyM => $composableBuilder(
    column: $table.accuracyM,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpeedSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpeedSamplesTable> {
  $$SpeedSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get t =>
      $composableBuilder(column: $table.t, builder: (column) => column);

  GeneratedColumn<double> get speedMps =>
      $composableBuilder(column: $table.speedMps, builder: (column) => column);

  GeneratedColumn<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => column);
}

class $$SpeedSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpeedSamplesTable,
          SpeedSampleRow,
          $$SpeedSamplesTableFilterComposer,
          $$SpeedSamplesTableOrderingComposer,
          $$SpeedSamplesTableAnnotationComposer,
          $$SpeedSamplesTableCreateCompanionBuilder,
          $$SpeedSamplesTableUpdateCompanionBuilder,
          (
            SpeedSampleRow,
            BaseReferences<_$AppDatabase, $SpeedSamplesTable, SpeedSampleRow>,
          ),
          SpeedSampleRow,
          PrefetchHooks Function()
        > {
  $$SpeedSamplesTableTableManager(_$AppDatabase db, $SpeedSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpeedSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpeedSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpeedSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> t = const Value.absent(),
                Value<double?> speedMps = const Value.absent(),
                Value<double> accuracyM = const Value.absent(),
              }) => SpeedSamplesCompanion(
                t: t,
                speedMps: speedMps,
                accuracyM: accuracyM,
              ),
          createCompanionCallback:
              ({
                Value<int> t = const Value.absent(),
                Value<double?> speedMps = const Value.absent(),
                required double accuracyM,
              }) => SpeedSamplesCompanion.insert(
                t: t,
                speedMps: speedMps,
                accuracyM: accuracyM,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpeedSamplesTable, SpeedSampleRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SpeedSamplesTable,
                    SpeedSampleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpeedSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpeedSamplesTable,
      SpeedSampleRow,
      $$SpeedSamplesTableFilterComposer,
      $$SpeedSamplesTableOrderingComposer,
      $$SpeedSamplesTableAnnotationComposer,
      $$SpeedSamplesTableCreateCompanionBuilder,
      $$SpeedSamplesTableUpdateCompanionBuilder,
      (
        SpeedSampleRow,
        BaseReferences<_$AppDatabase, $SpeedSamplesTable, SpeedSampleRow>,
      ),
      SpeedSampleRow,
      PrefetchHooks Function()
    >;
typedef $$StrapMinutesTableCreateCompanionBuilder =
    StrapMinutesCompanion Function({
      required int hour,
      required int recorded,
      required int worn,
    });
typedef $$StrapMinutesTableUpdateCompanionBuilder =
    StrapMinutesCompanion Function({
      Value<int> hour,
      Value<int> recorded,
      Value<int> worn,
    });

class $$StrapMinutesTableFilterComposer
    extends Composer<_$AppDatabase, $StrapMinutesTable> {
  $$StrapMinutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recorded => $composableBuilder(
    column: $table.recorded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get worn => $composableBuilder(
    column: $table.worn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrapMinutesTableOrderingComposer
    extends Composer<_$AppDatabase, $StrapMinutesTable> {
  $$StrapMinutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recorded => $composableBuilder(
    column: $table.recorded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get worn => $composableBuilder(
    column: $table.worn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrapMinutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StrapMinutesTable> {
  $$StrapMinutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get recorded =>
      $composableBuilder(column: $table.recorded, builder: (column) => column);

  GeneratedColumn<int> get worn =>
      $composableBuilder(column: $table.worn, builder: (column) => column);
}

class $$StrapMinutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StrapMinutesTable,
          StrapMinuteRow,
          $$StrapMinutesTableFilterComposer,
          $$StrapMinutesTableOrderingComposer,
          $$StrapMinutesTableAnnotationComposer,
          $$StrapMinutesTableCreateCompanionBuilder,
          $$StrapMinutesTableUpdateCompanionBuilder,
          (
            StrapMinuteRow,
            BaseReferences<_$AppDatabase, $StrapMinutesTable, StrapMinuteRow>,
          ),
          StrapMinuteRow,
          PrefetchHooks Function()
        > {
  $$StrapMinutesTableTableManager(_$AppDatabase db, $StrapMinutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrapMinutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrapMinutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrapMinutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> hour = const Value.absent(),
                Value<int> recorded = const Value.absent(),
                Value<int> worn = const Value.absent(),
              }) => StrapMinutesCompanion(
                hour: hour,
                recorded: recorded,
                worn: worn,
              ),
          createCompanionCallback:
              ({required int hour, required int recorded, required int worn}) =>
                  StrapMinutesCompanion.insert(
                    hour: hour,
                    recorded: recorded,
                    worn: worn,
                  ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrapMinutesTable, StrapMinuteRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StrapMinutesTable,
                    StrapMinuteRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StrapMinutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StrapMinutesTable,
      StrapMinuteRow,
      $$StrapMinutesTableFilterComposer,
      $$StrapMinutesTableOrderingComposer,
      $$StrapMinutesTableAnnotationComposer,
      $$StrapMinutesTableCreateCompanionBuilder,
      $$StrapMinutesTableUpdateCompanionBuilder,
      (
        StrapMinuteRow,
        BaseReferences<_$AppDatabase, $StrapMinutesTable, StrapMinuteRow>,
      ),
      StrapMinuteRow,
      PrefetchHooks Function()
    >;
typedef $$StrapGapsTableCreateCompanionBuilder =
    StrapGapsCompanion Function({
      Value<int> startUtc,
      required int endUtc,
      required GapCause cause,
      Value<bool> confirmed,
    });
typedef $$StrapGapsTableUpdateCompanionBuilder =
    StrapGapsCompanion Function({
      Value<int> startUtc,
      Value<int> endUtc,
      Value<GapCause> cause,
      Value<bool> confirmed,
    });

class $$StrapGapsTableFilterComposer
    extends Composer<_$AppDatabase, $StrapGapsTable> {
  $$StrapGapsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GapCause, GapCause, String> get cause =>
      $composableBuilder(
        column: $table.cause,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrapGapsTableOrderingComposer
    extends Composer<_$AppDatabase, $StrapGapsTable> {
  $$StrapGapsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cause => $composableBuilder(
    column: $table.cause,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrapGapsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StrapGapsTable> {
  $$StrapGapsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<int> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GapCause, String> get cause =>
      $composableBuilder(column: $table.cause, builder: (column) => column);

  GeneratedColumn<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => column);
}

class $$StrapGapsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StrapGapsTable,
          StrapGapRow,
          $$StrapGapsTableFilterComposer,
          $$StrapGapsTableOrderingComposer,
          $$StrapGapsTableAnnotationComposer,
          $$StrapGapsTableCreateCompanionBuilder,
          $$StrapGapsTableUpdateCompanionBuilder,
          (
            StrapGapRow,
            BaseReferences<_$AppDatabase, $StrapGapsTable, StrapGapRow>,
          ),
          StrapGapRow,
          PrefetchHooks Function()
        > {
  $$StrapGapsTableTableManager(_$AppDatabase db, $StrapGapsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrapGapsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrapGapsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrapGapsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> startUtc = const Value.absent(),
                Value<int> endUtc = const Value.absent(),
                Value<GapCause> cause = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
              }) => StrapGapsCompanion(
                startUtc: startUtc,
                endUtc: endUtc,
                cause: cause,
                confirmed: confirmed,
              ),
          createCompanionCallback:
              ({
                Value<int> startUtc = const Value.absent(),
                required int endUtc,
                required GapCause cause,
                Value<bool> confirmed = const Value.absent(),
              }) => StrapGapsCompanion.insert(
                startUtc: startUtc,
                endUtc: endUtc,
                cause: cause,
                confirmed: confirmed,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrapGapsTable, StrapGapRow>(table),
                  BaseReferences<_$AppDatabase, $StrapGapsTable, StrapGapRow>(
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

typedef $$StrapGapsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StrapGapsTable,
      StrapGapRow,
      $$StrapGapsTableFilterComposer,
      $$StrapGapsTableOrderingComposer,
      $$StrapGapsTableAnnotationComposer,
      $$StrapGapsTableCreateCompanionBuilder,
      $$StrapGapsTableUpdateCompanionBuilder,
      (
        StrapGapRow,
        BaseReferences<_$AppDatabase, $StrapGapsTable, StrapGapRow>,
      ),
      StrapGapRow,
      PrefetchHooks Function()
    >;
typedef $$StrapWristTableCreateCompanionBuilder =
    StrapWristCompanion Function({
      required int ts,
      required bool isOn,
      Value<int> rowid,
    });
typedef $$StrapWristTableUpdateCompanionBuilder =
    StrapWristCompanion Function({
      Value<int> ts,
      Value<bool> isOn,
      Value<int> rowid,
    });

class $$StrapWristTableFilterComposer
    extends Composer<_$AppDatabase, $StrapWristTable> {
  $$StrapWristTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get ts => $composableBuilder(
    column: $table.ts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOn => $composableBuilder(
    column: $table.isOn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrapWristTableOrderingComposer
    extends Composer<_$AppDatabase, $StrapWristTable> {
  $$StrapWristTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get ts => $composableBuilder(
    column: $table.ts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOn => $composableBuilder(
    column: $table.isOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrapWristTableAnnotationComposer
    extends Composer<_$AppDatabase, $StrapWristTable> {
  $$StrapWristTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get ts =>
      $composableBuilder(column: $table.ts, builder: (column) => column);

  GeneratedColumn<bool> get isOn =>
      $composableBuilder(column: $table.isOn, builder: (column) => column);
}

class $$StrapWristTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StrapWristTable,
          StrapWristRow,
          $$StrapWristTableFilterComposer,
          $$StrapWristTableOrderingComposer,
          $$StrapWristTableAnnotationComposer,
          $$StrapWristTableCreateCompanionBuilder,
          $$StrapWristTableUpdateCompanionBuilder,
          (
            StrapWristRow,
            BaseReferences<_$AppDatabase, $StrapWristTable, StrapWristRow>,
          ),
          StrapWristRow,
          PrefetchHooks Function()
        > {
  $$StrapWristTableTableManager(_$AppDatabase db, $StrapWristTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrapWristTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrapWristTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrapWristTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> ts = const Value.absent(),
                Value<bool> isOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StrapWristCompanion(ts: ts, isOn: isOn, rowid: rowid),
          createCompanionCallback:
              ({
                required int ts,
                required bool isOn,
                Value<int> rowid = const Value.absent(),
              }) =>
                  StrapWristCompanion.insert(ts: ts, isOn: isOn, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrapWristTable, StrapWristRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StrapWristTable,
                    StrapWristRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StrapWristTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StrapWristTable,
      StrapWristRow,
      $$StrapWristTableFilterComposer,
      $$StrapWristTableOrderingComposer,
      $$StrapWristTableAnnotationComposer,
      $$StrapWristTableCreateCompanionBuilder,
      $$StrapWristTableUpdateCompanionBuilder,
      (
        StrapWristRow,
        BaseReferences<_$AppDatabase, $StrapWristTable, StrapWristRow>,
      ),
      StrapWristRow,
      PrefetchHooks Function()
    >;
typedef $$WeightEntriesTableCreateCompanionBuilder =
    WeightEntriesCompanion Function({
      Value<int> id,
      required int atUtc,
      required double kg,
      Value<bool> carried,
    });
typedef $$WeightEntriesTableUpdateCompanionBuilder =
    WeightEntriesCompanion Function({
      Value<int> id,
      Value<int> atUtc,
      Value<double> kg,
      Value<bool> carried,
    });

class $$WeightEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $WeightEntriesTable> {
  $$WeightEntriesTableFilterComposer({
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

  ColumnFilters<int> get atUtc => $composableBuilder(
    column: $table.atUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get carried => $composableBuilder(
    column: $table.carried,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WeightEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $WeightEntriesTable> {
  $$WeightEntriesTableOrderingComposer({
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

  ColumnOrderings<int> get atUtc => $composableBuilder(
    column: $table.atUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get carried => $composableBuilder(
    column: $table.carried,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WeightEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeightEntriesTable> {
  $$WeightEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get atUtc =>
      $composableBuilder(column: $table.atUtc, builder: (column) => column);

  GeneratedColumn<double> get kg =>
      $composableBuilder(column: $table.kg, builder: (column) => column);

  GeneratedColumn<bool> get carried =>
      $composableBuilder(column: $table.carried, builder: (column) => column);
}

class $$WeightEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeightEntriesTable,
          WeightRow,
          $$WeightEntriesTableFilterComposer,
          $$WeightEntriesTableOrderingComposer,
          $$WeightEntriesTableAnnotationComposer,
          $$WeightEntriesTableCreateCompanionBuilder,
          $$WeightEntriesTableUpdateCompanionBuilder,
          (
            WeightRow,
            BaseReferences<_$AppDatabase, $WeightEntriesTable, WeightRow>,
          ),
          WeightRow,
          PrefetchHooks Function()
        > {
  $$WeightEntriesTableTableManager(_$AppDatabase db, $WeightEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeightEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeightEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeightEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> atUtc = const Value.absent(),
                Value<double> kg = const Value.absent(),
                Value<bool> carried = const Value.absent(),
              }) => WeightEntriesCompanion(
                id: id,
                atUtc: atUtc,
                kg: kg,
                carried: carried,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int atUtc,
                required double kg,
                Value<bool> carried = const Value.absent(),
              }) => WeightEntriesCompanion.insert(
                id: id,
                atUtc: atUtc,
                kg: kg,
                carried: carried,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeightEntriesTable, WeightRow>(table),
                  BaseReferences<_$AppDatabase, $WeightEntriesTable, WeightRow>(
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

typedef $$WeightEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeightEntriesTable,
      WeightRow,
      $$WeightEntriesTableFilterComposer,
      $$WeightEntriesTableOrderingComposer,
      $$WeightEntriesTableAnnotationComposer,
      $$WeightEntriesTableCreateCompanionBuilder,
      $$WeightEntriesTableUpdateCompanionBuilder,
      (
        WeightRow,
        BaseReferences<_$AppDatabase, $WeightEntriesTable, WeightRow>,
      ),
      WeightRow,
      PrefetchHooks Function()
    >;
typedef $$DayNotesTableCreateCompanionBuilder =
    DayNotesCompanion Function({
      required String day,
      required NoteFor forWhat,
      required Set<String> tags,
      Value<String> note,
      Value<int> rowid,
    });
typedef $$DayNotesTableUpdateCompanionBuilder =
    DayNotesCompanion Function({
      Value<String> day,
      Value<NoteFor> forWhat,
      Value<Set<String>> tags,
      Value<String> note,
      Value<int> rowid,
    });

class $$DayNotesTableFilterComposer
    extends Composer<_$AppDatabase, $DayNotesTable> {
  $$DayNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<NoteFor, NoteFor, String> get forWhat =>
      $composableBuilder(
        column: $table.forWhat,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Set<String>, Set<String>, String> get tags =>
      $composableBuilder(
        column: $table.tags,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DayNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $DayNotesTable> {
  $$DayNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get forWhat => $composableBuilder(
    column: $table.forWhat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DayNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DayNotesTable> {
  $$DayNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NoteFor, String> get forWhat =>
      $composableBuilder(column: $table.forWhat, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Set<String>, String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$DayNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DayNotesTable,
          DayNoteRow,
          $$DayNotesTableFilterComposer,
          $$DayNotesTableOrderingComposer,
          $$DayNotesTableAnnotationComposer,
          $$DayNotesTableCreateCompanionBuilder,
          $$DayNotesTableUpdateCompanionBuilder,
          (
            DayNoteRow,
            BaseReferences<_$AppDatabase, $DayNotesTable, DayNoteRow>,
          ),
          DayNoteRow,
          PrefetchHooks Function()
        > {
  $$DayNotesTableTableManager(_$AppDatabase db, $DayNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DayNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DayNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DayNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<NoteFor> forWhat = const Value.absent(),
                Value<Set<String>> tags = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DayNotesCompanion(
                day: day,
                forWhat: forWhat,
                tags: tags,
                note: note,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                required NoteFor forWhat,
                required Set<String> tags,
                Value<String> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DayNotesCompanion.insert(
                day: day,
                forWhat: forWhat,
                tags: tags,
                note: note,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DayNotesTable, DayNoteRow>(table),
                  BaseReferences<_$AppDatabase, $DayNotesTable, DayNoteRow>(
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

typedef $$DayNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DayNotesTable,
      DayNoteRow,
      $$DayNotesTableFilterComposer,
      $$DayNotesTableOrderingComposer,
      $$DayNotesTableAnnotationComposer,
      $$DayNotesTableCreateCompanionBuilder,
      $$DayNotesTableUpdateCompanionBuilder,
      (DayNoteRow, BaseReferences<_$AppDatabase, $DayNotesTable, DayNoteRow>),
      DayNoteRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DailyCyclesTableTableManager get dailyCycles =>
      $$DailyCyclesTableTableManager(_db, _db.dailyCycles);
  $$SleepsTableTableManager get sleeps =>
      $$SleepsTableTableManager(_db, _db.sleeps);
  $$WorkoutsTableTableManager get workouts =>
      $$WorkoutsTableTableManager(_db, _db.workouts);
  $$JournalAnswersTableTableManager get journalAnswers =>
      $$JournalAnswersTableTableManager(_db, _db.journalAnswers);
  $$StrapSamplesTableTableManager get strapSamples =>
      $$StrapSamplesTableTableManager(_db, _db.strapSamples);
  $$RawStrapRecordsTableTableManager get rawStrapRecords =>
      $$RawStrapRecordsTableTableManager(_db, _db.rawStrapRecords);
  $$SleepNightsTableTableManager get sleepNights =>
      $$SleepNightsTableTableManager(_db, _db.sleepNights);
  $$PlacesTableTableManager get places =>
      $$PlacesTableTableManager(_db, _db.places);
  $$VisitsTableTableManager get visits =>
      $$VisitsTableTableManager(_db, _db.visits);
  $$ActivityLabelsTableTableManager get activityLabels =>
      $$ActivityLabelsTableTableManager(_db, _db.activityLabels);
  $$DailySummariesTableTableManager get dailySummaries =>
      $$DailySummariesTableTableManager(_db, _db.dailySummaries);
  $$CustomExercisesTableTableManager get customExercises =>
      $$CustomExercisesTableTableManager(_db, _db.customExercises);
  $$ProgramsTableTableManager get programs =>
      $$ProgramsTableTableManager(_db, _db.programs);
  $$PlannedSessionsTableTableManager get plannedSessions =>
      $$PlannedSessionsTableTableManager(_db, _db.plannedSessions);
  $$PlannedItemsTableTableManager get plannedItems =>
      $$PlannedItemsTableTableManager(_db, _db.plannedItems);
  $$TrainingSessionsTableTableManager get trainingSessions =>
      $$TrainingSessionsTableTableManager(_db, _db.trainingSessions);
  $$SetLogsTableTableManager get setLogs =>
      $$SetLogsTableTableManager(_db, _db.setLogs);
  $$RoutesTableTableManager get routes =>
      $$RoutesTableTableManager(_db, _db.routes);
  $$MotionSecondsTableTableManager get motionSeconds =>
      $$MotionSecondsTableTableManager(_db, _db.motionSeconds);
  $$MotionCapturesTableTableManager get motionCaptures =>
      $$MotionCapturesTableTableManager(_db, _db.motionCaptures);
  $$StrapDevicesTableTableManager get strapDevices =>
      $$StrapDevicesTableTableManager(_db, _db.strapDevices);
  $$StrapHoursTableTableManager get strapHours =>
      $$StrapHoursTableTableManager(_db, _db.strapHours);
  $$RawHoursTableTableManager get rawHours =>
      $$RawHoursTableTableManager(_db, _db.rawHours);
  $$PlanChangesTableTableManager get planChanges =>
      $$PlanChangesTableTableManager(_db, _db.planChanges);
  $$SpeedSamplesTableTableManager get speedSamples =>
      $$SpeedSamplesTableTableManager(_db, _db.speedSamples);
  $$StrapMinutesTableTableManager get strapMinutes =>
      $$StrapMinutesTableTableManager(_db, _db.strapMinutes);
  $$StrapGapsTableTableManager get strapGaps =>
      $$StrapGapsTableTableManager(_db, _db.strapGaps);
  $$StrapWristTableTableManager get strapWrist =>
      $$StrapWristTableTableManager(_db, _db.strapWrist);
  $$WeightEntriesTableTableManager get weightEntries =>
      $$WeightEntriesTableTableManager(_db, _db.weightEntries);
  $$DayNotesTableTableManager get dayNotes =>
      $$DayNotesTableTableManager(_db, _db.dayNotes);
}
