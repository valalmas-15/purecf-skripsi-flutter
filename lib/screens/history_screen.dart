import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/receipt_widget.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      final orders = await auth.odooService.fetchOrders();
      setState(() {
        _orders = orders;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _showOrderDetails(BuildContext context, Map<String, dynamic> order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(order['name']),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Date: ${order['date_order']}'),
              Text('Status: ${order['state']}'),
              if (order['payment_method'] != null)
                Text('Payment: ${order['payment_method']}'),
              const Divider(),
              const Text(
                'Items:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              if (order['lines'] != null) ...[
                for (var line in order['lines'])
                  ListTile(
                    title: Text(line['name']),
                    subtitle: Text('${line['qty']} x ${line['price_unit']}'),
                    trailing: Text('${line['price_total']}'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
              ],
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Rp ${order['amount_total']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.print_outlined, size: 18),
            label: const Text('Cetak Struk'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B1B2F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              // Mapping lines ke format ReceiptWidget
              final items = (order['lines'] as List? ?? []).map((line) {
                return {
                  'name': line['name'] as String,
                  'price': (line['price_unit'] as num).toDouble(),
                  'qty': (line['qty'] as num).toInt(),
                };
              }).toList();
              final printerUrl = context.read<SettingsProvider>().printerUrl;
              await ReceiptWidget.printReceipt({
                'id': order['name'],
                'items': items,
                'total': order['amount_total'],
                'paymentMethod': order['payment_method'],
              }, printerUrl: printerUrl);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _fetchOrders();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () {
                setState(() => _isLoading = true);
                return _fetchOrders();
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _orders.length,
                itemBuilder: (context, index) {
                  final order = _orders[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      onTap: () => _showOrderDetails(context, order),
                      leading: CircleAvatar(
                        backgroundColor: order['state'] == 'paid'
                            ? Colors.green
                            : Colors.orange,
                        child: Icon(
                          order['state'] == 'paid'
                              ? Icons.check
                              : Icons.history,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        order['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(order['date_order']),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Rp ${order['amount_total']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            order['state'],
                            style: TextStyle(
                              color: order['state'] == 'paid'
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
