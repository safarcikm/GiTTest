import 'dart:io';
import 'dart:async';
import 'package:excel/excel.dart';
import 'package:watcher/watcher.dart';
import 'package:flutter/foundation.dart';
import 'apartment_model.dart';

/// Simple struct for a header cell and its Excel column letter.
class HeaderColumn {
  final String header;
  final String letter;
  final bool enabled;

  const HeaderColumn({
    required this.header,
    required this.letter,
    this.enabled = true,
  });

  HeaderColumn copyWith({
    String? header,
    String? letter,
    bool? enabled,
  }) {
    return HeaderColumn(
      header: header ?? this.header,
      letter: letter ?? this.letter,
      enabled: enabled ?? this.enabled,
    );
  }
}

class ExcelService {
  final String path;
  late Excel _excel;
  late Sheet _sheet;
  late Map<String, String> detectedColumns; // e.g. {price:'A', size:'B', status:'C'}
  void Function()? onChanged; // callback fired after file reloads

  FileWatcher? _watcher;
  StreamSubscription<WatchEvent>? _watchSub;

  ExcelService(this.path);

  /// Loads the workbook and starts watching for file changes.
  Future<void> load() async {
    await _readExcel();
    _startWatcher();
  }

  /// Public: headers WITHOUT gaps collapsed (non-empty only).
  /// If you need letters with true positions (including gaps), use [headerColumns].
  List<String> get headers {
    if (_sheet.maxRows == 0) return [];
    return _sheet
        .row(0)
        .map((c) => c?.value?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// Public: returns headers with their TRUE Excel letters, including blank cells.
  /// Example: [(header:'Price', letter:'A'), (header:'', letter:'G'), (header:'Comment', letter:'H')]
  List<HeaderColumn> get headerColumns {
    if (_sheet.maxRows == 0) return const [];

    final row0 = _sheet.row(0); // includes nulls between used cells up to the last used column
    final cols = <HeaderColumn>[];

    for (int i = 0; i < row0.length; i++) {
      final cell = row0[i];
      final header =
          (cell?.value?.toString().trim().isNotEmpty ?? false) ? cell!.value.toString().trim() : '';
      cols.add(HeaderColumn(header: header, letter: _colLetter(i)));
    }
    return cols;
  }

  // ---------------- Internal ----------------

  Future<void> _readExcel() async {
    final bytes = File(path).readAsBytesSync();
    _excel = Excel.decodeBytes(bytes);
    _sheet = _excel.tables[_excel.tables.keys.first]!;
    _detectHeaders();
  }

  void _startWatcher() {
    _watchSub?.cancel();
    _watcher = FileWatcher(path);
    _watchSub = _watcher!.events.listen((event) async {
      if (event.type == ChangeType.MODIFY) {
        debugPrint('📄 Excel file modified, reloading...');
        await _readExcel();
        onChanged?.call();
      }
    });
  }

  void dispose() {
    _watchSub?.cancel();
  }

  // ---------------- Header Auto-Detect ----------------
  void _detectHeaders() {
    detectedColumns = {};
    if (_sheet.maxRows == 0) return;

    final row0 = _sheet.row(0);
    for (int i = 0; i < row0.length; i++) {
      final cell = row0[i];
      if (cell == null || cell.value == null) continue;

      final val = cell.value.toString().trim().toLowerCase();
      if (val.contains('price') || val.contains('verð')) {
        detectedColumns['price'] = _colLetter(i);
      }
      if (val.contains('size') || val.contains('m2') || val.contains('area')) {
        detectedColumns['size'] = _colLetter(i);
      }
      if (val.contains('status') || val.contains('staða') || val.contains('availability')) {
        detectedColumns['status'] = _colLetter(i);
      }
    }
    debugPrint('🧠 Auto-detected headers: $detectedColumns');
  }

  // ---------------- Data Mapping ----------------
  /// Returns apartments using detected mapping merged with [override].
  List<Apartment> getMapped([Map<String, String>? override]) {
    final mapping = {...detectedColumns, ...?override};

    final priceCol = _colIndex(mapping['price']);
    final sizeCol = _colIndex(mapping['size']);
    final statusCol = _colIndex(mapping['status']);

    final List<Apartment> list = [];
    for (int r = 1; r < _sheet.maxRows; r++) {
      final row = _sheet.row(r);
      if (row.isEmpty) continue;
      list.add(Apartment(
        id: 'H01I${r.toString().padLeft(3, '0')}',
        price: _parseNum(row.elementAtOrNull(priceCol)),
        size: _parseNum(row.elementAtOrNull(sizeCol)),
        status: _parseText(row.elementAtOrNull(statusCol)),
      ));
    }
    return list;
  }

  // ---------------- Helpers ----------------
  double _parseNum(Data? d) {
    if (d == null || d.value == null) return 0;
    final v = d.value;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.replaceAll(',', '.')) ?? 0;
    return 0;
  }

  String _parseText(Data? d) => d?.value?.toString() ?? '';

  int _colIndex(String? letter) {
    if (letter == null || letter.isEmpty) return 0;
    final l = letter.toUpperCase();
    int result = 0;
    for (int i = 0; i < l.length; i++) {
      result = result * 26 + (l.codeUnitAt(i) - 64);
    }
    return result - 1;
  }

  /// Public helper to convert 0-based column index → Excel column letter
  String columnLetter(int index) => _colLetter(index);

  String _colLetter(int index) {
    String result = '';
    int dividend = index + 1;
    while (dividend > 0) {
      final modulo = (dividend - 1) % 26;
      result = String.fromCharCode(65 + modulo) + result;
      dividend = (dividend - modulo) ~/ 26;
    }
    return result;
  }

   /// Public getter for direct sheet access (read-only)
  Sheet get sheet => _sheet;
}
