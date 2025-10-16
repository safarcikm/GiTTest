import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/excel_service.dart';
import 'data_configurator_page.dart';
import 'apartment_list_page.dart';

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  ExcelService? _excel;
  List<HeaderColumn> _columns = [];
  List<List<String>> _rows = [];

  Future<void> _onFileSelected(String path) async {
    final svc = ExcelService(path);
    svc.onChanged = () => _reloadExcel(svc);
    await svc.load();
    setState(() {
      _excel = svc;
      _columns = svc.headerColumns
          .where((c) => c.header.isNotEmpty)
          .map((c) => HeaderColumn(header: c.header, letter: c.letter))
          .toList();
      _rows = _readRawRows(svc);
    });
  }

  void _onMappingChanged(List<HeaderColumn> cols) {
    setState(() {
      _columns = cols;
    });
  }

  void _reloadExcel(ExcelService svc) {
    setState(() {
      _rows = _readRawRows(svc);
    });
  }

  List<List<String>> _readRawRows(ExcelService svc) {
    final data = <List<String>>[];
    if (svc.sheet.maxRows == 0) return data;
    final maxCols = svc.headerColumns.length;

    for (int r = 1; r < svc.sheet.maxRows; r++) {
      final row = svc.sheet.row(r);
      final cells = List.generate(maxCols, (i) {
        if (i < row.length) {
          return row[i]?.value?.toString() ?? '';
        }
        return '';
      });
      data.add(cells);
    }
    return data;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          // --- LEFT SIDE: Data Configurator ---
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DataConfiguratorPage(
                onFileSelected: _onFileSelected,
                onMappingChanged: _onMappingChanged,
              ),
            ),
          ),

          // Divider line
          Container(width: 1, color: Colors.grey.withValues(alpha: 0.2)),

          // --- RIGHT SIDE: Apartment List ---
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ApartmentListPage(
                columns: _columns,
                rows: _rows,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
