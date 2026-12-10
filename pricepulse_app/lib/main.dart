// Điểm khởi chạy chính (Entry Point) của ứng dụng PricePulse Frontend.
// Chịu trách nhiệm cấu hình hệ thống giao diện Material 3 đồng bộ (ThemeData)
// và khởi tạo màn hình bảng điều khiển trung tâm [DashboardScreen].

import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';

void main() {
  runApp(const PricePulseApp());
}

/// Widget gốc cấu hình bảng màu, kiểu chữ và màn hình khởi đầu của ứng dụng.
class PricePulseApp extends StatelessWidget {
  const PricePulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PricePulse — Theo dõi & Phân tích Giá',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F62FE),
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          scrolledUnderElevation: 1,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}