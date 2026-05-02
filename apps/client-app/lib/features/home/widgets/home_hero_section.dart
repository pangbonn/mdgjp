import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Hero Banner — Full-bleed image + hot badge + SearchBar ลอย
/// Psychology: Emotional appeal, Urgency (hot badge), Cognitive Load↓ (search ชัด)
class HomeHeroSection extends StatefulWidget {
  const HomeHeroSection({super.key});

  @override
  State<HomeHeroSection> createState() => _HomeHeroSectionState();
}

class _HomeHeroSectionState extends State<HomeHeroSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulse;
  StreamSubscription<int>? _autoPlaySub;

  final _slides = const [
    _HeroSlide(
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuDlKbrUIWFcuUujk2QqIXqVc6a3bULe1d6u0J9Fk7Hgw2xuVxILynioGAvxHu40mQc1bVzI8Smle4MLI1bIv9-_RibPC0O1wNf81fTCKGmk5lT3zI8UVgNzJztUK6eMdeU3FunDxxTOjKUjTXA85JCZRo3X4qeK0og0q-oSM5XInJpjmSffR0cbUIUeM4J8FuCIsko7kmVSEL-YAPvL74oHklndchVI1pvx1guSM7US564pY_P8dEWrx8aaTJwZOfThNRWyOYHysJQ',
      badge: 'กำลังฮิต: ดอยหลวงเชียงดาว',
      title: 'สัมผัสความงาม\nป่าไทย ✨',
      subtitle: 'ในมุมที่ไม่เคยเห็น',
    ),
    _HeroSlide(
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuCZAFYHwQwpXu5yOQkf3gjaPd6lGq9hBIN-CH__kvvh3bEBuFz_kVhvAnq0QHnUiBKGJBO6yNdMioQq6A51RhCaNKE4CWTh_QhuszOW3Zc9XW-HSI_yutPKHtW6oRLsNg8qgGtCrK9aOc5iUjzmA-g9yrZ2jmdikfnii62LLH0AkFgdZgBVkvTE7iRVMXVgVpMzwkybXXUn2xYMeZWv7w_OakwBLE0WCzGmHppxw6sWR9XGG-k9e8oDFzHoINN5tF0WYPriLUCRoYE',
      badge: 'ใหม่: ดอยอินทนนท์ 3 วัน',
      title: 'จองง่าย\nปลอดภัย 100%',
      subtitle: 'กว่า 2,400+ ลูกค้าไว้วางใจ',
    ),
  ];

  final _pageCtrl = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(_pulseCtrl);

    _autoPlaySub = Stream.periodic(const Duration(seconds: 5), (i) => i)
        .listen((_) {
      if (!mounted) return;
      final next = (_currentPage + 1) % _slides.length;
      _pageCtrl.animateToPage(next,
          duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _autoPlaySub?.cancel();
    _pulseCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final heroH = (screenH * 0.52).clamp(400.0, 500.0);

    return SizedBox(
      height: heroH,
      child: Stack(
        children: [
          // ── PageView ───────────────────────────────────────────
          PageView.builder(
            controller: _pageCtrl,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) => _buildSlide(_slides[i]),
          ),

          // ── Dot Indicators ─────────────────────────────────────
          Positioned(
            bottom: 88,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentPage == i ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _currentPage == i ? Colors.white : Colors.white54,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),

          // ── Search Bar (inside hero, bottom) ───────────────────
          Positioned(
            bottom: 20,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            child: _buildSearchBar(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide(_HeroSlide slide) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background image
        CachedNetworkImage(
          imageUrl: slide.imageUrl,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(color: AppColors.forest),
          errorWidget: (_, __, ___) => Container(
            color: AppColors.forest,
            child: const Center(
                child: Text('🌿', style: TextStyle(fontSize: 64))),
          ),
        ),

        // Gradient overlay — top dark → mid light → bottom dark (ไม่มีขาว)
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xBB000000),
                Color(0x22000000),
                Color(0x88000000),
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),

        // Content — centered vertically, with bottom room for search
        Positioned.fill(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(
                  left: AppSpacing.lg, right: AppSpacing.lg, bottom: 120),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hot Badge (Urgency + FOMO)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                      border:
                          Border.all(color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FadeTransition(
                          opacity: _pulse,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: Colors.red, shape: BoxShape.circle),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          slide.badge,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Headline
                  Text(
                    slide.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      shadows: [
                        Shadow(color: Colors.black38, blurRadius: 10)
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    slide.subtitle,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 15,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/tours/search'),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 20,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            const Icon(LucideIcons.search, size: 20, color: AppColors.slate400),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'ค้นหาทริปเดินป่า, น้ำตก...',
                style:
                    TextStyle(color: AppColors.slate400, fontSize: 14),
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Text('ค้นหา',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data class ─────────────────────────────────────────────────
class _HeroSlide {
  final String imageUrl;
  final String badge;
  final String title;
  final String subtitle;
  const _HeroSlide(
      {required this.imageUrl,
      required this.badge,
      required this.title,
      required this.subtitle});
}

// ── Radius shorthand ──────────────────────────────────────────
class AppRadius {
  static const sm   = 8.0;
  static const md   = 12.0;
  static const lg   = 16.0;
  static const xl   = 24.0;
  static const full = 999.0;
}
