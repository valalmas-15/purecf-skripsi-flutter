import 'package:flutter/foundation.dart';
import '../services/odoo_service_interface.dart';

class CartProvider with ChangeNotifier {
  OdooService _odooService; // Remove final

  CartProvider(this._odooService);

  void update(OdooService newService) {
    _odooService = newService;
  }

  final List<Map<String, dynamic>> _cartItems = [];

  List<Map<String, dynamic>> get cartItems => _cartItems;

  double get totalAmount {
    return _cartItems.fold(0.0, (sum, item) {
      return sum + (item['product']['price'] * item['quantity']);
    });
  }

  void addToCart(
    Map<String, dynamic> product, {
    int quantity = 1,
    String? note,
  }) {
    // Check if product with same note exists
    final index = _cartItems.indexWhere(
      (item) => item['product']['id'] == product['id'] && item['note'] == note,
    );

    if (index >= 0) {
      _cartItems[index]['quantity'] += quantity;
    } else {
      _cartItems.add({'product': product, 'quantity': quantity, 'note': note});
    }
    notifyListeners();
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
      notifyListeners();
    }
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  Future<int> submitOrder({
    String? paymentMethod,
    double? nominal,
    double? kembalian,
  }) async {
    if (_cartItems.isEmpty) return 0;

    final orderData = {
      'table_id': null,
      'lines': _cartItems
          .map(
            (item) => {
              'product_id': item['product']['id'],
              'qty': item['quantity'],
              'price_unit': item['product']['price'],
              'note': item['note'],
            },
          )
          .toList(),
      if (nominal != null) ...{'nominal': nominal},
      if (kembalian != null) ...{'kembalian': kembalian},
    };

    final orderId = await _odooService.createOrder(
      orderData,
      paymentMethod: paymentMethod,
      nominal: nominal,
      kembalian: kembalian,
    );
    if (orderId > 0) {
      clearCart();
    }
    return orderId;
  }
}
