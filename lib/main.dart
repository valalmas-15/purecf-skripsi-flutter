import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/settings_provider.dart';
import 'services/odoo_service_mock.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

import 'dart:async'; // Add import

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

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
                    ..update(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, DashboardProvider>(
              create: (context) => DashboardProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  previous ?? DashboardProvider(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, InventoryProvider>(
              create: (context) => InventoryProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  previous ?? InventoryProvider(auth.odooService),
            ),
            ChangeNotifierProxyProvider<AuthProvider, SettingsProvider>(
              create: (context) => SettingsProvider(OdooServiceMock()),
              update: (_, auth, previous) =>
                  previous ?? SettingsProvider(auth.odooService),
            ),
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
