import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/odoo_service_interface.dart';
import '../services/odoo_service_mock.dart';
import '../services/odoo_service_rpc.dart';
import '../services/database_service.dart';

class AuthProvider with ChangeNotifier {
  OdooService _odooService = OdooServiceRpc();
  bool _isAuthenticated = false;
  bool _isMock = false;
  Map<String, dynamic>? _userProfile;
  bool _isSessionOpen = false;
  bool _isCheckingSession = false;
  bool _needsRelogin = false;
  String? _lastErrorMessage;
  
  bool get needsRelogin => _needsRelogin;
  String? get lastErrorMessage => _lastErrorMessage;

  void clearError() {
    _lastErrorMessage = null;
    notifyListeners();
  }
  AuthProvider() {
    _loadInitialState();
  }

  final DatabaseService _db = DatabaseService();

  Future<void> _loadInitialState() async {
    final profile = _db.userProfile;
    if (profile != null && _db.sessionId != null) {
      _userProfile = profile;
      _isAuthenticated = true;
      _isMock = false; // If we have a profile from Hive, it's not mock
      _odooService = OdooServiceRpc();
      notifyListeners();
      await checkSessionStatus();
    }
  }

  double _lastClosingCash = 0.0;

  bool get isAuthenticated => _isAuthenticated;
  bool get isMock => _isMock;
  OdooService get odooService => _odooService;
  Map<String, dynamic>? get userProfile => _userProfile;
  bool get isSessionOpen => _isSessionOpen;
  bool get isCheckingSession => _isCheckingSession;
  double get lastClosingCash => _lastClosingCash;

  void toggleMock(bool value) {
    _isMock = value;
    _odooService = _isMock ? OdooServiceMock() : OdooServiceRpc();
    notifyListeners();
  }

  bool _isInitialCheckDone = false;
  bool get isInitialCheckDone => _isInitialCheckDone;

  Future<void> checkSessionStatus({bool force = false}) async {
    if (force || !_isInitialCheckDone) {
      _isCheckingSession = true;
      notifyListeners();
    }
    
    try {
      final status = await _odooService.getSessionStatus();
      _isSessionOpen = status['status'] == 'open' || status['status'] == 'success';
      _lastClosingCash = (status['last_closing_cash'] ?? 0).toDouble();
      _isInitialCheckDone = true;
    } catch (e) {
      _lastErrorMessage = e.toString();
      if (kDebugMode) print("Session status check failed: $e");
      if (e is SessionExpiredException) {
        _needsRelogin = true;
      }
      notifyListeners();
    } finally {
      _isCheckingSession = false;
      _safeNotify();
    }
  }

  Future<bool> login(
    String url,
    String db,
    String username,
    String password,
  ) async {
    _needsRelogin = false;
    notifyListeners();
    try {
      // Clear old session ID to ensure a clean login
      await _db.saveSessionId(null);
      
      final result = await _odooService.login(url, db, username, password);
      _userProfile = result;
      _isAuthenticated = true;
      _needsRelogin = false;
      
      // Give the server a moment to settle the new session ID
      await Future.delayed(const Duration(milliseconds: 500));
      
      await checkSessionStatus();
      _safeNotify();
      return true;
    } catch (e) {
      _lastErrorMessage = e.toString();
      if (kDebugMode) print("Login Error: $e");
      if (e is SessionExpiredException) {
        _needsRelogin = true;
      }
      notifyListeners();
      return false;
    }
  }

  Future<bool> openSession({double? cashStart}) async {
    try {
      final success = await _odooService.openSession(cashStart: cashStart);
      if (success) {
        _isSessionOpen = true; // Force local state to open
        _lastErrorMessage = null;
        _safeNotify();
        await checkSessionStatus(); // Still sync in background
      }
      return success;
    } catch (e) {
      _lastErrorMessage = e.toString();
      if (kDebugMode) print("Open Session Provider Error: $e");
      if (e is SessionExpiredException) {
        _needsRelogin = true;
      }
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>> closeSession({double? balance, List<Map<String, dynamic>>? stocks, String? supervisorPin, List<Map<String, dynamic>>? expenses}) async {
    try {
      final result = await _odooService.closeSession(balance: balance, stocks: stocks, supervisorPin: supervisorPin, expenses: expenses);
      if (result['status'] == 'closed') {
        _isSessionOpen = false;
        _safeNotify();
      }
      return result;
    } catch (e) {
      _lastErrorMessage = e.toString();
      if (e is SessionExpiredException) {
        _needsRelogin = true;
      }
      notifyListeners();
      return {'status': 'error', 'message': e.toString()};
    }
  }

  void logout() {
    _isAuthenticated = false;
    _userProfile = null;
    _isSessionOpen = false;
    _safeNotify();
  }

  void _safeNotify() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  Future<bool> validateAdminPin(String pin) async {
    try {
      return await _odooService.validateAdminPin(pin);
    } catch (e) {
      if (kDebugMode) print("Admin PIN validation error: $e");
      return false;
    }
  }
}
