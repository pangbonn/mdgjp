import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/thai_date.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/bookings_provider.dart';

class BookingDetailScreen extends ConsumerWidget {
  final String bookingId;
  const BookingDetailScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bookingDetailProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: const Text('รายละเอียดการจอง')),
      body: async.when(
        loading: () => const LoadingSpinner(),
        error: (e, _) => Center(child: Text('$e')),
        data: (booking) {
          if (booking == null) {
            return const Center(child: Text('ไม่พบข้อมูลการจอง'));
          }
          final pkg = booking.package;
          final depDate = parseDate(pkg?.departureDate);
          final retDate = parseDate(pkg?.returnDate);
          final tourName = (pkg?.tours?['title_th'] ?? pkg?.name ?? 'ทัวร์') as String;
          final isCompleted = booking.status == 'completed';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(booking.bookingCode, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w700)),
                          StatusBadge(status: booking.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(tourName, style: AppTextStyles.h3.copyWith(color: Colors.white), maxLines: 2),
                      const SizedBox(height: 6),
                      if (depDate != null && retDate != null)
                        Text(formatThaiDateRange(depDate, retDate), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      // Copy booking code
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: booking.bookingCode));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('คัดลอกรหัสจองแล้ว')));
                        },
                        child: const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Row(children: [
                            Icon(Icons.copy_outlined, size: 13, color: Colors.white54),
                            SizedBox(width: 4),
                            Text('คัดลอกรหัสจอง', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Travelers
                if (booking.travelers?.isNotEmpty == true) ...[
                  Text('ผู้เดินทาง', style: AppTextStyles.h3),
                  const SizedBox(height: AppSpacing.sm),
                  ...?(booking.travelers?.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Container(width: 28, height: 28, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: Center(child: Text(t.isLead ? '👤' : '👥', style: const TextStyle(fontSize: 14)))),
                      const SizedBox(width: 10),
                      Text('${t.firstName} ${t.lastName}', style: AppTextStyles.body),
                      if (t.isLead) ...[
                        const SizedBox(width: 6),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.full)),
                          child: const Text('หัวหน้ากลุ่ม', style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w700))),
                      ],
                    ]),
                  ))),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Payments
                Text('การชำระเงิน', style: AppTextStyles.h3),
                const SizedBox(height: AppSpacing.sm),
                if (booking.payments?.isEmpty != false)
                  Text('ยังไม่มีการชำระเงิน', style: AppTextStyles.bodySm)
                else
                  ...?(booking.payments?.map((p) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.md), border: Border.all(color: AppColors.slate100)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.paymentType == 'deposit' ? 'มัดจำ' : 'ชำระเต็มจำนวน', style: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w700)),
                          if (p.paidAt != null) Text(formatThaiDate(parseDate(p.paidAt)!), style: AppTextStyles.caption),
                        ]),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(formatThb(p.amount), style: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
                          StatusBadge(status: p.status, fontSize: 10),
                        ]),
                      ],
                    ),
                  ))),

                const SizedBox(height: AppSpacing.lg),
                // Total
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ยอดรวมทั้งหมด', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                      Text(formatThb(booking.totalPrice), style: AppTextStyles.price),
                    ],
                  ),
                ),

                // Review CTA
                if (isCompleted) ...[
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton.icon(
                    onPressed: () => context.go('/bookings/$bookingId/review'),
                    icon: const Text('⭐', style: TextStyle(fontSize: 16)),
                    label: const Text('เขียนรีวิวทริปนี้'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber, foregroundColor: AppColors.forest),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
