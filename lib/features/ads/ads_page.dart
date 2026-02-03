import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:excel/excel.dart';
import '../../core/database_service.dart';
import '../../core/models.dart';
import '../../core/enums/ad_format.dart';

class AdsPage extends ConsumerStatefulWidget {
  const AdsPage({super.key});
  @override
  ConsumerState<AdsPage> createState() => _AdsPageState();
}

class _AdsPageState extends ConsumerState<AdsPage> {
  final _searchController = TextEditingController();
  int _rowsPerPage = 10;
  int _offset = 0;
  int _totalCount = 0;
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
      final res = await service.listAds(
          limit: _rowsPerPage,
          offset: _offset,
          search: _searchController.text.trim());
      setState(() {
        _items = res.items;
        _totalCount = res.total;
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load ads')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _createOrEdit({AdsConfiguration? current}) async {
    // Fetch all existing names for validation
    final service = ref.read(databaseServiceProvider);
    final allAds = await service.listAllAds();
    final existingNames = allAds.map((e) => e.name.trim().toLowerCase()).toList();

    if (!mounted) return;

    final ad = await showDialog<AdsConfiguration>(
      context: context,
      builder: (context) => _AdDialog(
        current: current,
        existingNames: existingNames,
      ),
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


  void _exportExcel() {
    final excel = Excel.createExcel();
    final defaultSheetName = excel.tables.keys.first;
    final sheet = excel[defaultSheetName];

    // Define column headings with proper formatting
    final headings = [
      'ID',
      'Ad Format',
      'Name',
      'Type',
      'Ad Unit IDs',
      'Enabled',
      'Created At',
      'Updated At'
    ];

    // Add header row with styling
    for (var i = 0; i < headings.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headings[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.blue,
        fontColorHex: ExcelColor.white,
      );
    }

    // Add data rows
    for (var rowIndex = 0; rowIndex < _items.length; rowIndex++) {
      final item = _items[rowIndex];
      final dataRow = [
        item.id,
        item.adFormat,
        item.name,
        item.type,
        item.keys.join(', '),
        item.isEnable ? 'Yes' : 'No',
        item.createdAt,
        item.updatedAt,
      ];

      for (var colIndex = 0; colIndex < dataRow.length; colIndex++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(
            columnIndex: colIndex,
            rowIndex: rowIndex + 1,
          ),
        );
        cell.value = TextCellValue(dataRow[colIndex].toString());
      }
    }

    // Auto-fit columns
    for (var i = 0; i < headings.length; i++) {
      sheet.setColumnWidth(i, 20);
    }

    // Generate file and download
    final bytes = excel.encode();
    if (bytes != null) {
      final blob = html.Blob([bytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', 'ads_configurations.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
    }
  }

  Future<void> _importExcel() async {
    // Create file input element
    final input = html.FileUploadInputElement()..accept = '.xlsx';
    input.click();

    await input.onChange.first;
    final files = input.files;
    if (files == null || files.isEmpty) return;

    final file = files[0];
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);

    await reader.onLoad.first;
    final bytes = reader.result as List<int>;
    try {
      // Parse Excel file
      final excel = Excel.decodeBytes(bytes);
      final sheet = excel.tables.values.first;

      if (sheet.rows.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Excel file is empty'), backgroundColor: Colors.red),
        );
        return;
      }

      // Fetch existing ads to prevent duplicates and enable sync
      final db = ref.read(databaseServiceProvider);
      final existingAds = await db.listAllAds();
      // Map existing ads by name for quick lookup and ID retrieval
      final existingAdsMap = {
        for (var e in existingAds) e.name.trim(): e
      };

      // Skip header row and parse data
      final rows = sheet.rows.skip(1);
      final itemsToCreate = <AdsConfiguration>[];
      final itemsToUpdate = <AdsConfiguration>[];
      var errorCount = 0;
      var duplicateCount = 0;
      final seenInFile = <String>{};

      for (var row in rows) {
        try {
          // Skip empty rows
          if (row.every((cell) => cell?.value == null || cell!.value.toString().trim().isEmpty)) {
            continue;
          }

          // Parse row data
          final adFormat = row[1]?.value?.toString().trim() ?? '';
          final name = row[2]?.value?.toString().trim() ?? '';
          final type = row[3]?.value?.toString().trim() ?? '';
          final keysStr = row[4]?.value?.toString().trim() ?? '';
          final enabledStr = row[5]?.value?.toString().trim().toLowerCase() ?? 'no';
          
          // Validate required fields
          if (adFormat.isEmpty || name.isEmpty || type.isEmpty) {
            errorCount++;
            continue;
          }

          // Validate ad format
          try {
            AdFormat.fromValue(adFormat);
          } catch (e) {
            errorCount++;
            continue;
          }

          final keys = keysStr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          final isEnable = enabledStr == 'yes' || enabledStr == 'true' || enabledStr == '1';

          // Check for duplicates within the same file (based on name)
          if (seenInFile.contains(name)) {
            duplicateCount++;
            continue;
          }
          seenInFile.add(name);

          // Check if it exists in DB (based on name)
          final existing = existingAdsMap[name];
          if (existing != null) {
            // Check if any sync-able data changed
            final formatChanged = existing.adFormat.trim() != adFormat.trim();
            final typeChanged = existing.type.trim() != type.trim();
            final keysChanged = existing.keys.join(',') != keys.join(',');
            final statusChanged = existing.isEnable != isEnable;

            if (formatChanged || typeChanged || keysChanged || statusChanged) {
              itemsToUpdate.add(AdsConfiguration(
                id: existing.id,
                adFormat: adFormat,
                name: name,
                type: type,
                keys: keys,
                isEnable: isEnable,
                createdAt: existing.createdAt,
                updatedAt: DateTime.now().toIso8601String(),
              ));
            } else {
              duplicateCount++;
            }
            continue;
          }

          // New record
          itemsToCreate.add(AdsConfiguration(
            id: '',
            adFormat: adFormat,
            name: name,
            type: type,
            keys: keys,
            isEnable: isEnable,
            createdAt: DateTime.now().toIso8601String(),
            updatedAt: DateTime.now().toIso8601String(),
          ));
        } catch (e) {
          errorCount++;
        }
      }

      if (itemsToCreate.isEmpty && itemsToUpdate.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No changes detected. Duplicates: $duplicateCount, Errors: $errorCount'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Import to database
      var createSuccess = 0;
      var updateSuccess = 0;

      for (var item in itemsToCreate) {
        try {
          await db.createAd(item);
          createSuccess++;
        } catch (e) {
          errorCount++;
        }
      }

      for (var item in itemsToUpdate) {
        try {
          await db.updateAd(item.id, item.toJson());
          updateSuccess++;
        } catch (e) {
          errorCount++;
        }
      }

      // Refresh list
      await _loadData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported $createSuccess new. Updated $updateSuccess. Skipped $duplicateCount. Errors: $errorCount'),
          backgroundColor: (createSuccess > 0 || updateSuccess > 0) ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to import: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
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
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by name'),
                  onSubmitted: (_) {
                    setState(() => _offset = 0);
                    _loadData();
                  },
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _offset = 0);
                    _loadData();
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Search')),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: _exportExcel,
                  icon: const Icon(Icons.download),
                  label: const Text('Export Excel')),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: _importExcel,
                  icon: const Icon(Icons.upload),
                  label: const Text('Import Excel')),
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
                      initialFirstRowIndex: _offset,
                      onPageChanged: (index) {
                        setState(() => _offset = index);
                        _loadData();
                      },
                      onRowsPerPageChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _rowsPerPage = v;
                            _offset = 0;
                          });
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
                        totalCount: _totalCount,
                        offset: _offset,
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
  final int totalCount;
  final int offset;
  final void Function(AdsConfiguration item) onEdit;
  final void Function(String id) onDelete;
  final void Function(String id, bool value) onToggle;
  _AdsDataSource(
      {required this.items,
      required this.totalCount,
      required this.offset,
      required this.onEdit,
      required this.onDelete,
      required this.onToggle});
  @override
  DataRow? getRow(int index) {
    final localIndex = index - offset;
    if (localIndex < 0 || localIndex >= items.length) return null;
    final e = items[localIndex];
    return DataRow(cells: [
      DataCell(SelectableText(e.name)),
      DataCell(SelectableText(e.adFormat)),
      DataCell(SelectableText(e.type)),
      DataCell(SelectableText(e.keys.join(', '))),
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
  int get rowCount => totalCount;
  @override
  int get selectedRowCount => 0;
}

class _AdDialog extends StatefulWidget {
  final AdsConfiguration? current;
  final List<String> existingNames;
  const _AdDialog({required this.current, required this.existingNames});
  @override
  State<_AdDialog> createState() => _AdDialogState();
}

class _AdDialogState extends State<_AdDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _type = TextEditingController();
  final _keys = TextEditingController();
  AdFormat _selectedFormat = AdFormat.native;
  bool _enable = true;
  
  @override
  void initState() {
    super.initState();
    final c = widget.current;
    if (c != null) {
      _name.text = c.name;
      _selectedFormat = AdFormat.fromValue(c.adFormat);
      _type.text = c.type;
      _keys.text = c.keys.join(',');
      _enable = c.isEnable;
    }
  }

  @override
  void dispose() {
    _name.dispose();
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
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    final cleaned = v.trim().toLowerCase();
                    // If editing, exclude current name from duplicate check
                    final originalName = widget.current?.name.trim().toLowerCase();
                    if (cleaned != originalName && widget.existingNames.contains(cleaned)) {
                      return 'Name already exists';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AdFormat>(
                value: _selectedFormat,
                decoration: const InputDecoration(
                  labelText: 'Ad Format',
                  border: OutlineInputBorder(),
                ),
                items: AdFormat.values.map((format) {
                  return DropdownMenuItem<AdFormat>(
                    value: format,
                    child: Text(format.displayName),
                  );
                }).toList(),
                onChanged: (AdFormat? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedFormat = newValue;
                    });
                  }
                },
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 12),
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
                adFormat: _selectedFormat.value,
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
