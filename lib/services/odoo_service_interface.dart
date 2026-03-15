abstract class OdooService {
  // ── Auth ──────────────────────────────────────────────────────────────
  Future<bool> authenticate(
    String url,
    String db,
    String username,
    String password,
  );

  // ── POS / Order ───────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchTables();
  Future<List<Map<String, dynamic>>> fetchProducts();
  Future<int> createOrder(
    Map<String, dynamic> orderData, {
    String? paymentMethod,
    double? nominal,
    double? kembalian,
  });
  Future<List<Map<String, dynamic>>> fetchOrders();

  // ── Dashboard ─────────────────────────────────────────────────────────
  /// Total penjualan hari ini (dalam Rupiah).
  Future<double> fetchTotalSalesToday();

  /// Bahan baku yang stoknya di bawah batas minimum (reordering rule).
  Future<List<Map<String, dynamic>>> fetchCriticalStock();

  /// Status sinkronisasi data lokal dengan server ERP.
  /// Mengembalikan map dengan key: 'status' (String) dan 'pending' (int).
  Future<Map<String, dynamic>> fetchSyncStatus();

  // ── Inventory / Stok ──────────────────────────────────────────────────
  /// Detail sisa bahan baku (gramasi biji kopi, liter susu, dll).
  Future<List<Map<String, dynamic>>> fetchRawMaterials();

  /// Buat stock.picking baru untuk penerimaan bahan baku (stok masuk).
  Future<bool> createStockReceiving(Map<String, dynamic> data);

  /// Submit hasil stock opname (cocokkan fisik vs sistem).
  Future<bool> performStockOpname(List<Map<String, dynamic>> counts);

  // ── Settings / Sinkronisasi ───────────────────────────────────────────
  /// Tarik ulang data produk & harga terbaru dari Odoo ke lokal.
  Future<bool> syncMasterData();

  /// Ambil log error JSON-RPC (token expired, server down, dll).
  Future<List<Map<String, dynamic>>> fetchErrorLogs();

  /// Simpan konfigurasi server (URL, DB, Port).
  Future<bool> saveServerConfig(Map<String, dynamic> config);
}
