import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/navigation_provider.dart';
import 'dashboard_screen.dart';
import 'order_screen.dart';
import 'history_screen.dart';
import 'finance_screen.dart';
import 'inventory_screen.dart';
import 'settings_sync_screen.dart';
import '../providers/dashboard_provider.dart';
import '../utils/currency_formatter.dart';
import '../services/database_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _openingCashController = TextEditingController();
  bool _isOpeningCashSet = false;

  static final List<Widget> _widgetOptions = <Widget>[
    const DashboardScreen(), // 0: Dashboard
    const OrderScreen(), // 1: Order (POS)
    const HistoryScreen(), // 2: History
    const FinanceScreen(), // 3: Finance
    const InventoryScreen(), // 4: Stok
    const SettingsSyncScreen(), // 5: Pengaturan & Sinkronisasi
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AuthProvider>(context, listen: false).checkSessionStatus();
    });
  }

  void _onItemTapped(int index) {
    context.read<NavigationProvider>().setHomeIndex(index);
    // Refresh session status when switching tabs to ensure UI is in sync with Odoo
    if (index != 5) {
      // Don't block settings (now index 5)
      context.read<AuthProvider>().checkSessionStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final nav = Provider.of<NavigationProvider>(context);
    final isSessionOpen = auth.isSessionOpen;
    final selectedIndex = nav.homeIndex;
    const deepCharcoal = Color(0xFF1B1B2F);

    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              // ── Seamless Minimalist Sidebar ──────────────────────────────────────────
              Container(
                width: 140,
                decoration: BoxDecoration(
                  color: deepCharcoal,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 15,
                      offset: const Offset(2, 0),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 40),
                    // Logo Section
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Image.network(
                            'https://purecf.odoo.com/web/image/res.company/1/logo',
                            height: 48,
                            width: 48,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.store,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSessionOpen ? Colors.green : Colors.red,
                              border: Border.all(color: deepCharcoal, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pure Cafe',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 48),

                    // Menu Items (Distributed & Seamless)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _SidebarItem(
                              icon: Icons.dashboard_outlined,
                              activeIcon: Icons.dashboard,
                              label: 'Dashboard',
                              isSelected: selectedIndex == 0,
                              onTap: () => _onItemTapped(0),
                            ),
                            _SidebarItem(
                              icon: Icons.coffee_outlined,
                              activeIcon: Icons.coffee,
                              label: 'Order',
                              isSelected: selectedIndex == 1,
                              onTap: () => _onItemTapped(1),
                            ),
                            _SidebarItem(
                              icon: Icons.receipt_long_outlined,
                              activeIcon: Icons.receipt_long,
                              label: 'Riwayat',
                              isSelected: selectedIndex == 2,
                              onTap: () => _onItemTapped(2),
                            ),
                            /*
                            _SidebarItem(
                              icon: Icons.account_balance_wallet_outlined,
                              activeIcon: Icons.account_balance_wallet,
                              label: 'Finance',
                              isSelected: selectedIndex == 3,
                              onTap: () => _onItemTapped(3),
                            ),
                            _SidebarItem(
                              icon: Icons.inventory_2_outlined,
                              activeIcon: Icons.inventory_2,
                              label: 'Stok',
                              isSelected: selectedIndex == 4,
                              onTap: () => _onItemTapped(4),
                            ),
                            */
                            _SidebarItem(
                              icon: Icons.settings,
                              activeIcon: Icons.settings,
                              label: 'Settings',
                              isSelected: selectedIndex == 5,
                              onTap: () => _onItemTapped(5),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Version
                    const Padding(
                      padding: EdgeInsets.only(bottom: 24),
                      child: Text(
                        'v1.0.4',
                        style: TextStyle(color: Colors.white24, fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Main Content Area ───────────────────────────────────────────
              Expanded(
                child: Stack(
                  children: [
                    IndexedStack(
                      index: selectedIndex,
                      children: _widgetOptions,
                    ),

                    // Global Session Check Loading - Only show on initial check
                    if (auth.isCheckingSession && !auth.isInitialCheckDone)
                      _buildLoadingOverlay(),

                    // Global Session Guard Overlay
                    if (!auth.isCheckingSession &&
                        !isSessionOpen &&
                        selectedIndex != 5)
                      _buildSessionGuard(context, auth),
                  ],
                ),
              ),
            ],
          ),
          // Session Expiry Overlay
          if (auth.needsRelogin) const _SessionRenewalOverlay(),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    const primaryAmber = Color(0xFFD4A373);
    return Positioned.fill(
      child: Container(
        color: Colors.white.withValues(alpha: 0.8),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: primaryAmber),
              SizedBox(height: 16),
              Text(
                'Memeriksa status sesi...',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSessionGuard(BuildContext context, AuthProvider auth) {
    const primaryAmber = Color(0xFFD4A373);
    // Auto-populate controller with last closing cash if not set
    if (!_isOpeningCashSet && auth.lastClosingCash > 0) {
      _openingCashController.text = CurrencyInputFormatter.format(
        auth.lastClosingCash,
      );
      _isOpeningCashSet = true;
    }

    return Positioned.fill(
      child: ClipRect(
        child: BackdropFilter(
          filter: ColorFilter.mode(
            Colors.black.withValues(alpha: 0.05),
            BlendMode.darken,
          ),
          child: Container(
            color: Colors.white.withValues(alpha: 0.2),
            child: Center(
              child: Container(
                width: 420,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_person_rounded,
                      size: 80,
                      color: primaryAmber,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Kasir Belum Dibuka',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Silakan buka sesi kasir untuk\nmulai menggunakan aplikasi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    if (auth.lastErrorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxHeight: 150),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade100),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.red,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Log Error:',
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.refresh,
                                      color: Colors.red,
                                      size: 16,
                                    ),
                                    onPressed: () => auth.checkSessionStatus(),
                                    tooltip: 'Coba Lagi',
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                auth.lastErrorMessage!,
                                style: TextStyle(
                                  color: Colors.red.shade800,
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                ),
                                textAlign: TextAlign.left,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    // -- New Input Field --
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Saldo Awal Kasir (Modal)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _openingCashController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      inputFormatters: [CurrencyInputFormatter()],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        prefixText: 'Rp ',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryAmber,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.play_circle_fill),
                        label: const Text(
                          'MULAI SESI KASIR',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        onPressed: () async {
                          await auth.checkSessionStatus();
                          if (!auth.isSessionOpen) {
                            final cash = CurrencyInputFormatter.parse(
                              _openingCashController.text,
                            );
                            final success = await auth.openSession(
                              cashStart: cash,
                            );
                            if (success) {
                              _isOpeningCashSet = false; // Reset for next time
                              if (context.mounted) {
                                context
                                    .read<DashboardProvider>()
                                    .clearExpenses();
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Kasir berhasil dibuka!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } else {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Gagal membuka kasir. Hubungi Admin atau cek koneksi.',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const primaryAmber = Color(0xFFD4A373);

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          // No background or border for a seamless look
          color: Colors.transparent,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryAmber.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? primaryAmber : Colors.white60,
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white38,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(top: 6),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: primaryAmber,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SessionRenewalOverlay extends StatefulWidget {
  const _SessionRenewalOverlay();

  @override
  State<_SessionRenewalOverlay> createState() => _SessionRenewalOverlayState();
}

class _SessionRenewalOverlayState extends State<_SessionRenewalOverlay> {
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final profile = auth.userProfile;
    const primaryAmber = Color(0xFFD4A373);

    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_clock_rounded,
                size: 48,
                color: primaryAmber,
              ),
              const SizedBox(height: 16),
              const Text(
                'Sesi Login Berakhir',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Silakan masukkan password untuk melanjutkan sesi ${profile?['name'] ?? ''}',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleRelogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B1B2F),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'MASUK KEMBALI',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              TextButton(
                onPressed: () => auth.logout(),
                child: const Text(
                  'Keluar & Ganti Akun',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleRelogin() async {
    final auth = context.read<AuthProvider>();
    final profile = auth.userProfile;
    if (profile == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final success = await auth.login(
      context.read<DatabaseService>().baseUrl ?? '',
      profile['db'] ?? '',
      profile['login'] ?? '',
      _passwordController.text,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (!success) {
          _errorMessage = 'Password salah. Silakan coba lagi.';
        }
      });
    }
  }
}
