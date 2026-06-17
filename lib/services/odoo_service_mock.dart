import 'odoo_service_interface.dart';

class OdooServiceMock implements OdooService {
  bool _isSessionOpen = false;
  double _lastClosingCash = 150000.0;
  int _closingDay = 25;

  final List<Map<String, dynamic>> _mockProducts = [
    {
      'id': 101,
      'name': 'Single Origin Aceh',
      'list_price': 30000.0,
      'categ_id': 1,
      'qty_available': 50.0,
    },
    {'id': 102, 'name': 'Latte', 'list_price': 28000.0, 'categ_id': 1, 'qty_available': 40.0},
    {'id': 103, 'name': 'Cold Brew', 'list_price': 32000.0, 'categ_id': 1, 'qty_available': 30.0},
    {'id': 104, 'name': 'Americano', 'list_price': 22000.0, 'categ_id': 1, 'qty_available': 60.0},
    {'id': 105, 'name': 'Croissant', 'list_price': 18000.0, 'categ_id': 2, 'qty_available': 20.0},
    {'id': 106, 'name': 'Muffin', 'list_price': 15000.0, 'categ_id': 2, 'qty_available': 25.0},
    {'id': 107, 'name': 'Elderblues', 'list_price': 35000.0, 'categ_id': 1, 'qty_available': 15.0},
  ];

  final List<Map<String, dynamic>> _mockCategories = [
    {'id': 1, 'name': 'Basic Coffee'},
    {'id': 2, 'name': 'Food & Snacks'},
  ];
  @override
  Future<Map<String, dynamic>> login(
    String url,
    String db,
    String username,
    String password,
  ) async {
    await Future.delayed(const Duration(seconds: 1));
    if (username == 'admin' && password == 'admin') {
      return {
        'id': 1,
        'name': 'Admin User',
        'session_id': 'mock_session_123',
        'role': 'admin',
      };
    } else if (username == 'kasir' && password == 'kasir') {
      return {
        'id': 2,
        'name': 'Kasir Utama',
        'session_id': 'mock_session_456',
        'role': 'cashier',
      };
    }
    throw Exception('Invalid username or password');
  }

  @override
  Future<bool> validateAdminPin(String pin) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return pin == '1234';
  }

  @override
  Future<Map<String, dynamic>> getSessionStatus() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return {
      'status': _isSessionOpen ? 'open' : 'closed',
      'session_id': 1,
      'last_closing_cash': _lastClosingCash,
    };
  }

  @override
  Future<bool> openSession({double? cashStart}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _isSessionOpen = true;
    _lastClosingCash = cashStart ?? _lastClosingCash;
    return true;
  }

  @override
  Future<bool> inputStoreExpense(double amount, String note) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  @override
  Future<bool> deleteStoreExpense(int index) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  @override
  Future<bool> updateStoreExpense(int index, double amount, String note) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  @override
  Future<Map<String, dynamic>> closeSession({
    double? balance,
    List<Map<String, dynamic>>? stocks,
    String? supervisorPin,
    List<Map<String, dynamic>>? expenses,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    _isSessionOpen = false;
    if (balance != null) _lastClosingCash = balance;
    return {'status': 'closed', 'message': 'Shift ended successfully'};
  }
  @override
  Future<Map<String, dynamic>> syncProducts() async {
    await Future.delayed(const Duration(seconds: 1));
    return {
      'status': 'success',
      'products': List<Map<String, dynamic>>.from(_mockProducts),
      'categories': List<Map<String, dynamic>>.from(_mockCategories),
    };
  }

  @override
  Future<Map<String, dynamic>> syncOrders(
    List<Map<String, dynamic>> orders,
  ) async {
    await Future.delayed(const Duration(seconds: 1));
    
    // Process stock deduction in mock
    for (var order in orders) {
      final lines = order['lines'] as List?;
      if (lines != null) {
        for (var line in lines) {
          final data = line[2] as Map<String, dynamic>;
          final productId = data['product_id'];
          final qty = (data['qty'] ?? 0).toDouble();
          
          final prodIndex = _mockProducts.indexWhere((p) => p['id'] == productId);
          if (prodIndex != -1) {
            _mockProducts[prodIndex]['qty_available'] = 
                (_mockProducts[prodIndex]['qty_available'] ?? 0.0) - qty;
          }
        }
      }
    }
    
    return {'status': 'synced', 'count': orders.length};
  }

  @override
  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> data) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return {'id': 999, 'name': data['name'], 'status': 'created'};
  }

  @override
  Future<Map<String, dynamic>> getProductDetails(int productId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return {'status': 'success', 'resep': [], 'available_ingredients': [], 'categories': []};
  }

  @override
  Future<Map<String, dynamic>> updateProductDetails({
    required int productId,
    required String name,
    required double price,
    required int categoryId,
    required List<Map<String, dynamic>> resep,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return {'status': 'success'};
  }

  @override
  Future<List<Map<String, dynamic>>> fetchHistory() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();
    String formatDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} 08:30:00';
    
    return [
      {
        'id': 998,
        'name': 'POS/001',
        'date_order': formatDate(now),
        'amount_total': 88000.0,
        'state': 'paid',
        'x_cashier': 'Kasir Utama',
      },
      {
        'id': 997,
        'name': 'POS/002',
        'date_order': formatDate(now.subtract(const Duration(days: 15))),
        'amount_total': 150000.0,
        'state': 'paid',
        'x_cashier': 'Admin User',
      },
      {
        'id': 996,
        'name': 'POS/003',
        'date_order': formatDate(now.subtract(const Duration(days: 45))),
        'amount_total': 210000.0,
        'state': 'paid',
        'x_cashier': 'Kasir Utama',
      },
      {
        'id': 995,
        'name': 'POS/004',
        'date_order': formatDate(now.subtract(const Duration(days: 60))),
        'amount_total': 320000.0,
        'state': 'paid',
        'x_cashier': 'Admin User',
      },
    ];
  }

  final List<Map<String, dynamic>> _mockIngredients = [
    {
      'id': 1,
      'name': 'Biji Kopi Arabika',
      'qty_available': 1500.0,
      'uom': 'gram',
      'min_qty': 1000.0,
    },
    {'id': 2, 'name': 'Susu UHT', 'qty_available': 5.0, 'uom': 'Liter', 'min_qty': 10.0},
    {'id': 3, 'name': 'Plastik Minuman 1 Cup', 'qty_available': 100.0, 'uom': 'Pcs', 'min_qty': 20.0},
    {'id': 4, 'name': 'Plastik Minuman 2 Cup', 'qty_available': 100.0, 'uom': 'Pcs', 'min_qty': 20.0},
    {'id': 5, 'name': 'Plastik Makanan', 'qty_available': 100.0, 'uom': 'Pcs', 'min_qty': 20.0},
  ];

  @override
  Future<List<Map<String, dynamic>>> syncIngredients() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return List.from(_mockIngredients);
  }

  @override
  Future<Map<String, dynamic>> updateStock(Map<String, dynamic> data) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final id = data['product_id'];
    final newQty = data['qty'];

    final index = _mockIngredients.indexWhere((m) => m['id'] == id);
    if (index != -1) {
      _mockIngredients[index]['qty'] = newQty;
    }

    return {'status': 'success'};
  }

  @override
  Future<bool> stockIncoming(List<Map<String, dynamic>> items) async {
    await Future.delayed(const Duration(milliseconds: 500));

    for (var item in items) {
      final id = item['product_id'];
      final qtyToAdd = item['qty'] as double;
      final index = _mockIngredients.indexWhere((m) => m['id'] == id);
      if (index != -1) {
        _mockIngredients[index]['qty'] =
            (_mockIngredients[index]['qty'] as double) + qtyToAdd;
      }
    }

    return true;
  }

  @override
  Future<Map<String, dynamic>> getFinancialReport({
    String? dateFrom,
    String? dateTo,
    String? configId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return {
      'total_sales': 8600000.0,
      'total_hpp': 3200000.0,
      'total_profit': 5400000.0,
      'chart_data': [
        {'label': '08:00', 'value': 450000},
        {'label': '10:00', 'value': 800000},
        {'label': '12:00', 'value': 1450000},
        {'label': '14:00', 'value': 1100000},
        {'label': '16:00', 'value': 900000},
        {'label': '18:00', 'value': 2100000},
        {'label': '20:00', 'value': 1850000},
      ],
      'payment_methods': [
        {
          'name': 'QRIS',
          'total': 5160000.0,
          'percentage': 60,
          'color': '0xFF4568DC',
        },
        {
          'name': 'Cash',
          'total': 2580000.0,
          'percentage': 30,
          'color': '0xFF1D976C',
        },
        {
          'name': 'Transfer',
          'total': 860000.0,
          'percentage': 10,
          'color': '0xFFF7971E',
        },
      ],
      'top_products_categorized': [
        {
          'category': 'Coffee',
          'products': [
            {'name': 'Kopi Hitam', 'qty': 145, 'total': 2175000.0},
            {'name': 'Latte', 'qty': 98, 'total': 2744000.0},
            {'name': 'Americano', 'qty': 85, 'total': 1870000.0},
          ],
        },
        {
          'category': 'Food',
          'products': [
            {'name': 'Croissant', 'qty': 56, 'total': 1008000.0},
            {'name': 'Muffin', 'qty': 42, 'total': 630000.0},
            {'name': 'Sandwich', 'qty': 30, 'total': 750000.0},
          ],
        },
      ],
    };
  }

  @override
  Future<List<String>> fetchSessionDates() async {
    final now = DateTime.now();
    return [
      now.toString().split(' ')[0],
      now.subtract(const Duration(days: 15)).toString().split(' ')[0],
      now.subtract(const Duration(days: 45)).toString().split(' ')[0],
      now.subtract(const Duration(days: 60)).toString().split(' ')[0],
    ];
  }

  @override
  Future<Map<String, dynamic>> getAnnualReport() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return {
      'total_sales': 32000000.0,
      'total_profit': 15000000.0,
      'monthly_data': List.generate(
        12,
        (i) => {'month': i + 1, 'value': 2000000.0 + (i * 100000)},
      ),
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      {
        'id': 1,
        'timestamp': '2026-04-07 10:00:00',
        'user': 'Admin',
        'action': 'Update Stock',
        'description': 'Changed Kopi qty from 10 to 15',
      },
    ];
  }

  @override
  Future<bool> revertAction(int logId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  @override
  Future<bool> updateConfig(Map<String, dynamic> config) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  @override
  Future<bool> finalizeMonthlyClose({int? year, int? month, String? dateFrom, String? dateTo, String? adminPin}) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMonthlyClosings() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();
    
    // Calculate last month
    final lastMonth = DateTime(now.year, now.month - 1, 1);
    // Calculate two months ago
    final twoMonthsAgo = DateTime(now.year, now.month - 2, 1);
    
    String pad(int n) => n.toString().padLeft(2, '0');
    
    // Function to get end of month day
    int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;
    
    return [
      {
        'id': 2,
        'year': lastMonth.year,
        'month': lastMonth.month,
        'date_from': '${lastMonth.year}-${pad(lastMonth.month)}-01',
        'date_to': '${lastMonth.year}-${pad(lastMonth.month)}-${daysInMonth(lastMonth.year, lastMonth.month)}',
        'total_sales': 52000000,
        'total_cost': 26000000,
        'total_profit': 26000000,
      },
      {
        'id': 1,
        'year': twoMonthsAgo.year,
        'month': twoMonthsAgo.month,
        'date_from': '${twoMonthsAgo.year}-${pad(twoMonthsAgo.month)}-01',
        'date_to': '${twoMonthsAgo.year}-${pad(twoMonthsAgo.month)}-${daysInMonth(twoMonthsAgo.year, twoMonthsAgo.month)}',
        'total_sales': 45000000,
        'total_cost': 22000000,
        'total_profit': 23000000,
      }
    ];
  }

  @override
  Future<int> getClosingDay() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _closingDay;
  }

  @override
  Future<bool> updateClosingDay(int day) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _closingDay = day;
    return true;
  }

  @override
  Future<bool> updateRecord(
    String model,
    int resId,
    Map<String, dynamic> vals, {
    String? pin,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  @override
  Future<bool> saveServerConfig(Map<String, dynamic> config) async {
    return true;
  }
}
