import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:html' as html;
import 'package:excel/excel.dart';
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
  int _totalCount = 0;
  bool _loading = false;
  List<DictionaryWord> _items = [];
  bool _importing = false;
  int _importProcessed = 0;
  int _importTotal = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final service = ref.read(databaseServiceProvider);
      final res = await service.listDictionary(
          limit: _rowsPerPage,
          offset: _offset,
          search: _searchController.text.trim());
      setState(() {
        _items = res.items;
        _totalCount = res.total;
      });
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

  void _exportExcel() {
    final excel = Excel.createExcel();
    final defaultSheetName = excel.tables.keys.first;
    final sheet = excel[defaultSheetName];

    final headings = [
      'ID',
      'Word',
    ];

    for (var i = 0; i < headings.length; i++) {
      final cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headings[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.blue,
        fontColorHex: ExcelColor.white,
      );
    }

    for (var rowIndex = 0; rowIndex < _items.length; rowIndex++) {
      final item = _items[rowIndex];
      final dataRow = [
        item.id,
        item.words,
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

    for (var i = 0; i < headings.length; i++) {
      sheet.setColumnWidth(i, 30);
    }

    final bytes = excel.encode();
    if (bytes != null) {
      final blob = html.Blob(
        [bytes],
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', 'dictionary_words.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
    }
  }

  Future<void> _importExcel() async {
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
      final excel = Excel.decodeBytes(bytes);
      final sheet = excel.tables.values.first;

      if (sheet.rows.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Excel file is empty'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final db = ref.read(databaseServiceProvider);
      final existingWords = await db.listAllDictionary();
      final existingMap = {
        for (var e in existingWords) e.words.trim().toLowerCase(): e
      };

      final rows = sheet.rows.skip(1).toList();
      if (mounted) {
        setState(() {
          _importing = true;
          _importTotal = rows.length;
          _importProcessed = 0;
        });
      }
      final wordsToCreate = <String>[];
      final seenInFile = <String>{};
      var errorCount = 0;
      var duplicateCount = 0;

      for (var i = 0; i < rows.length; i++) {
        final row = rows[i];
        try {
          if (row.every((cell) =>
              cell?.value == null ||
              cell!.value.toString().trim().isEmpty)) {
            continue;
          }

          String word = '';
          if (row.length > 1 &&
              row[1]?.value != null &&
              row[1]!.value.toString().trim().isNotEmpty) {
            word = row[1]!.value.toString().trim();
          } else if (row[0]?.value != null &&
              row[0]!.value.toString().trim().isNotEmpty) {
            word = row[0]!.value.toString().trim();
          }

          if (word.isEmpty) {
            errorCount++;
            continue;
          }

          final normalized = word.toLowerCase();

          if (seenInFile.contains(normalized)) {
            duplicateCount++;
            continue;
          }
          seenInFile.add(normalized);

          if (existingMap.containsKey(normalized)) {
            duplicateCount++;
            continue;
          }

          wordsToCreate.add(word);
        } catch (e) {
          errorCount++;
        }
        if (mounted) {
          setState(() {
            _importProcessed = i + 1;
          });
        }
      }

      if (wordsToCreate.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'No new words detected. Duplicates: $duplicateCount, Errors: $errorCount'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      var created = 0;
      for (var word in wordsToCreate) {
        try {
          await db.createDictionaryWord(word);
          created++;
        } catch (e) {
          errorCount++;
        }
      }

      await _load();

      if (mounted) {
        setState(() {
          _importing = false;
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Imported $created new words. Skipped $duplicateCount duplicates. Errors: $errorCount'),
          backgroundColor:
              created > 0 ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _importing = false;
        });
      }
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
          if (_importing) ...[
            LinearProgressIndicator(
              value: _importTotal > 0
                  ? _importProcessed / (_importTotal == 0 ? 1 : _importTotal)
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              'Importing $_importProcessed / $_importTotal words...',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search), hintText: 'Search word'),
                  onSubmitted: (_) {
                    setState(() => _offset = 0);
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _offset = 0);
                    _load();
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
                      initialFirstRowIndex: _offset,
                      onPageChanged: (index) {
                        setState(() => _offset = index);
                        _load();
                      },
                      onRowsPerPageChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _rowsPerPage = v;
                            _offset = 0;
                          });
                          _load();
                        }
                      },
                      columns: const [
                        DataColumn(label: Text('Word')),
                        DataColumn(label: Text('Actions')),
                      ],
                      source: _DictionaryDataSource(
                        items: _items,
                        totalCount: _totalCount,
                        offset: _offset,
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
  final int totalCount;
  final int offset;
  final void Function(String id) onDelete;
  _DictionaryDataSource(
      {required this.items,
      required this.totalCount,
      required this.offset,
      required this.onDelete});
  @override
  DataRow? getRow(int index) {
    final localIndex = index - offset;
    if (localIndex < 0 || localIndex >= items.length) return null;
    final e = items[localIndex];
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
  int get rowCount => totalCount;
  @override
  int get selectedRowCount => 0;
}
