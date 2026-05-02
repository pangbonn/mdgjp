import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Brand ──────────────────────────────────────────────────
  static const forest  = Color(0xFF1A3C2E); // AppBar bg / หัวข้อหลัก
  static const primary = Color(0xFF2D7D46); // ปุ่มหลัก / active tab
  static const leaf    = Color(0xFF3D9A5C); // hover / secondary action
  static const mist    = Color(0xFFF0F5F1); // background ทั่วไป

  // ── Neutral (Tailwind slate) ────────────────────────────────
  static const slate50  = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate700 = Color(0xFF334155);

  // ── Accent ─────────────────────────────────────────────────
  static const amber   = Color(0xFFFBBC05); // ดาว rating
  static const amber50 = Color(0xFFFFFBEB); // early bird bg

  // ── Semantic ────────────────────────────────────────────────
  static const error   = Color(0xFFDC2626);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFD97706);
  static const info    = Color(0xFF2563EB);

  // ── Booking Status ──────────────────────────────────────────
  static const statusPending   = Color(0xFFF59E0B);
  static const statusConfirmed = Color(0xFF10B981);
  static const statusPaid      = Color(0xFF3B82F6);
  static const statusCompleted = Color(0xFF6366F1);
  static const statusCancelled = Color(0xFFEF4444);
}
