import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;
  final Map<String, dynamic> _memoryCache = {};

  Future<void> init() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'app_cache.db');

    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute(
          'CREATE TABLE cache_store (key TEXT PRIMARY KEY, value TEXT)'
        );
      },
    );

    // Load everything into memory for synchronous access
    final List<Map<String, dynamic>> records = await _db!.query('cache_store');
    for (var record in records) {
      final key = record['key'] as String;
      final value = record['value'] as String;
      try {
        _memoryCache[key] = jsonDecode(value);
      } catch (e) {
        _memoryCache[key] = value;
      }
    }
  }

  Future<void> _setValue(String key, dynamic value) async {
    _memoryCache[key] = value;
    if (_db != null) {
      final String strValue = value is String ? value : jsonEncode(value);
      await _db!.insert(
        'cache_store',
        {'key': key, 'value': strValue},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  dynamic _getValue(String key) {
    return _memoryCache[key];
  }

  Future<void> _deleteValue(String key) async {
    _memoryCache.remove(key);
    if (_db != null) {
      await _db!.delete('cache_store', where: 'key = ?', whereArgs: [key]);
    }
  }

  // ── Settings & Session ───────────────────────────────────────────────────
  Future<void> saveSessionId(String? sessionId) async {
    if (sessionId == null) return _deleteValue('session_id');
    await _setValue('session_id', sessionId);
  }

  String? get sessionId => _getValue('session_id') as String?;

  Future<void> saveCookies(String? cookies) async {
    if (cookies == null) return _deleteValue('full_cookies');
    await _setValue('full_cookies', cookies);
  }

  String? get cookies => _getValue('full_cookies') as String?;

  Future<void> saveBaseUrl(String? url) async {
    if (url == null) return _deleteValue('base_url');
    await _setValue('base_url', url);
  }

  String? get baseUrl => _getValue('base_url') as String?;

  Future<void> saveUser(Map<String, dynamic> userData) async {
    await _setValue('user_profile', userData);
  }

  Map<String, dynamic>? get userProfile {
    final data = _getValue('user_profile');
    return data != null ? Map<String, dynamic>.from(data) : null;
  }

  Future<void> saveCredentials(String username, String password, String db) async {
    await _setValue('login_username', username);
    await _setValue('login_password', password);
    await _setValue('login_db', db);
  }

  Map<String, String>? get credentials {
    final u = _getValue('login_username');
    final p = _getValue('login_password');
    final d = _getValue('login_db');
    if (u != null && p != null && d != null) {
      return {'username': u.toString(), 'password': p.toString(), 'db': d.toString()};
    }
    return null;
  }

  Future<void> clearCredentials() async {
    await _deleteValue('login_username');
    await _deleteValue('login_password');
    await _deleteValue('login_db');
    await _deleteValue('session_id');
  }

  Future<void> saveAdminPinHash(String hash) async {
    await _setValue('admin_pin_hash', hash);
  }

  String? get adminPinHash => _getValue('admin_pin_hash') as String?;

  // ── Products ─────────────────────────────────────────────────────────────
  Future<void> cacheProducts(List<dynamic> products) async {
    await _setValue('products', products);
  }

  List<Map<String, dynamic>> get cachedProducts {
    final data = _getValue('products') as List<dynamic>?;
    if (data == null) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ── Categories ───────────────────────────────────────────────────────────
  Future<void> cacheCategories(List<dynamic> categories) async {
    await _setValue('categories', categories);
  }

  List<Map<String, dynamic>> get cachedCategories {
    final data = _getValue('categories') as List<dynamic>?;
    if (data == null) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ── Orders (Offline Sync) ────────────────────────────────────────────────
  Future<void> saveOfflineOrder(Map<String, dynamic> order) async {
    final List<dynamic> current = _getValue('offline_orders') as List<dynamic>? ?? [];
    current.add(order);
    await _setValue('offline_orders', current);
  }

  List<Map<String, dynamic>> get offlineOrders {
    final data = _getValue('offline_orders') as List<dynamic>?;
    if (data == null) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> removeOfflineOrder(int index) async {
    final List<dynamic> current = _getValue('offline_orders') as List<dynamic>? ?? [];
    if (index >= 0 && index < current.length) {
      current.removeAt(index);
      await _setValue('offline_orders', current);
    }
  }

  Future<void> clearOfflineOrders() async {
    await _deleteValue('offline_orders');
  }

  // ── Ingredients ──────────────────────────────────────────────────────────
  Future<void> cacheIngredients(List<dynamic> items) async {
    await _setValue('ingredients', items);
  }

  List<Map<String, dynamic>> get cachedIngredients {
    final data = _getValue('ingredients') as List<dynamic>?;
    if (data == null) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ── Dashboard ────────────────────────────────────────────────────────────
  Future<void> cacheFinancialData(Map<String, dynamic> data) async {
    await _setValue('financial_report', data);
  }

  Map<String, dynamic>? get cachedFinancialData {
    final data = _getValue('financial_report');
    return data != null ? Map<String, dynamic>.from(data as Map) : null;
  }

  // ── History ──────────────────────────────────────────────────────────────
  Future<void> cacheHistory(List<dynamic> orders) async {
    await _setValue('history', orders);
  }

  List<Map<String, dynamic>> get cachedHistory {
    final data = _getValue('history') as List<dynamic>?;
    if (data == null) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ── Expenses (Local Session) ─────────────────────────────────────────────
  Future<void> saveLocalExpenses(List<Map<String, dynamic>> expenses) async {
    await _setValue('local_expenses', expenses);
  }

  List<Map<String, dynamic>> get localExpenses {
    final data = _getValue('local_expenses') as List<dynamic>?;
    if (data == null) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> clearLocalExpenses() async {
    await _deleteValue('local_expenses');
  }
}
