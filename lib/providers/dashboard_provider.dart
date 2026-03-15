import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';

class DashboardProvider with ChangeNotifier {
  final OdooService _service;

  DashboardProvider(this._service);

  double _totalSalesToday = 0;
  List<Map<String, dynamic>> _criticalStocks = [];
  Map<String, dynamic> _syncStatus = {};
  bool _isLoading = false;
  String? _error;

  double get totalSalesToday => _totalSalesToday;
  List<Map<String, dynamic>> get criticalStocks => _criticalStocks;
  Map<String, dynamic> get syncStatus => _syncStatus;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _service.fetchTotalSalesToday(),
        _service.fetchCriticalStock(),
        _service.fetchSyncStatus(),
      ]);
      _totalSalesToday = results[0] as double;
      _criticalStocks = results[1] as List<Map<String, dynamic>>;
      _syncStatus = results[2] as Map<String, dynamic>;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('DashboardProvider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
