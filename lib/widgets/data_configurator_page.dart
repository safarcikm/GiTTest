import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart' show Value;

import '../data/db/database.dart';

/// Phase 1.7 — Excel loader with header detection, inline edit, and persistence to SQLite (Drift).
class DataConfiguratorPage extends StatefulWidget {
  const DataConfiguratorPage({super.key});

  @override
  State<DataConfiguratorPage> createState() => _DataConfiguratorPageState();
}

class _DataConfiguratorPageState extends State<DataConfiguratorPage> {
  final _uuid = const Uuid();
  late final AppDatabase _db;

  File? _excelFile;
  String? _projectId;
  String? _projectSlug;

  /// Column letters in order
  List<String> _columns = []; // e.g. [A, B, C, ...]
  /// Samples for each column
  Map<String, List<String>> _samples = {};
  /// Editable header controllers for each columnLetter
  final Map<String, TextEditingController> _controllers = {};
  /// Drift header rows for persistence (index aligned to _columns)
  List<Header> _savedHeaders = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _db = AppDatabase();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickExcel() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      dialogTitle: 'Select Excel file',
    );
    if (result == null || result.files.single.path == null) return;

    setState(() => _isLoading = true);

    try {
      final file = File(result.files.single.path!);
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      if (excel.tables.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No sheets found in this Excel file')),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // Read first sheet (Phase 1 scope)
      final sheet = excel.tables.values.first;
      final rows = sheet.rows;

      final rowCount = rows.length;
      final colCount = rows.isEmpty ? 0 : rows.map((r) => r.length).fold<int>(0, (a, b) => a > b ? a : b);

      // A..Z, AA.. etc.
      String columnName(int i) {
        String name = '';
        while (i >= 0) {
          name = String.fromCharCode((i % 26) + 65) + name;
          i = (i ~/ 26) - 1;
        }
        return name;
      }

      final letters = List.generate(colCount, columnName);

      // Detect headers + collect samples
      final Map<String, List<String>> samples = {};
      final Map<String, String> detectedHeaders = {};

      for (int c = 0; c < colCount; c++) {
        final letter = letters[c];
        final List<String> colValues = [];

        for (int r = 0; r < rowCount && colValues.length < 6; r++) {
          final cellVal = (rows[r].length > c)
              ? (rows[r][c]?.value?.toString().trim() ?? '')
              : '';
          if (cellVal.isNotEmpty) colValues.add(cellVal);
        }

        final firstValue = colValues.isNotEmpty ? colValues.first : '';
        final looksTextual = RegExp(r'[A-Za-z]').hasMatch(firstValue);
        final looksNumeric = RegExp(r'^\d+$').hasMatch(firstValue);

        if (looksTextual && !looksNumeric) {
          detectedHeaders[letter] = firstValue;
          samples[letter] = colValues.skip(1).take(5).toList();
        } else {
          detectedHeaders[letter] = letter;
          samples[letter] = colValues.take(5).toList();
        }
      }

      // Create/find project
      final slug = p.basenameWithoutExtension(file.path).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      final proj = await _db.findOrCreateProject(
        id: _uuid.v4(),
        slug: slug,
        name: p.basename(file.path),
      );

      // Load existing headers (if any)
      final existing = await _db.loadHeadersForProject(proj.id);

      // If empty: insert detected headers in current order
      if (existing.isEmpty) {
        for (int i = 0; i < letters.length; i++) {
          final letter = letters[i];
          await _db.upsertHeader(
            id: _uuid.v4(),
            projectId: proj.id,
            columnLetter: letter,
            orderIndex: i,
            headerName: detectedHeaders[letter],
            enabled: true,
          );
        }
      }

      // Reload headers from DB (now guaranteed to exist)
      final saved = await _db.loadHeadersForProject(proj.id);

      // Prepare controllers
      // Make sure we have one controller per columnLetter
      for (final h in saved) {
        _controllers[h.columnLetter]?.dispose();
        _controllers[h.columnLetter] = TextEditingController(text: h.headerName ?? h.columnLetter);
      }

      // Map samples to ensure all saved headers have a preview
      final normalizedSamples = <String, List<String>>{};
      for (final h in saved) {
        normalizedSamples[h.columnLetter] = samples[h.columnLetter] ?? [];
      }

      setState(() {
        _excelFile = file;
        _projectId = proj.id;
        _projectSlug = proj.slug;
        _columns = saved.map((h) => h.columnLetter).toList();
        _samples = normalizedSamples;
        _savedHeaders = saved;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error reading Excel: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _onHeaderChanged(Header header, String newName) async {
  await _db.updateHeaderById(header.id, headerName: newName);
  final updated = header.copyWith(headerName: Value(newName));
  setState(() {
    final idx = _savedHeaders.indexWhere((h) => h.id == header.id);
    if (idx != -1) _savedHeaders[idx] = updated;
  });
}


  Future<void> _onToggleEnabled(Header header, bool value) async {
    await _db.updateHeaderById(header.id, enabled: value);
    final updated = header.copyWith(enabled: value);
    setState(() {
      final idx = _savedHeaders.indexWhere((h) => h.id == header.id);
      if (idx != -1) _savedHeaders[idx] = updated;
    });
  }

  // Optional: reorder support (persist orderIndex)
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) newIndex -= 1;
    final item = _savedHeaders.removeAt(oldIndex);
    _savedHeaders.insert(newIndex, item);

    // persist new order indices
    for (int i = 0; i < _savedHeaders.length; i++) {
      final h = _savedHeaders[i];
      await _db.updateHeaderById(h.id, orderIndex: i);
    }
    setState(() => _columns = _savedHeaders.map((h) => h.columnLetter).toList());
  }

  @override
  Widget build(BuildContext context) {
    final fileName = _excelFile == null ? 'No file loaded' : p.basename(_excelFile!.path);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Data Configurator — Phase 1.7'),
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _pickExcel,
            icon: const Icon(Icons.file_open),
            tooltip: 'Pick Excel',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: _excelFile == null
                  ? Center(
                      child: ElevatedButton.icon(
                        onPressed: _pickExcel,
                        icon: const Icon(Icons.file_open),
                        label: const Text('Select Excel File'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Project: ${_projectSlug ?? "-"}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Excel: $fileName',
                          style: const TextStyle(color: Colors.white54),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ReorderableListView.builder(
                            buildDefaultDragHandles: true,
                            onReorder: _onReorder,
                            itemCount: _savedHeaders.length,
                            itemBuilder: (context, index) {
                              final h = _savedHeaders[index];
                              final letter = h.columnLetter;
                              final samples = _samples[letter] ?? [];
                              final controller = _controllers[letter]!;

                              return Card(
                                key: ValueKey(h.id),
                                color: const Color(0xFF1E1E1E),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: Colors.tealAccent.withOpacity(0.2),
                                        child: Text(letter, style: const TextStyle(color: Colors.white)),
                                      ),
                                      const SizedBox(width: 12),
                                      // Editable header
                                      Expanded(
                                        child: TextField(
                                          controller: controller,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          decoration: const InputDecoration(
                                            labelText: 'Header name',
                                            labelStyle: TextStyle(color: Colors.white54),
                                            border: InputBorder.none,
                                            isDense: true,
                                          ),
                                          onChanged: (val) => _onHeaderChanged(h, val),
                                        ),
                                      ),
                                      // Samples preview
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          samples.isEmpty ? 'No data' : samples.take(3).join(' · '),
                                          style: const TextStyle(color: Colors.white70),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      // Enable/disable
                                      Row(
                                        children: [
                                          const Text('Use', style: TextStyle(color: Colors.white70)),
                                          const SizedBox(width: 6),
                                          Switch(
                                            value: h.enabled,
                                            onChanged: (val) => _onToggleEnabled(h, val),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
            ),
    );
  }
}
