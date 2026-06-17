import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../widgets/admin_pin_dialog.dart';
import '../utils/currency_formatter.dart';
import 'package:intl/intl.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  int? _selectedYear;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().fetchClosings();
      context.read<FinanceProvider>().fetchRealtimeMonthlyReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    const primaryAmber = Color(0xFFD4A373);
    const deepCharcoal = Color(0xFF1B1B2F);
    const softCream = Color(0xFFFAF9F6);

    final provider = context.watch<FinanceProvider>();
    
    // Get unique years from closings for dropdown
    final years = provider.closings.map((c) => c['year'] as int).toSet().toList();
    years.sort((a, b) => b.compareTo(a));

    final filteredClosings = _selectedYear == null 
      ? provider.closings 
      : provider.closings.where((c) => c['year'] == _selectedYear).toList();

    return Scaffold(
      backgroundColor: softCream,
      appBar: AppBar(
        title: const Text('Laporan Keuangan & Tutup Buku',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: deepCharcoal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              provider.fetchClosings();
              provider.fetchRealtimeMonthlyReport();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryHeader(context, provider),
          _buildFilterBar(years),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildClosingsList(context, filteredClosings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCloseMonthDialog(context),
        backgroundColor: deepCharcoal,
        icon: const Icon(Icons.account_balance_wallet, color: primaryAmber),
        label: const Text('Lakukan Tutup Buku', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildFilterBar(List<int> years) {
    if (years.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Row(
        children: [
          const Icon(Icons.filter_list, size: 20, color: Colors.blueGrey),
          const SizedBox(width: 12),
          const Text('Filter Tahun:', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.blueGrey)),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: DropdownButton<int?>(
              value: _selectedYear,
              hint: const Text('Semua Tahun', style: TextStyle(fontSize: 14)),
              underline: const SizedBox(),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Semua Tahun')),
                ...years.map((y) => DropdownMenuItem(value: y, child: Text(y.toString()))),
              ],
              onChanged: (val) => setState(() => _selectedYear = val),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(BuildContext context, FinanceProvider provider) {
    const primaryAmber = Color(0xFFD4A373);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF1B1B2F),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ringkasan Keuangan',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              InkWell(
                onTap: () => _showEditClosingDayDialog(context, provider),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.settings, size: 14, color: primaryAmber),
                      const SizedBox(width: 6),
                      Text(
                        'Hari Tutup: Tgl ${provider.closingDay}',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Status Periode:',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryAmber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: primaryAmber),
                ),
                child: const Text(
                  'Sedang Berjalan',
                  style: TextStyle(color: primaryAmber, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // MVP Real-Time Report Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Laporan Real-Time (Bulan Ini)',
                  style: TextStyle(color: primaryAmber, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (provider.isLoadingRealtime)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator(color: primaryAmber)),
                  )
                else if (provider.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    child: Center(
                      child: Text(
                        'Error: ${provider.error}',
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildRealTimeStat('Omzet Berjalan', provider.realtimeOmzet, Colors.blueAccent),
                      _buildRealTimeStat('HPP Berjalan', provider.realtimeHpp, Colors.orangeAccent),
                      _buildRealTimeStat('Laba Bersih Berjalan', provider.realtimeLabaBersih, Colors.greenAccent, isBold: true),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealTimeStat(String label, double value, Color color, {bool isBold = false}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          'Rp ${CurrencyInputFormatter.format(value)}',
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  void _showEditClosingDayDialog(BuildContext context, FinanceProvider provider) {
    int tempDay = provider.closingDay;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Atur Hari Tutup Buku Otomatis'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Pilih tanggal setiap bulannya untuk menjadi batas akhir periode keuangan.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 20),
              DropdownButtonFormField<int>(
                initialValue: tempDay,
                decoration: const InputDecoration(labelText: 'Tanggal (1-31)', border: OutlineInputBorder()),
                items: List.generate(31, (i) => i + 1).map((d) {
                  return DropdownMenuItem(value: d, child: Text('Tanggal $d'));
                }).toList(),
                onChanged: (v) => setState(() => tempDay = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final ok = await provider.updateClosingDay(tempDay);
                if (ok && context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Hari tutup buku diperbarui'), backgroundColor: Colors.green),
                  );
                }
              },
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClosingsList(BuildContext context, List<Map<String, dynamic>> closings) {
    if (closings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_edu, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('Belum ada riwayat tutup buku untuk periode ini', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: closings.length,
      itemBuilder: (context, index) {
        final closing = closings[index];
        final monthName = DateFormat('MMMM').format(DateTime(2024, closing['month']));
        
        return InkWell(
          onTap: () => _showDetailedReport(context, closing),
          borderRadius: BorderRadius.circular(16),
          child: Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$monthName ${closing['year']}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          Text('Periode: ${closing['date_from']} s/d ${closing['date_to']}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        ],
                      ),
                      const Icon(Icons.check_circle, color: Colors.green),
                    ],
                  ),
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMiniStat('Omzet', closing['total_sales'], Colors.blue),
                      _buildMiniStat('Modal/HPP', closing['total_cogs'], Colors.orange),
                      _buildMiniStat('Laba Bersih', closing['total_profit'], Colors.green, isBold: true),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Ketuk untuk melihat detail laporan resmi', style: TextStyle(color: Colors.grey, fontSize: 10, fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showDetailedReport(BuildContext context, Map<String, dynamic> closing) {
    final monthName = DateFormat('MMMM').format(DateTime(2024, closing['month']));
    final sales = (closing['total_sales'] ?? 0).toDouble();
    final cost = (closing['total_cogs'] ?? 0).toDouble();
    final profit = (closing['total_profit'] ?? 0).toDouble();
    final expenses = (closing['total_expense'] ?? (sales - cost - profit)).toDouble();
    final grossProfit = sales - cost;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('LAPORAN LABA RUGI', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  const Text('(PROFIT & LOSS STATEMENT)', style: TextStyle(fontSize: 12, color: Colors.grey, letterSpacing: 1.5)),
                  const SizedBox(height: 16),
                  Text('Periode: ${closing['date_from']} s/d ${closing['date_to']}', style: TextStyle(color: Colors.grey.shade700)),
                  Text('Bulan: $monthName ${closing['year']}', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _buildReportSectionTitle('PENDAPATAN (REVENUE)'),
                  _buildReportRow('Penjualan Kotor (Sales)', sales),
                  _buildReportRow('Diskon & Retur', 0),
                  const Divider(),
                  _buildReportRow('Total Pendapatan Bersih', sales, isBold: true),
                  
                  const SizedBox(height: 24),
                  _buildReportSectionTitle('HARGA POKOK PENJUALAN (COGS)'),
                  _buildReportRow('Biaya Bahan Baku (BoM)', cost),
                  const Divider(),
                  _buildReportRow('Total HPP', cost, isBold: true),
                  
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.blue.shade50,
                    child: _buildReportRow('LABA KOTOR (GROSS PROFIT)', grossProfit, isBold: true, color: Colors.blue.shade800),
                  ),
                  
                  const SizedBox(height: 24),
                  _buildReportSectionTitle('BEBAN OPERASIONAL (OPEX)'),
                  _buildReportRow('Pengeluaran Lainnya (Expenses)', expenses),
                  const Divider(),
                  _buildReportRow('Total Beban Operasional', expenses, isBold: true),
                  
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      border: Border.all(color: Colors.green.shade200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _buildReportRow('LABA BERSIH (NET PROFIT)', profit, isBold: true, color: Colors.green.shade700, size: 18),
                  ),
                  
                  const SizedBox(height: 40),
                  const Center(
                    child: Text(
                      '* Laporan ini digenerate secara otomatis oleh sistem terintegrasi Odoo 17\nberdasarkan data transaksi real-time dan Bill of Materials (BoM).',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 13, letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildReportRow(String label, double amount, {bool isBold = false, Color? color, double size = 14}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color ?? Colors.black87, fontSize: size)),
          Text('Rp ${CurrencyInputFormatter.format(amount)}', style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color ?? Colors.black87, fontSize: size)),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, dynamic value, Color color, {bool isBold = false}) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          'Rp ${CurrencyInputFormatter.format(value)}',
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  void _showCloseMonthDialog(BuildContext context) {
    final now = DateTime.now();
    int selectedMonth = now.month;
    int selectedYear = now.year;
    DateTime dateFrom = DateTime(now.year, now.month, 1);
    DateTime dateTo = DateTime(now.year, now.month + 1, 0);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Konfigurasi Tutup Buku'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Pilih periode dan rentang tanggal untuk melakukan snapshot laporan keuangan.',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: selectedMonth,
                        decoration: const InputDecoration(labelText: 'Bulan', border: OutlineInputBorder()),
                        items: List.generate(12, (i) => i + 1).map((m) {
                          return DropdownMenuItem(value: m, child: Text(DateFormat('MMMM').format(DateTime(2024, m))));
                        }).toList(),
                        onChanged: (v) => setState(() => selectedMonth = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: selectedYear,
                        decoration: const InputDecoration(labelText: 'Tahun', border: OutlineInputBorder()),
                        items: [now.year - 1, now.year, now.year + 1].map((y) {
                          return DropdownMenuItem(value: y, child: Text(y.toString()));
                        }).toList(),
                        onChanged: (v) => setState(() => selectedYear = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Tanggal Mulai', style: TextStyle(fontSize: 14)),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(dateFrom)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: dateFrom,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => dateFrom = picked);
                  },
                ),
                ListTile(
                  title: const Text('Tanggal Selesai', style: TextStyle(fontSize: 14)),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(dateTo)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: dateTo,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => dateTo = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final pin = await AdminPinDialog.show(context, 
                  title: 'Otorisasi Tutup Buku',
                  message: 'Tindakan ini akan mengunci laporan untuk periode tersebut.');
                
                if (pin != null && context.mounted) {
                  final success = await context.read<FinanceProvider>().performMonthlyClose(
                    year: selectedYear,
                    month: selectedMonth,
                    dateFrom: DateFormat('yyyy-MM-dd').format(dateFrom),
                    dateTo: DateFormat('yyyy-MM-dd').format(dateTo),
                    adminPin: pin,
                  );
                  if (success && context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tutup Buku Berhasil Disimpan'), backgroundColor: Colors.green),
                    );
                  }
                }
              },
              child: const Text('Proses Sekarang'),
            ),
          ],
        ),
      ),
    );
  }
}
