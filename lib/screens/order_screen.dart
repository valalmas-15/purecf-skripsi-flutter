import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/receipt_widget.dart';
import '../providers/history_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/inventory_provider.dart';
import '../utils/app_config.dart';
import '../utils/currency_formatter.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  // late TabController _tabController; // Removed
  bool _isLoading = false; // Initialized to false
  String? _selectedPayment;
  final TextEditingController _nominalController = TextEditingController();
  
  // Takeaway Features
  String _orderType = 'Dine In';
  int _plastic1Cup = 0;
  int _plastic2Cup = 0;
  int _plasticFood = 0;

  @override
  void initState() {
    super.initState();
    // _tabController = TabController(length: 2, vsync: this); // Removed
    _fetchProducts();
  }

  @override
  void dispose() {
    _nominalController.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts() async {
    final cart = Provider.of<CartProvider>(context, listen: false);
    
    // Only show full loading if we have no products yet
    if (cart.products.isEmpty) {
      setState(() => _isLoading = true);
    }

    try {
      await Future.wait([
        cart.syncProducts(),
        if (mounted) context.read<InventoryProvider>().fetchIngredients(),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    const primaryAmber = Color(0xFFD4A373);
    const deepCharcoal = Color(0xFF1B1B2F);
    const softCream = Color(0xFFFAF9F6);

    return Scaffold(
      backgroundColor: softCream,
      appBar: AppBar(
        title: const Text('Order Menu'),
        backgroundColor: deepCharcoal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _fetchProducts();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Row(
            children: [
              // Left Side: Menu (Flex 3)
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    if (cart.isLoadingProducts && cart.products.isNotEmpty)
                      const LinearProgressIndicator(minHeight: 2),
                    if (_isLoading && cart.products.isEmpty)
                      const Expanded(child: Center(child: CircularProgressIndicator()))
                    else ...[
                      _buildCategoryFilter(cart),
                      Expanded(
                            child: RefreshIndicator(
                              onRefresh: () {
                                setState(() => _isLoading = true);
                                return _fetchProducts();
                              },
                              child: Builder(
                                builder: (context) {
                                  final productList = cart.filteredProducts
                                      .where((p) => p['name']
                                          .toString()
                                          .toLowerCase()
                                          .contains(_searchQuery))
                                      .toList();

                                  if (productList.isEmpty) {
                                    return Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.search_off, size: 64, color: Colors.grey.shade300),
                                          const SizedBox(height: 16),
                                          Text(
                                            _searchQuery.isEmpty 
                                                ? 'Belum ada produk di Odoo.\nPastikan produk ditandai "Is Purecf Product".' 
                                                : 'Produk tidak ditemukan.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(color: Colors.grey.shade500),
                                          ),
                                        ],
                                      ),
                                    );
                                  }

                                  return GridView.builder(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.all(8),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      childAspectRatio: 0.8,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                    itemCount: productList.length,
                                    itemBuilder: (context, index) {
                                      final product = productList[index];
                                      final qty = (product['qty_available'] ?? 0).toDouble().floor();
                                      final isOutOfStock = qty <= 0;

                                      return GestureDetector(
                                        onTap: isOutOfStock ? null : () {
                                          _showProductDetails(context, cart, product);
                                        },
                                        child: Card(
                                          elevation: isOutOfStock ? 0 : 2,
                                          color: isOutOfStock ? Colors.grey.shade50 : Colors.white,
                                          clipBehavior: Clip.antiAlias,
                                          child: Stack(
                                            children: [
                                              // Main Content
                                              Positioned.fill(
                                                child: Opacity(
                                                  opacity: isOutOfStock ? 0.4 : 1.0,
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      Icon(
                                                        Icons.fastfood,
                                                        size: 40,
                                                        color: isOutOfStock ? Colors.grey.shade400 : primaryAmber,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                                        child: Text(
                                                          product['name'] ?? 'No Name',
                                                          textAlign: TextAlign.center,
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: TextStyle(
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 12,
                                                            color: isOutOfStock ? Colors.grey.shade600 : Colors.black,
                                                          ),
                                                        ),
                                                      ),
                                                      Text(
                                                        'Rp ${CurrencyInputFormatter.format(product['list_price'])}',
                                                        style: TextStyle(
                                                          color: isOutOfStock ? Colors.grey.shade500 : Colors.green,
                                                          fontWeight: FontWeight.w600,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                      if (product['qty_available'] != null)
                                                        Container(
                                                          margin: const EdgeInsets.only(top: 4),
                                                          padding: const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                          decoration: BoxDecoration(
                                                            color: isOutOfStock 
                                                                ? Colors.grey.shade200
                                                                : (qty > 5 ? primaryAmber.withValues(alpha: 0.15) : Colors.red.shade50),
                                                            borderRadius: BorderRadius.circular(4),
                                                          ),
                                                          child: Text(
                                                            'Stock: $qty',
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight: FontWeight.bold,
                                                              color: isOutOfStock 
                                                                  ? Colors.grey.shade500
                                                                  : (qty > 5 ? deepCharcoal : Colors.red),
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              // Out of Stock Overlay
                                              if (isOutOfStock)
                                                Positioned.fill(
                                                  child: Container(
                                                    color: Colors.black.withValues(alpha: 0.05),
                                                    child: Center(
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                        decoration: BoxDecoration(
                                                          color: Colors.black54,
                                                          borderRadius: BorderRadius.circular(4),
                                                        ),
                                                        child: const Text(
                                                          'HABIS',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 12,
                                                            letterSpacing: 1.2,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
              ),
              // Right Side: Cart (Flex 1)
              Expanded(
                flex: 1,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        color: Color(0xFF1B1B2F), // deepCharcoal
                        width: double.infinity,
                        child: const Text(
                          'Current Order',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        child: cart.cartItems.isEmpty
                            ? const Center(
                                child: Text(
                                  'Cart is empty',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.builder(
                                itemCount: cart.cartItems.length,
                                itemBuilder: (context, index) {
                                  final item = cart.cartItems[index];
                                  return ListTile(
                                    title: Text(
                                      item['product']['name'],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '@ Rp ${CurrencyInputFormatter.format(item['product']['list_price'])}',
                                          style: const TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),
                                        Text(
                                          'Total: Rp ${CurrencyInputFormatter.format((item['product']['list_price'] ?? 0) * (item['quantity'] ?? 0))}',
                                          style: const TextStyle(
                                            color: Color(0xFFD4A373), // primaryAmber
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (item['note'] != null &&
                                            item['note'].isNotEmpty)
                                          Text(
                                            'Note: ${item['note']}',
                                            style: const TextStyle(
                                              color: Color(0xFF1B1B2F), // deepCharcoal
                                              fontStyle: FontStyle.italic,
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                            color: Colors.red,
                                          ),
                                          onPressed: () => cart.removeFromCart(
                                            item['product'],
                                            note: item['note'],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 30,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${item['quantity']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            color: Colors.green,
                                          ),
                                          onPressed: () => cart.addToCart(
                                            item['product'],
                                            note: item['note'],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: const Offset(0, -2),
                            ),
                          ],
                        ),
                        child: StatefulBuilder(
                          builder: (context, setLocalState) {
                            // Kembalian calculation
                            final nominalValue = CurrencyInputFormatter.parse(
                              _nominalController.text,
                            );
                            final kembalian = nominalValue - cart.totalAmount;
                            final cashValid =
                                _selectedPayment != 'Cash' ||
                                (nominalValue >= cart.totalAmount &&
                                    _nominalController.text.isNotEmpty);
                            final canCheckout =
                                cart.cartItems.isNotEmpty &&
                                _selectedPayment != null &&
                                cashValid;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── Total ──────────────────────────────────────
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Total',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Rp ${CurrencyInputFormatter.format(cart.totalAmount)}',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFD4A373), // primaryAmber
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),

                                // ── Tipe Pesanan ────────────────────────────────
                                const Text(
                                  'Tipe Pesanan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    for (final type in ['Dine In', 'Takeaway'])
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(right: 4),
                                          child: _PaymentChip(
                                            label: type,
                                            icon: type == 'Dine In'
                                                ? Icons.restaurant
                                                : Icons.takeout_dining,
                                            selected: _orderType == type,
                                            onTap: () {
                                              setLocalState(() {
                                                setState(() {
                                                  _orderType = type;
                                                  if (type == 'Dine In') {
                                                    _plastic1Cup = 0;
                                                    _plastic2Cup = 0;
                                                    _plasticFood = 0;
                                                  }
                                                });
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                  ],
                                ),

                                if (_orderType == 'Takeaway') ...[
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Penggunaan Plastik',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _buildPlasticCounter(
                                    'Plastik Minuman 1 Cup',
                                    _plastic1Cup,
                                    (val) => setLocalState(() => setState(() => _plastic1Cup = val)),
                                    stock: _getPlasticStock(AppConfig.plastic1CupId),
                                  ),
                                  _buildPlasticCounter(
                                    'Plastik Minuman 2 Cup',
                                    _plastic2Cup,
                                    (val) => setLocalState(() => setState(() => _plastic2Cup = val)),
                                    stock: _getPlasticStock(AppConfig.plastic2CupId),
                                  ),
                                  _buildPlasticCounter(
                                    'Plastik Makanan',
                                    _plasticFood,
                                    (val) => setLocalState(() => setState(() => _plasticFood = val)),
                                    stock: _getPlasticStock(AppConfig.plasticFoodId),
                                  ),
                                ],
                                const Divider(height: 20),

                                // ── Metode Pembayaran ───────────────────────────
                                const Text(
                                  'Metode Pembayaran',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    for (final method in [
                                      'QRIS',
                                      'Cash',
                                      'Transfer',
                                    ])
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 4,
                                          ),
                                          child: _PaymentChip(
                                            label: method,
                                            icon: method == 'QRIS'
                                                ? Icons.qr_code
                                                : method == 'Cash'
                                                ? Icons.money
                                                : Icons.account_balance_rounded,
                                            selected:
                                                _selectedPayment == method,
                                            onTap: () {
                                              setLocalState(() {
                                                setState(() {
                                                  _selectedPayment = method;
                                                  if (method != 'Cash') {
                                                    _nominalController.clear();
                                                  }
                                                });
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                  ],
                                ),

                                // ── Cash: Nominal & Kembalian ───────────────────
                                if (_selectedPayment == 'Cash') ...[
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _nominalController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [CurrencyInputFormatter()],
                                    decoration: InputDecoration(
                                      labelText: 'Nominal Tunai',
                                      prefixText: 'Rp ',
                                      prefixIcon: const Icon(
                                        Icons.money,
                                        size: 20,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                    ),
                                    onChanged: (_) => setLocalState(() {}),
                                  ),
                                  if (_nominalController.text.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kembalian >= 0
                                            ? Colors.green.shade50
                                            : Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: kembalian >= 0
                                              ? Colors.green.shade300
                                              : Colors.red.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            kembalian >= 0
                                                ? 'Kembalian'
                                                : 'Kurang',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: kembalian >= 0
                                                  ? Colors.green.shade700
                                                  : Colors.red.shade700,
                                            ),
                                          ),
                                          Text(
                                            'Rp ${CurrencyInputFormatter.format(kembalian.abs())}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: kembalian >= 0
                                                  ? Colors.green.shade700
                                                  : Colors.red.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],

                                const SizedBox(height: 12),
                                // ── Tombol Checkout ─────────────────────────────
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    icon: const Icon(
                                      Icons.receipt_long_outlined,
                                    ),
                                    label: const Text('SELESAI & CETAK'),
                                    onPressed: canCheckout
                                        ? () => _processOrder(
                                            context,
                                            cart,
                                            _selectedPayment!,
                                            CurrencyInputFormatter.parse(
                                                  _nominalController.text,
                                                ) -
                                                cart.totalAmount,
                                            _orderType,
                                            _plastic1Cup,
                                            _plastic2Cup,
                                            _plasticFood,
                                          )
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1B1B2F),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      disabledBackgroundColor:
                                          Colors.grey.shade300,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _processOrder(
    BuildContext context,
    CartProvider cart,
    String paymentMethod,
    double kembalian,
    String orderType,
    int plastic1Cup,
    int plastic2Cup,
    int plasticFood,
  ) async {
    final nominal = paymentMethod == 'Cash'
        ? CurrencyInputFormatter.parse(_nominalController.text)
        : null;

    // Capture current cart state for printing before clearing
    final orderItems = List<Map<String, dynamic>>.from(
      cart.cartItems.map(
        (item) => {
          'name': item['product']['name'],
          'price': item['product']['list_price'],
          'qty': item['quantity'],
          'note': item['note'],
        },
      ),
    );
    final total = cart.totalAmount;
    final messenger = ScaffoldMessenger.of(context);

    // Submit Order — nominal & kembalian disimpan ke database
    final result = await cart.checkout(
      paymentMethod: paymentMethod,
      nominal: nominal,
      kembalian: paymentMethod == 'Cash' ? kembalian : null,
      orderType: orderType,
      plastic1Cup: plastic1Cup,
      plastic2Cup: plastic2Cup,
      plasticFood: plasticFood,
    );
    if (!context.mounted) return;

    if (result['status'] == 'synced' || 
        result['status'] == 'success' || 
        result['status'] == 'finished' || 
        result['status'] == 'offline') {
      
      final isOffline = result['status'] == 'offline';
      
      // Extract ID from results list if status is 'finished'
      String orderId = 'N/A';
      if (isOffline) {
        orderId = 'OFFLINE';
      } else if (result['id'] != null) {
        orderId = result['id'].toString();
      } else if (result['status'] == 'finished' && 
                 result['results'] != null && 
                 (result['results'] as List).isNotEmpty) {
        orderId = result['results'][0]['id']?.toString() ?? 'N/A';
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isOffline
                ? 'Order Disimpan (Offline). Sinkronkan nanti di Pengaturan.'
                : 'Order #$orderId Berhasil! ($paymentMethod)',
          ),
          backgroundColor: isOffline ? const Color(0xFF1B1B2F) : Colors.green,
        ),
      );
      // Reset payment state
      setState(() {
        _selectedPayment = null;
        _nominalController.clear();
        _orderType = 'Dine In';
        _plastic1Cup = 0;
        _plastic2Cup = 0;
        _plasticFood = 0;
      });
      // Print Receipt — direct ke printer tersimpan jika ada
      final printerUrl = context.read<SettingsProvider>().printerUrl;
      await ReceiptWidget.printReceipt(
        context,
        {
          'id': orderId,
          'items': orderItems,
          'total': total,
          'paymentMethod': paymentMethod,
          if (paymentMethod == 'Cash') 'nominal': nominal,
          if (paymentMethod == 'Cash') 'kembalian': kembalian,
          'orderType': orderType,
          'plastic1Cup': plastic1Cup,
          'plastic2Cup': plastic2Cup,
          'plasticFood': plasticFood,
        },
        printerUrl: printerUrl,
      );
      
      // Trigger global background sync for all relevant data
      if (!isOffline) {
        Future.microtask(() {
          if (context.mounted) {
            context.read<DashboardProvider>().fetchFinancialReport();
            context.read<InventoryProvider>().fetchIngredients();
            context.read<HistoryProvider>().fetchHistory();
          }
        });
      }
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal memproses order: ${result['message'] ?? 'Error tidak diketahui'}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  Widget _buildCategoryFilter(CartProvider cart) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              prefixIcon: const Icon(Icons.search, color: Color(0xFFD4A373)),
              suffixIcon: _searchQuery.isNotEmpty 
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) {
              setState(() => _searchQuery = value.toLowerCase());
            },
          ),
        ),
        if (cart.categories.isNotEmpty)
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: cart.categories.length + 1,
              itemBuilder: (context, index) {
                final isAll = index == 0;
                final category = isAll ? null : cart.categories[index - 1];
                final isSelected = isAll 
                    ? cart.selectedCategoryId == null 
                    : cart.selectedCategoryId == (category != null ? category['id'] : null);

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(isAll ? 'All' : (category != null ? category['name'] : '')),
                    selected: isSelected,
                    onSelected: (_) => cart.setCategory(isAll ? null : category!['id']),
                    backgroundColor: Colors.white,
                    selectedColor: const Color(0xFFD4A373).withValues(alpha: 0.2), // primaryAmber
                    checkmarkColor: const Color(0xFFD4A373),
                    labelStyle: TextStyle(
                      color: isSelected ? const Color(0xFF1B1B2F) : Colors.black87,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? const Color(0xFFD4A373) : Colors.grey.shade300,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  void _showProductDetails(
    BuildContext context,
    CartProvider cart,
    Map<String, dynamic> product,
  ) {
    int quantity = 1;
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(product['name']),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Price: Rp ${CurrencyInputFormatter.format(product['list_price'])}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (product['qty_available'] != null)
                    Text(
                      'Stock Available: ${(product['qty_available'] ?? 0).toDouble().floor()}',
                      style: TextStyle(
                        color: (product['qty_available'] ?? 0).toDouble().floor() <= 0 ? Colors.red : Colors.grey,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Quantity: '),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: (product['qty_available'] ?? 0).toDouble().floor() <= 0 ? null : () {
                          if (quantity > 1) {
                            setState(() => quantity--);
                          }
                        },
                      ),
                      Text(
                        '$quantity',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: (product['qty_available'] ?? 0).toDouble().floor() <= 0 ? null : () {
                          // Optional: cap quantity at stock
                          if (quantity < (product['qty_available'] ?? 999).toDouble().floor()) {
                             setState(() => quantity++);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: noteController,
                    enabled: (product['qty_available'] ?? 0).toDouble().floor() > 0,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Optional)',
                      border: OutlineInputBorder(),
                      hintText: 'e.g., Pedas, No Ice',
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: (product['qty_available'] ?? 0).toDouble().floor() <= 0 ? null : () {
                    cart.addToCart(
                      product,
                      quantity: quantity,
                      note: noteController.text.isEmpty
                          ? null
                          : noteController.text,
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${product['name']} added to cart'),
                        duration: const Duration(milliseconds: 500),
                      ),
                    );
                  },
                  child: Text((product['qty_available'] ?? 0).toDouble().floor() <= 0 ? 'Out of Stock' : 'Add to Cart'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPlasticCounter(String label, int value, Function(int) onChanged, {double? stock}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              if (stock != null)
                Text(
                  'Stok: ${stock.toInt()}',
                  style: TextStyle(
                    fontSize: 11,
                    color: stock <= 5 ? Colors.red : Colors.grey.shade600,
                    fontWeight: stock <= 5 ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
            ],
          ),
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: value > 0 ? () => onChanged(value - 1) : null,
              ),
              SizedBox(
                width: 30,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: (stock == null || value < stock) 
                    ? () => onChanged(value + 1) 
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  double? _getPlasticStock(int id) {
    try {
      final ingredients = context.read<InventoryProvider>().ingredients;
      final item = ingredients.firstWhere((e) => e['id'] == id);
      return (item['qty_available'] ?? item['qty'] ?? 0).toDouble();
    } catch (e) {
      return null;
    }
  }
}

// ── Payment Method Chip ────────────────────────────────────────────────────────

class _PaymentChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1B1B2F) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF1B1B2F) : Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : Colors.grey.shade600,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
