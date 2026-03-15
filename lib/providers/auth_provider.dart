import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';
import '../services/odoo_service_mock.dart';
// import '../services/odoo_service_rpc.dart'; // To be implemented

class AuthProvider with ChangeNotifier {
  OdooService _odooService = OdooServiceMock(); // Default to Mock for now
  bool _isAuthenticated = false;
  bool _isMock = true;

  bool get isAuthenticated => _isAuthenticated;
  bool get isMock => _isMock;
  OdooService get odooService => _odooService;

  void toggleMock(bool value) {
    _isMock = value;
    if (_isMock) {
      _odooService = OdooServiceMock();
    } else {
      // _odooService = OdooServiceRpc(); // TODO: Implement RPC service
      // For now, if they switch off mock, we just fallback to mock or throw error
      if (kDebugMode) {
        print("Real Odoo Service not implemented yet, reverting to Mock");
      }
      _odooService = OdooServiceMock();
      _isMock = true; // Revert
    }
    notifyListeners();
  }

  Future<bool> login(
    String url,
    String db,
    String username,
    String password,
  ) async {
    try {
      final success = await _odooService.authenticate(
        url,
        db,
        username,
        password,
      );
      _isAuthenticated = success;
      notifyListeners();
      return success;
    } catch (e) {
      if (kDebugMode) {
        print("Login Error: $e");
      }
      return false;
    }
  }

  void logout() {
    _isAuthenticated = false;
    notifyListeners();
  }
}
