import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Why Marda Section — Authority ปิดท้ายก่อน Footer
/// Psychology: Authority — แสดงจุดแข็งด้วย icon + ตัวเลข
class HomeWhyMarda extends StatelessWidget {
  const HomeWhyMarda({super.key});

  static const _items = [
    _WhyItem(icon: LucideIcons.shieldCheck, title: 'ความปลอดภัยสูงสุด',   body: 'อุปกรณ์มาตรฐานโลก พร้อมประกันอุบัติเหตุทุกทริป'),
    _WhyItem(icon: LucideIcons.compass,     title: 'ไกด์มืออาชีพ',         body: 'ผู้เชี่ยวชาญท้องถิ่นผ่านการฝึกอบรมระดับสากล'),
    _WhyItem(icon: LucideIcons.leaf,        title: 'ท่องเที่ยวยั่งยืน',    body: 'Leave No Trace · รักษาสิ่งแวดล้อม · สนับสนุนชุมชน'),
    _WhyItem(icon: LucideIcons.smartphone,  title: 'ติดตาม real-time',     body: 'อัปเดตสถานะทริป แจ้งเตือนทันที ทุกขั้นตอน'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xl),
      padding: const EdgeInsets.all(AppSpacing.xl),
      color: AppColors.forest,
      child: Column(
        children: [
          Text(
            'ทำไมต้องเลือก Marda?',
            style: AppTextStyles.h3.copyWith(color: Colors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'ทัวร์ป่าที่ดีที่สุด',
            style: TextStyle(color: AppColors.leaf, fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.xl),
          ...items.map((it) => _WhyItemTile(item: it)),
          const SizedBox(height: AppSpacing.lg),
          // Rating card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...List.generate(5, (_) => const Icon(LucideIcons.star, color: AppColors.amber, size: 18)),
                const SizedBox(width: 8),
                Text('4.9/5', style: AppTextStyles.h3.copyWith(color: AppColors.forest)),
                const SizedBox(width: 4),
                Text('(2,400+ รีวิว)', style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<_WhyItem> get items => _items;
}

class _WhyItemTile extends StatelessWidget {
  final _WhyItem item;
  const _WhyItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: AppColors.leaf, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: Colors.white)),
                Text(item.body, style: AppTextStyles.caption.copyWith(color: Colors.white60)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WhyItem {
  final IconData icon;
  final String title;
  final String body;
  const _WhyItem({required this.icon, required this.title, required this.body});
}
