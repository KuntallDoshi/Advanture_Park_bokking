import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_colors.dart';
import 'providers/pos_provider.dart';
import 'providers/kiosk_provider.dart';
import 'screens/selection_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PosProvider()),
        ChangeNotifierProvider(create: (_) => KioskProvider()),
      ],
      child: const AdventureParkApp(),
    ),
  );
}

class AdventureParkApp extends StatelessWidget {
  const AdventureParkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Adventure Park Setup',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.background,
        fontFamily: 'Inter', // Add Inter font in pubspec if desired
      ),
      home: const SelectionScreen(),
    );
  }
}