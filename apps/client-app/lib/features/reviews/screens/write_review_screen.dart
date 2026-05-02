import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../../../shared/widgets/star_rating.dart';
import '../../bookings/providers/bookings_provider.dart';
import '../providers/review_provider.dart';

class WriteReviewScreen extends ConsumerStatefulWidget {
  final String bookingId;
  const WriteReviewScreen({super.key, required this.bookingId});

  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  final _bodyCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _bodyCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingAsync = ref.watch(bookingDetailProvider(widget.bookingId));
    final reviewAsync  = ref.watch(myBookingReviewProvider(widget.bookingId));
    final writeState   = ref.watch(writeReviewProvider);
    final user         = ref.watch(currentUserProvider);

    // Pre-fill name from user metadata
    if (_nameCtrl.text.isEmpty && user != null) {
      _nameCtrl.text = user.userMetadata?['full_name'] ?? '';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('เขียนรีวิว')),
      body: bookingAsync.when(
        loading: () => const LoadingSpinner(),
        error: (e, _) => Center(child: Text('$e')),
        data: (booking) {
          if (booking == null) return const Center(child: Text('ไม่พบข้อมูล'));
          final pkg = booking.package;
          final tourName = (pkg?.tours?['title_th'] ?? pkg?.name ?? '') as String;
          final tourId = pkg?.tourId ?? '';

          return reviewAsync.when(
            loading: () => const LoadingSpinner(),
            error: (e, _) => Center(child: Text('$e')),
            data: (existingReview) {
              // Already submitted and approved → show thank you
              if (existingReview != null && existingReview.status == 'approved' && existingReview.body.isNotEmpty) {
                return _buildThanks();
              }

              // Pre-fill from existing review
              if (existingReview != null && _bodyCtrl.text.isEmpty) {
                _bodyCtrl.text = existingReview.body;
                if (existingReview.rating != null) _rating = existingReview.rating!;
              }

              if (writeState.isSuccess) return _buildThanks();

              return _buildForm(tourName, tourId, existingReview?.id, writeState);
            },
          );
        },
      ),
    );
  }

  Widget _buildForm(String tourName, String tourId, String? existingId, WriteReviewState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tour name
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(color: AppColors.forest, borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('รีวิวทริป', style: AppTextStyles.caption.copyWith(color: Colors.white70)),
              Text(tourName, style: AppTextStyles.h3.copyWith(color: Colors.white)),
            ]),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Rating
          Text('ให้คะแนนทริปนี้', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: InteractiveStarRating(
              rating: _rating,
              size: 44,
              onRatingChanged: (v) => setState(() => _rating = v),
            ),
          ),
          const SizedBox(height: 8),
          Center(child: Text(_ratingLabel(_rating), style: AppTextStyles.body.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700))),
          const SizedBox(height: AppSpacing.xl),

          // Name
          Text('ชื่อผู้รีวิว', style: AppTextStyles.label),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(hintText: 'ชื่อที่จะแสดงบนรีวิว'),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Body
          Text('เล่าประสบการณ์ของคุณ', style: AppTextStyles.label),
          const SizedBox(height: 6),
          TextFormField(
            controller: _bodyCtrl,
            maxLines: 5,
            decoration: const InputDecoration(hintText: 'ประสบการณ์ดีๆ ที่ได้รับจากทริปนี้...', alignLabelWithHint: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('* รีวิวจะแสดงหลังจากผ่านการตรวจสอบ', style: AppTextStyles.caption),

          if (state.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Text(state.error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
            ),
          ],

          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: state.isLoading ? null : () => _submit(tourId: tourId, existingId: existingId),
            child: state.isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('ส่งรีวิว'),
          ),
        ],
      ),
    );
  }

  Widget _buildThanks() => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, size: 50, color: AppColors.success),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('ขอบคุณสำหรับรีวิว!', style: AppTextStyles.h2),
          const SizedBox(height: 8),
          Text('รีวิวของคุณจะแสดงหลังผ่านการตรวจสอบ', style: AppTextStyles.bodySm, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: () => context.go('/bookings'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(160, 44)),
            child: const Text('กลับไปการจอง'),
          ),
        ],
      ),
    ),
  );

  Future<void> _submit({required String tourId, String? existingId}) async {
    if (_bodyCtrl.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('กรุณาเขียนรีวิวอย่างน้อย 10 ตัวอักษร')));
      return;
    }
    final booking = await ref.read(bookingDetailProvider(widget.bookingId).future);
    if (booking == null) return;

    await ref.read(writeReviewProvider.notifier).submit(
      bookingId: widget.bookingId,
      tourId: tourId,
      tripName: (booking.package?.tours?['title_th'] ?? booking.package?.name ?? '') as String,
      name: _nameCtrl.text.trim().isEmpty ? 'นักเดินทาง' : _nameCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      rating: _rating,
      existingReviewId: existingId,
    );
  }

  String _ratingLabel(int r) => switch (r) {
    5 => 'ยอดเยี่ยมมาก! 🎉',
    4 => 'ดีมาก 😊',
    3 => 'พอใช้ได้ 😐',
    2 => 'ควรปรับปรุง 😕',
    _ => 'ไม่ค่อยดี 😞',
  };
}
