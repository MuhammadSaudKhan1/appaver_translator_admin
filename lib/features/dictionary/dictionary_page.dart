import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database_service.dart';
import '../../core/models.dart';

class DictionaryPage extends ConsumerStatefulWidget {
  const DictionaryPage({super.key});
  @override
  ConsumerState<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends ConsumerState<DictionaryPage> {
  final _searchController = TextEditingController();
  final _newWordController = TextEditingController();
  int _rowsPerPage = 10;
  int _offset = 0;
  bool _loading = false;
  List<DictionaryWord> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final service = ref.read(databaseServiceProvider);
      final list = await service.listDictionary(
          limit: _rowsPerPage,
          offset: _offset,
          search: _searchController.text.trim());
      setState(() => _items = list);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to load words')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final word = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Word'),
        content: TextField(
            controller: _newWordController,
            decoration: const InputDecoration(labelText: 'Word')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, _newWordController.text.trim()),
              child: const Text('Add')),
        ],
      ),
    );
    _newWordController.clear();
    if (word != null && word.isNotEmpty) {
      final service = ref.read(databaseServiceProvider);
      try {
        await service.createDictionaryWord(word);
        await _load();
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Add failed')));
      }
    }
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Word'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      final service = ref.read(databaseServiceProvider);
      try {
        await service.deleteDictionaryWord(id);
        await _load();
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Delete failed')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search), hintText: 'Search word'),
                  onSubmitted: (_) => _load(),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.search),
                  label: const Text('Search')),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: _create,
                  icon: const Icon(Icons.add),
                  label: const Text('Add')),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    child: PaginatedDataTable(
                      rowsPerPage: _rowsPerPage,
                      onRowsPerPageChanged: (v) {
                        if (v != null) {
                          setState(() => _rowsPerPage = v);
                          _load();
                        }
                      },
                      columns: const [
                        DataColumn(label: Text('Word')),
                        DataColumn(label: Text('Actions')),
                      ],
                      source: _DictionaryDataSource(
                        items: _items,
                        onDelete: (id) => _delete(id),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DictionaryDataSource extends DataTableSource {
  final List<DictionaryWord> items;
  final void Function(String id) onDelete;
  _DictionaryDataSource({required this.items, required this.onDelete});
  @override
  DataRow? getRow(int index) {
    if (index >= items.length) return null;
    final e = items[index];
    return DataRow(cells: [
      DataCell(Text(e.words)),
      DataCell(Row(children: [
        IconButton(
            onPressed: () => onDelete(e.id), icon: const Icon(Icons.delete))
      ])),
    ]);
  }

  @override
  bool get isRowCountApproximate => false;
  @override
  int get rowCount => items.length;
  @override
  int get selectedRowCount => 0;
}
