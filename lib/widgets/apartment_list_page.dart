import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../data/excel_service.dart';

class ApartmentListPage extends StatelessWidget {
  final List<HeaderColumn> columns;
  final List<List<String>> rows;

  const ApartmentListPage({
    super.key,
    required this.columns,
    required this.rows,
  });

  /// Maps Excel letter (A, B, C, ...) → column index (0, 1, 2, ...)
  int _columnIndexFromLetter(String letter) {
    int index = 0;
    for (int i = 0; i < letter.length; i++) {
      index = index * 26 + (letter.codeUnitAt(i) - 'A'.codeUnitAt(0)) + 1;
    }
    return index - 1;
  }

  @override
  Widget build(BuildContext context) {
    final visibleColumns = columns.where((c) => c.enabled).toList();
    if (visibleColumns.isEmpty) {
      return const Center(
        child: Text(
          'No visible columns selected',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- HEADER ROW ---
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.7),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Row(
              children: visibleColumns
                  .map(
                    (col) => Expanded(
                      child: Text(
                        col.header,
                        style: AppText.subtitle.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          const Divider(height: 1, color: Colors.black54),

          // --- DATA ROWS ---
          Expanded(
            child: ListView.builder(
              itemCount: rows.length,
              itemBuilder: (context, rowIndex) {
                final row = rows[rowIndex];
                final color = rowIndex.isEven
                    ? AppColors.background.withValues(alpha: 0.4)
                    : AppColors.surface.withValues(alpha: 0.3);

                return Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: color,
                    border: Border(
                      bottom:
                          BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
                    ),
                  ),
                  child: Row(
                    children: visibleColumns.map((col) {
                      final colIndex = _columnIndexFromLetter(col.letter);
                      final value = (colIndex < row.length)
                          ? row[colIndex]
                          : '';
                      return Expanded(
                        child: Text(
                          value,
                          style: AppText.body,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
