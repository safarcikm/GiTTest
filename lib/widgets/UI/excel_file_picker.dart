import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

class ExcelFilePicker extends StatefulWidget {
  final void Function(String path) onFilePicked;

  const ExcelFilePicker({super.key, required this.onFilePicked});

  @override
  State<ExcelFilePicker> createState() => _ExcelFilePickerState();
}

class _ExcelFilePickerState extends State<ExcelFilePicker> {
  bool _loading = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (result != null && result.files.single.path != null) {
      widget.onFilePicked(result.files.single.path!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.insert_drive_file_rounded,
              size: 72, color: AppColors.accent.withValues(alpha: 0.6)),
          const SizedBox(height: 20),
          Text('Select an Excel file', style: AppText.title),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.upload_file),
            label: const Text('Choose File'),
          ),
        ],
      ),
    );
  }
}
