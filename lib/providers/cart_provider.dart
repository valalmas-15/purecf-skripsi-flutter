import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../utils/app_config.dart';
import '../services/odoo_service_interface.dart';
import '../services/database_service.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

class CartProvider with ChangeNotifier {
  OdooService _odooService;
  final DatabaseService _db = DatabaseService();
  final _uuid = const Uuid();
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  int? _selectedCategoryId;
  bool _isLoadingProducts = false;
  Map<String, dynamic>? _userProfile;

  CartProvider(this._odooService) {
    _initConnectivity();
    _loadFromCache();
  }

  void initialize() {
    // Legacy support if called elsewhere
  }

  void _loadFromCache() {
    _products = _db.cachedProducts;
    _categories = _db.cachedCategories;
    if (kDebugMode) {
      print('DEBUG: Loaded ${_products.length} products and ${_categories.length} categories from Hive');
    }
    notifyListeners();
  }

  void _safeNotify() {
    WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
  }

  void update(OdooService newService, Map<String, dynamic>? userProfile) {
    _odooService = newService;
    _userProfile = userProfile;
  }

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isSyncing = false;

  void _initConnectivity() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        syncOfflineOrders();
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  Future<void> syncOfflineOrders() async {
    if (_isSyncing) {
      return;
    }
    final offlineOrders = _db.offlineOrders;
    if (offlineOrders.isEmpty) {
      return;
    }

    _isSyncing = true;
    if (kDebugMode) {
      print('Starting background sync for ${offlineOrders.length} orders...');
    }

    try {
      final result = await _odooService.syncOrders(offlineOrders);
      if (result['status'] == 'synced' ||
          result['status'] == 'success' ||
          result['status'] == 'finished') {
        await _db.clearOfflineOrders();
        if (kDebugMode) {
          print('Background sync successful.');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Background sync failed: $e');
      }
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  final List<Map<String, dynamic>> _cartItems = [];

  List<Map<String, dynamic>> get cartItems => _cartItems;
  List<Map<String, dynamic>> get products => _products;
  List<Map<String, dynamic>> get categories => _categories;
  int? get selectedCategoryId => _selectedCategoryId;
  bool get isLoadingProducts => _isLoadingProducts;

  List<Map<String, dynamic>> get filteredProducts {
    if (_selectedCategoryId == null) return _products;
    return _products
        .where((p) => p['categ_id'] == _selectedCategoryId)
        .toList();
  }

  void setCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  double get totalAmount {
    return _cartItems.fold(0.0, (sum, item) {
      return sum + (item['product']['list_price'] * item['quantity']);
    });
  }

  Future<void> syncProducts() async {
    _isLoadingProducts = true;
    _safeNotify();
    try {
      final result = await _odooService.syncProducts();
      if (result['status'] == 'success') {
        _products = List<Map<String, dynamic>>.from(result['products'] ?? []);
        _categories = List<Map<String, dynamic>>.from(
          result['categories'] ?? [],
        );
        if (kDebugMode) {
          print(
            'DEBUG: Received ${_products.length} products and ${_categories.length} categories from Odoo',
          );
        }
        // Save to cache
        await _db.cacheProducts(_products);
        await _db.cacheCategories(_categories);
      } else {
        if (kDebugMode) {
          print(
            'CartProvider syncProducts error status: ${result['status']} - ${result['message']}',
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('CartProvider syncProducts catch error: $e');
      }
    } finally {
      _isLoadingProducts = false;
      _safeNotify();
    }
  }

  void addToCart(
    Map<String, dynamic> product, {
    int quantity = 1,
    String? note,
  }) {
    final index = _cartItems.indexWhere(
      (item) => item['product']['id'] == product['id'] && item['note'] == note,
    );

    if (index >= 0) {
      _cartItems[index]['quantity'] += quantity;
    } else {
      _cartItems.add({'product': product, 'quantity': quantity, 'note': note});
    }
    _safeNotify();
  }

  void removeFromCart(Map<String, dynamic> product, {String? note}) {
    final index = _cartItems.indexWhere(
      (item) => item['product']['id'] == product['id'] && item['note'] == note,
    );

    if (index >= 0) {
      if (_cartItems[index]['quantity'] > 1) {
        _cartItems[index]['quantity'] -= 1;
      } else {
        _cartItems.removeAt(index);
      }
      _safeNotify();
    }
  }

  void clearCart() {
    _cartItems.clear();
    _safeNotify();
  }

  Future<Map<String, dynamic>> checkout({
    String? paymentMethod,
    double? nominal,
    double? kembalian,
    String? orderType,
    int? plastic1Cup,
    int? plastic2Cup,
    int? plasticFood,
  }) async {
    if (_cartItems.isEmpty) {
      return {'status': 'error', 'message': 'Cart is empty'};
    }

    final orderData = {
      'x_offline_id': _uuid.v4(),
      'lines': _cartItems
          .map(
            (item) => [
              0,
              0,
              {
                'product_id': item['product']['id'],
                'qty': item['quantity'],
                'price_unit': item['product']['list_price'],
                'price_subtotal':
                    (item['quantity'] as num) * (item['product']['list_price'] as num),
                'price_subtotal_incl':
                    (item['quantity'] as num) * (item['product']['list_price'] as num),
                'x_note': item['note'],
              },
            ],
          )
          .toList(),
      'amount_total': totalAmount,
      'amount_tax': 0.0,
      'amount_paid': totalAmount,
      'amount_return': 0.0,
      'x_payment_method': paymentMethod,
      'x_nominal': nominal,
      'x_kembalian': kembalian,
      'x_order_type': orderType,
      'x_plastic_1cup': plastic1Cup,
      'x_plastic_2cup': plastic2Cup,
      'x_plastic_food': plasticFood,
      'x_cashier': _userProfile?['name'],
      'user_id': _userProfile?['uid'],
      'date_order': DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now().toUtc()),
    };

    // Stock reduction for plastic bags (Takeaway only)
    final List<Map<String, dynamic>> plasticUsage = [];
    if (orderType == 'Takeaway') {
      if ((plastic1Cup ?? 0) > 0) {
        plasticUsage.add({
          'product_id': AppConfig.plastic1CupId,
          'quantity': -(plastic1Cup ?? 0).toDouble(),
          'name': 'Plastik Minuman 1 Cup',
        });
      }
      if ((plastic2Cup ?? 0) > 0) {
        plasticUsage.add({
          'product_id': AppConfig.plastic2CupId,
          'quantity': -(plastic2Cup ?? 0).toDouble(),
          'name': 'Plastik Minuman 2 Cup',
        });
      }
      if ((plasticFood ?? 0) > 0) {
        plasticUsage.add({
          'product_id': AppConfig.plasticFoodId,
          'quantity': -(plasticFood ?? 0).toDouble(),
          'name': 'Plastik Makanan',
        });
      }
    }

    try {
      // 1. Sync the order
      final result = await _odooService.syncOrders([orderData]);

      // 2. If successful, record plastic usage if any
      if ((result['status'] == 'synced' ||
              result['status'] == 'success' ||
              result['status'] == 'finished') &&
          plasticUsage.isNotEmpty) {
        try {
          await _odooService.stockIncoming(plasticUsage);
        } catch (e) {
          if (kDebugMode) print('Failed to record plastic usage: $e');
          // We don't fail the whole checkout if only plastic stock update fails
        }
      }

      // If Odoo returns 'finished' with results list, check the first result for errors
      if (result['status'] == 'finished' &&
          result['results'] != null &&
          (result['results'] as List).isNotEmpty) {
        final firstResult = result['results'][0];
        if (firstResult['status'] == 'error') {
          return {
            'status': 'error',
            'message': firstResult['message'] ?? 'Gagal sinkronisasi ke Odoo.',
          };
        }
      }

      if (result['status'] == 'synced' ||
          result['status'] == 'success' ||
          result['status'] == 'finished') {
        clearCart();
        // Refresh products to update BoM/quota
        // Added 1s delay to give Odoo time to process stock moves in the background
        await Future.delayed(const Duration(seconds: 1));
        await syncProducts();
      }
      return result;
    } catch (e) {
      // Offline handling: save to Hive
      await _db.saveOfflineOrder(orderData);
      clearCart();
      return {
        'status': 'offline',
        'message':
            'Order disimpan offline. Akan disinkronkan otomatis saat online.',
      };
    }
  }
}
