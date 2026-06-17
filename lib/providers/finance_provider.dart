import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';
import '../services/database_service.dart';

class FinanceProvider with ChangeNotifier {
  OdooService _service;

  FinanceProvider(this._service);

  void update(OdooService newService) => _service = newService;

  List<Map<String, dynamic>> _closings = [];
  int _closingDay = 25;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;

  Map<String, dynamic> _realtimeMonthlyData = {};
  bool _isLoadingRealtime = false;

  List<Map<String, dynamic>> get closings => _closings;
  int get closingDay => _closingDay;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  Map<String, dynamic> get realtimeMonthlyData => _realtimeMonthlyData;
  bool get isLoadingRealtime => _isLoadingRealtime;

  double get realtimeOmzet => (_realtimeMonthlyData['summary']?['sales'] ?? 0).toDouble();
  double get realtimeHpp => (_realtimeMonthlyData['summary']?['cost'] ?? 0).toDouble();
  double get realtimeLabaBersih => (_realtimeMonthlyData['summary']?['profit'] ?? 0).toDouble();

  Future<void> fetchRealtimeMonthlyReport() async {
    _isLoadingRealtime = true;
    notifyListeners();
    try {
      final now = DateTime.now();
      final dateFrom = DateTime(now.year, now.month, 1).toIso8601String().split('T')[0];
      final dateTo = now.toIso8601String().split('T')[0];
      
      final db = DatabaseService();
      final userProfile = db.userProfile;
      String? configId;
      if (userProfile != null && userProfile['user'] != null) {
        final rawConfigId = userProfile['user']['pos_config_id'];
        if (rawConfigId != null && rawConfigId != false && rawConfigId != 'false') {
          configId = rawConfigId.toString();
        }
      }

      _realtimeMonthlyData = await _service.getFinancialReport(
        dateFrom: dateFrom,
        dateTo: dateTo,
        configId: configId,
      );
      _error = null;
    } catch (e) {
      _error = 'fetchRealtimeMonthlyReport error: $e';
      if (kDebugMode) print(_error);
    } finally {
      _isLoadingRealtime = false;
      notifyListeners();
    }
  }

  Future<void> fetchConfig() async {
    try {
      _closingDay = await _service.getClosingDay();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
    }
  }

  Future<bool> updateClosingDay(int day) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      final success = await _service.updateClosingDay(day);
      if (success) {
        _closingDay = day;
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

  Future<void> fetchClosings() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _closings = await _service.fetchMonthlyClosings();
      await fetchConfig();
      // Sort by year and month descending
      _closings.sort((a, b) {
        if (a['year'] != b['year']) return b['year'].compareTo(a['year']);
        return b['month'].compareTo(a['month']);
      });
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> performMonthlyClose({
    required int year,
    required int month,
    required String dateFrom,
    required String dateTo,
    required String adminPin,
  }) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();
    try {
      final success = await _service.finalizeMonthlyClose(
        year: year,
        month: month,
        dateFrom: dateFrom,
        dateTo: dateTo,
        adminPin: adminPin,
      );
      if (success) {
        await fetchClosings();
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

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
