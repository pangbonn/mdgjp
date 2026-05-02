import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';

/// Trust Bar — Authority + Social Proof ทันทีหลัง Hero
/// Psychology: Authority (ผ่านการรับรอง), Social Proof (2,400+ ทริป)
class HomeTrustBar extends StatelessWidget {
  const HomeTrustBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.forest,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          _TrustItem(icon: LucideIcons.users, value: '2,400+', label: 'ทริป'),
          _Divider(),
          _TrustItem(icon: LucideIcons.shieldCheck, value: 'ผ่านรับรอง', label: 'ไกด์'),
          _Divider(),
          _TrustItem(icon: LucideIcons.trendingUp, value: '98%', label: 'success'),
          _Divider(),
          _TrustItem(icon: LucideIcons.lock, value: 'ประกัน', label: 'ทุกทริป'),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _TrustItem({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.leaf, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: Colors.white.withValues(alpha: 0.1));
  }
}
