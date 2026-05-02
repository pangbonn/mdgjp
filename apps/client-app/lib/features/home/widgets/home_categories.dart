import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Categories Grid 2×3
/// Psychology: Hick's Law — 6 ตัวเลือก sweet spot, icon ใหญ่ scan ง่าย
class HomeCategories extends StatefulWidget {
  const HomeCategories({super.key});

  @override
  State<HomeCategories> createState() => _HomeCategoriesState();
}

class _HomeCategoriesState extends State<HomeCategories> {
  int? _selected;

  static const _cats = [
    _Category(emoji: '🥾', label: 'เดินป่า',  value: 'hiking'),
    _Category(emoji: '🤿', label: 'ดำน้ำ',   value: 'diving'),
    _Category(emoji: '⛺', label: 'แคมปิ้ง', value: 'camping'),
    _Category(emoji: '🏔️', label: 'ผจญภัย',  value: 'adventure'),
    _Category(emoji: '🌊', label: 'ทะเล',    value: 'sea'),
    _Category(emoji: '🌿', label: 'ธรรมชาติ', value: 'nature'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('หมวดหมู่', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.3,
            ),
            itemCount: _cats.length,
            itemBuilder: (_, i) => _CategoryTile(
              cat: _cats[i],
              isSelected: _selected == i,
              onTap: () {
                setState(() => _selected = i);
                context.go('/tours?category=${_cats[i].value}');
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final _Category cat;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryTile({required this.cat, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.slate100,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(cat.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 4),
            Text(
              cat.label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primary : AppColors.slate700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Category {
  final String emoji;
  final String label;
  final String value;
  const _Category({required this.emoji, required this.label, required this.value});
}

class AppRadius {
  static const sm   = 8.0;
  static const md   = 12.0;
  static const lg   = 16.0;
  static const xl   = 24.0;
  static const full = 999.0;
}
