import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:csv/csv.dart';
import '../../core/database_service.dart';
import '../../core/models.dart';

class AdsPage extends ConsumerStatefulWidget {
  const AdsPage({super.key});
  @override
  ConsumerState<AdsPage> createState() => _AdsPageState();
}

class _AdsPageState extends ConsumerState<AdsPage> {
  final _searchController = TextEditingController();
  int _rowsPerPage = 10;
  int _offset = 0;
  bool _loading = false;
  List<AdsConfiguration> _items = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final service = ref.read(databaseServiceProvider);
      final list = await service.listAds(
          limit: _rowsPerPage,
          offset: _offset,
          search: _searchController.text.trim());
      setState(() => _items = list);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load ads')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _createOrEdit({AdsConfiguration? current}) async {
    final ad = await showDialog<AdsConfiguration>(
      context: context,
      builder: (context) => _AdDialog(current: current),
    );
    if (ad != null) {
      final service = ref.read(databaseServiceProvider);
      try {
        if (current == null) {
          await service.createAd(ad);
        } else {
          await service.updateAd(current.id, ad.toJson());
        }
        await _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Save failed')));
      }
    }
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Ad'),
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
        await service.deleteAd(id);
        await _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Delete failed')));
      }
    }
  }

  Future<void> _toggle(String id, bool value) async {
    final service = ref.read(databaseServiceProvider);
    try {
      await service.updateAd(id, {'is_enable': value});
      await _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Update failed')));
    }
  }

  void _exportCsv() {
    final rows = [
      [
        'id',
        'ad_format',
        'name',
        'type',
        'keys',
        'is_enable',
        'createdAt',
        'updatedAt'
      ],
      ..._items.map((e) => [
            e.id,
            e.adFormat,
            e.name,
            e.type,
            e.keys.join('|'),
            e.isEnable,
            e.createdAt,
            e.updatedAt
          ])
    ];
    final csv = const ListToCsvConverter().convert(rows);
    final bytes = List<int>.from(csv.codeUnits);
    final blob = html.Blob([bytes], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'ads_configurations.csv')
      ..click();
    html.Url.revokeObjectUrl(url);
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
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by name'),
                  onSubmitted: (_) => _loadData(),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: _loadData,
                  icon: const Icon(Icons.search),
                  label: const Text('Search')),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.download),
                  label: const Text('Export CSV')),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: () => _createOrEdit(),
                  icon: const Icon(Icons.add),
                  label: const Text('Create')),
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
                          _loadData();
                        }
                      },
                      columns: const [
                        DataColumn(label: Text('Name')),
                        DataColumn(label: Text('Format')),
                        DataColumn(label: Text('Type')),
                        DataColumn(label: Text('Keys')),
                        DataColumn(label: Text('Enable')),
                        DataColumn(label: Text('Actions')),
                      ],
                      source: _AdsDataSource(
                        items: _items,
                        onEdit: (item) => _createOrEdit(current: item),
                        onDelete: (id) => _delete(id),
                        onToggle: (id, value) => _toggle(id, value),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AdsDataSource extends DataTableSource {
  final List<AdsConfiguration> items;
  final void Function(AdsConfiguration item) onEdit;
  final void Function(String id) onDelete;
  final void Function(String id, bool value) onToggle;
  _AdsDataSource(
      {required this.items,
      required this.onEdit,
      required this.onDelete,
      required this.onToggle});
  @override
  DataRow? getRow(int index) {
    if (index >= items.length) return null;
    final e = items[index];
    return DataRow(cells: [
      DataCell(Text(e.name)),
      DataCell(Text(e.adFormat)),
      DataCell(Text(e.type)),
      DataCell(Text(e.keys.join(', '))),
      DataCell(Switch(value: e.isEnable, onChanged: (v) => onToggle(e.id, v))),
      DataCell(Row(
        children: [
          IconButton(onPressed: () => onEdit(e), icon: const Icon(Icons.edit)),
          IconButton(
              onPressed: () => onDelete(e.id), icon: const Icon(Icons.delete)),
        ],
      )),
    ]);
  }

  @override
  bool get isRowCountApproximate => false;
  @override
  int get rowCount => items.length;
  @override
  int get selectedRowCount => 0;
}

class _AdDialog extends StatefulWidget {
  final AdsConfiguration? current;
  const _AdDialog({required this.current});
  @override
  State<_AdDialog> createState() => _AdDialogState();
}

class _AdDialogState extends State<_AdDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _format = TextEditingController();
  final _type = TextEditingController();
  final _keys = TextEditingController();
  bool _enable = true;
  @override
  void initState() {
    super.initState();
    final c = widget.current;
    if (c != null) {
      _name.text = c.name;
      _format.text = c.adFormat;
      _type.text = c.type;
      _keys.text = c.keys.join(',');
      _enable = c.isEnable;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _format.dispose();
    _type.dispose();
    _keys.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.current == null ? 'Create Ad' : 'Edit Ad'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) =>
                      v != null && v.isNotEmpty ? null : 'Required'),
              TextFormField(
                  controller: _format,
                  decoration: const InputDecoration(
                      labelText: 'Format (banner/native/interstitial)'),
                  validator: (v) =>
                      v != null && v.isNotEmpty ? null : 'Required'),
              TextFormField(
                  controller: _type,
                  decoration: const InputDecoration(
                      labelText: 'Type (network/implementation)'),
                  validator: (v) =>
                      v != null && v.isNotEmpty ? null : 'Required'),
              TextFormField(
                  controller: _keys,
                  decoration: const InputDecoration(
                      labelText: 'Ad unit IDs (comma separated)')),
              SwitchListTile(
                  value: _enable,
                  onChanged: (v) => setState(() => _enable = v),
                  title: const Text('Enable')),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              final item = AdsConfiguration(
                id: widget.current?.id ?? '',
                adFormat: _format.text.trim(),
                name: _name.text.trim(),
                type: _type.text.trim(),
                keys: _keys.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList(),
                isEnable: _enable,
                createdAt: widget.current?.createdAt ?? '',
                updatedAt: widget.current?.updatedAt ?? '',
              );
              Navigator.pop(context, item);
            }
          },
          child: const Text('Save'),
        )
      ],
    );
  }
}
