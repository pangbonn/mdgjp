import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  static const _slides = [
    _OnboardingSlide(
      emoji: '🛡️',
      gradient: [Color(0xFF1A3C2E), Color(0xFF2D5A3F)],
      badge: 'ความปลอดภัย',
      badgeColor: Color(0xFF16A34A),
      title: 'ปลอดภัย 100%',
      subtitle: 'ไกด์ผ่านการรับรองมาตรฐาน\nทุกทริปมีประกันการเดินทาง',
      psychology: 'Authority · Trust',
      detail1: '🏆 ไกด์มืออาชีพ',
      detail2: '🛡️ ประกันอุบัติเหตุ',
      detail3: '🏕️ อุปกรณ์มาตรฐาน',
    ),
    _OnboardingSlide(
      emoji: '👥',
      gradient: [Color(0xFF1E3A5F), Color(0xFF2563EB)],
      badge: 'Social Proof',
      badgeColor: Color(0xFF3B82F6),
      title: 'จอง 2,400+ ทริปแล้ว',
      subtitle: 'ลูกค้ากว่า 2,400 คนไว้วางใจ\nคะแนนเฉลี่ย 4.8 ★',
      psychology: 'Social Proof',
      detail1: '⭐ 4.8 คะแนนเฉลี่ย',
      detail2: '💬 รีวิวจริงจากลูกค้า',
      detail3: '🔄 กลับมาจองซ้ำ 68%',
    ),
    _OnboardingSlide(
      emoji: '⚡',
      gradient: [Color(0xFF4A1942), Color(0xFF7C3AED)],
      badge: 'ง่ายมาก',
      badgeColor: Color(0xFF8B5CF6),
      title: 'จองง่าย ใน 3 นาที',
      subtitle: 'เลือกทัวร์ → กรอกข้อมูล\n→ ชำระเงิน เสร็จสิ้น!',
      psychology: 'Cognitive Load ↓',
      detail1: '📱 จองผ่านมือถือ 100%',
      detail2: '💳 ชำระหลายช่องทาง',
      detail3: '🔔 แจ้งเตือนทุกขั้นตอน',
    ),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (!mounted) return;
    context.go('/');
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _pageCtrl.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOutCubic);
    } else {
      _done();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];

    return Scaffold(
      body: Stack(
        children: [
          // PageView
          PageView.builder(
            controller: _pageCtrl,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => _OnboardingPage(slide: _slides[i]),
          ),

          // Skip button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 20,
            child: TextButton(
              onPressed: _done,
              child: Text('ข้าม', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, MediaQuery.of(context).padding.bottom + AppSpacing.xl),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.5)],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dot indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _page == i ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _page == i ? Colors.white : Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  // CTA button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: slide.gradient.first,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _page < _slides.length - 1 ? 'ถัดไป' : 'เริ่มต้นใช้งาน',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 8),
                          Icon(_page < _slides.length - 1 ? Icons.arrow_forward_rounded : Icons.check_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final _OnboardingSlide slide;
  const _OnboardingPage({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: slide.gradient,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 60, AppSpacing.xl, 200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: slide.badgeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: slide.badgeColor.withValues(alpha: 0.4)),
                ),
                child: Text(slide.badge, style: TextStyle(color: slide.badgeColor, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Emoji illustration
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
                ),
                child: Center(
                  child: Text(slide.emoji, style: const TextStyle(fontSize: 56)),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Title
              Text(
                slide.title,
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15),
              ),
              const SizedBox(height: AppSpacing.md),

              // Subtitle
              Text(
                slide.subtitle,
                style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.8), height: 1.6, fontWeight: FontWeight.w400),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Detail pills
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _pill(slide.detail1),
                  _pill(slide.detail2),
                  _pill(slide.detail3),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadius.full),
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
    ),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
  );
}

class _OnboardingSlide {
  final String emoji;
  final List<Color> gradient;
  final String badge;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final String psychology;
  final String detail1, detail2, detail3;

  const _OnboardingSlide({
    required this.emoji,
    required this.gradient,
    required this.badge,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.psychology,
    required this.detail1,
    required this.detail2,
    required this.detail3,
  });
}
