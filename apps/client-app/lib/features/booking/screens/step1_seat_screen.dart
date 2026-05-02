import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/thai_date.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../providers/booking_provider.dart';
import 'step2_travelers_screen.dart';

class Step1SeatScreen extends ConsumerStatefulWidget {
  final String packageId;
  const Step1SeatScreen({super.key, required this.packageId});

  @override
  ConsumerState<Step1SeatScreen> createState() => _Step1SeatScreenState();
}

class _Step1SeatScreenState extends ConsumerState<Step1SeatScreen> {
  int _adults = 1;
  int _children = 0;

  @override
  Widget build(BuildContext context) {
    final pkgAsync = ref.watch(packageDetailProvider(widget.packageId));

    return Scaffold(
      appBar: AppBar(title: const Text('เลือกจำนวน')),
      body: pkgAsync.when(
        loading: () => const LoadingSpinner(),
        error: (e, _) => Center(child: Text('$e')),
        data: (pkg) {
          if (pkg == null) return const Center(child: Text('ไม่พบแพ็กเกจ'));
          final depDate = parseDate(pkg.departureDate);
          final retDate = parseDate(pkg.returnDate);

          return Column(
            children: [
              // Step indicator
              _buildStepBar(1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Package summary card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.forest,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pkg.name, style: AppTextStyles.h3.copyWith(color: Colors.white)),
                            const SizedBox(height: 4),
                            if (depDate != null && retDate != null)
                              Text(formatThaiDateRange(depDate, retDate), style: AppTextStyles.bodySm.copyWith(color: Colors.white70)),
                            const SizedBox(height: 6),
                            Text('เหลือ ${pkg.availableSeats} ที่นั่ง', style: TextStyle(color: pkg.availableSeats <= 5 ? AppColors.amber : Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text('จำนวนผู้เดินทาง', style: AppTextStyles.h3),
                      const SizedBox(height: AppSpacing.lg),
                      _counterRow('ผู้ใหญ่', '(อายุ 12+ ปี)', formatThb(pkg.priceAdult), _adults, min: 1, max: pkg.availableSeats - _children,
                        onChanged: (v) => setState(() => _adults = v)),
                      const Divider(height: 28),
                      _counterRow('เด็ก', '(ต่ำกว่า 12 ปี)', formatThb(pkg.priceChild ?? pkg.priceAdult * 0.7), _children, max: pkg.availableSeats - _adults,
                        onChanged: (v) => setState(() => _children = v)),
                      const SizedBox(height: AppSpacing.xl),
                      // Price summary
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.mist,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Column(
                          children: [
                            _priceRow('ผู้ใหญ่ ${_adults} คน', formatThb(pkg.priceAdult * _adults)),
                            if (_children > 0) _priceRow('เด็ก $_children คน', formatThb((pkg.priceChild ?? pkg.priceAdult * 0.7) * _children)),
                            const Divider(height: 16),
                            _priceRow('รวม', formatThb(pkg.priceAdult * _adults + (pkg.priceChild ?? pkg.priceAdult * 0.7) * _children), isBold: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildBottomBar(pkg),
            ],
          );
        },
      ),
    );
  }

  Widget _counterRow(String title, String sub, String price, int value, {int min = 0, required int max, required ValueChanged<int> onChanged}) {
    return Row(
      children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
            Text(sub, style: AppTextStyles.caption),
            Text(price, style: AppTextStyles.bodySm.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
          ],
        )),
        Row(children: [
          _counterBtn(Icons.remove_rounded, value <= min ? null : () => onChanged(value - 1)),
          SizedBox(width: 40, child: Text('$value', textAlign: TextAlign.center, style: AppTextStyles.h3)),
          _counterBtn(Icons.add_rounded, value >= max ? null : () => onChanged(value + 1)),
        ]),
      ],
    );
  }

  Widget _counterBtn(IconData icon, VoidCallback? onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: onTap == null ? AppColors.slate100 : AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: onTap == null ? AppColors.slate200 : AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Icon(icon, size: 18, color: onTap == null ? AppColors.slate300 : AppColors.primary),
    ),
  );

  Widget _priceRow(String label, String value, {bool isBold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: isBold ? AppTextStyles.body.copyWith(fontWeight: FontWeight.w700) : AppTextStyles.bodySm),
        Text(value, style: isBold ? AppTextStyles.price : AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _buildBottomBar(pkg) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -4))]),
      child: ElevatedButton(
        onPressed: () {
          ref.read(bookingDraftProvider.notifier).setPackage(pkg);
          ref.read(bookingDraftProvider.notifier).setSeats(_adults, _children);
          context.push('/booking/${pkg.id}/step2');
        },
        child: const Text('ถัดไป: ข้อมูลผู้เดินทาง'),
      ),
    );
  }

  Widget _buildStepBar(int current) {
    const steps = ['ที่นั่ง', 'ผู้เดินทาง', 'สรุป', 'ชำระ'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(steps.length, (i) {
          final isActive = i + 1 == current;
          final isDone   = i + 1 < current;
          return Row(
            children: [
              if (i > 0) Container(width: 32, height: 1.5, color: isDone ? AppColors.primary : AppColors.slate200),
              Column(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive ? AppColors.primary : isDone ? AppColors.primary.withValues(alpha: 0.2) : AppColors.slate100,
                  ),
                  child: Center(child: isDone
                    ? const Icon(Icons.check, size: 14, color: AppColors.primary)
                    : Text('${i+1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isActive ? Colors.white : AppColors.slate400))),
                ),
                const SizedBox(height: 3),
                Text(steps[i], style: TextStyle(fontSize: 9, color: isActive ? AppColors.primary : AppColors.slate400, fontWeight: isActive ? FontWeight.w700 : FontWeight.w400)),
              ]),
            ],
          );
        }),
      ),
    );
  }
}
