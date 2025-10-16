// lib/data/db/converters.dart
import 'dart:convert';
import 'package:drift/drift.dart';

/// A reusable JSON <-> TEXT converter for Drift tables.
/// It converts any Dart object (Map/List/etc.) into a JSON string for storage,
/// and back to the Dart type when reading.
class JsonConverter<T> extends TypeConverter<T?, String?> {
  const JsonConverter();

  @override
  T? fromSql(String? fromDb) {
    if (fromDb == null) return null;
    try {
      return jsonDecode(fromDb) as T;
    } catch (_) {
      return null;
    }
  }

  @override
  String? toSql(T? value) {
    if (value == null) return null;
    try {
      return jsonEncode(value);
    } catch (_) {
      return null;
    }
  }
}
