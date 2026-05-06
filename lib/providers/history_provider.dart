import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';
import '../services/database_service.dart';

class HistoryProvider with ChangeNotifier {
  OdooService _service;
  final DatabaseService _db = DatabaseService();

  HistoryProvider(this._service) {
    _loadFromCache();
  }

  void update(OdooService newService) => _service = newService;

  void _safeNotify() {
    if (hasListeners) {
      Future.microtask(() => notifyListeners());
    }
  }

  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _loadFromCache() {
    _orders = _db.cachedHistory;
    _safeNotify();
  }

  Future<void> fetchHistory() async {
    // Only show loading if empty
    if (_orders.isEmpty) {
      _isLoading = true;
    }
    _error = null;
    _safeNotify();

    try {
      final results = await _service.fetchHistory();
      _orders = results;
      await _db.cacheHistory(results);
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('HistoryProvider fetchHistory error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
