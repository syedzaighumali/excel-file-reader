import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ExcelDataScreen extends StatefulWidget {
  const ExcelDataScreen({Key? key}) : super(key: key);

  @override
  State<ExcelDataScreen> createState() => _ExcelDataScreenState();
}

class _ExcelDataScreenState extends State<ExcelDataScreen> {
  List<List<String>> excelData = []; // converted to String for easier display
  List<List<String>> filteredData = [];
  bool isLoading = false;
  String searchQuery = "";

  Future<void> pickAndReadExcel() async {
    setState(() => isLoading = true);

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true, // helps for web/desktop
      );

      if (result == null) {
        // user cancelled
        setState(() => isLoading = false);
        return;
      }

      Uint8List? fileBytes;

      // On web or desktop file bytes often come in result.files.first.bytes
      if (result.files.first.bytes != null) {
        fileBytes = result.files.first.bytes!;
      } else if (result.files.first.path != null) {
        // On mobile, read from path
        final path = result.files.first.path!;
        fileBytes = await File(path).readAsBytes();
      }

      if (fileBytes == null) {
        throw Exception("Failed to read file bytes.");
      }

      final excel = Excel.decodeBytes(fileBytes);

      // Clear previous data
      excelData.clear();

      if (excel.tables.isEmpty) {
        throw Exception("No sheets found in the Excel file.");
      }

      // Take first sheet
      final sheetName = excel.tables.keys.first;
      final sheet = excel.tables[sheetName];

      if (sheet == null) {
        throw Exception("Sheet $sheetName not found.");
      }

      // Convert rows to List<List<String>> for simple display & searching
      for (final row in sheet.rows) {
        final convertedRow = row.map((cell) {
          if (cell == null) return '';
          // cell.value may be DateTime, double, int, bool or String
          final v = cell.value;
          return v == null ? '' : v.toString();
        }).toList();
        excelData.add(convertedRow);
      }

      // initialize filteredData
      setState(() {
        filteredData = List.from(excelData);
        searchQuery = "";
      });
    } catch (e, st) {
      // debugPrint(st.toString()); // use if you want stacktrace in debug
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error reading file: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  void filterData(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      searchQuery = q;
      if (q.isEmpty) {
        filteredData = List.from(excelData);
      } else {
        filteredData = excelData.where((row) {
          return row.any((cell) => cell.toLowerCase().contains(q));
        }).toList();
      }
    });
  }

  // Helper to compute column count based on the longest row
  int getColumnCount(List<List<String>> data) {
    var maxCols = 0;
    for (final r in data) {
      if (r.length > maxCols) maxCols = r.length;
    }
    return maxCols;
  }

  @override
  Widget build(BuildContext context) {
    final hasData = excelData.isNotEmpty;
    final colCount = getColumnCount(filteredData.isNotEmpty ? filteredData : excelData);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel Data Viewer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: pickAndReadExcel,
            tooltip: 'Pick Excel file',
          ),
          if (hasData)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {
                  filteredData = List.from(excelData);
                  searchQuery = "";
                });
              },
              tooltip: 'Reset filter',
            ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : !hasData
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No data loaded yet.'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: pickAndReadExcel,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pick Excel file'),
              ),
            ],
          ),
        ),
      )
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: filterData,
              decoration: InputDecoration(
                labelText: 'Search across all cells',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => filterData(''),
                )
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                Text('Rows: ${filteredData.length}'),
                const SizedBox(width: 12),
                Text('Columns: $colCount'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                // ensure DataTable has enough width
                constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
                child: SingleChildScrollView(
                  child: Table(
                    border: TableBorder.symmetric(inside: const BorderSide(width: 0.5)),
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: {
                      for (int i = 0; i < colCount; i++) i: const IntrinsicColumnWidth(),
                    },
                    children: [
                      // If there is at least one row, treat the first row as header (optional)
                      if (excelData.isNotEmpty)
                        TableRow(
                          decoration: BoxDecoration(color: Theme.of(context).dividerColor.withOpacity(0.08)),
                          children: List.generate(colCount, (colIndex) {
                            final headerText = excelData.isNotEmpty && excelData.first.length > colIndex
                                ? excelData.first[colIndex]
                                : '';
                            return Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                headerText,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            );
                          }),
                        ),
                      // Data rows (skip header if you treat first row as header; here we show all rows including header row)
                      for (int r = 0; r < filteredData.length; r++)
                        TableRow(
                          children: List.generate(colCount, (c) {
                            final value = filteredData[r].length > c ? filteredData[r][c] : '';
                            return Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(value),
                            );
                          }),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
