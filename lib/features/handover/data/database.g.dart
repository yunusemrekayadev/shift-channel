// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $MessagesTable extends Messages with TableInfo<$MessagesTable, Message> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bucketMeta = const VerificationMeta('bucket');
  @override
  late final GeneratedColumn<String> bucket = GeneratedColumn<String>(
    'bucket',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _issueMeta = const VerificationMeta('issue');
  @override
  late final GeneratedColumn<String> issue = GeneratedColumn<String>(
    'issue',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    channel,
    id,
    bucket,
    timestamp,
    sequence,
    payload,
    issue,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<Message> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bucket')) {
      context.handle(
        _bucketMeta,
        bucket.isAcceptableOrUnknown(data['bucket']!, _bucketMeta),
      );
    } else if (isInserting) {
      context.missing(_bucketMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('issue')) {
      context.handle(
        _issueMeta,
        issue.isAcceptableOrUnknown(data['issue']!, _issueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {channel, id};
  @override
  Message map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Message(
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bucket: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bucket'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      ),
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      issue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issue'],
      ),
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class Message extends DataClass implements Insertable<Message> {
  final String channel;
  final String id;
  final String bucket;
  final DateTime timestamp;
  final int? sequence;
  final String payload;
  final String? issue;
  const Message({
    required this.channel,
    required this.id,
    required this.bucket,
    required this.timestamp,
    this.sequence,
    required this.payload,
    this.issue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['channel'] = Variable<String>(channel);
    map['id'] = Variable<String>(id);
    map['bucket'] = Variable<String>(bucket);
    map['timestamp'] = Variable<DateTime>(timestamp);
    if (!nullToAbsent || sequence != null) {
      map['sequence'] = Variable<int>(sequence);
    }
    map['payload'] = Variable<String>(payload);
    if (!nullToAbsent || issue != null) {
      map['issue'] = Variable<String>(issue);
    }
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      channel: Value(channel),
      id: Value(id),
      bucket: Value(bucket),
      timestamp: Value(timestamp),
      sequence: sequence == null && nullToAbsent
          ? const Value.absent()
          : Value(sequence),
      payload: Value(payload),
      issue: issue == null && nullToAbsent
          ? const Value.absent()
          : Value(issue),
    );
  }

  factory Message.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Message(
      channel: serializer.fromJson<String>(json['channel']),
      id: serializer.fromJson<String>(json['id']),
      bucket: serializer.fromJson<String>(json['bucket']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      sequence: serializer.fromJson<int?>(json['sequence']),
      payload: serializer.fromJson<String>(json['payload']),
      issue: serializer.fromJson<String?>(json['issue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'channel': serializer.toJson<String>(channel),
      'id': serializer.toJson<String>(id),
      'bucket': serializer.toJson<String>(bucket),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'sequence': serializer.toJson<int?>(sequence),
      'payload': serializer.toJson<String>(payload),
      'issue': serializer.toJson<String?>(issue),
    };
  }

  Message copyWith({
    String? channel,
    String? id,
    String? bucket,
    DateTime? timestamp,
    Value<int?> sequence = const Value.absent(),
    String? payload,
    Value<String?> issue = const Value.absent(),
  }) => Message(
    channel: channel ?? this.channel,
    id: id ?? this.id,
    bucket: bucket ?? this.bucket,
    timestamp: timestamp ?? this.timestamp,
    sequence: sequence.present ? sequence.value : this.sequence,
    payload: payload ?? this.payload,
    issue: issue.present ? issue.value : this.issue,
  );
  Message copyWithCompanion(MessagesCompanion data) {
    return Message(
      channel: data.channel.present ? data.channel.value : this.channel,
      id: data.id.present ? data.id.value : this.id,
      bucket: data.bucket.present ? data.bucket.value : this.bucket,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      payload: data.payload.present ? data.payload.value : this.payload,
      issue: data.issue.present ? data.issue.value : this.issue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('channel: $channel, ')
          ..write('id: $id, ')
          ..write('bucket: $bucket, ')
          ..write('timestamp: $timestamp, ')
          ..write('sequence: $sequence, ')
          ..write('payload: $payload, ')
          ..write('issue: $issue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(channel, id, bucket, timestamp, sequence, payload, issue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.channel == this.channel &&
          other.id == this.id &&
          other.bucket == this.bucket &&
          other.timestamp == this.timestamp &&
          other.sequence == this.sequence &&
          other.payload == this.payload &&
          other.issue == this.issue);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<String> channel;
  final Value<String> id;
  final Value<String> bucket;
  final Value<DateTime> timestamp;
  final Value<int?> sequence;
  final Value<String> payload;
  final Value<String?> issue;
  final Value<int> rowid;
  const MessagesCompanion({
    this.channel = const Value.absent(),
    this.id = const Value.absent(),
    this.bucket = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.sequence = const Value.absent(),
    this.payload = const Value.absent(),
    this.issue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String channel,
    required String id,
    required String bucket,
    required DateTime timestamp,
    this.sequence = const Value.absent(),
    required String payload,
    this.issue = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : channel = Value(channel),
       id = Value(id),
       bucket = Value(bucket),
       timestamp = Value(timestamp),
       payload = Value(payload);
  static Insertable<Message> custom({
    Expression<String>? channel,
    Expression<String>? id,
    Expression<String>? bucket,
    Expression<DateTime>? timestamp,
    Expression<int>? sequence,
    Expression<String>? payload,
    Expression<String>? issue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (channel != null) 'channel': channel,
      if (id != null) 'id': id,
      if (bucket != null) 'bucket': bucket,
      if (timestamp != null) 'timestamp': timestamp,
      if (sequence != null) 'sequence': sequence,
      if (payload != null) 'payload': payload,
      if (issue != null) 'issue': issue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? channel,
    Value<String>? id,
    Value<String>? bucket,
    Value<DateTime>? timestamp,
    Value<int?>? sequence,
    Value<String>? payload,
    Value<String?>? issue,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      channel: channel ?? this.channel,
      id: id ?? this.id,
      bucket: bucket ?? this.bucket,
      timestamp: timestamp ?? this.timestamp,
      sequence: sequence ?? this.sequence,
      payload: payload ?? this.payload,
      issue: issue ?? this.issue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bucket.present) {
      map['bucket'] = Variable<String>(bucket.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (issue.present) {
      map['issue'] = Variable<String>(issue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('channel: $channel, ')
          ..write('id: $id, ')
          ..write('bucket: $bucket, ')
          ..write('timestamp: $timestamp, ')
          ..write('sequence: $sequence, ')
          ..write('payload: $payload, ')
          ..write('issue: $issue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckpointsTable extends Checkpoints
    with TableInfo<$CheckpointsTable, Checkpoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bucketMeta = const VerificationMeta('bucket');
  @override
  late final GeneratedColumn<String> bucket = GeneratedColumn<String>(
    'bucket',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [channel, bucket, sequence];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<Checkpoint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    if (data.containsKey('bucket')) {
      context.handle(
        _bucketMeta,
        bucket.isAcceptableOrUnknown(data['bucket']!, _bucketMeta),
      );
    } else if (isInserting) {
      context.missing(_bucketMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {channel, bucket};
  @override
  Checkpoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Checkpoint(
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      bucket: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bucket'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
    );
  }

  @override
  $CheckpointsTable createAlias(String alias) {
    return $CheckpointsTable(attachedDatabase, alias);
  }
}

class Checkpoint extends DataClass implements Insertable<Checkpoint> {
  final String channel;
  final String bucket;
  final int sequence;
  const Checkpoint({
    required this.channel,
    required this.bucket,
    required this.sequence,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['channel'] = Variable<String>(channel);
    map['bucket'] = Variable<String>(bucket);
    map['sequence'] = Variable<int>(sequence);
    return map;
  }

  CheckpointsCompanion toCompanion(bool nullToAbsent) {
    return CheckpointsCompanion(
      channel: Value(channel),
      bucket: Value(bucket),
      sequence: Value(sequence),
    );
  }

  factory Checkpoint.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Checkpoint(
      channel: serializer.fromJson<String>(json['channel']),
      bucket: serializer.fromJson<String>(json['bucket']),
      sequence: serializer.fromJson<int>(json['sequence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'channel': serializer.toJson<String>(channel),
      'bucket': serializer.toJson<String>(bucket),
      'sequence': serializer.toJson<int>(sequence),
    };
  }

  Checkpoint copyWith({String? channel, String? bucket, int? sequence}) =>
      Checkpoint(
        channel: channel ?? this.channel,
        bucket: bucket ?? this.bucket,
        sequence: sequence ?? this.sequence,
      );
  Checkpoint copyWithCompanion(CheckpointsCompanion data) {
    return Checkpoint(
      channel: data.channel.present ? data.channel.value : this.channel,
      bucket: data.bucket.present ? data.bucket.value : this.bucket,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Checkpoint(')
          ..write('channel: $channel, ')
          ..write('bucket: $bucket, ')
          ..write('sequence: $sequence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(channel, bucket, sequence);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Checkpoint &&
          other.channel == this.channel &&
          other.bucket == this.bucket &&
          other.sequence == this.sequence);
}

class CheckpointsCompanion extends UpdateCompanion<Checkpoint> {
  final Value<String> channel;
  final Value<String> bucket;
  final Value<int> sequence;
  final Value<int> rowid;
  const CheckpointsCompanion({
    this.channel = const Value.absent(),
    this.bucket = const Value.absent(),
    this.sequence = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckpointsCompanion.insert({
    required String channel,
    required String bucket,
    required int sequence,
    this.rowid = const Value.absent(),
  }) : channel = Value(channel),
       bucket = Value(bucket),
       sequence = Value(sequence);
  static Insertable<Checkpoint> custom({
    Expression<String>? channel,
    Expression<String>? bucket,
    Expression<int>? sequence,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (channel != null) 'channel': channel,
      if (bucket != null) 'bucket': bucket,
      if (sequence != null) 'sequence': sequence,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckpointsCompanion copyWith({
    Value<String>? channel,
    Value<String>? bucket,
    Value<int>? sequence,
    Value<int>? rowid,
  }) {
    return CheckpointsCompanion(
      channel: channel ?? this.channel,
      bucket: bucket ?? this.bucket,
      sequence: sequence ?? this.sequence,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (bucket.present) {
      map['bucket'] = Variable<String>(bucket.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckpointsCompanion(')
          ..write('channel: $channel, ')
          ..write('bucket: $bucket, ')
          ..write('sequence: $sequence, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ShiftDatabase extends GeneratedDatabase {
  _$ShiftDatabase(QueryExecutor e) : super(e);
  $ShiftDatabaseManager get managers => $ShiftDatabaseManager(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $CheckpointsTable checkpoints = $CheckpointsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [messages, checkpoints];
}

typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String channel,
  required String id,
  required String bucket,
  required DateTime timestamp,
  Value<int?> sequence,
  required String payload,
  Value<String?> issue,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> channel,
  Value<String> id,
  Value<String> bucket,
  Value<DateTime> timestamp,
  Value<int?> sequence,
  Value<String> payload,
  Value<String?> issue,
  Value<int> rowid,
});

class $$MessagesTableFilterComposer
    extends Composer<_$ShiftDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get issue => $composableBuilder(
    column: $table.issue,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessagesTableOrderingComposer
    extends Composer<_$ShiftDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get issue => $composableBuilder(
    column: $table.issue,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$ShiftDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bucket =>
      $composableBuilder(column: $table.bucket, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get issue =>
      $composableBuilder(column: $table.issue, builder: (column) => column);
}

class $$MessagesTableTableManager
    extends
        RootTableManager<
          _$ShiftDatabase,
          $MessagesTable,
          Message,
          $$MessagesTableFilterComposer,
          $$MessagesTableOrderingComposer,
          $$MessagesTableAnnotationComposer,
          $$MessagesTableCreateCompanionBuilder,
          $$MessagesTableUpdateCompanionBuilder,
          (Message, BaseReferences<_$ShiftDatabase, $MessagesTable, Message>),
          Message,
          PrefetchHooks Function()
        > {
  $$MessagesTableTableManager(_$ShiftDatabase db, $MessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> channel = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> bucket = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<int?> sequence = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String?> issue = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                channel: channel,
                id: id,
                bucket: bucket,
                timestamp: timestamp,
                sequence: sequence,
                payload: payload,
                issue: issue,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String channel,
                required String id,
                required String bucket,
                required DateTime timestamp,
                Value<int?> sequence = const Value.absent(),
                required String payload,
                Value<String?> issue = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                channel: channel,
                id: id,
                bucket: bucket,
                timestamp: timestamp,
                sequence: sequence,
                payload: payload,
                issue: issue,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessagesTable, Message>(table),
                  BaseReferences<_$ShiftDatabase, $MessagesTable, Message>(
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

typedef $$MessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$ShiftDatabase,
      $MessagesTable,
      Message,
      $$MessagesTableFilterComposer,
      $$MessagesTableOrderingComposer,
      $$MessagesTableAnnotationComposer,
      $$MessagesTableCreateCompanionBuilder,
      $$MessagesTableUpdateCompanionBuilder,
      (Message, BaseReferences<_$ShiftDatabase, $MessagesTable, Message>),
      Message,
      PrefetchHooks Function()
    >;
typedef $$CheckpointsTableCreateCompanionBuilder =
    CheckpointsCompanion Function({
      required String channel,
      required String bucket,
      required int sequence,
      Value<int> rowid,
    });
typedef $$CheckpointsTableUpdateCompanionBuilder =
    CheckpointsCompanion Function({
      Value<String> channel,
      Value<String> bucket,
      Value<int> sequence,
      Value<int> rowid,
    });

class $$CheckpointsTableFilterComposer
    extends Composer<_$ShiftDatabase, $CheckpointsTable> {
  $$CheckpointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckpointsTableOrderingComposer
    extends Composer<_$ShiftDatabase, $CheckpointsTable> {
  $$CheckpointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckpointsTableAnnotationComposer
    extends Composer<_$ShiftDatabase, $CheckpointsTable> {
  $$CheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get bucket =>
      $composableBuilder(column: $table.bucket, builder: (column) => column);

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);
}

class $$CheckpointsTableTableManager
    extends
        RootTableManager<
          _$ShiftDatabase,
          $CheckpointsTable,
          Checkpoint,
          $$CheckpointsTableFilterComposer,
          $$CheckpointsTableOrderingComposer,
          $$CheckpointsTableAnnotationComposer,
          $$CheckpointsTableCreateCompanionBuilder,
          $$CheckpointsTableUpdateCompanionBuilder,
          (
            Checkpoint,
            BaseReferences<_$ShiftDatabase, $CheckpointsTable, Checkpoint>,
          ),
          Checkpoint,
          PrefetchHooks Function()
        > {
  $$CheckpointsTableTableManager(_$ShiftDatabase db, $CheckpointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> channel = const Value.absent(),
                Value<String> bucket = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckpointsCompanion(
                channel: channel,
                bucket: bucket,
                sequence: sequence,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String channel,
                required String bucket,
                required int sequence,
                Value<int> rowid = const Value.absent(),
              }) => CheckpointsCompanion.insert(
                channel: channel,
                bucket: bucket,
                sequence: sequence,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckpointsTable, Checkpoint>(table),
                  BaseReferences<
                    _$ShiftDatabase,
                    $CheckpointsTable,
                    Checkpoint
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$ShiftDatabase,
      $CheckpointsTable,
      Checkpoint,
      $$CheckpointsTableFilterComposer,
      $$CheckpointsTableOrderingComposer,
      $$CheckpointsTableAnnotationComposer,
      $$CheckpointsTableCreateCompanionBuilder,
      $$CheckpointsTableUpdateCompanionBuilder,
      (
        Checkpoint,
        BaseReferences<_$ShiftDatabase, $CheckpointsTable, Checkpoint>,
      ),
      Checkpoint,
      PrefetchHooks Function()
    >;

class $ShiftDatabaseManager {
  final _$ShiftDatabase _db;
  $ShiftDatabaseManager(this._db);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$CheckpointsTableTableManager get checkpoints =>
      $$CheckpointsTableTableManager(_db, _db.checkpoints);
}
