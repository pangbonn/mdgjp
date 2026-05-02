import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/thai_date.dart';
import '../../../shared/models/booking.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/bookings_provider.dart';

class BookingsListScreen extends ConsumerWidget {
  const BookingsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('การจองของฉัน')),
      body: async.when(
        loading: () => const LoadingSpinner(message: 'กำลังโหลด...'),
        error: (e, _) => Center(child: Text('$e')),
        data: (bookings) {
          if (bookings.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('📋', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 16),
                  Text('ยังไม่มีการจอง', style: AppTextStyles.body),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(160, 44)),
                    onPressed: () => context.go('/tours'),
                    child: const Text('เลือกทัวร์'),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 80),
            itemCount: bookings.length,
            itemBuilder: (_, i) => _BookingCard(booking: bookings[i]),
          );
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final pkg = booking.package;
    final depDate = parseDate(pkg?.departureDate);
    final tourName = (pkg?.tours?['title_th'] ?? pkg?.name ?? 'ทัวร์') as String;
    final isCompleted = booking.status == 'completed';

    return GestureDetector(
      onTap: () => context.go('/bookings/${booking.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.slate100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(booking.bookingCode, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
                      StatusBadge(status: booking.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(tourName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.forest), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  if (depDate != null)
                    Row(children: [
                      const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.slate400),
                      const SizedBox(width: 4),
                      Text(formatThaiDate(depDate), style: AppTextStyles.caption),
                    ]),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(formatThb(booking.totalPrice), style: AppTextStyles.price.copyWith(fontSize: 16)),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.slate400),
                    ],
                  ),
                ],
              ),
            ),
            // Review CTA for completed bookings
            if (isCompleted) ...[
              const Divider(height: 1),
              GestureDetector(
                onTap: () => context.go('/bookings/${booking.id}/review'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.lg)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('⭐', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 6),
                      Text('เขียนรีวิวทริปนี้', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.warning)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
