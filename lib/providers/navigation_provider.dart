import 'package:flutter/material.dart';

class NavigationProvider with ChangeNotifier {
  int _homeIndex = 0;
  int _inventoryTabIndex = 0;

  int get homeIndex => _homeIndex;
  int get inventoryTabIndex => _inventoryTabIndex;

  void setHomeIndex(int index) {
    _homeIndex = index;
    notifyListeners();
  }

  void setInventoryTabIndex(int index) {
    _inventoryTabIndex = index;
    notifyListeners();
  }

  void navigateToInventoryOpname() {
    setHomeIndex(4);
  }

  void navigateToFinance() {
    setHomeIndex(3);
  }
}
