import 'package:custom_data_table/custom_data_table.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const ExampleApp());
}

// ---------------------------------------------------------------------------
// Sample data
// ---------------------------------------------------------------------------

final List<Map<String, dynamic>> _sampleData = List.generate(30, (i) => {
  'id': i + 1,
  'name': 'Customer ${i + 1}',
  'email': 'customer${i + 1}@example.com',
  'status': i % 3 == 0 ? 'Active' : (i % 3 == 1 ? 'Inactive' : 'Pending'),
  'amount': ((i + 1) * 47.5).toStringAsFixed(2),
  'date': '${2024 + (i ~/ 12)}-${(i % 12 + 1).toString().padLeft(2, '0')}-01',
});

final List<Map<String, dynamic>> _productData = List.generate(40, (i) {
  final stock = [0, 3, 12, 48, 120, 7, 64][i % 7];
  return {
    'id': i + 1,
    'name': ['Espresso Beans 1kg', 'Oat Milk 1L', 'Paper Cups (50)', 'Sugar Sachets',
      'Cold Brew Bottle', 'Matcha Powder', 'Croissant'][i % 7],
    'sku': 'SKU-${1000 + i}',
    'category': ['Coffee', 'Dairy', 'Supplies', 'Pantry'][i % 4],
    'stock': stock,
    'price': (4.5 + (i % 9) * 3.25).toStringAsFixed(2),
    'status': stock == 0 ? 'Out of stock' : (stock < 10 ? 'Low' : 'In stock'),
  };
});

final List<TableColumn> _productColumns = [
  const TableColumn(key: 'name', header: 'Product', width: 200),
  const TableColumn(key: 'sku', header: 'SKU', width: 120),
  const TableColumn(key: 'category', header: 'Category', width: 130),
  const TableColumn(
      key: 'stock', header: 'Stock', width: 90, alignment: TextAlign.right),
  const TableColumn(
      key: 'price', header: 'Price', width: 100, alignment: TextAlign.right),
  TableColumn(
    key: 'status',
    header: 'Status',
    width: 130,
    customCellBuilder: (ctx, value, _, __, ___) {
      final cs = Theme.of(ctx).colorScheme;
      final color = value == 'In stock'
          ? Colors.green.shade700
          : value == 'Low'
              ? Colors.orange.shade800
              : cs.error;
      return Text(value?.toString() ?? '',
          style: TextStyle(
              color: color, fontWeight: FontWeight.w600, fontSize: 12.5));
    },
  ),
];

final List<TableColumn> _columns = [
  const TableColumn(key: 'id', header: '#', width: 60, sortable: true),
  const TableColumn(key: 'name', header: 'Name', width: 180),
  const TableColumn(key: 'email', header: 'Email', width: 220),
  TableColumn(
    key: 'status',
    header: 'Status',
    width: 120,
    customCellBuilder: (ctx, value, _, __, ___) {
      final color = value == 'Active'
          ? Colors.green
          : value == 'Inactive'
              ? Colors.red
              : Colors.orange;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          value?.toString() ?? '',
          style:
              TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
        ),
      );
    },
  ),
  const TableColumn(key: 'amount', header: 'Amount (USD)', width: 140),
  const TableColumn(key: 'date', header: 'Date', width: 120),
];

// ---------------------------------------------------------------------------
// App
// ---------------------------------------------------------------------------

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CustomDataTable Demo',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const DemoHome(),
    );
  }
}

class DemoHome extends StatefulWidget {
  const DemoHome({super.key});

  @override
  State<DemoHome> createState() => _DemoHomeState();
}

class _DemoHomeState extends State<DemoHome> {
  int _tab = 0;
  ThemeMode _themeMode = ThemeMode.light;

  /// Phone view: the demo body shrinks to a 390px column and the app-wide
  /// [CustomDataTableScope] switches every table to cards (`auto` below 600).
  bool _phone = false;

  static const _tabs = [
    'Products',
    'Basic',
    'Actions',
    'Export',
    'Light',
    'Density',
    'Dark',
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      themeMode: _themeMode,
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      darkTheme: ThemeData(
          colorSchemeSeed: Colors.blue,
          brightness: Brightness.dark,
          useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('CustomDataTable Demo'),
          actions: [
            IconButton(
              icon: Icon(_phone ? Icons.desktop_windows_outlined : Icons.smartphone),
              tooltip: _phone ? 'Desktop view' : 'Phone view (cards)',
              onPressed: () => setState(() => _phone = !_phone),
            ),
            IconButton(
              icon: Icon(_themeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode),
              tooltip: 'Toggle theme',
              onPressed: () => setState(() {
                _themeMode = _themeMode == ThemeMode.dark
                    ? ThemeMode.light
                    : ThemeMode.dark;
              }),
            ),
          ],
        ),
        body: Column(
          children: [
            // Tab bar
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _tabs.asMap().entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: FilterChip(
                      label: Text(e.value),
                      selected: _tab == e.key,
                      onSelected: (_) => setState(() => _tab = e.key),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: CustomDataTableScope(
                mobileLayout: _phone ? MobileLayout.auto : MobileLayout.table,
                child: Center(
                  child: SizedBox(
                    width: _phone ? 390 : double.infinity,
                    child: _buildTab(_tab),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int tab) {
    switch (tab) {
      case 0:
        return _ProductsDemo();
      case 1:
        return _BasicDemo();
      case 2:
        return _ActionsDemo();
      case 3:
        return _ExportDemo();
      case 4:
        return _LightDemo();
      case 5:
        return _DensityDemo();
      case 6:
        return _DarkThemeDemo();
      default:
        return const SizedBox.shrink();
    }
  }
}

// ---------------------------------------------------------------------------
// Tab 0 – Products: the refined look (collapsible search, popover menus,
// expandable rows, stock accent, totals, skeleton loading, empty state)
// ---------------------------------------------------------------------------

class _ProductsDemo extends StatefulWidget {
  @override
  State<_ProductsDemo> createState() => _ProductsDemoState();
}

class _ProductsDemoState extends State<_ProductsDemo> {
  int _page = 1;
  int _perPage = 10;
  bool _loading = false;
  String _search = '';

  List<Map<String, dynamic>> get _filtered {
    final q = _search.toLowerCase();
    if (q.isEmpty) return _productData;
    return _productData
        .where((r) => r.values.any((v) => v.toString().toLowerCase().contains(q)))
        .toList();
  }

  int get _lastPage => (_filtered.length / _perPage).ceil().clamp(1, 9999);

  List<Map<String, dynamic>> get _pageData {
    final all = _filtered;
    final start = ((_page - 1) * _perPage).clamp(0, all.length);
    final end = (start + _perPage).clamp(0, all.length);
    return all.sublist(start, end);
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _loading ? null : _reload,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Simulate loading'),
            ),
          ),
          Expanded(
            child: CustomDataTable(
              title: 'All products',
              columns: _productColumns,
              data: _pageData,
              perPage: _perPage,
              currentPage: _page,
              lastPage: _lastPage,
              totalItems: _filtered.length,
              onNext: (p) => setState(() => _page = p),
              onPrev: (p) => setState(() => _page = p),
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              isLoading: _loading,
              // Search is handled by the example (server-style): the table
              // emits the trimmed query once per real change.
              searchQuery: _search,
              onSearch: (q) => setState(() {
                _search = q;
                _page = 1;
              }),
              enableRowSelection: true,
              showBulkActionsToolbar: true,
              bulkActions: const [
                TableAction(
                    key: 'archive',
                    icon: Icons.archive_outlined,
                    tooltip: 'Archive'),
                TableAction(
                    key: 'delete',
                    icon: Icons.delete_outline,
                    tooltip: 'Delete'),
              ],
              onBulkActionTap: (ctx, key, indices, rows) =>
                  debugPrint('$key on ${indices.length} rows'),
              showActions: true,
              actions: const [TableActionView(), TableActionEdit(), TableActionDelete()],
              onActionTap: (ctx, i, action, row) =>
                  debugPrint('$action on ${row['name']}'),
              frozenColumnsCount: 1,
              rowAccentBuilder: (ctx, i, row) => row['status'] == 'Out of stock'
                  ? cs.error
                  : (row['status'] == 'Low' ? Colors.orange : null),
              expandedRowBuilder: (ctx, i, row) => TableExpandedDetails(
                fields: [
                  TableExpandedField(label: 'SKU', value: '${row['sku']}'),
                  TableExpandedField(label: 'Category', value: '${row['category']}'),
                  TableExpandedField(label: 'In stock', value: '${row['stock']}'),
                  TableExpandedField(label: 'Unit price', value: '\$${row['price']}'),
                ],
                note: 'Reorder when stock falls below 10 units.',
              ),
              filterableColumns: const ['category', 'status'],
              enableRuntimeFreeze: true,
              showColumnVisibilityMenu: true,
              preferencesKey: 'example_products_table',
              saveColumnPreferences: true,
              showExportButtons: true,
              exportFilename: 'products',
              onExportCsv: (d, h) => debugPrint('CSV ${d.length} rows'),
              onExportPdf: (d, h, t) => debugPrint('PDF $t'),
              showSumTotals: true,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1 – Basic table with pagination
// ---------------------------------------------------------------------------

class _BasicDemo extends StatefulWidget {
  @override
  State<_BasicDemo> createState() => _BasicDemoState();
}

class _BasicDemoState extends State<_BasicDemo> {
  int _page = 1;
  final int _perPage = 10;

  int get _lastPage => (_sampleData.length / _perPage).ceil();

  List<Map<String, dynamic>> get _pageData {
    final start = (_page - 1) * _perPage;
    final end = (start + _perPage).clamp(0, _sampleData.length);
    return _sampleData.sublist(start, end);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: CustomDataTable(
        title: 'Customers',
        columns: _columns,
        data: _pageData,
        perPage: _perPage,
        currentPage: _page,
        lastPage: _lastPage,
        onNext: (p) => setState(() => _page = p),
        onPrev: (p) => setState(() => _page = p),
        enableRowSelection: true,
        onRowsSelected: (indices, data) =>
            debugPrint('Selected ${indices.length} rows'),
        filterableColumns: const ['status'],
        isLocalSearch: true,
        defaultStylePreset: TableStylePresets.barioo,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2 – Table with row actions
// ---------------------------------------------------------------------------

class _ActionsDemo extends StatefulWidget {
  @override
  State<_ActionsDemo> createState() => _ActionsDemoState();
}

class _ActionsDemoState extends State<_ActionsDemo> {
  String _lastAction = '';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_lastAction.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Last action: $_lastAction',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary)),
            ),
          Expanded(
            child: CustomDataTable(
              title: 'Orders',
              columns: _columns,
              data: _sampleData.take(10).toList(),
              perPage: 10,
              currentPage: 1,
              lastPage: 1,
              showActions: true,
              actions: const [
                TableActionView(),
                TableActionEdit(),
                TableActionDelete(),
              ],
              onActionTap: (ctx, rowIndex, action, rowData) {
                setState(() => _lastAction =
                    '$action on row ${rowData['name']}');
              },
              defaultStylePreset: TableStylePresets.classic,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 3 – Export demo
// ---------------------------------------------------------------------------

class _ExportDemo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: CustomDataTable(
        title: 'Sales Report',
        columns: _columns,
        data: _sampleData.take(15).toList(),
        perPage: 15,
        currentPage: 1,
        lastPage: 1,
        showExportButtons: true,
        exportFilename: 'sales_report',
        onExportCsv: (data, headers) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('CSV export triggered: ${data.length} rows')),
          );
        },
        onExportExcel: (data, headers) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Excel export triggered: ${data.length} rows')),
          );
        },
        onExportPdf: (data, headers, title) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('PDF export triggered: $title')),
          );
        },
        onPrintPdf: (data, headers, title) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Print triggered: $title')),
          );
        },
        defaultStylePreset: TableStylePresets.classic,
        showSumTotals: true,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 4 – Light table variant
// ---------------------------------------------------------------------------

class _LightDemo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Widget rows variant',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          CustomDataTableLight(
            title: 'Opening Stock',
            columns: const ['SKU', 'Product', 'Qty', 'Value'],
            rows: List.generate(
              5,
              (i) => [
                Text('SKU-${1000 + i}'),
                Text('Product ${i + 1}'),
                Text('${(i + 1) * 10}'),
                Text('\$${((i + 1) * 25.0).toStringAsFixed(2)}'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Text-only variant',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          CustomDataTableLight.text(
            title: 'Price List',
            columns: const ['Item', 'Unit Price', 'Min Qty', 'Discount'],
            rows: List.generate(
              6,
              (i) => [
                'Item ${i + 1}',
                '\$${(10.0 + i * 5).toStringAsFixed(2)}',
                '${(i + 1) * 5}',
                '${i * 2}%',
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 5 – All style presets
// ---------------------------------------------------------------------------

class _DensityDemo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final presets = [
      ('Classic', TableStylePresets.classic),
      ('Barioo', TableStylePresets.barioo),
      ('Compact', TableStylePresets.compact),
      ('Refined', TableStylePresets.refined),
    ];
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: presets.length,
      itemBuilder: (ctx, i) {
        final (label, preset) = presets[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: SizedBox(
            height: 260,
            child: CustomDataTable(
              title: label,
              columns: _columns.take(4).toList(),
              data: _sampleData.take(4).toList(),
              perPage: 4,
              currentPage: 1,
              lastPage: 1,
              hidePagination: true,
              showSearch: false,
              showExportButtons: false,
              enableStylePicker: false,
              defaultStylePreset: preset,
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 6 – Dark theme demo
// ---------------------------------------------------------------------------

class _DarkThemeDemo extends StatefulWidget {
  @override
  State<_DarkThemeDemo> createState() => _DarkThemeDemoState();
}

class _DarkThemeDemoState extends State<_DarkThemeDemo> {
  TableStylePreset _preset = TableStylePresets.barioo;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
          colorSchemeSeed: Colors.deepPurple,
          brightness: Brightness.dark,
          useMaterial3: true),
      child: Builder(
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(16),
          child: CustomDataTable(
            title: 'Dark Mode Demo',
            columns: _columns,
            data: _sampleData.take(10).toList(),
            perPage: 10,
            currentPage: 1,
            lastPage: 1,
            defaultStylePreset: _preset,
            enableStylePicker: true,
            onStylePresetChanged: (p) => setState(() => _preset = p),
            enableRowSelection: true,
            showActions: true,
            actions: const [TableActionView(), TableActionEdit()],
            rowFormattingRules: [
              RowFormattingRule(
                condition: (row, _) => row['status'] == 'Active',
                textColor: Colors.greenAccent,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
