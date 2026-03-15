import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';

class InventoryProvider with ChangeNotifier {
  final OdooService _service;

  InventoryProvider(this._service);

  List<Map<String, dynamic>> _rawMaterials = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;
  String? _successMessage;

  List<Map<String, dynamic>> get rawMaterials => _rawMaterials;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  String? get successMessage => _successMessage;

  Future<void> loadMaterials() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _rawMaterials = await _service.fetchRawMaterials();
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('InventoryProvider loadMaterials error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addStockReceiving(Map<String, dynamic> data) async {
    _isSubmitting = true;
    _error = null;
    _successMessage = null;
    notifyListeners();
    try {
      final ok = await _service.createStockReceiving(data);
      if (ok) {
        _successMessage = 'Stok masuk berhasil dicatat.';
        await loadMaterials(); // refresh
      }
      return ok;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('InventoryProvider addStockReceiving error: $e');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> submitOpname(List<Map<String, dynamic>> counts) async {
    _isSubmitting = true;
    _error = null;
    _successMessage = null;
    notifyListeners();
    try {
      final ok = await _service.performStockOpname(counts);
      if (ok) {
        _successMessage = 'Stock opname berhasil disimpan.';
        await loadMaterials();
      }
      return ok;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('InventoryProvider submitOpname error: $e');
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
