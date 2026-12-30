import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/admin_auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/admin_login_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/system_lock_screen.dart';
import 'screens/shell/admin_shell_screen.dart';
import 'utils/constants.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SapienceAdminApp());
}

class SapienceAdminApp extends StatelessWidget {
  const SapienceAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AdminAuthProvider()..restoreSession()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            themeMode: themeProvider.themeMode,
            theme: ThemeProvider.lightTheme,
            darkTheme: ThemeProvider.darkTheme,
            home: const _RootGate(),
          );
        },
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();

    if (auth.initializing) {
      return const SplashScreen();
    }
    if (auth.isLocked) {
      return const SystemLockScreen();
    }
    if (auth.isAuthenticated) {
      return const AdminShellScreen();
    }
    return const AdminLoginScreen();
  }
}
