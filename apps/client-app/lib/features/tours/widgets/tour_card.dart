import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency.dart';
import '../../../shared/models/tour.dart';
import '../../../shared/widgets/star_rating.dart';

class TourCard extends StatelessWidget {
  final Tour tour;
  final double width;

  const TourCard({super.key, required this.tour, this.width = 200});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/tours/${tour.id}'),
      child: Container(
        width: width,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.slate100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
              child: SizedBox(
                height: 120,
                width: double.infinity,
                child: tour.coverImageUrl != null
                  ? CachedNetworkImage(imageUrl: tour.coverImageUrl!, fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: AppColors.mist),
                      errorWidget: (_, __, ___) => _imagePlaceholder())
                  : _imagePlaceholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(tour.category, style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 4),
                  // Title
                  Text(tour.titleTh, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.forest), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  // Location
                  Row(children: [
                    const Icon(LucideIcons.mapPin, size: 12, color: AppColors.slate400),
                    const SizedBox(width: 2),
                    Expanded(child: Text(tour.location, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height: 6),
                  // Rating + seats
                  Row(children: [
                    if ((tour.avgRating ?? 0) > 0) ...[
                      const Icon(LucideIcons.star, size: 13, color: AppColors.amber),
                      const SizedBox(width: 2),
                      Text(tour.avgRating!.toStringAsFixed(1), style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 4),
                    ],
                    if ((tour.totalAvailableSeats ?? 0) <= 5 && (tour.totalAvailableSeats ?? 0) > 0)
                      Text('เหลือ ${tour.totalAvailableSeats} ที่', style: AppTextStyles.caption.copyWith(color: AppColors.error, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 6),
                  // Price
                  if (tour.minPrice != null)
                    Text(formatThb(tour.minPrice!), style: AppTextStyles.price.copyWith(fontSize: 15)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
    color: AppColors.mist,
    child: const Center(child: Text('🌿', style: TextStyle(fontSize: 32))),
  );
}

// Larger card for list view
class TourListCard extends StatelessWidget {
  final Tour tour;
  const TourListCard({super.key, required this.tour});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/tours/${tour.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.slate100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(AppRadius.lg)),
              child: SizedBox(
                width: 110, height: 110,
                child: tour.coverImageUrl != null
                  ? CachedNetworkImage(imageUrl: tour.coverImageUrl!, fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: AppColors.mist),
                      errorWidget: (_, __, ___) => Container(color: AppColors.mist, child: const Center(child: Text('🌿', style: TextStyle(fontSize: 24)))))
                  : Container(color: AppColors.mist, child: const Center(child: Text('🌿', style: TextStyle(fontSize: 24)))),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tour.titleTh, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.forest), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(LucideIcons.mapPin, size: 13, color: AppColors.slate400),
                      const SizedBox(width: 2),
                      Expanded(child: Text(tour.location, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ]),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(LucideIcons.clock, size: 13, color: AppColors.slate400),
                      const SizedBox(width: 2),
                      Text('${tour.durationDays} วัน ${tour.durationNights} คืน', style: AppTextStyles.caption),
                    ]),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (tour.minPrice != null)
                          Text(formatThb(tour.minPrice!), style: AppTextStyles.price.copyWith(fontSize: 16)),
                        if ((tour.avgRating ?? 0) > 0)
                          Row(children: [
                            const Icon(LucideIcons.star, size: 14, color: AppColors.amber),
                            Text(' ${tour.avgRating!.toStringAsFixed(1)}', style: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w700)),
                          ]),
                      ],
                    ),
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
