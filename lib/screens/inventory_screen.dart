import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/inventory_provider.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().loadMaterials();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          'Manajemen Stok',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1B1B2F),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<InventoryProvider>().loadMaterials(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          indicatorColor: const Color(0xFF00B09B),
          tabs: const [
            Tab(icon: Icon(Icons.add_box_outlined), text: 'Stok Masuk'),
            Tab(icon: Icon(Icons.assignment_outlined), text: 'Opname'),
            Tab(icon: Icon(Icons.kitchen_outlined), text: 'Bahan Baku'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_StockInTab(), _OpnameTab(), _RawMaterialsTab()],
      ),
    );
  }
}

// ─── TAB 1: STOK MASUK ────────────────────────────────────────────────────────

class _StockInTab extends StatefulWidget {
  const _StockInTab();
  @override
  State<_StockInTab> createState() => _StockInTabState();
}

class _StockInTabState extends State<_StockInTab> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  String? _selectedMaterial; // selected material name
  String? _selectedMaterialId;
  String _selectedUnit = 'gram';
  final List<String> _units = [
    'gram',
    'kg',
    'mL',
    'Liter',
    'pcs',
    'botol',
    'sachet',
  ];

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();
    return RefreshIndicator(
      onRefresh: () => context.read<InventoryProvider>().loadMaterials(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.add_box,
                              color: Colors.blue.shade700,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Update Stok Masuk',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Catat penerimaan bahan baku baru',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const Divider(height: 24),
                      // ── Pilih Bahan Baku (Dropdown) ──
                      FormField<String>(
                        initialValue: _selectedMaterial,
                        validator: (_) => _selectedMaterial == null
                            ? 'Pilih bahan baku terlebih dahulu'
                            : null,
                        builder: (field) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Nama Bahan Baku',
                                prefixIcon: const Icon(
                                  Icons.inventory_2_outlined,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                errorText: field.errorText,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButton<String>(
                                value: _selectedMaterial,
                                hint: const Text('Pilih bahan baku...'),
                                isExpanded: true,
                                underline: const SizedBox(),
                                items: provider.rawMaterials.map((m) {
                                  return DropdownMenuItem<String>(
                                    value: m['name'] as String,
                                    child: Text(m['name'] as String),
                                  );
                                }).toList(),
                                onChanged: (name) {
                                  if (name == null) return;
                                  final mat = provider.rawMaterials.firstWhere(
                                    (m) => m['name'] == name,
                                  );
                                  setState(() {
                                    _selectedMaterial = name;
                                    _selectedMaterialId = mat['id'].toString();
                                    final uom = mat['uom'] as String;
                                    if (_units.contains(uom)) {
                                      _selectedUnit = uom;
                                    }
                                  });
                                  field.didChange(name);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _qtyController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'Jumlah',
                                hintText: '0',
                                prefixIcon: const Icon(Icons.scale_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Wajib diisi';
                                }
                                if (double.tryParse(v) == null) {
                                  return 'Jumlah tidak valid';
                                }
                                if (double.parse(v) <= 0) return 'Harus > 0';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedUnit,
                              decoration: InputDecoration(
                                labelText: 'Satuan',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: _units
                                  .map(
                                    (u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(u),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedUnit = v!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: provider.isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Simpan Stok Masuk'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1B1B2F),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: provider.isSubmitting
                              ? null
                              : () async {
                                  if (!_formKey.currentState!.validate()) {
                                    return;
                                  }
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final ok = await context
                                      .read<InventoryProvider>()
                                      .addStockReceiving({
                                        'id':
                                            int.tryParse(
                                              _selectedMaterialId ?? '',
                                            ) ??
                                            0,
                                        'name': _selectedMaterial ?? '',
                                        'qty': double.parse(
                                          _qtyController.text.trim(),
                                        ),
                                        'uom': _selectedUnit,
                                      });
                                  if (!mounted) return;
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? '✅ Stok masuk berhasil dicatat'
                                            : '❌ Gagal mencatat stok masuk',
                                      ),
                                      backgroundColor: ok
                                          ? Colors.green
                                          : Colors.red,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  if (ok) {
                                    setState(() {
                                      _selectedMaterial = null;
                                      _selectedMaterialId = null;
                                    });
                                    _qtyController.clear();
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── TAB 2: STOCK OPNAME ─────────────────────────────────────────────────────

class _OpnameTab extends StatefulWidget {
  const _OpnameTab();
  @override
  State<_OpnameTab> createState() => _OpnameTabState();
}

class _OpnameTabState extends State<_OpnameTab> {
  final Map<int, TextEditingController> _controllers = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Initialize controllers for each material
    for (final m in provider.rawMaterials) {
      final id = m['id'] as int;
      _controllers.putIfAbsent(
        id,
        () => TextEditingController(text: (m['qty'] as num).toString()),
      );
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.amber.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Masukkan jumlah fisik aktual untuk setiap bahan baku, lalu tap Submit.',
                  style: TextStyle(fontSize: 13, color: Colors.amber.shade900),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: provider.rawMaterials.length,
            itemBuilder: (context, index) {
              final m = provider.rawMaterials[index];
              final id = m['id'] as int;
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m['name'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Sistem: ${(m['qty'] as num).toStringAsFixed(m['qty'] == (m['qty'] as num).truncate() ? 0 : 1)} ${m['uom']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 90,
                        child: TextFormField(
                          controller: _controllers[id],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: m['uom'] as String,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: provider.isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.assignment_turned_in_outlined),
                label: const Text('Submit Stock Opname'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B09B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: provider.isSubmitting
                    ? null
                    : () async {
                        final counts = provider.rawMaterials.map((m) {
                          final id = m['id'] as int;
                          final qty =
                              double.tryParse(_controllers[id]?.text ?? '') ??
                              (m['qty'] as num).toDouble();
                          return {
                            'id': id,
                            'name': m['name'],
                            'actual_qty': qty,
                            'uom': m['uom'],
                          };
                        }).toList();
                        final ok = await context
                            .read<InventoryProvider>()
                            .submitOpname(counts);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? '✅ Stock opname berhasil disimpan'
                                  : '❌ Gagal menyimpan stock opname',
                            ),
                            backgroundColor: ok ? Colors.green : Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── TAB 3: INFO BAHAN BAKU ───────────────────────────────────────────────────

class _RawMaterialsTab extends StatelessWidget {
  const _RawMaterialsTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () => context.read<InventoryProvider>().loadMaterials(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sisa Bahan Baku',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
              Text(
                '${provider.rawMaterials.length} item',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...provider.rawMaterials.map((m) => _MaterialInfoCard(material: m)),
        ],
      ),
    );
  }
}

class _MaterialInfoCard extends StatelessWidget {
  final Map<String, dynamic> material;
  const _MaterialInfoCard({required this.material});

  @override
  Widget build(BuildContext context) {
    final qty = (material['qty'] as num).toDouble();
    final minQty = (material['min_qty'] as num).toDouble();
    final isCritical = qty < minQty;
    final ratio = (qty / minQty).clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isCritical
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isCritical
                        ? Icons.warning_amber
                        : Icons.check_circle_outline,
                    color: isCritical
                        ? Colors.red.shade600
                        : Colors.green.shade600,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    material['name'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isCritical
                        ? Colors.red.shade100
                        : Colors.green.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${qty.toStringAsFixed(qty.truncateToDouble() == qty ? 0 : 1)} ${material['uom']}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isCritical
                          ? Colors.red.shade700
                          : Colors.green.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isCritical ? Colors.red.shade400 : Colors.green.shade400,
                ),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Min: ${minQty.toStringAsFixed(minQty.truncateToDouble() == minQty ? 0 : 1)} ${material['uom']}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}
