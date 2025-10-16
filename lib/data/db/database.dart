import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Projects,
    Headers,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  /// Wipes all tables (use only for debugging)
  Future<void> clearAll() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  }

  // ----------------------
  // PROJECTS
  // ----------------------

  /// Finds or creates a project (by slug or id)
  Future<Project> findOrCreateProject({
    required String id,
    String? slug,
    String? name,
  }) async {
    if (slug != null) {
      final existing = await (select(projects)
            ..where((p) => p.slug.equals(slug)))
          .getSingleOrNull();
      if (existing != null) return existing;
    }

    final comp = ProjectsCompanion.insert(
      id: id,
      slug: Value(slug),
      name: Value(name),
    );
    await into(projects).insert(comp);
    return (select(projects)..where((p) => p.id.equals(id))).getSingle();
  }

  // ----------------------
  // HEADERS
  // ----------------------

  /// Loads headers for a given project
  Future<List<Header>> loadHeadersForProject(String projectId) async {
    final q = select(headers)
      ..where((h) => h.projectId.equals(projectId))
      ..orderBy([(h) => OrderingTerm.asc(h.orderIndex)]);
    return q.get();
  }

  /// Inserts or updates header for a project (by columnLetter)
  Future<void> upsertHeader({
    required String id,
    required String projectId,
    required String columnLetter,
    required int orderIndex,
    String? headerName,
    bool enabled = true,
  }) async {
    // Check if header exists
    final existing = await (select(headers)
          ..where((h) =>
              h.projectId.equals(projectId) &
              h.columnLetter.equals(columnLetter)))
        .getSingleOrNull();

    if (existing == null) {
      await into(headers).insert(
        HeadersCompanion.insert(
          id: id,
          projectId: projectId,
          columnLetter: columnLetter,
          orderIndex: Value(orderIndex),
          headerName: Value(headerName),
          enabled: Value(enabled),
        ),
      );
    } else {
      await (update(headers)..where((h) => h.id.equals(existing.id))).write(
        HeadersCompanion(
          headerName: headerName != null
              ? Value(headerName)
              : const Value.absent(),
          enabled: Value(enabled),
          orderIndex: Value(orderIndex),
        ),
      );
    }
  }

  /// Safely updates header fields by id (handles Value() automatically)
  Future<void> updateHeaderById(
    String headerId, {
    String? headerName,
    bool? enabled,
    int? orderIndex,
  }) async {
    final companion = HeadersCompanion(
      headerName:
          headerName != null ? Value(headerName) : const Value.absent(),
      enabled: enabled != null ? Value(enabled) : const Value.absent(),
      orderIndex:
          orderIndex != null ? Value(orderIndex) : const Value.absent(),
    );

    await (update(headers)..where((h) => h.id.equals(headerId))).write(companion);
  }

  /// Deletes a specific header
  Future<void> deleteHeader(String headerId) async {
    await (delete(headers)..where((h) => h.id.equals(headerId))).go();
  }

  /// Deletes all headers under a project
  Future<void> deleteHeadersForProject(String projectId) async {
    await (delete(headers)..where((h) => h.projectId.equals(projectId))).go();
  }
}

// ----------------------
// DATABASE INITIALIZATION
// ----------------------

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'selector_machine_headers.db'));
    return NativeDatabase.createInBackground(file);
  });
}
