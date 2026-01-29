import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database_service.dart';
import '../../core/models.dart';
import 'package:intl/intl.dart';

class DatabaseVersionPage extends ConsumerStatefulWidget {
  const DatabaseVersionPage({super.key});
  @override
  ConsumerState<DatabaseVersionPage> createState() =>
      _DatabaseVersionPageState();
}

class _DatabaseVersionPageState extends ConsumerState<DatabaseVersionPage> {
  final _versionController = TextEditingController();
  String? _docId;
  String? _updatedAt;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(databaseServiceProvider);
    try {
      final v = await service.getDatabaseVersion();
      if (v != null) {
        setState(() {
          _docId = v.id;
          _versionController.text = v.version.toString();
          _updatedAt = v.updatedAt;
        });
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final n = int.tryParse(_versionController.text);
    if (n == null || n < 1) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Invalid version')));
      return;
    }
    final service = ref.read(databaseServiceProvider);
    try {
      final result = await service.setDatabaseVersion(n, id: _docId);
      setState(() {
        _docId = result.id;
        _updatedAt = result.updatedAt;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Updated')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Update failed')));
    }
  }

  @override
  void dispose() {
    _versionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final ts = _updatedAt != null
        ? DateFormat.yMd().add_jm().format(DateTime.parse(_updatedAt!))
        : '-';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _versionController,
                    decoration: const InputDecoration(
                        labelText: 'Database Version (min 1)'),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Last updated: $ts')),
                  const SizedBox(height: 16),
                  SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                          onPressed: _save, child: const Text('Save'))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
