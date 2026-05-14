import 'package:flutter/material.dart';
import 'dart:async';
import '../config/app_theme.dart';
import '../widgets/logo_widget.dart';

/// Splash Screen - First screen users see
/// Shows COCOSCRUB branding and navigates to welcome screen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Animation setup
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();

    // Navigate to welcome screen after 3 seconds
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/welcome');
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.cocoscrubSplashGradient,
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Logo/Icon (responsive: picks the best available image)
                  LogoWidget(
                    width: 160,
                    height: 160,
                    circle: false,
                    borderRadius: BorderRadius.circular(30),
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.all(4.0),
                    fit: BoxFit.cover,
                  ),

                  const SizedBox(height: 30),

                  // App Name
                  const Text(
                    'COCOSCRUB',
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.cocoscrubTextBrown,
                      letterSpacing: 1.5,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Tagline
                  const Text(
                    'Premium Cocoscrub Products',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppTheme.cocoscrubTextBrown,
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(height: 50),

                  // Cooperative Name
                  const Text(
                    'BAFMPC',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.cocoscrubTextBrown,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 2,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'COCOSCRUB Ecostore',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.cocoscrubTextBrown.withValues(alpha: 0.6),
                    ),
                  ),

                  // Loading Indicator
                  const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.cocoscrubTextBrown,
                      ),
                      strokeWidth: 3,
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
