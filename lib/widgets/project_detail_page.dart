import 'package:flutter/material.dart';
import '../data/db/database.dart';

class ProjectDetailPage extends StatefulWidget {
  final AppDatabase db;
  final Project project;

  const ProjectDetailPage({
    super.key,
    required this.db,
    required this.project,
  });

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  List<Unit> _units = [];

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    final query = widget.db.select(widget.db.units)
      ..where((u) => u.projectId.equals(widget.project.id));
    final units = await query.get();
    setState(() => _units = units);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.project.name ?? 'Unnamed Project'),
        backgroundColor: Colors.black,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _units.isEmpty
            ? const Center(
                child: Text(
                  'No units imported for this project.',
                  style: TextStyle(color: Colors.white70),
                ),
              )
            : ListView.builder(
                itemCount: _units.length,
                itemBuilder: (context, i) {
                  final u = _units[i];
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.home, color: Colors.tealAccent),
                      title: Text(
                        u.name ?? '(Unnamed Unit)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Building ID: ${u.buildingId}\nAttributes: ${u.id}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
