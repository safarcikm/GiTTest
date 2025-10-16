import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../data/db/database.dart';
import '../data/db/dataset_service.dart';
import 'project_detail_page.dart';
import 'project_card.dart';

class ProjectListPage extends StatefulWidget {
  final AppDatabase db;
  const ProjectListPage({super.key, required this.db});

  @override
  State<ProjectListPage> createState() => _ProjectListPageState();
}

class _ProjectListPageState extends State<ProjectListPage> {
  late DatasetService _datasetService;
  bool _isLoading = false;
  List<Project> _projects = [];

  @override
  void initState() {
    super.initState();
    _datasetService = DatasetService(widget.db);
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    final data = await widget.db.select(widget.db.projects).get();
    setState(() => _projects = data);
  }

  Future<void> _importExcel() async {
    try {
      setState(() => _isLoading = true);

      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Select Excel file',
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result == null || result.files.single.path == null) {
        setState(() => _isLoading = false);
        return;
      }

      final file = File(result.files.single.path!);
      final projectName = result.files.single.name ?? p.basename(file.path);

      final projectId = await _datasetService.importExcel(
        file,
        projectName: projectName ?? p.basename(file.path),
      );

      await _loadProjects();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported project: $projectName ($projectId)'),
            backgroundColor: Colors.tealAccent.withOpacity(0.2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Import failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error importing Excel: $e'),
            backgroundColor: Colors.redAccent.withOpacity(0.3),
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _clearDatabase() async {
    await widget.db.clearAll();
    await _loadProjects();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Database cleared')),
    );
  }

  void _openProject(Project project) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProjectDetailPage(
          db: widget.db,
          project: project,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Selector Machine — Projects'),
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
            tooltip: 'Clear all data',
            onPressed: _clearDatabase,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _importExcel,
        icon: const Icon(Icons.file_upload),
        label: Text(_isLoading ? 'Importing...' : 'Import Excel'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _projects.isEmpty
            ? const Center(
                child: Text(
                  'No projects yet.\nTap “Import Excel” to begin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              )
            : ListView.builder(
                itemCount: _projects.length,
                itemBuilder: (context, i) {
                  final p = _projects[i];
                  return ProjectCard(
                    project: p,
                    onTap: () => _openProject(p),
                  );
                },
              ),
      ),
    );
  }
}
