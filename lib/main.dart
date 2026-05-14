import 'package:flutter/material.dart';
import 'utils/db_factory_stub.dart'
    if (dart.library.io) 'utils/db_factory_io.dart'
    if (dart.library.html) 'utils/db_factory_web.dart';
import 'config/app_theme.dart';
import 'views/splash_screen.dart';
import 'views/welcome_screen.dart';
import 'views/auth/login_screen.dart';
import 'views/auth/register_screen.dart';
import 'views/marketplace/marketplace_home_screen.dart';
import 'views/cart/cart_screen.dart';
import 'views/premium_subscription_screen.dart';
import 'views/admin/admin_dashboard_screen.dart';
import 'services/session_manager.dart';
import 'data/category_db.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDbFactory();
  // Debug: verify persisted categories at startup
  try {
    final rows = await CategoryDb.getAll();
    // Use debugPrint to avoid noisy release logs
    debugPrint('Startup categories count: ${rows.length}');
  } catch (_) {}
  runApp(const CocoScrubApp());
}

class CocoScrubApp extends StatelessWidget {
  const CocoScrubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'COCOSCRUB',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const MarketplaceHomeScreen(),
        '/cart': (context) => const CartScreen(),
        '/premium': (context) => const PremiumSubscriptionScreen(),
        '/admin': (context) =>
            const AdminProtected(child: AdminDashboardScreen()),
      },
    );
  }
}

class AdminProtected extends StatelessWidget {
  final Widget child;
  const AdminProtected({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: SessionManager.isAdmin(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final isAdmin = snapshot.data!;
        if (isAdmin) return child;
        // Not admin: redirect to home with info message
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (ModalRoute.of(context)?.settings.name == '/admin') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Admin access required')),
            );
            Navigator.pushReplacementNamed(context, '/home');
          }
        });
        return const Scaffold(body: Center(child: Text('Redirecting...')));
      },
    );
  }
}
