import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  // ── Kanit helper ─────────────────────────────────────────────
  static TextStyle _k(double size, FontWeight weight, Color color, {double height = 1.5}) =>
      GoogleFonts.kanit(fontSize: size, fontWeight: weight, color: color, height: height);

  // ── Headings ─────────────────────────────────────────────────
  static TextStyle get h1 => _k(28, FontWeight.w700, AppColors.forest, height: 1.2);
  static TextStyle get h2 => _k(22, FontWeight.w700, AppColors.forest, height: 1.3);
  static TextStyle get h3 => _k(18, FontWeight.w600, AppColors.forest, height: 1.4);

  // ── Body ──────────────────────────────────────────────────────
  static TextStyle get bodyLg => _k(16, FontWeight.w400, AppColors.slate600, height: 1.6);
  static TextStyle get body   => _k(14, FontWeight.w400, AppColors.slate600, height: 1.6);
  static TextStyle get bodySm => _k(13, FontWeight.w300, AppColors.slate500, height: 1.5);

  // ── Label / Caption ───────────────────────────────────────────
  static TextStyle get label   => _k(12, FontWeight.w500, AppColors.slate500).copyWith(letterSpacing: 0.5);
  static TextStyle get caption => _k(11, FontWeight.w300, AppColors.slate400, height: 1.4);

  // ── Price ─────────────────────────────────────────────────────
  static TextStyle get price   => _k(20, FontWeight.w700, AppColors.primary, height: 1.2);
  static TextStyle get priceXl => _k(26, FontWeight.w700, AppColors.forest,  height: 1.1);

  // ── Button ────────────────────────────────────────────────────
  static TextStyle get button  => _k(15, FontWeight.w600, Colors.white).copyWith(letterSpacing: 0.3);
}
