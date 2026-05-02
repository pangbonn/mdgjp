import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final double fontSize;

  const StatusBadge({super.key, required this.status, this.fontSize = 11});

  static const _labels = {
    'pending':       'รอดำเนินการ',
    'confirmed':     'ยืนยันแล้ว',
    'partially_paid': 'ชำระบางส่วน',
    'fully_paid':    'ชำระครบ',
    'completed':     'เสร็จสิ้น',
    'cancelled':     'ยกเลิก',
    'open':          'เปิดรับ',
    'full':          'เต็มแล้ว',
    'tentative':     'รอยืนยัน',
  };

  static Color _color(String s) => switch (s) {
    'pending'        => AppColors.statusPending,
    'confirmed'      => AppColors.statusConfirmed,
    'partially_paid' => AppColors.statusPaid,
    'fully_paid'     => AppColors.statusPaid,
    'completed'      => AppColors.statusCompleted,
    'cancelled'      => AppColors.statusCancelled,
    'open'           => AppColors.success,
    'full'           => AppColors.statusCancelled,
    'tentative'      => AppColors.warning,
    _                => AppColors.slate400,
  };

  @override
  Widget build(BuildContext context) {
    final color = _color(status);
    final label = _labels[status] ?? status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
