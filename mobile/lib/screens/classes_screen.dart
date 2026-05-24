import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../widgets/app_shell.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key, this.embed = false});

  static const route = '/classes';
  final bool embed;

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  late Future<List<ClassGroup>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AppSession>().api.classes();
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<ClassGroup>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final classes = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh_outlined),
                      label: const Text('Fixed Classes'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: classes.isEmpty
                          ? null
                          : () => _importCsv(classes.first),
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Import CSV'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (classes.isEmpty)
                const _EmptyClasses()
              else
                for (final item in classes)
                  _ClassTile(
                    classGroup: item,
                    onImport: () => _importCsv(item),
                  ),
            ],
          ),
        );
      },
    );
    if (widget.embed) return body;
    return AppShell(title: 'Classes', child: body);
  }

  Future<void> _reload() async {
    setState(() => _future = context.read<AppSession>().api.classes());
    await _future;
  }

  Future<void> _importCsv(ClassGroup targetClass) async {
    final api = context.read<AppSession>().api;
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
    );
    final path = result?.files.single.path;
    if (path == null) return;
    try {
      final rows = await _studentsFromCsv(File(path), targetClass);
      if (rows.isEmpty) {
        messenger.showSnackBar(
            const SnackBar(content: Text('No student rows found')));
        return;
      }
      final response = await api.importStudents(rows);
      messenger.showSnackBar(
        SnackBar(
            content: Text(
                'Imported ${response['imported_count']} students, skipped ${response['skipped_count']}')),
      );
      await _reload();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<List<Map<String, dynamic>>> _studentsFromCsv(
      File file, ClassGroup targetClass) async {
    final text = await file.readAsString();
    final lines = text
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return [];
    final header = _splitCsvLine(lines.first)
        .map((item) => item.toLowerCase().trim())
        .toList();
    final hasHeader =
        header.any((item) => item.contains('roll') || item.contains('name'));
    final start = hasHeader ? 1 : 0;
    return [
      for (final line in lines.skip(start))
        if (_studentFromColumns(
                _splitCsvLine(line), header, hasHeader, targetClass)
            case final student?)
          student,
    ];
  }

  Map<String, dynamic>? _studentFromColumns(List<String> columns,
      List<String> header, bool hasHeader, ClassGroup targetClass) {
    String value(String key, int fallback) {
      if (hasHeader) {
        final index = header.indexWhere(
            (item) => item == key || item.replaceAll('_', ' ') == key);
        if (index >= 0 && index < columns.length) return columns[index].trim();
      }
      return fallback < columns.length ? columns[fallback].trim() : '';
    }

    final roll = value('roll_number', 0).isNotEmpty
        ? value('roll_number', 0)
        : value('roll', 0);
    final fullName = value('name', 1);
    final firstName = value('first_name', 1).isNotEmpty
        ? value('first_name', 1)
        : fullName.split(' ').first;
    final lastName = value('last_name', 2).isNotEmpty
        ? value('last_name', 2)
        : fullName.split(' ').skip(1).join(' ');
    if (roll.isEmpty || firstName.isEmpty) return null;
    return {
      'school_id': targetClass.schoolId,
      'class_id': targetClass.id,
      'roll_number': roll,
      'first_name': firstName,
      'last_name': lastName.isEmpty ? '-' : lastName,
      'guardian_phone': value('guardian_phone', 3).isNotEmpty
          ? value('guardian_phone', 3)
          : null,
    };
  }

  List<String> _splitCsvLine(String line) {
    final cells = <String>[];
    final buffer = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        cells.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }
    cells.add(buffer.toString());
    return cells;
  }
}

class _ClassTile extends StatefulWidget {
  const _ClassTile({required this.classGroup, required this.onImport});

  final ClassGroup classGroup;
  final VoidCallback onImport;

  @override
  State<_ClassTile> createState() => _ClassTileState();
}

class _ClassTileState extends State<_ClassTile> {
  late Future<List<Student>> _students;

  @override
  void initState() {
    super.initState();
    _students = context.read<AppSession>().api.students(widget.classGroup.id);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.classGroup;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: const Icon(Icons.groups_outlined),
        title: Text(item.name),
        subtitle: Text('Grade ${item.grade} | ${item.studentCount} students'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onImport,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Import roster'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _addDemoRoster,
                  icon: const Icon(Icons.school_outlined),
                  label: const Text('Demo roster'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Student>>(
            future: _students,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const LinearProgressIndicator();
              final students = snapshot.data!;
              if (students.isEmpty) {
                return const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('No students yet'));
              }
              return Column(
                children: [
                  for (final student in students.take(8))
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(child: Text(student.rollNumber)),
                      title: Text(student.name),
                      subtitle: Text('Roll ${student.rollNumber}'),
                    ),
                  if (students.length > 8) Text('+${students.length - 8} more'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _addDemoRoster() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final response = await context
          .read<AppSession>()
          .api
          .addDemoRoster(widget.classGroup.id);
      messenger.showSnackBar(SnackBar(
          content: Text(
              'Added ${response['imported_count']} demo students, skipped ${response['skipped_count']}')));
      setState(() {
        _students =
            context.read<AppSession>().api.students(widget.classGroup.id);
      });
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

class _EmptyClasses extends StatelessWidget {
  const _EmptyClasses();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Center(
          child: Text(
              'Create a class, then import CSV with roll_number,name,guardian_phone.')),
    );
  }
}
