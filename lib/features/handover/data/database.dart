import 'package:drift/drift.dart';

part 'database.g.dart';

class Messages extends Table {
  TextColumn get channel => text()();
  TextColumn get id => text()();
  TextColumn get bucket => text()();
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get sequence => integer().nullable()();
  TextColumn get payload => text()();
  TextColumn get issue => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {channel, id};
}

class Checkpoints extends Table {
  TextColumn get channel => text()();
  TextColumn get bucket => text()();
  IntColumn get sequence => integer()();

  @override
  Set<Column<Object>> get primaryKey => {channel, bucket};
}

@DriftDatabase(tables: [Messages, Checkpoints])
class ShiftDatabase extends _$ShiftDatabase {
  ShiftDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
