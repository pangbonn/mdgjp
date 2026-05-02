import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Early Bird Countdown Section
/// Psychology: Urgency + Loss Aversion + Anchoring
/// earth brown bg (#5C4033) ดึงสายตา ตัดกับ forest ทั่วไป
class HomeEarlyBird extends StatefulWidget {
  /// เวลาหมดอายุของ Early Bird (UTC)
  final DateTime? expiresAt;

  const HomeEarlyBird({super.key, this.expiresAt});

  @override
  State<HomeEarlyBird> createState() => _HomeEarlyBirdState();
}

class _HomeEarlyBirdState extends State<HomeEarlyBird> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    // อัปเดตทุก 1 วินาที
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining());
  }

  void _updateRemaining() {
    final target = widget.expiresAt ?? DateTime.now().add(const Duration(hours: 18, minutes: 15, seconds: 30));
    final diff = target.difference(DateTime.now());
    if (!mounted) return;
    setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) return const SizedBox.shrink();

    final h  = _remaining.inHours;
    final m  = _remaining.inMinutes % 60;
    final s  = _remaining.inSeconds % 60;

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 0),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: const Color(0xFF5C4033), // earth brown
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Text('🔥', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                const Text(
                  'EARLY BIRD',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'จองก่อน ราคาพิเศษ!',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Countdown
            Row(
              children: [
                const Icon(LucideIcons.timer, color: Colors.white60, size: 18),
                const SizedBox(width: 6),
                const Text('หมดใน', style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(width: 12),
                _CountdownBox(value: h, unit: 'ชม.'),
                const _Colon(),
                _CountdownBox(value: m, unit: 'นาที'),
                const _Colon(),
                _CountdownBox(value: s, unit: 'วินาที'),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // CTA
            GestureDetector(
              onTap: () => context.go('/tours?promo=early_bird'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('ดูโปรโมชัน', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                    SizedBox(width: 4),
                    Icon(LucideIcons.arrowRight, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Countdown Box ──────────────────────────────────────────────
class _CountdownBox extends StatelessWidget {
  final int value;
  final String unit;
  const _CountdownBox({required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
          child: Container(
            key: ValueKey(value),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              value.toString().padLeft(2, '0'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(unit, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ],
    );
  }
}

class _Colon extends StatelessWidget {
  const _Colon();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 16, left: 4, right: 4),
      child: Text(':', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
    );
  }
}
