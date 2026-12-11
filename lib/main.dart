import 'package:flutter/material.dart';
import 'config/app_theme.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const CcenteSalonApp());
}

class CcenteSalonApp extends StatelessWidget {
  const CcenteSalonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CCente Salon Spa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkLuxuryTheme,
      home: const SplashScreen(),
    );
  }
}
