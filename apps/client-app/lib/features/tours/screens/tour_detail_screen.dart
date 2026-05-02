import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/thai_date.dart';
import '../../../shared/models/tour.dart';
import '../../../shared/models/package.dart';
import '../../../shared/models/review.dart';
import '../../../shared/widgets/avatar_widget.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../../../shared/widgets/star_rating.dart';
import '../providers/tours_provider.dart';

class TourDetailScreen extends ConsumerStatefulWidget {
  final String tourId;
  const TourDetailScreen({super.key, required this.tourId});

  @override
  ConsumerState<TourDetailScreen> createState() => _TourDetailScreenState();
}

class _TourDetailScreenState extends ConsumerState<TourDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _tabCtrl.addListener(() {
      if (_tabCtrl.index == 2) {
        ref.read(tourReviewsProvider(widget.tourId)); // preload
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(tourDetailProvider(widget.tourId));

    return Scaffold(
      body: detailAsync.when(
        loading: () => const Scaffold(body: LoadingSpinner(message: 'กำลังโหลด...')),
        error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('เกิดข้อผิดพลาด: $e')),
        ),
        data: (data) {
          final tour = Tour.fromJson(data);
          final packages = (data['packages'] as List?)?.map((p) => TourPackage.fromJson(p)).toList() ?? [];
          return _buildDetail(tour, packages);
        },
      ),
    );
  }

  Widget _buildDetail(Tour tour, List<TourPackage> packages) {
    return CustomScrollView(
      slivers: [
        // Hero image + AppBar
        SliverAppBar(
          expandedHeight: 260,
          pinned: true,
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          flexibleSpace: FlexibleSpaceBar(
            background: tour.coverImageUrl != null
              ? CachedNetworkImage(imageUrl: tour.coverImageUrl!, fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: AppColors.forest),
                  errorWidget: (_, __, ___) => Container(color: AppColors.forest, child: const Center(child: Text('🌿', style: TextStyle(fontSize: 48)))))
              : Container(
                  decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.forest, AppColors.primary], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: const Center(child: Text('🌿', style: TextStyle(fontSize: 64))),
                ),
          ),
        ),

        SliverToBoxAdapter(
          child: Container(
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tour info header
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category + duration
                      Row(children: [
                        _chip(tour.category, AppColors.primary),
                        const SizedBox(width: 8),
                        _chip('${tour.durationDays}วัน ${tour.durationNights}คืน', AppColors.slate500),
                      ]),
                      const SizedBox(height: AppSpacing.sm),
                      Text(tour.titleTh, style: AppTextStyles.h2),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.location_on_outlined, size: 15, color: AppColors.slate400),
                        const SizedBox(width: 4),
                        Text(tour.location, style: AppTextStyles.bodySm),
                      ]),
                      const SizedBox(height: AppSpacing.sm),
                      // Rating + reviews
                      if ((tour.avgRating ?? 0) > 0)
                        Row(children: [
                          StarRating(rating: tour.avgRating!.round(), showCount: true, reviewCount: tour.reviewCount),
                          const SizedBox(width: 8),
                          if ((tour.bookingCount ?? 0) > 0)
                            Text('จองแล้ว ${tour.bookingCount} ครั้ง', style: AppTextStyles.caption.copyWith(color: AppColors.slate500)),
                        ]),
                    ],
                  ),
                ),

                // Tabs
                TabBar(
                  controller: _tabCtrl,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.slate500,
                  indicatorColor: AppColors.primary,
                  labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  tabs: const [Tab(text: 'รายละเอียด'), Tab(text: 'แพ็กเกจ'), Tab(text: 'รีวิว')],
                ),
              ],
            ),
          ),
        ),

        SliverFillRemaining(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildInfoTab(tour),
              _buildPackagesTab(packages),
              _buildReviewsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTab(Tour tour) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tour.descriptionTh != null) ...[
            Text('เกี่ยวกับทัวร์นี้', style: AppTextStyles.h3),
            const SizedBox(height: AppSpacing.sm),
            Text(tour.descriptionTh!, style: AppTextStyles.body),
          ],
          if (tour.highlights != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('ไฮไลต์', style: AppTextStyles.h3),
            const SizedBox(height: AppSpacing.sm),
            Text(tour.highlights!, style: AppTextStyles.body),
          ],
          const SizedBox(height: AppSpacing.lg),
          // Min age
          if (tour.minAge != null)
            _infoRow(Icons.person_outline, 'อายุขั้นต่ำ', '${tour.minAge} ปีขึ้นไป'),
          _infoRow(Icons.schedule_outlined, 'ระยะเวลา', '${tour.durationDays} วัน ${tour.durationNights} คืน'),
        ],
      ),
    );
  }

  Widget _buildPackagesTab(List<TourPackage> packages) {
    if (packages.isEmpty) {
      return const Center(child: Text('ยังไม่มีแพ็กเกจเปิดรับ'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: packages.length,
      itemBuilder: (_, i) {
        final p = packages[i];
        final depDate = parseDate(p.departureDate);
        final retDate = parseDate(p.returnDate);
        final isFull = p.availableSeats <= 0 || p.status == 'full';
        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: isFull ? AppColors.slate100 : AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(p.name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700))),
                  _statusPill(p.status, isFull),
                ],
              ),
              const SizedBox(height: 6),
              if (depDate != null && retDate != null)
                Text(formatThaiDateRange(depDate, retDate), style: AppTextStyles.bodySm),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatThb(p.priceAdult), style: AppTextStyles.price),
                  if (!isFull)
                    ElevatedButton(
                      onPressed: () => context.go('/booking/${p.id}'),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(100, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
                      child: const Text('จองเลย'),
                    )
                  else
                    const Text('เต็มแล้ว', style: TextStyle(fontSize: 13, color: AppColors.slate400)),
                ],
              ),
              if (!isFull && p.availableSeats <= 10)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('⚠️ เหลือเพียง ${p.availableSeats} ที่นั่ง', style: AppTextStyles.caption.copyWith(color: AppColors.error, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReviewsTab() {
    final async = ref.watch(tourReviewsProvider(widget.tourId));
    return async.when(
      loading: () => const LoadingSpinner(message: 'กำลังโหลดรีวิว...'),
      error: (e, _) => Center(child: Text('$e')),
      data: (reviews) {
        if (reviews.isEmpty) {
          return const Center(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('⭐', style: TextStyle(fontSize: 40)),
              SizedBox(height: 12),
              Text('ยังไม่มีรีวิว'),
            ],
          ));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: reviews.length,
          itemBuilder: (_, i) => _reviewCard(reviews[i]),
        );
      },
    );
  }

  Widget _reviewCard(Review r) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.slate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            AvatarWidget(imageUrl: r.avatarUrl, name: r.name, size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                if (r.tripName != null) Text(r.tripName!, style: AppTextStyles.caption),
              ],
            )),
          ]),
          const SizedBox(height: AppSpacing.sm),
          if (r.rating != null) StarRating(rating: r.rating!),
          const SizedBox(height: AppSpacing.xs),
          Text(r.body, style: AppTextStyles.body),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
  );

  Widget _statusPill(String status, bool isFull) {
    final color = isFull ? AppColors.slate400 : AppColors.success;
    final text = isFull ? 'เต็ม' : status == 'open' ? 'เปิดรับ' : status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.full), border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Row(children: [
      Icon(icon, size: 16, color: AppColors.slate400),
      const SizedBox(width: 8),
      Text('$label: ', style: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600)),
      Text(value, style: AppTextStyles.bodySm),
    ]),
  );
}
