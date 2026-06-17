import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'odoo_service_interface.dart';
import 'database_service.dart';
import '../utils/app_config.dart';
import 'package:flutter/foundation.dart';

class OdooServiceRpc implements OdooService {
  final DatabaseService _db = DatabaseService();
  String _baseUrl = '';
  
  // Mutex lock to prevent parallel requests from causing session rotation conflicts
  Future? _requestLock;

  OdooServiceRpc() {
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    _baseUrl = _db.baseUrl ?? AppConfig.odooUrl;
  }

  Future<dynamic> _call(String path, Map<String, dynamic> params) async {
    // Ensure baseUrl is loaded
    if (_baseUrl.isEmpty) {
      await _loadConfig();
    }

    // Wait for previous request to finish to ensure we have the latest session ID
    while (_requestLock != null) {
      try {
        await _requestLock;
      } catch (_) {
        // Ignore errors from previous requests, we just wait for them to finish
      }
    }
    
    final completer = Completer<dynamic>();
    _requestLock = completer.future;

    try {
      final result = await _executeCall(path, params);
      completer.complete(result);
      return result;
    } catch (e) {
      completer.completeError(e);
      rethrow;
    } finally {
      _requestLock = null;
    }
  }

  Future<dynamic> _executeCall(String path, Map<String, dynamic> params, {bool isRetry = false}) async {
    final url = Uri.parse('$_baseUrl$path');
    final sessionId = _db.sessionId;
    final storedCookies = _db.cookies;
    final isAuthPath = path.contains('/auth');
    final db = AppConfig.odooDb;

    final headers = {
      'Content-Type': 'application/json',
      'User-Agent': 'PurePOS/1.0 (Macintosh; Intel Mac OS X 10_15_7) Flutter/3.0',
      if (sessionId != null && !isAuthPath) 'X-Openerp-Session-Id': sessionId,
      if (storedCookies != null && !isAuthPath) 'Cookie': storedCookies,
      // Fallback if full cookies not available but session_id is
      if (storedCookies == null && sessionId != null && !isAuthPath) 
        'Cookie': 'session_id=$sessionId',
    };

    final body = jsonEncode({
      'jsonrpc': '2.0',
      'method': 'call',
      'params': {
        ...params,
        if (sessionId != null && !isAuthPath) 'session_id': sessionId,
        if (!isAuthPath) 'db': db,
      },
    });

    final response = await http.post(url, headers: headers, body: body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      // Capture ALL cookies if present
      final setCookie = response.headers['set-cookie'];
      if (setCookie != null && data['error'] == null) {
        if (kDebugMode) print("Captured new cookies: $setCookie");
        await _db.saveCookies(setCookie);
        
        // Also extract and save session_id specifically for headers/params
        if (setCookie.contains('session_id=')) {
          final match = RegExp(r'session_id=([^;]+)').firstMatch(setCookie);
          if (match != null) {
            final newSessionId = match.group(1);
            if (newSessionId != null && newSessionId.isNotEmpty && newSessionId != sessionId) {
              await _db.saveSessionId(newSessionId);
            }
          }
        }
      }

      if (data['error'] != null) {
        final errorData = data['error']['data'] ?? {};
        final traceback = errorData['debug'] ?? errorData['traceback'] ?? '';
        final message = data['error']['message'] ?? 'Odoo Error';
        
        final fullErrorMessage = traceback.toString().isNotEmpty 
            ? "$message\n\nDetail:\n${traceback.toString()}"
            : message.toString();

        final messageStr = message.toString();
        
        if (messageStr.toLowerCase().contains('session expired')) {
          if (!isRetry) {
            final creds = _db.credentials;
            if (creds != null) {
              try {
                if (kDebugMode) print("Attempting silent re-login for: ${creds['username']}");
                // Try to login again silently
                await login(_baseUrl, creds['db'] ?? db, creds['username']!, creds['password']!);
                
                // Give Odoo/Cloudflare a moment to propagate the session
                await Future.delayed(const Duration(milliseconds: 500));
                
                if (kDebugMode) print("Silent re-login successful. Retrying original call: $path");
                // Retry the original call
                return await _executeCall(path, params, isRetry: true);
              } catch (e) {
                if (kDebugMode) print("Silent re-login failed: $e");
                // Re-login failed, rethrow original error
              }
            }
          }
          throw SessionExpiredException();
        }
        throw Exception(fullErrorMessage);
      }
      if (data['result'] is Map && data['result']['status'] == 'error') {
        throw Exception(data['result']['message'] ?? 'Unknown Error');
      }
      return data['result'];
    } else {
      throw Exception('HTTP Error: ${response.statusCode}');
    }
  }

  @override
  Future<Map<String, dynamic>> login(
      String url, String db, String username, String password) async {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    await _db.saveBaseUrl(_baseUrl);

    final result = await _executeCall('/api/purecf/auth', {
      'db': db,
      'login': username,
      'password': password,
    });

    // Save profile and credentials
    // Note: session_id is already saved by _executeCall's cookie logic if present in headers
    if (result['uid'] != null || result['session_id'] != null) {
      if (result['session_id'] != null) {
        await _db.saveSessionId(result['session_id']);
      }
      await _db.saveUser(result);
      await _db.saveCredentials(username, password, db);

      // If this is an admin, store their PIN hash if provided
      if ((result['role'] == 'admin' || result['role'] == 'manager' || result['role'] == 'supervisor' || result['role'] == 'owner') && result['admin_pin'] != null) {
        final bytes = utf8.encode(result['admin_pin'].toString());
        final hash = sha256.convert(bytes).toString();
        await _db.saveAdminPinHash(hash);
      }
    }

    return Map<String, dynamic>.from(result);
  }

  @override
  Future<bool> validateAdminPin(String pin) async {
    // 1. Check local hash first for offline/speed
    final localHash = _db.adminPinHash;
    final inputHash = sha256.convert(utf8.encode(pin)).toString();

    if (localHash != null && localHash == inputHash) {
      return true;
    }

    // 2. Fallback to API check if online
    try {
      final result = await _call('/api/purecf/admin_validate', {
        'pin': pin,
      });
      if (result['status'] == 'success') {
        // Update local hash if valid
        await _db.saveAdminPinHash(inputHash);
        return true;
      }
    } catch (_) {
      // Offline or error
    }
    return false;
  }

  @override
  Future<Map<String, dynamic>> getSessionStatus() async {
    try {
      final result = await _call('/api/purecf/session/status', {});
      if (kDebugMode) print("Session Status API Result: $result");
      return Map<String, dynamic>.from(result);
    } catch (e) {
      if (kDebugMode) print("Get Session Status Error: $e");
      return {'status': 'unknown', 'last_closing_cash': 0.0};
    }
  }

  @override
  Future<bool> openSession({double? cashStart}) async {
    final result = await _call('/api/purecf/session/open', {
      'cash_start': ?cashStart,
    });
    
    if (kDebugMode) print("Open Session API Result: $result");
    
    if (result is Map) {
      final status = result['status']?.toString();
      final message = result['message']?.toString() ?? '';
      
      // If it's already open, that's a SUCCESS for us
      if (status == 'open' || 
          result['result'] == 'ok' || 
          result.containsKey('id') ||
          message.contains('Another session is already opened')) {
        return true;
      }
    }
    
    return result == true;
  }

  @override
  Future<Map<String, dynamic>> closeSession({double? balance, List<Map<String, dynamic>>? stocks, String? supervisorPin, List<Map<String, dynamic>>? expenses}) async {
    final result = await _call('/api/purecf/session/close', {
      'balance': ?balance,
      'stocks': ?stocks,
      'supervisor_pin': ?supervisorPin,
      'expenses': ?expenses,
    });
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<bool> inputStoreExpense(double amount, String note) async {
    final result = await _call('/api/purecf/expense/create', {
      'amount': amount,
      'note': note,
    });
    return result['status'] == 'success';
  }

  @override
  Future<bool> deleteStoreExpense(int index) async {
    final result = await _call('/api/purecf/expense/delete', {
      'index': index,
    });
    return result['status'] == 'success';
  }

  @override
  Future<bool> updateStoreExpense(int index, double amount, String note) async {
    final result = await _call('/api/purecf/expense/update', {
      'index': index,
      'amount': amount,
      'note': note,
    });
    return result['status'] == 'success';
  }

  @override
  Future<Map<String, dynamic>> syncProducts() async {
    final result = await _call('/api/purecf/sync_products', {});
    
    if (result is Map && result['products'] is List) {
      final products = List<Map<String, dynamic>>.from(result['products']);
      if (products.isNotEmpty) {
        await _db.cacheProducts(products);
      }
    }
    
    return Map<String, dynamic>.from(result is Map ? result : {'products': [], 'categories': []});
  }

  @override
  Future<Map<String, dynamic>> syncOrders(List<Map<String, dynamic>> orders) async {
    final result = await _call('/api/purecf/sync_orders', {
      'orders': orders,
    });
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchHistory() async {
    final result = await _call('/api/purecf/history', {});
    if (result is Map && result['orders'] is List) {
      return List<Map<String, dynamic>>.from(result['orders']);
    } else if (result is List) {
      return List<Map<String, dynamic>>.from(result);
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> data) async {
    final result = await _call('/api/purecf/create_product', data);
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<Map<String, dynamic>> getProductDetails(int productId) async {
    final result = await _call('/api/purecf/get_product_details', {
      'product_id': productId,
    });
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<Map<String, dynamic>> updateProductDetails({
    required int productId,
    required String name,
    required double price,
    required int categoryId,
    required List<Map<String, dynamic>> resep,
  }) async {
    final result = await _call('/api/purecf/update_product_details', {
      'product_id': productId,
      'name': name,
      'price': price,
      'category_id': categoryId,
      'resep': resep,
    });
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<List<Map<String, dynamic>>> syncIngredients() async {
    final result = await _call('/api/purecf/sync_ingredients', {});
    List<Map<String, dynamic>> items = [];
    
    if (result is List) {
      items = List<Map<String, dynamic>>.from(result);
    } else if (result is Map && result['ingredients'] is List) {
      items = List<Map<String, dynamic>>.from(result['ingredients']);
    }
    
    if (items.isNotEmpty) {
      await _db.cacheIngredients(items);
    }
    return items;
  }

  @override
  Future<Map<String, dynamic>> updateStock(Map<String, dynamic> data) async {
    final result = await _call('/api/purecf/update_stock', data);
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<bool> stockIncoming(List<Map<String, dynamic>> items) async {
    final result = await _call('/api/purecf/stock/incoming', {
      'items': items,
    });
    return result['status'] == 'success';
  }

  @override
  Future<Map<String, dynamic>> getFinancialReport({String? dateFrom, String? dateTo, String? configId}) async {
    final result = await _call('/api/purecf/report/financial', {
      'date_from': dateFrom,
      'date_to': dateTo,
      if (configId != null) 'config_id': configId,
    });
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<List<String>> fetchSessionDates() async {
    final result = await _call('/api/purecf/report/session_dates', {});
    return List<String>.from(result['dates'] ?? []);
  }

  @override
  Future<Map<String, dynamic>> getAnnualReport() async {
    final result = await _call('/api/purecf/report/annual', {});
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    final result = await _call('/api/purecf/history/audit_logs', {});
    if (result is List) {
      return List<Map<String, dynamic>>.from(result);
    }
    return [];
  }

  @override
  Future<bool> revertAction(int logId) async {
    final result = await _call('/api/purecf/history/revert', {
      'log_id': logId,
    });
    return result['status'] == 'success';
  }

  @override
  Future<bool> updateConfig(Map<String, dynamic> config) async {
    final result = await _call('/api/purecf/report/config', config);
    return result['status'] == 'success';
  }

  @override
  Future<bool> finalizeMonthlyClose({int? year, int? month, String? dateFrom, String? dateTo, String? adminPin}) async {
    final result = await _call('/api/purecf/finance/close_month', {
      'year': year ?? DateTime.now().year,
      'month': month ?? DateTime.now().month,
      'date_from': dateFrom ?? DateTime.now().toIso8601String().split('T')[0],
      'date_to': dateTo ?? DateTime.now().toIso8601String().split('T')[0],
      'admin_pin': adminPin,
    });
    return result['status'] == 'success';
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMonthlyClosings() async {
    final result = await _call('/api/purecf/finance/closings', {});
    if (result is Map && result['closings'] is List) {
      return List<Map<String, dynamic>>.from(result['closings']);
    }
    return [];
  }

  @override
  Future<int> getClosingDay() async {
    final result = await _call('/api/purecf/finance/config', {});
    return result['closing_day'] ?? 25;
  }

  @override
  Future<bool> updateClosingDay(int day) async {
    final result = await _call('/api/purecf/finance/config/update', {
      'closing_day': day,
    });
    return result['status'] == 'success';
  }

  @override
  Future<bool> updateRecord(String model, int resId, Map<String, dynamic> vals, {String? pin}) async {
    final result = await _call('/api/purecf/update_record', {
      'model': model,
      'res_id': resId,
      'vals': vals,
      'pin': pin,
    });
    return result['status'] == 'success';
  }

  @override
  Future<bool> saveServerConfig(Map<String, dynamic> config) async {
    _baseUrl = config['url'];
    return true;
  }
}
