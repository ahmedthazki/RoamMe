import 'dart:async';
import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'theme/app_colors.dart';
import 'data/saved_places.dart';
import 'services/notification_service.dart';
import 'services/api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Start the app immediately
  runApp(const RoamMeApp());

  // Initialize services in the background
  unawaited(initializeApp());
}

Future<void> initializeApp() async {
  try {
    await SavedPlaces.loadPlaces();
    debugPrint('Saved Places Loaded Successfully');
  } catch (e) {
    debugPrint('Saved Places Error: $e');
  }

  try {
    await NotificationService.initialize();
    debugPrint('Notification Service Initialized');
  } catch (e) {
    debugPrint('Notification Error: $e');
  }

  try {
    final response = await ApiService().get('/');
    debugPrint('Backend Connection Successful!');
    debugPrint('Backend Response: ${response.data}');
  } catch (e) {
    debugPrint('Backend Connection Failed: $e');
  }
}

class RoamMeApp extends StatelessWidget {
  const RoamMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RoamMe',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryBlue,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}