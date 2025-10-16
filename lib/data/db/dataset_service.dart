import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:excel/excel.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'database.dart';

/// Handles importing Excel files into the Drift SQLite database.
class DatasetService {
  final AppDatabase db;
  final _uuid = const Uuid();

  DatasetService(this.db);

  /// Import an Excel file into the database and return the created project ID.
  Future<String> importExcel(File file, {String? projectName}) async {
    final bytes = await file.readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    if (excel.tables.isEmpty) {
      throw Exception('No sheets found in Excel file.');
    }

    final sheet = excel.tables.values.first;
    if (sheet.maxRows == 0) {
      throw Exception('Excel sheet is empty.');
    }

    // --- Create Project & Source entries ---
    final projectId = _uuid.v4();

    await db.into(db.projects).insert(
      ProjectsCompanion.insert(
        id: projectId,
        name: Value(projectName ?? p.basename(file.path)),
        slug: Value(p.basenameWithoutExtension(file.path)),
      ),
    );

    final sourceId = _uuid.v4();
    await db.into(db.sources).insert(
      SourcesCompanion.insert(
        id: sourceId,
        projectId: projectId,
        uri: file.path,
        type: const Value('excel'),
      ),
    );

    // --- Extract Headers ---
    final headers = <String>[];
    for (final cell in sheet.row(0)) {
      headers.add(cell?.value?.toString().trim() ?? '');
    }

    final attributeIds = <int, String>{};

    for (var i = 0; i < headers.length; i++) {
      final header = headers[i];
      if (header.isEmpty) continue;

      final attrId = _uuid.v4();
      final key = _normalizeKey(header);

      attributeIds[i] = attrId;

      await db.into(db.attributes).insert(
        AttributesCompanion.insert(
          id: attrId,
          projectId: projectId,
          key: key,
          label: Value(header),
        ),
      );

      await db.into(db.mappings).insert(
        MappingsCompanion.insert(
          id: _uuid.v4(),
          sourceId: sourceId,
          header: Value(header),
          columnRef: Value(_colLetter(i)),
          attributeKey: Value(key),
        ),
      );
    }

    // --- Import Rows as Units ---
    for (var r = 1; r < sheet.maxRows; r++) {
      final row = sheet.row(r);
      final isEmpty = row.isEmpty ||
          row.every((c) => c == null || '${c?.value}'.trim().isEmpty);
      if (isEmpty) continue;

      final unitId = _uuid.v4();

      await db.into(db.units).insert(
        UnitsCompanion.insert(
          id: unitId,
          projectId: projectId,
          status: const Value('available'),
        ),
      );

      for (var i = 0; i < headers.length; i++) {
        final attrId = attributeIds[i];
        if (attrId == null) continue;

        final value = row.length > i ? row[i]?.value?.toString() : null;
        if (value == null || value.trim().isEmpty) continue;

        await db.into(db.unitAttributes).insert(
          UnitAttributesCompanion.insert(
            unitId: unitId,
            attributeId: attrId,
            value: Value(value),
          ),
        );
      }
    }

    return projectId;
  }

  /// Remove everything from all tables.
  Future<void> clearAll() async {
    for (final table in db.allTables) {
      await db.delete(table).go();
    }
  }

  /// Converts a header like "Apartment Size (m²)" → "apartment_size_m2"
  String _normalizeKey(String header) {
    return header
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  /// Converts a column index (0 → A, 25 → Z, 26 → AA)
  String _colLetter(int index) {
    var n = index + 1;
    var result = '';
    while (n > 0) {
      final rem = (n - 1) % 26;
      result = String.fromCharCode(65 + rem) + result;
      n = (n - rem) ~/ 26 - 1;
    }
    return result;
  }
}
