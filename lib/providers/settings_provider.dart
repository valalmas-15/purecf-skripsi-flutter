import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/odoo_service_interface.dart';

class SettingsProvider with ChangeNotifier {
  final OdooService _service;

  SettingsProvider(this._service) {
    _loadFromPrefs();
  }

  String _serverUrl = '';
  String _dbName = '';
  String _port = '8069';
  bool _isSyncing = false;
  bool _isSaving = false;
  String? _lastSyncTime;
  List<Map<String, dynamic>> _errorLogs = [];
  bool _isLoadingLogs = false;
  String? _statusMessage;
  bool _statusIsError = false;
  // Printer
  String? _printerName;
  String? _printerUrl;

  String get serverUrl => _serverUrl;
  String get dbName => _dbName;
  String get port => _port;
  bool get isSyncing => _isSyncing;
  bool get isSaving => _isSaving;
  String? get lastSyncTime => _lastSyncTime;
  List<Map<String, dynamic>> get errorLogs => _errorLogs;
  bool get isLoadingLogs => _isLoadingLogs;
  String? get statusMessage => _statusMessage;
  bool get statusIsError => _statusIsError;
  String? get printerName => _printerName;
  String? get printerUrl => _printerUrl;

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString('odoo_server_url') ?? '';
    _dbName = prefs.getString('odoo_db_name') ?? '';
    _port = prefs.getString('odoo_port') ?? '8069';
    _lastSyncTime = prefs.getString('last_sync_time');
    _printerName = prefs.getString('printer_name');
    _printerUrl = prefs.getString('printer_url');
    notifyListeners();
  }

  Future<bool> saveSettings({
    required String url,
    required String db,
    required String port,
  }) async {
    _isSaving = true;
    _statusMessage = null;
    notifyListeners();
    try {
      final ok = await _service.saveServerConfig({
        'url': url,
        'db': db,
        'port': port,
      });
      if (ok) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('odoo_server_url', url);
        await prefs.setString('odoo_db_name', db);
        await prefs.setString('odoo_port', port);
        _serverUrl = url;
        _dbName = db;
        _port = port;
        _statusMessage = 'Konfigurasi berhasil disimpan.';
        _statusIsError = false;
      }
      return ok;
    } catch (e) {
      _statusMessage = 'Gagal menyimpan: ${e.toString()}';
      _statusIsError = true;
      if (kDebugMode) print('SettingsProvider saveSettings error: $e');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> syncNow() async {
    _isSyncing = true;
    _statusMessage = null;
    notifyListeners();
    try {
      final ok = await _service.syncMasterData();
      if (ok) {
        final now = DateTime.now();
        final timestamp =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
        _lastSyncTime = timestamp;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_sync_time', timestamp);
        _statusMessage = 'Sinkronisasi berhasil.';
        _statusIsError = false;
      } else {
        _statusMessage = 'Sinkronisasi gagal.';
        _statusIsError = true;
      }
      return ok;
    } catch (e) {
      _statusMessage = 'Error: ${e.toString()}';
      _statusIsError = true;
      if (kDebugMode) print('SettingsProvider syncNow error: $e');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> loadErrorLogs() async {
    _isLoadingLogs = true;
    notifyListeners();
    try {
      _errorLogs = await _service.fetchErrorLogs();
    } catch (e) {
      if (kDebugMode) print('SettingsProvider loadErrorLogs error: $e');
    } finally {
      _isLoadingLogs = false;
      notifyListeners();
    }
  }

  void clearStatusMessage() {
    _statusMessage = null;
    notifyListeners();
  }

  Future<void> savePrinter({required String name, required String url}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('printer_name', name);
    await prefs.setString('printer_url', url);
    _printerName = name;
    _printerUrl = url;
    notifyListeners();
  }

  Future<void> clearPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('printer_name');
    await prefs.remove('printer_url');
    _printerName = null;
    _printerUrl = null;
    notifyListeners();
  }
}
