import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../theme/app_colors.dart';
import '../services/auth_service.dart';

import 'onboarding_screen.dart';
import 'home_screen.dart';
import 'admin_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  bool _navigationStarted = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLoginStatus();
    });
  }

  Future<void> _checkLoginStatus() async {
    if (_navigationStarted) return;

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    Widget nextScreen = const OnboardingScreen();

    try {
      // Check Admin Login
      final adminToken = await _storage
          .read(key: 'admin_token')
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (adminToken != null && adminToken.isNotEmpty) {
        nextScreen = const AdminDashboardScreen();
      } else {
        // Check Customer Login
        try {
          final loggedIn = await AuthService.isLoggedIn()
              .timeout(const Duration(seconds: 10));

          if (!mounted) return;

          nextScreen = loggedIn
              ? const HomeScreen()
              : const OnboardingScreen();
        } catch (error) {
          debugPrint('Customer Login Check Error: $error');
          nextScreen = const OnboardingScreen();
        }
      }
    } catch (error) {
      debugPrint('Admin Login Check Error: $error');
      nextScreen = const OnboardingScreen();
    }

    if (!mounted || _navigationStarted) return;

    _navigationStarted = true;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => nextScreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 280,
              height: 280,
              decoration: const BoxDecoration(
                color: AppColors.iceBlue,
                shape: BoxShape.circle,
              ),
            ),
          ),

          Positioned(
            bottom: -120,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(
                color: AppColors.iceBlue,
                shape: BoxShape.circle,
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 115,
                    height: 115,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.primaryBlue,
                          AppColors.darkBlue,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryBlue.withValues(
                            alpha: 0.25,
                          ),
                          blurRadius: 25,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Colors.white,
                      size: 65,
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text(
                    'Roam Me',
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: AppColors.textDark,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Discover More. Travel Better.',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textGrey,
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(height: 65),

                  const SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Positioned(
            bottom: 25,
            left: 0,
            right: 0,
            child: Text(
              'EXPLORE SRI LANKA WITH ROAMME',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
                color: AppColors.textGrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}