import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../shared/widgets/avatar_widget.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('โปรไฟล์')),
      body: profileAsync.when(
        loading: () => const LoadingSpinner(),
        error: (e, _) => Center(child: Text('$e')),
        data: (profile) {
          final name = profile?.fullName ?? user?.userMetadata?['full_name'] ?? user?.email ?? 'ผู้ใช้งาน';
          final avatarUrl = profile?.avatarUrl ?? user?.userMetadata?['avatar_url'];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                // Avatar + name
                const SizedBox(height: AppSpacing.xl),
                AvatarWidget(imageUrl: avatarUrl, name: name as String, size: 80),
                const SizedBox(height: AppSpacing.md),
                Text(name as String, style: AppTextStyles.h3),
                if (user?.email != null) Text(user!.email!, style: AppTextStyles.bodySm),
                const SizedBox(height: AppSpacing.xl),

                // Menu items
                _menuItem(Icons.book_outlined,        'การจองของฉัน',     () => context.go('/bookings')),
                _menuItem(Icons.star_outline_rounded, 'รีวิวของฉัน',      () {}),
                _menuItem(Icons.person_outline,       'แก้ไขโปรไฟล์',     () {}),
                const Divider(height: 28),
                _menuItem(Icons.help_outline,         'ศูนย์ช่วยเหลือ',   () => context.go('/help')),
                _menuItem(Icons.info_outline,         'เกี่ยวกับเรา',      () => context.go('/about')),
                _menuItem(Icons.language,             'เปลี่ยนภาษา',      () {}),
                const Divider(height: 28),
                _menuItem(Icons.logout_rounded,       'ออกจากระบบ', () => _confirmSignOut(context, ref),
                  color: AppColors.error),
                const SizedBox(height: 60),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }

  Widget _menuItem(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.slate600, size: 22),
      title: Text(label, style: AppTextStyles.body.copyWith(color: color)),
      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: color?.withValues(alpha: 0.5) ?? AppColors.slate300),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ออกจากระบบ'),
        content: const Text('คุณต้องการออกจากระบบหรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ออกจากระบบ', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authNotifierProvider.notifier).signOut();
      if (context.mounted) context.go('/');
    }
  }
}
