import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/app_colors.dart';

// ── Tab index constants ───────────────────────────────────────
// ใช้ reference แทนตัวเลขดิบในทุก screen
class NavIndex {
  static const home      = 0;
  static const bookings  = 1;
  static const favorites = 2;
  static const account   = 3;
}

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  const AppBottomNav({super.key, required this.currentIndex});

  static const _routes = ['/', '/bookings', '/favorites', '/profile'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.slate100, width: 1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _NavItem(icon: LucideIcons.home,          label: 'หน้าแรก', index: 0, current: currentIndex),
              _NavItem(icon: LucideIcons.clipboardList,  label: 'การจอง',  index: 1, current: currentIndex),
              _NavItem(icon: LucideIcons.heart,          label: 'สิ่งที่ชอบ', index: 2, current: currentIndex),
              _NavItem(icon: LucideIcons.user,           label: 'บัญชี',   index: 3, current: currentIndex),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int current;

  const _NavItem({required this.icon, required this.label, required this.index, required this.current});

  static const _routes = ['/', '/bookings', '/favorites', '/profile'];

  bool get _isActive => index == current;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!_isActive) context.go(_routes[index]);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isActive ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 22,
                color: _isActive ? AppColors.primary : AppColors.slate400,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: _isActive ? FontWeight.w700 : FontWeight.w400,
                color: _isActive ? AppColors.primary : AppColors.slate400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
