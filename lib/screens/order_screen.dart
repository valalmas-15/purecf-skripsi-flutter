import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/receipt_widget.dart'; // To be implemented for printing

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  // late TabController _tabController; // Removed
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String? _selectedPayment;
  final TextEditingController _nominalController = TextEditingController();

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
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      final products = await auth.odooService.fetchProducts();
      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      // Handle error
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Menu'),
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
      body: Row(
        children: [
          // Left Side: Menu (Flex 3)
          Expanded(
            flex: 3,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () {
                      setState(() => _isLoading = true);
                      return _fetchProducts();
                    },
                    child: GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(8),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.8,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        return GestureDetector(
                          onTap: () {
                            _showProductDetails(context, cart, product);
                          },
                          child: Card(
                            elevation: 2,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.fastfood,
                                  size: 40,
                                  color: Colors.orange,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  product['name'],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Rp ${product['price']}',
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          // Right Side: Cart (Flex 1)
          Expanded(
            flex: 1,
            child: Container(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.blue.shade50,
                    width: double.infinity,
                    child: const Text(
                      'Current Order',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '@ Rp ${item['product']['price']}',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      'Total: Rp ${item['product']['price'] * item['quantity']}',
                                      style: const TextStyle(
                                        color: Colors.blue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (item['note'] != null &&
                                        item['note'].isNotEmpty)
                                      Text(
                                        'Note: ${item['note']}',
                                        style: const TextStyle(
                                          color: Colors.orange,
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
                        final nominal =
                            double.tryParse(_nominalController.text) ?? 0;
                        final kembalian = nominal - cart.totalAmount;
                        final cashValid =
                            _selectedPayment != 'Cash' ||
                            (nominal >= cart.totalAmount &&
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Rp ${cart.totalAmount}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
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
                                for (final method in ['QRIS', 'Cash', 'Card'])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 4),
                                      child: _PaymentChip(
                                        label: method,
                                        icon: method == 'QRIS'
                                            ? Icons.qr_code
                                            : method == 'Cash'
                                            ? Icons.money
                                            : Icons.credit_card,
                                        selected: _selectedPayment == method,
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
                                decoration: InputDecoration(
                                  labelText: 'Nominal Tunai',
                                  prefixText: 'Rp ',
                                  prefixIcon: const Icon(Icons.money, size: 20),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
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
                                        kembalian >= 0 ? 'Kembalian' : 'Kurang',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: kembalian >= 0
                                              ? Colors.green.shade700
                                              : Colors.red.shade700,
                                        ),
                                      ),
                                      Text(
                                        'Rp ${kembalian.abs().toStringAsFixed(0)}',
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
                                icon: const Icon(Icons.receipt_long_outlined),
                                label: const Text('SELESAI & CETAK'),
                                onPressed: canCheckout
                                    ? () => _processOrder(
                                        context,
                                        cart,
                                        _selectedPayment!,
                                        kembalian,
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
                                  disabledBackgroundColor: Colors.grey.shade300,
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
    );
  }

  Future<void> _processOrder(
    BuildContext context,
    CartProvider cart,
    String paymentMethod,
    double kembalian,
  ) async {
    final nominal = paymentMethod == 'Cash'
        ? (double.tryParse(_nominalController.text) ?? 0)
        : null;

    // Capture current cart state for printing before clearing
    final orderItems = List<Map<String, dynamic>>.from(
      cart.cartItems.map(
        (item) => {
          'name': item['product']['name'],
          'price': item['product']['price'],
          'qty': item['quantity'],
          'note': item['note'],
        },
      ),
    );
    final total = cart.totalAmount;
    final messenger = ScaffoldMessenger.of(context);

    // Submit Order — nominal & kembalian disimpan ke database
    final orderId = await cart.submitOrder(
      paymentMethod: paymentMethod,
      nominal: nominal,
      kembalian: paymentMethod == 'Cash' ? kembalian : null,
    );
    if (!context.mounted) return;

    if (orderId > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Order #$orderId Berhasil! ($paymentMethod)'),
          backgroundColor: Colors.green,
        ),
      );
      // Reset payment state
      setState(() {
        _selectedPayment = null;
        _nominalController.clear();
      });
      // Print Receipt — direct ke printer tersimpan jika ada
      final printerUrl = context.read<SettingsProvider>().printerUrl;
      await ReceiptWidget.printReceipt({
        'id': orderId,
        'items': orderItems,
        'total': total,
        'paymentMethod': paymentMethod,
        if (paymentMethod == 'Cash') 'nominal': nominal,
        if (paymentMethod == 'Cash') 'kembalian': kembalian,
      }, printerUrl: printerUrl);
    }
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
                    'Price: Rp ${product['price']}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Quantity: '),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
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
                        onPressed: () {
                          setState(() => quantity++);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: noteController,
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
                  onPressed: () {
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
                  child: const Text('Add to Cart'),
                ),
              ],
            );
          },
        );
      },
    );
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
