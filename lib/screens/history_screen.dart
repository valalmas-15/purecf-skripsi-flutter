import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/receipt_widget.dart';
import '../utils/currency_formatter.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _getCashierName(Map<String, dynamic> order) {
    final directCashier = order['cashier'];
    if (directCashier != null && directCashier.toString().isNotEmpty) {
      return directCashier.toString();
    }

    final cashier = order['x_cashier'];
    if (cashier != null && cashier.toString().isNotEmpty) {
      return cashier.toString();
    }

    final user = order['user_id'];
    if (user is List && user.length > 1) {
      return user[1].toString();
    }

    return '-';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HistoryProvider>().fetchHistory();
    });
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
              Text('Cashier: ${_getCashierName(order)}'),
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
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${line['qty']} x ${CurrencyInputFormatter.format(line['price_unit'])}'),
                        if ((line['note'] ?? line['x_note']) != null && (line['note'] ?? line['x_note']) != false && (line['note'] ?? line['x_note']).toString().trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Note: ${line['note'] ?? line['x_note']}',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: Colors.orange.shade800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                    trailing: Text('Rp ${CurrencyInputFormatter.format(line['price_total'])}'),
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
                    'Rp ${CurrencyInputFormatter.format(order['amount_total'])}',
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
              final items = (order['lines'] as List? ?? []).map((line) {
                final rawNote = line['note'] ?? line['x_note'];
                return {
                  'name': line['name'] as String,
                  'price': (line['price_unit'] as num).toDouble(),
                  'qty': (line['qty'] as num).toInt(),
                  'note': rawNote is bool ? null : rawNote?.toString(),
                };
              }).toList();
              final printerUrl = context.read<SettingsProvider>().printerUrl;
              await ReceiptWidget.printReceipt(
                context,
                {
                  'id': order['name'],
                  'items': items,
                  'total': order['amount_total'],
                  'paymentMethod': order['payment_method'],
                },
                printerUrl: printerUrl,
              );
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
        title: const Text(
          'Riwayat Order',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<HistoryProvider>().fetchHistory(),
          ),
        ],
      ),
      body: Consumer<HistoryProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              if (provider.isLoading && provider.orders.isNotEmpty)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: provider.isLoading && provider.orders.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : provider.orders.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 64,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Belum ada riwayat transaksi',
                                  style: TextStyle(color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => provider.fetchHistory(),
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: provider.orders.length,
                              itemBuilder: (context, index) {
                                final order = provider.orders[index];
                                final isPaid = order['state'] == 'paid' ||
                                    order['state'] == 'done';

                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: Colors.grey.shade200),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    onTap: () => _showOrderDetails(context, order),
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: (isPaid ? Colors.green : Colors.orange)
                                            .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isPaid
                                            ? Icons.check_circle_outline
                                            : Icons.history,
                                        color: isPaid ? Colors.green : Colors.orange,
                                      ),
                                    ),
                                    title: Text(
                                      order['name'],
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      '${order['date_order'] ?? order['date'] ?? '-'} • ${_getCashierName(order)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          CurrencyInputFormatter.format(
                                              order['amount_total'] ?? order['total'] ?? 0.0),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Color(0xFF1C1C1C),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (isPaid
                                                    ? Colors.green
                                                    : Colors.orange)
                                                .withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            (order['state'] as String).toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: isPaid
                                                  ? Colors.green
                                                  : Colors.orange,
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
              ),
            ],
          );
        },
      ),
    );
  }
}
