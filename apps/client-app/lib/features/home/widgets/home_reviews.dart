import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/models/review.dart';
import '../../../shared/widgets/avatar_widget.dart';

/// Customer Reviews — Horizontal Scroll
/// Psychology: Social Proof ที่แข็งแกร่งที่สุด = รีวิวจริง + รูปจริง
class HomeReviews extends StatelessWidget {
  final List<Review> reviews;
  const HomeReviews({super.key, required this.reviews});

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text('รีวิวจากลูกค้า ❤️', style: AppTextStyles.h3),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 190,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: reviews.length,
              itemBuilder: (_, i) => _ReviewCard(review: reviews[i]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Review Card ───────────────────────────────────────────────
class _ReviewCard extends StatelessWidget {
  final Review review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.slate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar + Name + Stars
          Row(
            children: [
              AvatarWidget(imageUrl: review.avatarUrl, name: review.name, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.name,
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.forest),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Star rating
                    if (review.rating != null)
                      Row(
                        children: List.generate(5, (i) => Icon(
                          i < (review.rating ?? 0) ? LucideIcons.star : LucideIcons.star,
                          color: i < (review.rating ?? 0) ? AppColors.amber : AppColors.slate200,
                          size: 12,
                        )),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Trip name
          if (review.tripName != null)
            Text(
              'ทริป: ${review.tripName}',
              style: AppTextStyles.caption.copyWith(fontStyle: FontStyle.italic),
            ),
          const SizedBox(height: 8),
          // Review text
          Expanded(
            child: Text(
              '"${review.body}"',
              style: AppTextStyles.bodySm,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Photos (max 3)
          if (review.photoUrls != null && review.photoUrls!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _PhotoRow(urls: review.photoUrls!.take(3).toList()),
          ],
        ],
      ),
    );
  }
}

// ── Photo Row ─────────────────────────────────────────────────
class _PhotoRow extends StatelessWidget {
  final List<String> urls;
  const _PhotoRow({required this.urls});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: urls.map((url) => Container(
        width: 48,
        height: 48,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          image: DecorationImage(image: NetworkImage(url), fit: BoxFit.cover),
        ),
      )).toList(),
    );
  }
}
