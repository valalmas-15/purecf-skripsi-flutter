import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';
import '../services/database_service.dart';

class InventoryProvider with ChangeNotifier {
  OdooService _service;
  final DatabaseService _db = DatabaseService();

  InventoryProvider(this._service) {
    _loadFromCache();
  }

  void update(OdooService newService) => _service = newService;

  void _safeNotify() {
    if (hasListeners) {
      Future.microtask(() => notifyListeners());
    }
  }

  List<Map<String, dynamic>> _ingredients = [];
  final Set<int> _opnamedIds = {};
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;
  String? _successMessage;
  final List<Map<String, dynamic>> _sessionStockInLogs = [];

  List<Map<String, dynamic>> get ingredients => _ingredients.map((item) => {
    ...item,
    'is_opnamed': _opnamedIds.contains(item['id']),
  }).toList();
  
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  String? get successMessage => _successMessage;
  List<Map<String, dynamic>> get sessionStockInLogs => _sessionStockInLogs;

  void clearSessionLogs() {
    _sessionStockInLogs.clear();
    _safeNotify();
  }

  void resetOpnameStatus() {
    _opnamedIds.clear();
    _safeNotify();
  }

  void _loadFromCache() {
    _ingredients = _db.cachedIngredients;
    _safeNotify();
  }

  Future<void> fetchIngredients() async {
    // Only show loading if we have no ingredients yet
    if (_ingredients.isEmpty) {
      _isLoading = true;
    }
    _error = null;
    _safeNotify();
    try {
      _ingredients = await _service.syncIngredients();
      await _db.cacheIngredients(_ingredients);
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('InventoryProvider fetchIngredients error: $e');
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<Map<String, dynamic>> updateIngredientStock(Map<String, dynamic> data, {String? pin}) async {
    _isSubmitting = true;
    _error = null;
    _safeNotify();
    try {
      // Add PIN to data if provided
      if (pin != null) data['pin'] = pin;
      
      final result = await _service.updateStock(data);
      if (result['status'] == 'success') {
        _successMessage = 'Stok berhasil diperbarui.';
        _opnamedIds.add(data['product_id']);
        await fetchIngredients();
      }
      return result;
    } catch (e) {
      _error = e.toString();
      return {'status': 'error', 'message': e.toString()};
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<bool> recordIncomingStock(List<Map<String, dynamic>> items) async {
    _isSubmitting = true;
    _error = null;
    _safeNotify();
    try {
      final success = await _service.stockIncoming(items);
      if (success) {
        _successMessage = 'Stok masuk berhasil dicatat.';
        final now = DateTime.now();
        for (var item in items) {
          _sessionStockInLogs.insert(0, {
            ...item,
            'timestamp': now,
          });
        }
        await fetchIngredients();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<bool> updateMinQty(int productId, double minQty, {String? pin}) async {
    _isSubmitting = true;
    _error = null;
    _safeNotify();
    try {
      final success = await _service.updateRecord(
        'product.template',
        productId,
        {'x_min_qty': minQty},
        pin: pin,
      );
      if (success) {
        _successMessage = 'Minimum stock updated successfully.';
        await fetchIngredients();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearMessages() {
    _error = null;
    _successMessage = null;
    notifyListeners();
  }
}
