import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../../tours/widgets/tour_card.dart';
import '../../auth/screens/login_screen.dart';
import '../providers/home_provider.dart';
import '../widgets/home_hero_section.dart';
import '../widgets/home_trust_bar.dart';
import '../widgets/home_categories.dart';
import '../widgets/home_urgency_section.dart';
import '../widgets/home_early_bird.dart';
import '../widgets/home_reviews.dart';
import '../widgets/home_why_marda.dart';
import '../widgets/home_upcoming_section.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollCtrl = ScrollController();
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      final scrolled = _scrollCtrl.offset > 260;
      if (scrolled != _isScrolled) setState(() => _isScrolled = scrolled);
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(popularToursProvider);
          ref.invalidate(urgencyToursProvider);
          ref.invalidate(upcomingToursProvider);
          ref.invalidate(homeReviewsProvider);
        },
        child: SingleChildScrollView(
          controller: _scrollCtrl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Hero Banner ─────────────────────────────
              const HomeHeroSection(),
              const SizedBox(height: AppSpacing.lg),

              // ── 2. Trust Bar ────────────────────────────────
              const HomeTrustBar(),

              // ── 3. Popular Tours ────────────────────────────
              _buildPopularTours(),

              // ── 4. Categories ───────────────────────────────
              const HomeCategories(),

              // ── 5. Urgency Section ──────────────────────────
              _buildUrgencySection(),

              // ── 6. Upcoming Tours ───────────────────────────
              _buildUpcomingTours(),

              // ── 7. Early Bird Countdown ─────────────────────
              const HomeEarlyBird(),

              // ── 8. Customer Reviews ─────────────────────────
              _buildReviews(),

              // ── 9. Why Marda ────────────────────────────────
              const HomeWhyMarda(),

              // ── 10. Partners ────────────────────────────────
              _buildPartners(),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  // ── Scroll-aware AppBar ─────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        color: _isScrolled ? AppColors.forest : Colors.transparent,
        child: _isScrolled ? _buildSolidAppBar() : _buildFrostedAppBar(),
      ),
    );
  }

  // Frosted Glass — อยู่บน hero (scroll = 0)
  Widget _buildFrostedAppBar() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Colors.white.withValues(alpha: 0.2),
          child: SafeArea(child: _appBarRow()),
        ),
      ),
    );
  }

  // Solid forest — หลัง scroll ผ่าน hero
  Widget _buildSolidAppBar() {
    return SafeArea(child: _appBarRow());
  }

  Widget _appBarRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
      child: Row(
        children: [
          // Logo mark
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: AppColors.leaf, borderRadius: BorderRadius.circular(8)),
            child: const Center(
              child: Text('M', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Marda Tour',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: -0.3),
          ),
          const Spacer(),
          // Language
          IconButton(
            icon: const Icon(LucideIcons.globe, color: Colors.white, size: 22),
            onPressed: () {},
            tooltip: 'เปลี่ยนภาษา',
          ),
          // Notification with badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(LucideIcons.bell, color: Colors.white, size: 22),
                onPressed: () {},
                tooltip: 'การแจ้งเตือน',
              ),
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
          ),
          // Login / Avatar
          TextButton(
            onPressed: () => showLoginDialog(context),
            child: const Text(
              'เข้าสู่ระบบ',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ── Popular Tours ───────────────────────────────────────────
  Widget _buildPopularTours() {
    final async = ref.watch(popularToursProvider);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Text('ทัวร์ยอดนิยม', style: AppTextStyles.h3),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => context.go('/tours'),
                  icon: const Icon(LucideIcons.arrowRight, size: 14),
                  label: const Text('ดูทั้งหมด'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          async.when(
            loading: () => const SizedBox(height: 275, child: LoadingSpinner()),
            error: (_, __) => const SizedBox.shrink(),
            data: (tours) => SizedBox(
              height: 275,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                itemCount: tours.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: TourCard(tour: tours[i], width: 195),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Urgency Section ─────────────────────────────────────────
  Widget _buildUrgencySection() {
    final async = ref.watch(urgencyToursProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (tours) => HomeUrgencySection(tours: tours),
    );
  }

  // ── Upcoming Tours ──────────────────────────────────────────
  Widget _buildUpcomingTours() {
    final async = ref.watch(upcomingToursProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (packages) => packages.isEmpty
          ? const SizedBox.shrink()
          : HomeUpcomingSection(packages: packages),
    );
  }

  // ── Reviews ─────────────────────────────────────────────────
  Widget _buildReviews() {
    final async = ref.watch(homeReviewsProvider);
    return async.when(
      loading: () => const SizedBox(height: 200, child: LoadingSpinner()),
      error: (_, __) => const SizedBox.shrink(),
      data: (reviews) => HomeReviews(reviews: reviews),
    );
  }

  // ── Partners ─────────────────────────────────────────────────
  Widget _buildPartners() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      color: Colors.white,
      child: Column(
        children: [
          Text(
            'พาร์ทเนอร์ที่ไว้วางใจ',
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.5),
          ),
          const SizedBox(height: AppSpacing.lg),
          Opacity(
            opacity: 0.45,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: const [
                Icon(LucideIcons.building2, size: 28, color: AppColors.slate400),
                Icon(LucideIcons.building2, size: 28, color: AppColors.slate400),
                Icon(LucideIcons.building2, size: 28, color: AppColors.slate400),
                Icon(LucideIcons.building2, size: 28, color: AppColors.slate400),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
