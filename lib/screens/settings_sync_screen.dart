import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';

class SettingsSyncScreen extends StatefulWidget {
  const SettingsSyncScreen({super.key});

  @override
  State<SettingsSyncScreen> createState() => _SettingsSyncScreenState();
}

class _SettingsSyncScreenState extends State<SettingsSyncScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _urlController;
  late TextEditingController _dbController;
  late TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _urlController = TextEditingController(text: settings.serverUrl);
    _dbController = TextEditingController(text: settings.dbName);
    _portController = TextEditingController(text: settings.port);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SettingsProvider>().loadErrorLogs();
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _dbController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _scanAndPickPrinter(
    BuildContext context,
    SettingsProvider settings,
  ) async {
    // Tampilkan loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Mencari printer...'),
          ],
        ),
      ),
    );

    List<Printer> printers = [];
    try {
      printers = await Printing.listPrinters();
    } catch (_) {
      printers = [];
    }

    if (!context.mounted) return;
    Navigator.of(context).pop(); // tutup loading

    if (printers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada printer ditemukan di perangkat ini.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Dialog pilih printer
    final selected = await showDialog<Printer>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pilih Printer'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: printers.length,
            itemBuilder: (_, i) {
              final p = printers[i];
              return ListTile(
                leading: const Icon(Icons.print_outlined),
                title: Text(p.name),
                subtitle: p.model?.isNotEmpty == true ? Text(p.model!) : null,
                trailing: p.isAvailable
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : const Icon(Icons.cancel, color: Colors.grey),
                onTap: () => Navigator.of(ctx).pop(p),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
        ],
      ),
    );

    if (selected != null && context.mounted) {
      await context.read<SettingsProvider>().savePrinter(
        name: selected.name,
        url: selected.url,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Printer "${selected.name}" disimpan.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          'Pengaturan & Sinkronisasi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1B1B2F),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          // Show snackbar for status messages
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (settings.statusMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(settings.statusMessage!),
                  backgroundColor: settings.statusIsError
                      ? Colors.red
                      : Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              settings.clearStatusMessage();
            }
          });

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Konfigurasi Server ──────────────────────────────────────
              _buildSection(
                icon: Icons.dns_outlined,
                iconColor: Colors.indigo,
                title: 'Konfigurasi Server Odoo',
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _urlController,
                        decoration: _fieldDecoration(
                          'URL Server',
                          'Contoh: http://192.168.1.10',
                          Icons.link_outlined,
                        ),
                        validator: (v) => v == null || v.isEmpty
                            ? 'URL server tidak boleh kosong'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _dbController,
                        decoration: _fieldDecoration(
                          'Nama Database',
                          'Contoh: pure_cf_prod',
                          Icons.storage_outlined,
                        ),
                        validator: (v) => v == null || v.isEmpty
                            ? 'Nama database tidak boleh kosong'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _portController,
                        keyboardType: TextInputType.number,
                        decoration: _fieldDecoration(
                          'Port',
                          'Default: 8069',
                          Icons.settings_ethernet_outlined,
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Port tidak boleh kosong';
                          }
                          if (int.tryParse(v) == null) {
                            return 'Port harus berupa angka';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: settings.isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Simpan Konfigurasi'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1B1B2F),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: settings.isSaving
                              ? null
                              : () async {
                                  if (!_formKey.currentState!.validate()) {
                                    return;
                                  }
                                  await context
                                      .read<SettingsProvider>()
                                      .saveSettings(
                                        url: _urlController.text.trim(),
                                        db: _dbController.text.trim(),
                                        port: _portController.text.trim(),
                                      );
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Printer Struk ─────────────────────────────────────────────
              _buildSection(
                icon: Icons.print_outlined,
                iconColor: Colors.deepOrange,
                title: 'Printer Struk',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status printer saat ini
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: settings.printerName != null
                            ? Colors.green.shade50
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: settings.printerName != null
                              ? Colors.green.shade300
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            settings.printerName != null
                                ? Icons.check_circle_outline
                                : Icons.print_disabled_outlined,
                            color: settings.printerName != null
                                ? Colors.green.shade700
                                : Colors.grey,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              settings.printerName ??
                                  'Belum ada printer yang dipilih',
                              style: TextStyle(
                                fontSize: 13,
                                color: settings.printerName != null
                                    ? Colors.green.shade800
                                    : Colors.grey.shade600,
                                fontWeight: settings.printerName != null
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (settings.printerName != null)
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 20,
                              ),
                              tooltip: 'Hapus printer',
                              onPressed: () => context
                                  .read<SettingsProvider>()
                                  .clearPrinter(),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.search),
                        label: const Text('Scan & Pilih Printer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1B1B2F),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _scanAndPickPrinter(context, settings),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      settings.printerName != null
                          ? 'Struk akan langsung dicetak ke printer ini.'
                          : 'Pilih printer agar struk otomatis cetak tanpa dialog.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Sync Data Master ─────────────────────────────────────────
              _buildSection(
                icon: Icons.sync_outlined,
                iconColor: const Color(0xFF00B09B),
                title: 'Sinkronisasi Data Master',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tarik data produk & harga terbaru dari Odoo ke aplikasi.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (settings.lastSyncTime != null)
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 14,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Last sync: ${settings.lastSyncTime}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: settings.isSyncing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.cloud_download_outlined),
                        label: Text(
                          settings.isSyncing
                              ? 'Menyinkronkan...'
                              : 'Sync Data Master',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00B09B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: settings.isSyncing
                            ? null
                            : () => context.read<SettingsProvider>().syncNow(),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Log Error ─────────────────────────────────────────────────
              _buildSection(
                icon: Icons.bug_report_outlined,
                iconColor: Colors.red,
                title: 'Log Error JSON-RPC',
                child: settings.isLoadingLogs
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    : settings.errorLogs.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Text('✅ Tidak ada error tercatat'),
                        ),
                      )
                    : Column(
                        children: settings.errorLogs
                            .map((log) => _ErrorLogTile(log: log))
                            .toList(),
                      ),
              ),

              const SizedBox(height: 16),

              // ── Logout ────────────────────────────────────────────────────
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.logout,
                      color: Colors.red.shade600,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Logout',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text('Keluar dari sesi kasir'),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Konfirmasi Logout'),
                        content: const Text(
                          'Apakah Anda yakin ingin keluar dari aplikasi kasir?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Batal'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              context.read<AuthProvider>().logout();
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                                (route) => false,
                              );
                            },
                            child: const Text('Logout'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, String hint, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required Widget child,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            child,
          ],
        ),
      ),
    );
  }
}

class _ErrorLogTile extends StatelessWidget {
  final Map<String, dynamic> log;
  const _ErrorLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final resolved = log['resolved'] as bool? ?? false;
    final type = log['type'] as String? ?? 'unknown';

    IconData typeIcon;
    Color typeColor;
    switch (type) {
      case 'auth_error':
        typeIcon = Icons.lock_outline;
        typeColor = Colors.orange;
        break;
      case 'network_error':
        typeIcon = Icons.wifi_off_outlined;
        typeColor = Colors.red;
        break;
      case 'sync_error':
        typeIcon = Icons.sync_problem;
        typeColor = Colors.deepOrange;
        break;
      default:
        typeIcon = Icons.warning_amber_outlined;
        typeColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: resolved ? Colors.grey.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: resolved ? Colors.grey.shade200 : Colors.red.shade200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(typeIcon, color: resolved ? Colors.grey : typeColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log['message'] as String? ?? '',
                  style: TextStyle(
                    fontSize: 13,
                    color: resolved
                        ? Colors.grey.shade600
                        : Colors.red.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 11,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      log['timestamp'] as String? ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: resolved
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        resolved ? 'Resolved' : 'Active',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: resolved
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
