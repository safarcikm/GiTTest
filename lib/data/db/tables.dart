import 'package:drift/drift.dart';

/// A dataset/project (usually one Excel file you’re configuring)
class Projects extends Table {
  TextColumn get id => text()(); // UUID (text)
  TextColumn get slug => text().nullable()(); // e.g. apartments_block_a
  TextColumn get name => text().nullable()(); // friendly name
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Saved header mapping for a specific project
class Headers extends Table {
  TextColumn get id => text()(); // UUID (text)
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();

  /// Excel column reference: A, B, C, ... AA, AB...
  TextColumn get columnLetter => text()();

  /// Editable header name (what the user typed)
  TextColumn get headerName => text().nullable()();

  /// Visual order in UI (0..N)
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();

  /// Whether this column is enabled for later use
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
