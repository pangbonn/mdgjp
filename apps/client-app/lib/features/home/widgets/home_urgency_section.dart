import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency.dart';
import '../../../shared/models/tour.dart';

/// Urgency Section — ที่นั่งใกล้เต็ม
/// Psychology: Scarcity + Urgency + Loss Aversion รวมกัน = conversion สูงสุด
class HomeUrgencySection extends StatelessWidget {
  final List<Tour> tours;
  const HomeUrgencySection({super.key, required this.tours});

  @override
  Widget build(BuildContext context) {
    if (tours.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with pulsing icon
          Row(
            children: [
              _PulsingDot(),
              const SizedBox(width: 8),
              Text('ที่นั่งใกล้เต็ม!', style: AppTextStyles.h3.copyWith(color: AppColors.error)),
              const SizedBox(width: 4),
              Text('จองก่อนที่นั่งหมด', style: AppTextStyles.bodySm),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Urgency cards
          ...tours.map((t) => _UrgencyCard(tour: t)),
        ],
      ),
    );
  }
}

// ── Pulsing Red Dot ───────────────────────────────────────────
class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: const Icon(LucideIcons.alertCircle, color: AppColors.error, size: 20),
    );
  }
}

// ── Urgency Card ──────────────────────────────────────────────
class _UrgencyCard extends StatelessWidget {
  final Tour tour;
  const _UrgencyCard({required this.tour});

  @override
  Widget build(BuildContext context) {
    final seats = tour.totalAvailableSeats ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE4E4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 88,
              height: 88,
              child: tour.coverImageUrl != null
                ? CachedNetworkImage(
                    imageUrl: tour.coverImageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.mist),
                    errorWidget: (_, __, ___) => Container(color: AppColors.mist, child: const Center(child: Text('🌿', style: TextStyle(fontSize: 24)))),
                  )
                : Container(color: AppColors.mist, child: const Center(child: Text('🌿', style: TextStyle(fontSize: 24)))),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tour.titleTh, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.forest), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                // Scarcity badge
                Row(
                  children: [
                    const Icon(LucideIcons.zap, color: AppColors.error, size: 13),
                    const SizedBox(width: 3),
                    Text(
                      'เหลือ $seats ที่!',
                      style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(LucideIcons.mapPin, color: AppColors.slate400, size: 12),
                    const SizedBox(width: 3),
                    Text(
                      '${tour.location} · ${tour.durationDays} วัน',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (tour.minPrice != null)
                      Text(formatThb(tour.minPrice!), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 14)),
                    // CTA แดง — Urgency
                    GestureDetector(
                      onTap: () => context.go('/tours/${tour.id}'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('จองด่วน', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
