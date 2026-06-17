abstract class OdooService {
  // ── Auth & Session ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login(
      String url, String db, String username, String password);
  Future<bool> validateAdminPin(String pin);
  Future<Map<String, dynamic>> getSessionStatus();
  Future<bool> openSession({double? cashStart});
  Future<Map<String, dynamic>> closeSession({double? balance, List<Map<String, dynamic>>? stocks, String? supervisorPin, List<Map<String, dynamic>>? expenses});
  Future<bool> inputStoreExpense(double amount, String note);
  Future<bool> deleteStoreExpense(int index); // Simplified index-based for mock
  Future<bool> updateStoreExpense(int index, double amount, String note);

  // ── POS / Sales ─────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> syncProducts();
  Future<Map<String, dynamic>> syncOrders(List<Map<String, dynamic>> orders);
  Future<List<Map<String, dynamic>>> fetchHistory();
  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> data);
  Future<Map<String, dynamic>> getProductDetails(int productId);
  Future<Map<String, dynamic>> updateProductDetails({
    required int productId,
    required String name,
    required double price,
    required int categoryId,
    required List<Map<String, dynamic>> resep,
  });

  // ── Inventory / Stok ────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> syncIngredients();
  Future<Map<String, dynamic>> updateStock(Map<String, dynamic> data);
  Future<bool> stockIncoming(List<Map<String, dynamic>> items);

  // ── Admin & Reports ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getFinancialReport({String? dateFrom, String? dateTo, String? configId});
  Future<List<String>> fetchSessionDates();
  Future<Map<String, dynamic>> getAnnualReport();
  Future<List<Map<String, dynamic>>> getAuditLogs();
  Future<bool> revertAction(int logId);
  Future<bool> updateConfig(Map<String, dynamic> config);
  Future<bool> finalizeMonthlyClose({int? year, int? month, String? dateFrom, String? dateTo, String? adminPin});
  Future<List<Map<String, dynamic>>> fetchMonthlyClosings();
  Future<int> getClosingDay();
  Future<bool> updateClosingDay(int day);
  Future<bool> updateRecord(String model, int resId, Map<String, dynamic> vals,
      {String? pin});

  // ── Common ──────────────────────────────────────────────────────────────
  Future<bool> saveServerConfig(Map<String, dynamic> config);
}

class SessionExpiredException implements Exception {
  final String message = "Session expired";
  @override
  String toString() => message;
}
