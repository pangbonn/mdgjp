import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../../account/providers/profile_provider.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(companySettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('เกี่ยวกับเรา')),
      body: settingsAsync.when(
        loading: () => const LoadingSpinner(),
        error: (e, _) => _buildFallback(),
        data: (settings) => _buildContent(settings),
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic>? s) {
    final name = s?['company_name'] as String? ?? 'Marda Tour';
    final desc = s?['description'] as String? ?? 'ผู้เชี่ยวชาญด้านทัวร์ผจญภัยและธรรมชาติ';
    final phone = s?['phone'] as String?;
    final email = s?['email'] as String?;
    final website = s?['website'] as String?;
    final line = s?['line_official'] as String?;
    final logo = s?['logo_url'] as String?;
    final fb = s?['facebook_url'] as String?;
    final ig = s?['instagram_url'] as String?;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.lg),
          // Logo
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.slate100)),
            child: logo != null
              ? ClipRRect(borderRadius: BorderRadius.circular(AppRadius.xl), child: CachedNetworkImage(imageUrl: logo, fit: BoxFit.cover))
              : const Center(child: Text('🌿', style: TextStyle(fontSize: 44))),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(name, style: AppTextStyles.h2, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xl),

          // Description
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.lg), border: Border.all(color: AppColors.slate100)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('เรื่องราวของเรา', style: AppTextStyles.h3),
                const SizedBox(height: AppSpacing.sm),
                Text(desc, style: AppTextStyles.body),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Contact
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.lg), border: Border.all(color: AppColors.slate100)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ติดต่อเรา', style: AppTextStyles.h3),
                const SizedBox(height: AppSpacing.md),
                if (phone != null) _contactRow('📞', phone, () => launchUrl(Uri.parse('tel:$phone'))),
                if (email != null) _contactRow('📧', email, () => launchUrl(Uri.parse('mailto:$email'))),
                if (line != null)  _contactRow('💬', 'LINE: $line', () {}),
                if (website != null) _contactRow('🌐', website, () => launchUrl(Uri.parse(website))),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Social
          if (fb != null || ig != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.lg), border: Border.all(color: AppColors.slate100)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Social Media', style: AppTextStyles.h3),
                  const SizedBox(height: AppSpacing.md),
                  if (fb != null) _contactRow('👍', 'Facebook', () => launchUrl(Uri.parse(fb))),
                  if (ig != null) _contactRow('📷', 'Instagram', () => launchUrl(Uri.parse(ig))),
                ],
              ),
            ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildFallback() => _buildContent(null);

  Widget _contactRow(String emoji, String text, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: AppTextStyles.body.copyWith(color: AppColors.primary))),
        const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppColors.slate300),
      ]),
    ),
  );
}
