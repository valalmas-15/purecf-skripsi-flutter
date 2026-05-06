import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/inventory_provider.dart';
import 'login_screen.dart';

class SettingsSyncScreen extends StatefulWidget {
  const SettingsSyncScreen({super.key});

  @override
  State<SettingsSyncScreen> createState() => _SettingsSyncScreenState();
}

const primaryAmber = Color(0xFFD4A373);
const deepCharcoal = Color(0xFF1C1C1C);

class _SettingsSyncScreenState extends State<SettingsSyncScreen> {
  String _activeLogFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SettingsProvider>().loadAuditLogs();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _scanAndPickPrinter(BuildContext context, SettingsProvider settings) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(children: [CircularProgressIndicator(), SizedBox(width: 16), Text('Mencari printer...')]),
      ),
    );

    List<Printer> printers = [];
    try { printers = await Printing.listPrinters(); } catch (_) {}
    if (!context.mounted) return;
    Navigator.of(context).pop();

    if (printers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak ada printer ditemukan.'), backgroundColor: Colors.orange));
      return;
    }

    final selected = await showDialog<Printer>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pilih Printer'),
        content: SizedBox(width: double.maxFinite, child: ListView.builder(
          shrinkWrap: true,
          itemCount: printers.length,
          itemBuilder: (_, i) => ListTile(
            leading: const Icon(Icons.print_outlined),
            title: Text(printers[i].name),
            onTap: () => Navigator.of(ctx).pop(printers[i]),
          ),
        )),
      ),
    );

    if (selected != null && context.mounted) {
      await context.read<SettingsProvider>().savePrinter(name: selected.name, url: selected.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Settings & Sync', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              Text('Konfigurasi sistem & log audit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.white70)),
            ],
          ),
          backgroundColor: deepCharcoal,
          foregroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: 110,
          bottom: const TabBar(
            labelColor: primaryAmber,
            unselectedLabelColor: Colors.white54,
            indicatorColor: primaryAmber,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Pengaturan'),
              Tab(text: 'Log Audit'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // -- Tab 1: General Settings --
            Consumer<SettingsProvider>(
              builder: (context, settings, _) {
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildSection(
                      icon: Icons.print_outlined,
                      iconColor: Colors.blue,
                      title: 'Konfigurasi Printer',
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Printer Kasir (Thermal)', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(settings.printerName ?? 'Belum Terhubung', style: TextStyle(color: settings.printerName == null ? Colors.red : Colors.green)),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: primaryAmber, foregroundColor: Colors.white, elevation: 0),
                              onPressed: () => _scanAndPickPrinter(context, settings),
                              child: const Text('CARI PRINTER'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildSection(
                      icon: Icons.history_rounded,
                      iconColor: primaryAmber,
                      title: 'Log Audit Terbaru (5 Terakhir)',
                      child: Column(
                        children: [
                          if (settings.auditLogs.isEmpty)
                            const Padding(padding: EdgeInsets.all(16), child: Text('Belum ada log audit'))
                          else ...[
                            ...settings.auditLogs.take(5).map((log) => _AuditLogTile(log: log)),
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: () => DefaultTabController.of(context).animateTo(1),
                              icon: const Icon(Icons.visibility_outlined, size: 18),
                              label: const Text('Lihat Semua Log Audit', style: TextStyle(fontWeight: FontWeight.bold)),
                              style: TextButton.styleFrom(foregroundColor: primaryAmber),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('Keluar dari Akun', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.2)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => _logout(context),
                      ),
                    ),
                  ],
                );
              },
            ),
            // -- Tab 2: Full Audit Logs --
            Consumer<SettingsProvider>(
              builder: (context, settings, _) {
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.white,
                      child: Row(
                        children: [
                          const Icon(Icons.filter_list, size: 20, color: Colors.grey),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: ['Semua', 'Stock In', 'Opname', 'Hapus Item', 'Undo'].map((filter) {
                                  final isActive = _activeLogFilter == filter;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(filter, style: TextStyle(color: isActive ? Colors.white : Colors.black87, fontSize: 12)),
                                      selected: isActive,
                                      selectedColor: primaryAmber,
                                      backgroundColor: Colors.grey.shade100,
                                      onSelected: (selected) {
                                        if (selected) setState(() => _activeLogFilter = filter);
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: settings.auditLogs.isEmpty
                          ? const Center(child: Text('Belum ada log audit'))
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: settings.auditLogs.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final log = settings.auditLogs[index];
                                final action = (log['action'] ?? '').toString().toLowerCase();
                                if (_activeLogFilter != 'Semua' && !action.contains(_activeLogFilter.toLowerCase())) {
                                  return const SizedBox.shrink();
                                }
                                return _AuditLogTile(log: log);
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _logout(BuildContext context) {
    context.read<InventoryProvider>().clearSessionLogs();
    context.read<AuthProvider>().logout();
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
  }


  Widget _buildSection(
      {required IconData icon,
      required Color iconColor,
      required String title,
      required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: deepCharcoal),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _AuditLogTile extends StatelessWidget {
  final Map<String, dynamic> log;
  const _AuditLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(log['action'] ?? 'Correction'),
      subtitle: Text('${log['description']} - ${log['timestamp']}'),
      trailing: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.shade50,
          foregroundColor: Colors.red,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: () => _confirmUndo(context),
        child: const Text('UNDO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }

  void _confirmUndo(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Tindakan?'),
        content: const Text('Data akan dikembalikan ke kondisi sebelum koreksi dilakukan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              await context.read<SettingsProvider>().undoAction(log['id']);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
  }
}
