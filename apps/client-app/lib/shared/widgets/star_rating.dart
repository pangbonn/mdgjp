import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class StarRating extends StatelessWidget {
  final int rating;
  final double size;
  final bool showCount;
  final int? reviewCount;

  const StarRating({
    super.key,
    required this.rating,
    this.size = 16,
    this.showCount = false,
    this.reviewCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) => Icon(
          LucideIcons.star,
          size: size,
          color: i < rating ? AppColors.amber : AppColors.slate200,
        )),
        if (showCount && reviewCount != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            '($reviewCount)',
            style: TextStyle(fontSize: size * 0.8, color: AppColors.slate500),
          ),
        ],
      ],
    );
  }
}

class InteractiveStarRating extends StatelessWidget {
  final int rating;
  final double size;
  final ValueChanged<int> onRatingChanged;

  const InteractiveStarRating({
    super.key,
    required this.rating,
    required this.onRatingChanged,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final starValue = i + 1;
        return GestureDetector(
          onTap: () => onRatingChanged(starValue),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(
              LucideIcons.star,
              size: size,
              color: starValue <= rating ? AppColors.amber : AppColors.slate300,
            ),
          ),
        );
      }),
    );
  }
}
