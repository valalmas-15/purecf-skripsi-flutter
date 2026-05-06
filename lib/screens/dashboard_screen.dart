import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/dashboard_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/admin_pin_dialog.dart';

const _primaryAmber = Color(0xFFD4A373);
const _darkCharcoal = Color(0xFF1C1C1C);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().fetchFinancialReport();
      context.read<DashboardProvider>().fetchAvailableDates();
    });
  }

  Future<void> _selectDateRange() async {
    final provider = context.read<DashboardProvider>();
    final initialRange = DateTimeRange(
      start: provider.dateFrom != null ? DateTime.parse(provider.dateFrom!) : DateTime.now(),
      end: provider.dateTo != null ? DateTime.parse(provider.dateTo!) : DateTime.now(),
    );

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primaryAmber,
              onPrimary: Colors.white,
              onSurface: _darkCharcoal,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final from = DateFormat('yyyy-MM-dd').format(picked.start);
      final to = DateFormat('yyyy-MM-dd').format(picked.end);
      provider.fetchFinancialReport(dateFrom: from, dateTo: to);
    }
  }

  Future<void> _fetchData() async {
    final provider = context.read<DashboardProvider>();
    await provider.fetchFinancialReport(
      dateFrom: provider.dateFrom,
      dateTo: provider.dateTo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dashboard',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            Text(
              'Ringkasan performa penjualan ${provider.dateRangeLabel}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        backgroundColor: _darkCharcoal,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 70,
        actions: [
          IconButton(
            icon: provider.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
            onPressed: provider.isLoading ? null : _fetchData,
          ),
          IconButton(
            icon: const Icon(Icons.date_range),
            tooltip: 'Filter Tanggal',
            onPressed: _selectDateRange,
          ),
          _TopActionButtons(),
          const SizedBox(width: 8)
        ],
      ),
      body: Consumer<DashboardProvider>(
        builder: (context, provider, _) {
          // Show full-screen spinner ONLY on initial load when cache is also empty
          if (provider.isLoading && provider.financialData.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryAmber),
            );
          }

          // Show error if any and we have no data
          if (provider.error != null && provider.financialData.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _fetchData,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _fetchData,
            color: _primaryAmber,
            child: Column(
              children: [
                if (provider.isLoading && provider.financialData.isNotEmpty)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(_primaryAmber),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildOmzetCard(provider),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: _buildHourlySalesChart(provider)),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 1,
                            child: _buildPaymentMethodsChart(provider),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildCategorizedTopProducts(provider),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOmzetCard(DashboardProvider provider) {
    final formatted = 'Rp ${CurrencyInputFormatter.format(provider.totalSales)}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryAmber, _primaryAmber.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _primaryAmber.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL OMZET ${provider.dateRangeLabel.toUpperCase()}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                formatted,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.trending_up,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourlySalesChart(DashboardProvider provider) {
    return _DashboardCard(
      title: provider.isSingleDay ? 'Penjualan per Jam' : 'Penjualan Harian',
      child: SizedBox(
        height: 250,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 500000,
              getDrawingHorizontalLine: (v) =>
                  FlLine(color: Colors.grey.shade100, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  interval: 1000000, // Explicit 1M interval to avoid overlaps
                  getTitlesWidget: (value, meta) {
                    if (value == 0) return const SizedBox();
                    String text = '';
                    if (value >= 1000000) {
                      text = '${(value / 1000000).toStringAsFixed(1)}M';
                    } else if (value >= 1000) {
                      text = '${(value / 1000).toInt()}K';
                    } else {
                      text = value.toInt().toString();
                    }
                    return Text(
                      text,
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1, // Fix: Show label only once per index
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 &&
                        index < provider.chartData.length &&
                        value % 1 == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          provider.chartData[index]['label'],
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 10,
                          ),
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: provider.chartData
                    .asMap()
                    .entries
                    .map(
                      (e) => FlSpot(
                        e.key.toDouble(),
                        (e.value['value'] as num).toDouble(),
                      ),
                    )
                    .toList(),
                isCurved: true,
                color: _primaryAmber,
                barWidth: 4,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    colors: [
                      _primaryAmber.withValues(alpha: 0.2),
                      _primaryAmber.withValues(alpha: 0.01),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodsChart(DashboardProvider provider) {
    return _DashboardCard(
      title: 'Metode Pembayaran',
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 0,
                centerSpaceRadius: 40,
                sections: provider.paymentMethods.map((m) {
                  return PieChartSectionData(
                    color: Color(int.parse(m['color'])),
                    value: (m['percentage'] as num).toDouble(),
                    title: '${m['percentage']}%',
                    radius: 40,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...provider.paymentMethods.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Color(int.parse(m['color'])),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(m['name'], style: const TextStyle(fontSize: 12)),
                  const Spacer(),
                  Text(
                    '${m['percentage']}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorizedTopProducts(DashboardProvider provider) {
    return _DashboardCard(
      title: 'Top 3 Produk Terlaris per Kategori',
      subtitle: 'Produk dengan penjualan tertinggi ${provider.dateRangeLabel.toLowerCase()}',
      child: Column(
        children: provider.topProductsCategorized.map((cat) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  cat['category'].toString().toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _primaryAmber,
                    fontSize: 13,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              ...(cat['products'] as List).asMap().entries.map((entry) {
                final product = entry.value;
                final index = entry.key + 1;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '$index',
                            style: const TextStyle(
                              color: _primaryAmber,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          product['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        '${product['qty']} terjual',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Text(
                            'Rp ${CurrencyInputFormatter.format(product['total'])}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D976C),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _TopActionButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: () => _showExpenseDialog(context),
          icon: const Icon(Icons.remove_circle_outline, size: 18),
          label: const Text('Input Pengeluaran'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(width: 12),
        if (auth.isSessionOpen)
          ElevatedButton.icon(
            onPressed: () => _showCloseSessionDialog(context),
            icon: const Icon(Icons.lock_clock, size: 18),
            label: const Text('Tutup Kasir'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryAmber,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
      ],
    );
  }

  static const List<String> _expenseOptions = [
    'Tabung gas',
    'Es batu',
    'Karet gas',
    'Isi spidol',
    'Spidol',
    'Thermal Paper',
    'Baterai',
    'Sabun cuci piring',
    'Plastik Sampah',
  ];

  static List<_ExpenseItem> _unsavedItems = [_ExpenseItem()];

  void _showExpenseDialog(BuildContext context) {
    final provider = context.read<DashboardProvider>();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final List<_ExpenseItem> sessionItems = [];

            for (int i = 0; i < provider.expenses.length; i++) {
              final e = provider.expenses[i];
              sessionItems.add(
                _ExpenseItem(
                  initialNote: e['note'],
                  initialAmount: CurrencyInputFormatter.format(
                    e['amount'].toDouble(),
                  ),
                  isSaved: true,
                  originalIndex: i,
                ),
              );
            }
            sessionItems.addAll(_unsavedItems);

            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(Icons.receipt_long, color: _primaryAmber, size: 28),
                  SizedBox(width: 12),
                  Text(
                    'Kelola Pengeluaran Toko',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                  ),
                ],
              ),
              content: SizedBox(
                width: 700,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: Table(
                          columnWidths: const {
                            0: FixedColumnWidth(40),
                            1: FlexColumnWidth(2),
                            2: FlexColumnWidth(1),
                            3: FixedColumnWidth(50),
                          },
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(
                                color: Color(0xFFF0F7FF),
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                              ),
                              children: [
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(
                                    child: Text(
                                      'No',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _darkCharcoal,
                                      ),
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text(
                                    'Keterangan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _darkCharcoal,
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text(
                                    'Jumlah (Rp)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _darkCharcoal,
                                    ),
                                  ),
                                ),
                                const SizedBox(),
                              ],
                            ),
                            ...sessionItems.asMap().entries.map((entry) {
                              final i = entry.key;
                              final item = entry.value;
                              return TableRow(
                                children: [
                                  Center(
                                    child: Text(
                                      '${i + 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 6,
                                    ),
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _expenseOptions.contains(item.noteController.text)
                                          ? item.noteController.text
                                          : (item.noteController.text.isEmpty ? null : item.noteController.text),
                                      items: [
                                        ..._expenseOptions.map((String value) {
                                          return DropdownMenuItem<String>(
                                            value: value,
                                            child: Text(value, style: const TextStyle(fontSize: 14)),
                                          );
                                        }),
                                        if (item.noteController.text.isNotEmpty && !_expenseOptions.contains(item.noteController.text))
                                          DropdownMenuItem<String>(
                                            value: item.noteController.text,
                                            child: Text(item.noteController.text, style: const TextStyle(fontSize: 14)),
                                          ),
                                      ],
                                      onChanged: (newValue) {
                                        if (newValue != null) {
                                          setDialogState(() {
                                            item.noteController.text = newValue;
                                          });
                                        }
                                      },
                                      style: const TextStyle(fontSize: 14, color: _darkCharcoal),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'Pilih...',
                                        filled: true,
                                        fillColor: Colors.white,
                                        prefixIcon: item.isSaved
                                            ? const Icon(
                                                Icons.history_rounded,
                                                size: 16,
                                                color: Colors.blueGrey,
                                              )
                                            : const Icon(
                                                Icons.category_outlined,
                                                size: 18,
                                              ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(color: Colors.grey.shade200),
                                        ),
                                      ),
                                      dropdownColor: Colors.white,
                                      icon: const Icon(Icons.arrow_drop_down, color: _primaryAmber),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 6,
                                    ),
                                    child: TextField(
                                      controller: item.amountController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        CurrencyInputFormatter(),
                                      ],
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: _primaryAmber,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_sweep_rounded,
                                      color: Colors.redAccent,
                                      size: 22,
                                    ),
                                    tooltip: 'Hapus',
                                    onPressed: () async {
                                      if (item.isSaved) {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (c) => AlertDialog(
                                            title: const Text(
                                              'Hapus Permanen?',
                                            ),
                                            content: const Text(
                                              'Data yang sudah tersimpan di sistem akan dihapus secara permanen.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(c, false),
                                                child: const Text('Batal'),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.red,
                                                  foregroundColor: Colors.white,
                                                ),
                                                onPressed: () =>
                                                    Navigator.pop(c, true),
                                                child: const Text('YA, HAPUS'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          await provider.deleteStoreExpense(
                                            item.originalIndex!,
                                          );
                                          setDialogState(() {});
                                        }
                                      } else {
                                        setDialogState(
                                          () => _unsavedItems.remove(item),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          side: const BorderSide(color: _primaryAmber),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => setDialogState(
                          () => _unsavedItems.add(_ExpenseItem()),
                        ),
                        icon: const Icon(Icons.add_circle, size: 18),
                        label: const Text(
                          'Tambah Pengeluaran',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkCharcoal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    bool anyChange = false;
                    for (final item in sessionItems) {
                      final note = item.noteController.text;
                      final amt = CurrencyInputFormatter.parse(
                        item.amountController.text,
                      );
                      if (amt <= 0) continue;

                      if (item.isSaved) {
                        final original = provider.expenses[item.originalIndex!];
                        if (original['note'] != note ||
                            original['amount'] != amt) {
                          await provider.updateStoreExpense(
                            item.originalIndex!,
                            amt,
                            note,
                          );
                          anyChange = true;
                        }
                      } else {
                        await provider.inputStoreExpense(amt, note);
                        anyChange = true;
                      }
                    }

                    if (ctx.mounted) Navigator.pop(ctx);
                    if (anyChange && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Perubahan berhasil disimpan'),
                          backgroundColor: Colors.green,
                        ),
                      );
                      _unsavedItems = [_ExpenseItem()];
                    }
                  },
                  child: const Text(
                    'SIMPAN SEMUA',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCloseSessionDialog(BuildContext context) {
    final provider = context.read<DashboardProvider>();
    provider.fetchFinancialReport();

    final Map<String, TextEditingController> actualControllers = {};
    final residualCashController = TextEditingController(
      text: CurrencyInputFormatter.format(provider.openingCash),
    );

    showDialog(
      context: context,
      builder: (ctx) => Consumer<DashboardProvider>(
        builder: (context, provider, child) {
          final methods = provider.paymentMethods;
          final expenses = provider.expenses;

          // Initialize controllers if they don't exist yet for new methods
          for (var m in methods) {
            actualControllers.putIfAbsent(m['name'], () => TextEditingController());
          }

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            titlePadding: const EdgeInsets.fromLTRB(28, 28, 28, 12),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.analytics_rounded,
                    color: Colors.red,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Text(
                  'Laporan Akhir Harian',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
                ),
              ],
            ),
            content: SizedBox(
              width: 750,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _darkCharcoal,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Pendapatan Terinput',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Rp ${CurrencyInputFormatter.format(methods.fold(0.0, (sum, m) => sum + (m['value'] ?? 0)) + provider.openingCash - provider.currentExpensesSum)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    _buildSectionHeader(
                      Icons.account_balance_wallet_outlined,
                      '1. Rekonsiliasi Pembayaran',
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Table(
                        columnWidths: const {
                          0: FlexColumnWidth(2),
                          1: FlexColumnWidth(1.5),
                          2: FlexColumnWidth(1.5),
                        },
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        children: [
                          TableRow(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                            ),
                            children: [
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Metode',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Sistem (Rp)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Aktual (Rp)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _primaryAmber,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          ...methods.map((m) {
                            final String name = m['name'] ?? '';
                            final isCash = name.toLowerCase().contains('cash') || name.toLowerCase().contains('tunai');
                            
                            // Simplify name for UI display
                            String displayName = name;
                            if (isCash) {
                              displayName = 'Cash';
                            } else if (name.toLowerCase().contains('qris')) {
                              displayName = 'QRIS';
                            } else if (name.toLowerCase().contains('transfer') || name.toLowerCase().contains('bank')) {
                              displayName = 'Transfer';
                            }

                            final systemVal = (isCash 
                                ? (m['value'] ?? 0) + provider.openingCash - provider.currentExpensesSum 
                                : (m['value'] ?? 0)).toDouble();
                            final actualVal = CurrencyInputFormatter.parse(actualControllers[name]?.text ?? '0');
                            
                            // Color logic: Red if mismatch
                            final hasMismatch = (actualVal - systemVal).abs() > 10;

                            return TableRow(
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: Colors.grey.shade100),
                                ),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    displayName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    CurrencyInputFormatter.format(systemVal),
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  child: TextField(
                                    controller: actualControllers[name],
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [CurrencyInputFormatter()],
                                    textAlign: TextAlign.right,
                                    onChanged: (val) {
                                      if (isCash) {
                                        final actualCash = CurrencyInputFormatter.parse(val);
                                        final currentResidual = CurrencyInputFormatter.parse(residualCashController.text);
                                        // If actual cash is less than what we planned to leave, clear the residual field
                                        if (actualCash < currentResidual) {
                                          residualCashController.clear();
                                        }
                                      }
                                      setDialogState(() {});
                                    },
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: '0',
                                      filled: true,
                                      fillColor: (hasMismatch ? Colors.red.shade50 : Colors.blue.shade50)
                                          .withValues(alpha: 0.3),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: (hasMismatch ? Colors.redAccent : _primaryAmber).withValues(alpha: 0.2),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: (hasMismatch ? Colors.redAccent : _primaryAmber).withValues(alpha: 0.2),
                                        ),
                                      ),
                                    ),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.bold,
                                      color: hasMismatch ? Colors.redAccent : _primaryAmber,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),
                    _buildSectionHeader(
                      Icons.shopping_cart_checkout_rounded,
                      '2. Ringkasan Pengeluaran',
                    ),
                    const SizedBox(height: 12),
                    if (expenses.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: const Text(
                          'Belum ada data pengeluaran hari ini.',
                          style: TextStyle(
                            color: Colors.grey,
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red.shade100),
                        ),
                        child: Column(
                          children: [
                            ...expenses.map(
                              (e) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '• ${e['note']}',
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    Text(
                                      'Rp ${CurrencyInputFormatter.format(e['amount'])}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Pengeluaran',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'Rp ${CurrencyInputFormatter.format(expenses.fold(0.0, (sum, e) => sum + e['amount']))}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 28),
                    _buildSectionHeader(
                      Icons.savings_outlined,
                      '3. Saldo Kas Di Laci',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: residualCashController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyInputFormatter()],
                      onChanged: (_) => setDialogState(() {}),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Sisa Cash untuk Modal Besok',
                        labelStyle: const TextStyle(fontSize: 14),
                        hintText: 'Input jumlah uang di laci...',
                        prefixIcon: const Icon(
                          Icons.payments_outlined,
                          color: Colors.green,
                        ),
                        prefixText: 'Rp ',
                        filled: true,
                        fillColor: Colors.green.shade50.withValues(alpha: 0.3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.green.shade100),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.green.shade100),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Colors.orange,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sesi yang ditutup akan tersinkronisasi ke pusat secara permanen.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'Batal',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 18,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                onPressed: () async {
                  // Validation: Ensure all actual inputs and residual cash are filled
                  bool anyEmpty = residualCashController.text.trim().isEmpty;
                  if (!anyEmpty) {
                    for (var controller in actualControllers.values) {
                      if (controller.text.trim().isEmpty) {
                        anyEmpty = true;
                        break;
                      }
                    }
                  }

                  if (anyEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mohon isi semua kolom (Aktual & Saldo Kas) sebelum menutup sesi.'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                    return;
                  }

                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      title: const Text('Konfirmasi Tutup Sesi'),
                      content: const Text(
                        'Apakah Anda yakin sudah melakukan rekonsiliasi kas dengan benar?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Batal'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('YA, TUTUP'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    if (!context.mounted) return;

                    // Calculate local variance to determine which PIN to ask for
                    final actualTotals = actualControllers.map(
                      (key, controller) => MapEntry(
                        key,
                        CurrencyInputFormatter.parse(controller.text),
                      ),
                    );
                    final totalActual = actualTotals.values.fold(0.0, (a, b) => a + b);
                    final totalSystem = methods.fold(0.0, (sum, m) => sum + (m['value'] ?? 0)) + provider.openingCash - provider.currentExpensesSum;
                    final hasVariance = (totalActual - totalSystem).abs() > 10; // Threshold of Rp 10

                    // PIN Verification before closing
                    final pin = await AdminPinDialog.show(
                      context,
                      title: hasVariance ? 'Persetujuan Supervisor' : 'Verifikasi Tutup Sesi',
                      message: hasVariance 
                          ? 'Terdapat selisih kas sebesar Rp ${CurrencyInputFormatter.format((totalActual - totalSystem).abs())}. Masukkan PIN Supervisor untuk menyetujui.'
                          : 'Masukkan PIN Kasir Anda untuk mengonfirmasi penutupan kasir.',
                    );

                    if (pin == null) return; // User cancelled PIN dialog

                    if (!context.mounted) return;
                    final authProvider = context.read<AuthProvider>();
                    if (ctx.mounted) Navigator.pop(ctx);
                    
                    if (!context.mounted) return;
                    
                    // Calculate only the CASH part for Odoo's balance parameter
                    final cashActual = actualTotals.entries
                        .where((e) => e.key.toLowerCase().contains('cash') || e.key.toLowerCase().contains('tunai'))
                        .fold(0.0, (sum, e) => sum + e.value);

                    var result = await authProvider.closeSession(
                      balance: cashActual, 
                      supervisorPin: pin,
                      expenses: provider.expenses,
                    );

                    // If variance detected and supervisor PIN is required
                    if (result['error_code'] == 'supervisor_required' && context.mounted) {
                      final sPin = await AdminPinDialog.show(
                        context,
                        title: 'Persetujuan Supervisor',
                        message: result['message'] ?? 'Terdapat selisih kas. Masukkan PIN Supervisor untuk menyetujui.',
                      );
                      
                      if (sPin != null) {
                        result = await authProvider.closeSession(
                          balance: cashActual, 
                          supervisorPin: sPin,
                          expenses: provider.expenses,
                        );
                      }
                    }

                    if (context.mounted) {
                      if (result['status'] == 'closed') {
                        provider.clearExpenses();
                        _unsavedItems = [_ExpenseItem()];
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            result['message'] ?? (result['status'] == 'closed' ? 'Sesi berhasil ditutup' : 'Gagal menutup sesi'),
                          ),
                          backgroundColor: result['status'] == 'closed'
                              ? Colors.green
                              : Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: const Text(
                  'TUTUP SESI & CETAK',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  ),
);
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _primaryAmber.withValues(alpha: 0.7)),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: _darkCharcoal,
          ),
        ),
      ],
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _DashboardCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _darkCharcoal,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 24),
            child,
          ],
        ),
      ),
    );
  }
}

class _ExpenseItem {
  final TextEditingController amountController;
  final TextEditingController noteController;
  final bool isSaved;
  final int? originalIndex;

  _ExpenseItem({
    String initialNote = '',
    String initialAmount = '',
    this.isSaved = false,
    this.originalIndex,
  }) : amountController = TextEditingController(text: initialAmount),
       noteController = TextEditingController(text: initialNote);
}
