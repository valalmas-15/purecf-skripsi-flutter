import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';

class FinanceProvider with ChangeNotifier {
  OdooService _service;

  FinanceProvider(this._service);

  void update(OdooService newService) => _service = newService;

  List<Map<String, dynamic>> _closings = [];
  int _closingDay = 25;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;

  List<Map<String, dynamic>> get closings => _closings;
  int get closingDay => _closingDay;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;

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
