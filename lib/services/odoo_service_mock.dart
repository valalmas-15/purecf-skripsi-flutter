import 'odoo_service_interface.dart';

class OdooServiceMock implements OdooService {
  // ── Auth ────────────────────────────────────────────────────────────────
  @override
  Future<bool> authenticate(
    String url,
    String db,
    String username,
    String password,
  ) async {
    await Future.delayed(const Duration(seconds: 1));
    return username == 'admin' && password == 'admin';
  }

  // ── POS / Order ─────────────────────────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> fetchTables() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      {'id': 1, 'name': 'Table 1', 'capacity': 4},
      {'id': 2, 'name': 'Table 2', 'capacity': 2},
      {'id': 3, 'name': 'Table 3', 'capacity': 6},
      {'id': 4, 'name': 'Patio 1', 'capacity': 4},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchProducts() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      {
        'id': 101,
        'name': 'Single Origin Aceh',
        'price': 30000.0,
        'category': 'Coffee',
      },
      {'id': 102, 'name': 'Latte', 'price': 28000.0, 'category': 'Coffee'},
      {'id': 103, 'name': 'Cold Brew', 'price': 32000.0, 'category': 'Coffee'},
      {'id': 104, 'name': 'Americano', 'price': 22000.0, 'category': 'Coffee'},
      {'id': 105, 'name': 'Croissant', 'price': 18000.0, 'category': 'Food'},
    ];
  }

  @override
  Future<int> createOrder(
    Map<String, dynamic> orderData, {
    String? paymentMethod,
    double? nominal,
    double? kembalian,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    // In real Odoo RPC, nominal & kembalian would be persisted here
    return 999;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchOrders() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      {
        'id': 998,
        'name': 'POS/001',
        'date_order': '2026-02-27 08:30:00',
        'amount_total': 88000.0,
        'state': 'paid',
        'payment_method': 'Cash',
        'lines': [
          {
            'name': 'Latte',
            'qty': 2,
            'price_unit': 28000.0,
            'price_total': 56000.0,
          },
          {
            'name': 'Croissant',
            'qty': 2,
            'price_unit': 18000.0,
            'price_total': 32000.0,
          },
        ],
      },
      {
        'id': 997,
        'name': 'POS/002',
        'date_order': '2026-02-27 10:15:00',
        'amount_total': 54000.0,
        'state': 'paid',
        'payment_method': 'QRIS',
        'lines': [
          {
            'name': 'Cold Brew',
            'qty': 1,
            'price_unit': 32000.0,
            'price_total': 32000.0,
          },
          {
            'name': 'Americano',
            'qty': 1,
            'price_unit': 22000.0,
            'price_total': 22000.0,
          },
        ],
      },
    ];
  }

  // ── Dashboard ───────────────────────────────────────────────────────────
  @override
  Future<double> fetchTotalSalesToday() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return 1_250_000.0;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchCriticalStock() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return [
      {
        'id': 1,
        'name': 'Susu UHT',
        'current_qty': 2.0,
        'min_qty': 5.0,
        'uom': 'Liter',
      },
      {
        'id': 2,
        'name': 'Biji Kopi Arabika',
        'current_qty': 150.0,
        'min_qty': 500.0,
        'uom': 'gram',
      },
    ];
  }

  @override
  Future<Map<String, dynamic>> fetchSyncStatus() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return {
      'status': 'pending', // 'synced' | 'pending' | 'error'
      'pending': 3,
      'last_sync': '2026-02-27 20:45:00',
    };
  }

  // ── Inventory ───────────────────────────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> fetchRawMaterials() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      {
        'id': 1,
        'name': 'Biji Kopi Arabika',
        'qty': 150.0,
        'uom': 'gram',
        'min_qty': 500.0,
      },
      {
        'id': 2,
        'name': 'Biji Kopi Robusta',
        'qty': 800.0,
        'uom': 'gram',
        'min_qty': 300.0,
      },
      {'id': 3, 'name': 'Susu UHT', 'qty': 2.0, 'uom': 'Liter', 'min_qty': 5.0},
      {
        'id': 4,
        'name': 'Gula Pasir',
        'qty': 1500.0,
        'uom': 'gram',
        'min_qty': 500.0,
      },
      {
        'id': 5,
        'name': 'Sirup Karamel',
        'qty': 300.0,
        'uom': 'mL',
        'min_qty': 200.0,
      },
      {
        'id': 6,
        'name': 'Krim Kocok',
        'qty': 0.5,
        'uom': 'Liter',
        'min_qty': 1.0,
      },
    ];
  }

  @override
  Future<bool> createStockReceiving(Map<String, dynamic> data) async {
    await Future.delayed(const Duration(seconds: 1));
    // Simulate creating stock.picking in Odoo
    return true;
  }

  @override
  Future<bool> performStockOpname(List<Map<String, dynamic>> counts) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // ── Settings / Sync ─────────────────────────────────────────────────────
  @override
  Future<bool> syncMasterData() async {
    await Future.delayed(const Duration(seconds: 2));
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchErrorLogs() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return [
      {
        'id': 1,
        'timestamp': '2026-02-27 19:30:12',
        'type': 'auth_error',
        'message': 'Token expired — sesi Odoo habis, harap login ulang.',
        'resolved': false,
      },
      {
        'id': 2,
        'timestamp': '2026-02-27 18:05:44',
        'type': 'network_error',
        'message':
            'Server tidak merespons (timeout 30s). Cek koneksi jaringan.',
        'resolved': false,
      },
      {
        'id': 3,
        'timestamp': '2026-02-26 22:10:01',
        'type': 'sync_error',
        'message':
            'Gagal sinkronisasi order POS/004: duplicate key constraint.',
        'resolved': true,
      },
    ];
  }

  @override
  Future<bool> saveServerConfig(Map<String, dynamic> config) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }
}
