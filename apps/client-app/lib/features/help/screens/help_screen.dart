import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faqs = [
    ('ต้องเตรียมตัวอย่างไรก่อนเดินป่า?', 'ควรออกกำลังกายสม่ำเสมอล่วงหน้า 2-4 สัปดาห์ เตรียมรองเท้าเดินป่าที่เหมาะสม ฝึกสะพายเป้บรรจุน้ำหนักก่อน'),
    ('มีห้องน้ำระหว่างทางไหม?', 'บางเส้นทางมีห้องน้ำในจุดพัก บางเส้นทางต้องใช้ห้องน้ำธรรมชาติ ทีมงานจะแจ้งรายละเอียดก่อนเดินทาง'),
    ('ยกเลิกได้ไหม? ได้เงินคืนไหม?', 'ยกเลิกก่อน 30 วัน คืนเงิน 100%, 15-29 วัน คืน 50%, น้อยกว่า 15 วัน ไม่คืนเงิน'),
    ('อายุขั้นต่ำเท่าไหร่?', 'ขึ้นอยู่กับแต่ละทัวร์ ส่วนใหญ่ 12 ปีขึ้นไป สำหรับทริปผจญภัย 18 ปีขึ้นไป'),
    ('มีประกันการเดินทางไหม?', 'ทุกทริปมีประกันอุบัติเหตุคุ้มครองในระหว่างทริป แนะนำให้ทำประกันเพิ่มเติม'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ศูนย์ช่วยเหลือ')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick links
            Text('หัวข้อยอดนิยม', style: AppTextStyles.h3),
            const SizedBox(height: AppSpacing.md),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.5,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              children: [
                _quickLink('🥾', 'เตรียมตัวเดินป่า'),
                _quickLink('📦', 'Checklist อุปกรณ์'),
                _quickLink('💰', 'นโยบายคืนเงิน'),
                _quickLink('🛡️', 'ประกันเดินทาง'),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),

            // Contact
            Text('ติดต่อเรา', style: AppTextStyles.h3),
            const SizedBox(height: AppSpacing.md),
            _contactItem(Icons.email_outlined, 'อีเมล', 'info@mardatour.com', () => launchUrl(Uri.parse('mailto:info@mardatour.com'))),
            _contactItem(Icons.phone_outlined, 'โทรศัพท์', '02-xxx-xxxx', () => launchUrl(Uri.parse('tel:02xxxxxxx'))),
            _contactItem(Icons.chat_bubble_outline, 'LINE Official', '@mardatour', () {}),
            const SizedBox(height: AppSpacing.xl),

            // FAQ
            Text('คำถามที่พบบ่อย', style: AppTextStyles.h3),
            const SizedBox(height: AppSpacing.md),
            ...List.generate(_faqs.length, (i) => _FaqItem(q: _faqs[i].$1, a: _faqs[i].$2)),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _quickLink(String emoji, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.md), border: Border.all(color: AppColors.slate100)),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]),
  );

  Widget _contactItem(IconData icon, String type, String value, VoidCallback onTap) => ListTile(
    leading: Icon(icon, color: AppColors.primary),
    title: Text(type, style: AppTextStyles.bodySm.copyWith(color: AppColors.slate400)),
    subtitle: Text(value, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
  );
}

class _FaqItem extends StatefulWidget {
  final String q, a;
  const _FaqItem({required this.q, required this.a});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _open ? AppColors.primary.withValues(alpha: 0.3) : AppColors.slate100),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _open = !_open),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              color: Colors.transparent,
              child: Row(children: [
                Expanded(child: Text(widget.q, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600))),
                Icon(_open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
              ]),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
              child: Text(widget.a, style: AppTextStyles.body),
            ),
        ],
      ),
    );
  }
}
