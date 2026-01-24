import 'package:flutter/material.dart';

class AppColors {
  // Colores principales
  static const Color primary = Color(0xFF854D63);
  static const Color secondary = Color(0xFF1F1F1F);
  static const Color accent = Color(0xFF4DCCBD);
  
  // Estados
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);
  
  // Modo Claro
  static const Color lightBackground = Color(0xFFF8F9FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE0E0E0);
  static const Color lightDisabled = Color(0xFF9E9E9E);
  static const Color lightTextPrimary = Color(0xFF212121);
  static const Color lightTextSecondary = Color(0xFF757575);
  static const Color lightTextHint = Color(0xFFBDBDBD);
  
  // Modo Oscuro
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkBorder = Color(0xFF303030);
  static const Color darkDisabled = Color(0xFF666666);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFB0B0B0);
  static const Color darkTextHint = Color(0xFF666666);
  
  // Especiales
  static const Color taxiYellow = Color(0xFFFFC107);
  static const Color emergencyRed = Color(0xFFD32F2F);
  static const Color onlineGreen = Color(0xFF4CAF50);
  static const Color transparent = Colors.transparent;
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  
  // Gradientes
  static LinearGradient get primaryGradient => LinearGradient(
    colors: [primary, Color(0xFFA06D7F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}