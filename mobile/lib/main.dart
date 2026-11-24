import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/history_provider.dart';
import 'providers/monitoring_provider.dart';
import 'providers/node_provider.dart';
import 'providers/server_config_provider.dart';
import 'providers/stats_provider.dart';
import 'repositories/node_repository.dart';
import 'repositories/telemetry_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/pin_lock_screen.dart';
import 'screens/auth/pin_setup_screen.dart';
import 'screens/main_screen.dart';
import 'services/storage_service.dart';
import 'utils/agro_theme.dart';
import 'widgets/session_inactivity_wrapper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = StorageService();

  runApp(
    MultiProvider(
      providers: [
        // Proveedor de persistencia de configuración de servidor local
        ChangeNotifierProvider(
          create: (_) => ServerConfigProvider(storageService),
        ),

        // Proveedor de autenticación, sesión única y PIN de 6 dígitos
        ChangeNotifierProxyProvider<ServerConfigProvider, AuthProvider>(
          create: (ctx) => AuthProvider(
            storageService,
            ctx.read<ServerConfigProvider>().apiService,
          ),
          update: (_, serverProv, authProv) {
            if (authProv != null) {
              authProv.updateApiService(serverProv.apiService);
              return authProv;
            }
            return AuthProvider(storageService, serverProv.apiService);
          },
        ),

        // Repositorios dependientes del ApiService activo
        ProxyProvider<ServerConfigProvider, NodeRepository>(
          update: (_, serverProv, __) => NodeRepository(serverProv.apiService),
        ),
        ProxyProvider<ServerConfigProvider, TelemetryRepository>(
          update: (_, serverProv, __) => TelemetryRepository(serverProv.apiService),
        ),

        // Proveedores de Estado Reactivo
        ChangeNotifierProxyProvider<NodeRepository, NodeProvider>(
          create: (ctx) => NodeProvider(ctx.read<NodeRepository>()),
          update: (_, repo, prev) => prev ?? NodeProvider(repo),
        ),
        ChangeNotifierProxyProvider<TelemetryRepository, MonitoringProvider>(
          create: (ctx) => MonitoringProvider(ctx.read<TelemetryRepository>()),
          update: (_, repo, prev) => prev ?? MonitoringProvider(repo),
        ),
        ChangeNotifierProxyProvider<TelemetryRepository, HistoryProvider>(
          create: (ctx) => HistoryProvider(ctx.read<TelemetryRepository>()),
          update: (_, repo, prev) => prev ?? HistoryProvider(repo),
        ),
        ChangeNotifierProxyProvider<TelemetryRepository, StatsProvider>(
          create: (ctx) => StatsProvider(ctx.read<TelemetryRepository>()),
          update: (_, repo, prev) => prev ?? StatsProvider(repo),
        ),
      ],
      child: const AgriSmartApp(),
    ),
  );
}

class AgriSmartApp extends StatelessWidget {
  const AgriSmartApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgriSmart IoT',
      debugShowCheckedModeBanner: false,
      theme: AgroTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.initial:
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AgroTheme.primaryGreen),
          ),
        );
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.needsPinSetup:
        return const PinSetupScreen();
      case AuthStatus.locked:
        return const PinLockScreen();
      case AuthStatus.authenticated:
        return const SessionInactivityWrapper(
          child: MainScreen(),
        );
    }
  }
}
