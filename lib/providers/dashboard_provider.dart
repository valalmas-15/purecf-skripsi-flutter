import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';
import '../services/database_service.dart';
import 'package:intl/intl.dart';


class DashboardProvider with ChangeNotifier {
  OdooService _service;
  final DatabaseService _db = DatabaseService();

  DashboardProvider(this._service) {
    _loadFromCache();
  }

  void update(OdooService newService) => _service = newService;
  
  void _safeNotify() {
    if (hasListeners) {
      Future.microtask(() => notifyListeners());
    }
  }

  Map<String, dynamic> _financialData = {};
  Map<String, dynamic> _annualData = {};
  List<String> _availableDates = [];
  String? _dateFrom;
  String? _dateTo;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> _expenses = [];

  Map<String, dynamic> get financialData => _financialData;
  Map<String, dynamic> get annualData => _annualData;
  List<String> get availableDates => _availableDates;
  String? get dateFrom => _dateFrom;
  String? get dateTo => _dateTo;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get expenses => _expenses;
  double get currentExpensesSum => _expenses.fold(0.0, (sum, e) => sum + (e['amount'] ?? 0).toDouble());

  String get dateRangeLabel {
    final now = DateTime.now();
    final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    final from = _dateFrom ?? todayStr;
    final to = _dateTo ?? todayStr;

    if (from == to) {
      if (from == todayStr) return 'Hari Ini';
      try {
        final date = DateTime.parse(from);
        return DateFormat('d MMM yyyy').format(date);
      } catch (_) {
        return from;
      }
    }

    try {
      final dFrom = DateTime.parse(from);
      final dTo = DateTime.parse(to);
      if (dFrom.year == dTo.year) {
        return '${DateFormat('d MMM').format(dFrom)} - ${DateFormat('d MMM yyyy').format(dTo)}';
      }
      return '${DateFormat('d MMM yyyy').format(dFrom)} - ${DateFormat('d MMM yyyy').format(dTo)}';
    } catch (_) {
      return '$from - $to';
    }
  }

  bool get isSingleDay {
    final from = _dateFrom;
    final to = _dateTo;
    if (from == null && to == null) return true;
    return from == to;
  }

  void clearExpenses() {
    _expenses = [];
    _db.clearLocalExpenses();
    _safeNotify();
  }

  void _loadFromCache() {
    final cached = _db.cachedFinancialData;
    if (cached != null) {
      _financialData = cached;
    }
    _expenses = _db.localExpenses;
    _safeNotify();
  }

  // Handle both old and new (nested summary) response formats
  double get totalSales => (_financialData['summary']?['sales'] ?? _financialData['total_sales'] ?? 0).toDouble();
  double get totalHpp => (_financialData['summary']?['cost'] ?? _financialData['total_hpp'] ?? 0).toDouble();
  double get totalProfit => (_financialData['summary']?['profit'] ?? _financialData['total_profit'] ?? 0).toDouble();
  
  List<Map<String, dynamic>> get chartData => 
      (_financialData['chart_data'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
  
  List<Map<String, dynamic>> get paymentMethods =>
      (_financialData['payment_methods'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  double get openingCash => (_financialData['summary']?['opening_cash'] ?? 0).toDouble();
  double get totalExpenses => (_financialData['summary']?['total_expenses'] ?? 0).toDouble();

  List<Map<String, dynamic>> get topProductsCategorized =>
      (_financialData['top_products_categorized'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  Future<void> fetchAvailableDates() async {
    try {
      _availableDates = await _service.fetchSessionDates();
      _safeNotify();
    } catch (e) {
      if (kDebugMode) print('fetchAvailableDates error: $e');
    }
  }

  Future<void> fetchFinancialReport({String? dateFrom, String? dateTo}) async {
    _dateFrom = dateFrom;
    _dateTo = dateTo;
    
    // Only show loading if we have no data
    if (_financialData.isEmpty) {
      _isLoading = true;
    }
    _error = null;
    _safeNotify();
    try {
      // Default to today if no date range provided
      final now = DateTime.now();
      final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      
      _financialData = await _service.getFinancialReport(
        dateFrom: dateFrom ?? todayStr,
        dateTo: dateTo ?? todayStr,
      );
      await _db.cacheFinancialData(_financialData);
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('DashboardProvider error: $e');
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> fetchAnnualReport() async {
    _isLoading = true;
    _error = null;
    _safeNotify();
    try {
      _annualData = await _service.getAnnualReport();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> finalizeMonthlyClose() async {
    try {
      return await _service.finalizeMonthlyClose();
    } catch (e) {
      return false;
    }
  }

  Future<bool> inputStoreExpense(double amount, String note) async {
    _expenses.add({
      'note': note,
      'amount': amount,
      'timestamp': DateTime.now().toIso8601String(),
    });
    await _db.saveLocalExpenses(_expenses);
    _safeNotify();
    return true;
  }

  Future<bool> deleteStoreExpense(int index) async {
    if (index >= 0 && index < _expenses.length) {
      _expenses.removeAt(index);
      await _db.saveLocalExpenses(_expenses);
      _safeNotify();
      return true;
    }
    return false;
  }

  Future<bool> updateStoreExpense(int index, double amount, String note) async {
    if (index >= 0 && index < _expenses.length) {
      _expenses[index] = {
        ..._expenses[index],
        'note': note,
        'amount': amount,
      };
      await _db.saveLocalExpenses(_expenses);
      _safeNotify();
      return true;
    }
    return false;
  }

  Future<bool> updateClosingDay(int day) async {
    try {
      return await _service.updateConfig({'closing_day': day});
    } catch (e) {
      return false;
    }
  }
}
