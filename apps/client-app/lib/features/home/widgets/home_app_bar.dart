import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../shared/widgets/avatar_widget.dart';

/// SliverAppBar — Frosted glass บน hero, solid forest หลัง scroll
/// Psychology: immersive + โลโก้อ่านออกชัดทุกพื้นหลัง
class HomeAppBar extends ConsumerWidget {
  const HomeAppBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 0,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: _AppBarBackground(),
      title: _AppBarTitle(),
      actions: [
        _LanguageButton(),
        _NotificationButton(),
        _AuthButton(ref: ref),
        const SizedBox(width: 8),
      ],
    );
  }
}

// ── Background (scroll-aware) ─────────────────────────────────
class _AppBarBackground extends StatefulWidget {
  @override
  State<_AppBarBackground> createState() => _AppBarBackgroundState();
}

class _AppBarBackgroundState extends State<_AppBarBackground> {
  bool _isScrolled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // ฟัง scroll จาก ScrollController ที่ใกล้ที่สุด
  }

  @override
  Widget build(BuildContext context) {
    // ดู scroll position ผ่าน NotificationListener ที่ home_screen ส่งมา
    return const SizedBox.shrink();
  }
}

// ── Title ─────────────────────────────────────────────────────
class _AppBarTitle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/logo.png',
            width: 32,
            height: 32,
            errorBuilder: (_, __, ___) => Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.leaf,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('M', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Marda Tour',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: -0.3),
        ),
      ],
    );
  }
}

// ── Language Button ───────────────────────────────────────────
class _LanguageButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'เปลี่ยนภาษา',
      icon: const Icon(LucideIcons.globe, color: Colors.white, size: 22),
      onPressed: () {
        // TODO: language switcher bottom sheet
      },
    );
  }
}

// ── Notification Button ───────────────────────────────────────
class _NotificationButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'การแจ้งเตือน',
          icon: const Icon(LucideIcons.bell, color: Colors.white, size: 22),
          onPressed: () {
            // TODO: notifications screen
          },
        ),
        // Red dot badge
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Auth Button ───────────────────────────────────────────────
class _AuthButton extends StatelessWidget {
  final WidgetRef ref;
  const _AuthButton({required this.ref});

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user != null) {
      return GestureDetector(
        onTap: () => context.go('/profile'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: AvatarWidget(
            imageUrl: user.userMetadata?['avatar_url'],
            name: user.userMetadata?['full_name'] ?? user.email,
            size: 32,
          ),
        ),
      );
    }
    return TextButton(
      onPressed: () => context.go('/login'),
      child: const Text('เข้าสู่ระบบ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
    );
  }
}

// ── Reusable Frosted Glass wrapper ────────────────────────────
/// ใช้ wrap AppBar content ให้ดู frosted glass
class FrostedGlass extends StatelessWidget {
  final Widget child;
  final double blur;
  final Color color;

  const FrostedGlass({
    super.key,
    required this.child,
    this.blur = 10,
    this.color = const Color(0x33FFFFFF), // white/20
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          color: color,
          child: child,
        ),
      ),
    );
  }
}
