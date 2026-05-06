import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'simulator_wrapper.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/history_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/finance_provider.dart';
import 'services/odoo_service_mock.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'services/database_service.dart';
import 'dart:async';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await DatabaseService().init();

      ErrorWidget.builder = (FlutterErrorDetails details) {
        return MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 50,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Application Error',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      details.exceptionAsString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      details.stack.toString(),
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      };

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthProvider()),
            ChangeNotifierProxyProvider<AuthProvider, CartProvider>(
              create: (context) => CartProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  (previous ?? CartProvider(OdooServiceMock()))
                    ..update(auth.odooService, auth.userProfile),
            ),
            ChangeNotifierProxyProvider<AuthProvider, DashboardProvider>(
              create: (context) => DashboardProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  (previous ?? DashboardProvider(OdooServiceMock()))
                    ..update(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, InventoryProvider>(
              create: (context) => InventoryProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  (previous ?? InventoryProvider(OdooServiceMock()))
                    ..update(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, SettingsProvider>(
              create: (context) => SettingsProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  (previous ?? SettingsProvider(OdooServiceMock()))
                    ..update(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, HistoryProvider>(
              create: (context) => HistoryProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  (previous ?? HistoryProvider(OdooServiceMock()))
                    ..update(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, FinanceProvider>(
              create: (context) => FinanceProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  (previous ?? FinanceProvider(OdooServiceMock()))
                    ..update(auth.odooService),
            ),
            ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ],
          child: const MyApp(),
        ),
      );
    },
    (error, stackTrace) {
      // In strict mode or worse case, we might want to render a simpler error app here if possible
      // But usually ErrorWidget covers build errors. usage of runZonedGuarded covers async errors.
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Pure',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return SimulatorWrapper(
          isLandscape: true,
          child: child ?? const SizedBox(),
        );
      },
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return auth.isAuthenticated
              ? const HomeScreen()
              : const LoginScreen();
        },
      ),
    );
  }
}
