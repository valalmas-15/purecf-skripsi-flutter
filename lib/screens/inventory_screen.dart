import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/inventory_provider.dart';
import '../utils/currency_formatter.dart';

const primaryAmber = Color(0xFFD4A373);
const deepCharcoal = Color(0xFF1C1C1C);
const softCream = Color(0xFFFAF9F6);

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().fetchIngredients();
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
      backgroundColor: softCream,
      appBar: AppBar(
        title: const Text(
          'Manajemen Stok',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: deepCharcoal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<InventoryProvider>().fetchIngredients(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primaryAmber,
          indicatorWeight: 3,
          labelColor: primaryAmber,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'MONITORING', icon: Icon(Icons.inventory_2_outlined, size: 20)),
            Tab(text: 'STOK MASUK', icon: Icon(Icons.add_shopping_cart, size: 20)),
            Tab(text: 'OPNAME', icon: Icon(Icons.assignment_outlined, size: 20)),
          ],
        ),
      ),
      body: Column(
        children: [
          Consumer<InventoryProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading && provider.ingredients.isNotEmpty) {
                return const LinearProgressIndicator(
                  minHeight: 2,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(primaryAmber),
                );
              }
              return const SizedBox(height: 2);
            },
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _MasterDataTab(),
                Center(child: Text('Stok Masuk - Segera Hadir')),
                Center(child: Text('Opname - Segera Hadir')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── TAB 1: MASTER DATA (MONITORING) ──────────────────────────────────────────

class _MasterDataTab extends StatefulWidget {
  const _MasterDataTab();

  @override
  State<_MasterDataTab> createState() => _MasterDataTabState();
}

class _MasterDataTabState extends State<_MasterDataTab> {
  String _activeFilter = 'Semua';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();
    
    final filteredItems = provider.ingredients.where((item) {
      if (_searchQuery.isNotEmpty && !item['name'].toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      if (_activeFilter == 'Semua') return true;
      
      final qty = (item['qty'] ?? 0).toDouble();
      final minQty = (item['min_qty'] ?? 0).toDouble();
      final bool isLow = qty <= minQty;
      final bool isWarning = !isLow && qty <= (minQty * 1.2);
      final bool isSafe = qty > (minQty * 1.2);

      if (_activeFilter == 'Darurat') return isLow;
      if (_activeFilter == 'Warning') return isWarning;
      if (_activeFilter == 'Aman') return isSafe;
      return true;
    }).toList();

    return Column(
      children: [
        _buildSearchAndFilter(),
        Expanded(
          child: filteredItems.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) => _buildInventoryCard(filteredItems[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Cari Stok...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Darurat', 'Warning', 'Aman'].map((filter) {
                final isSelected = _activeFilter == filter;
                Color chipColor = _getFilterColor(filter);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    onSelected: (val) { if (val) setState(() => _activeFilter = filter); },
                    selectedColor: chipColor.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? chipColor : Colors.grey.shade600,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    showCheckmark: false,
                    backgroundColor: Colors.transparent,
                    side: BorderSide(color: isSelected ? chipColor.withValues(alpha: 0.5) : Colors.grey.shade200),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Color _getFilterColor(String filter) {
    switch (filter) {
      case 'Darurat': return Colors.red.shade700;
      case 'Warning': return Colors.orange.shade800;
      case 'Aman': return Colors.green.shade700;
      default: return const Color(0xFF1B1B2F);
    }
  }

  Widget _buildInventoryCard(Map<String, dynamic> item) {
    final qty = (item['qty'] ?? 0).toDouble();
    final minQty = (item['min_qty'] ?? 0).toDouble();
    final uom = item['uom'] ?? '';
    final bool isLow = qty <= minQty;
    final bool isWarning = !isLow && qty <= (minQty * 1.2);
    final Color statusColor = isLow ? Colors.red.shade600 : (isWarning ? Colors.orange.shade700 : Colors.green.shade600);
    final double progress = (qty / (minQty > 0 ? minQty * 2 : (qty > 0 ? qty * 2 : 100))).clamp(0.0, 1.0);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showEditMinQtyDialog(context, item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.inventory_2_rounded, color: statusColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Row(
                          children: [
                            Text('Min: ${CurrencyInputFormatter.format(minQty)} $uom', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _showEditMinQtyDialog(context, item),
                              child: Icon(Icons.edit_note_rounded, color: primaryAmber, size: 16),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildAdjustButton(item),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${CurrencyInputFormatter.format(qty)} $uom', style: TextStyle(fontWeight: FontWeight.bold, color: statusColor, fontSize: 16)),
                  _buildStatusBadge(isLow, isWarning),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: Colors.grey.shade100,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdjustButton(Map<String, dynamic> item) {
    return OutlinedButton.icon(
      onPressed: () => _showOpnameDialog(item),
      icon: const Icon(Icons.edit_location_alt_outlined, size: 14),
      label: const Text('SESUAIKAN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFD4A373),
        side: const BorderSide(color: Color(0xFFD4A373)),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildStatusBadge(bool isLow, bool isWarning) {
    final String label = isLow ? 'DARURAT' : (isWarning ? 'WARNING' : 'AMAN');
    final Color color = isLow ? Colors.red : (isWarning ? Colors.orange : Colors.green);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Tidak ada item ditemukan', style: TextStyle(color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  void _showOpnameDialog(Map<String, dynamic> item) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Sesuaikan Stok: ${item['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Input stok fisik aktual saat ini.', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [CurrencyInputFormatter()],
              autofocus: true,
              decoration: InputDecoration(labelText: 'Stok Fisik', suffixText: item['uom'], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B1B2F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              final val = CurrencyInputFormatter.parse(controller.text);
              Navigator.pop(context);
              final success = await context.read<InventoryProvider>().updateIngredientStock({
                'product_id': item['id'],
                'new_qty': val,
              });
              if (context.mounted && success['status'] == 'success') {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stok berhasil diperbarui'), backgroundColor: Colors.green));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showEditMinQtyDialog(BuildContext context, Map<String, dynamic> item) {
    final controller = TextEditingController(text: CurrencyInputFormatter.format((item['min_qty'] ?? 0).toDouble()));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit Stok Minimum\n${item['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [CurrencyInputFormatter()],
          decoration: InputDecoration(labelText: 'Jumlah Minimum', suffixText: '${item['uom']}', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B1B2F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              final newMin = CurrencyInputFormatter.parse(controller.text);
              Navigator.pop(context);
              final success = await context.read<InventoryProvider>().updateMinQty(item['id'], newMin);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(success ? 'Update berhasil' : 'Update gagal'),
                  backgroundColor: success ? Colors.green : Colors.red,
                  behavior: SnackBarBehavior.floating,
                ));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
