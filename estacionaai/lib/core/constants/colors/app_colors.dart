import 'package:flutter/material.dart';

/// Paleta de cores do EstacionaAI.
abstract class AppColors {
  AppColors._();

  // ─── Cores Primárias (Laranjas) ───
  static const Color primary       = Color(0xFFFF4500);
  static const Color primaryLight  = Color(0xFFFF6A33);
  static const Color primaryDark   = Color(0xFFFF7A00);

  // ─── Cores Escuras ───
  static const Color darkPrimary   = Color(0xFF1F2A30);
  static const Color darkSecondary = Color(0xFF0F2A44);
  static const Color darkTertiary  = Color(0xFF34454D);

  // ─── Cores Neutras ───
  static const Color grey          = Color(0xFF6B7F87);
  static const Color greyLight     = Color(0xFFA7BBC7);
  static const Color background    = Color(0xFFF2F4F5);

  // ─── Cores Utilitárias ───
  static const Color white         = Color(0xFFFFFFFF);
  static const Color black         = Color(0xFF000000);
  static const Color error         = Color(0xFFD32F2F);
  static const Color success       = Color(0xFF388E3C);
}
