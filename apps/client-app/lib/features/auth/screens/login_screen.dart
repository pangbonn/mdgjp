import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/validators.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_client.dart';
import '../providers/auth_provider.dart';

enum _LoginView { method, emailForm, otp, success }
enum _EmailMode { login, register, forgotPassword }

// ─────────────────────────────────────────────────────────────
// Public helper — เรียกจากที่ไหนก็ได้
// ─────────────────────────────────────────────────────────────
Future<void> showLoginDialog(BuildContext context, {String? nextPath}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,   // ให้ keyboard ดัน sheet ขึ้น
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _LoginSheet(nextPath: nextPath),
  );
}

// ─────────────────────────────────────────────────────────────
// LoginScreen — Full-screen fallback (ใช้เมื่อ route /login)
// ─────────────────────────────────────────────────────────────
class LoginScreen extends StatelessWidget {
  final String? nextPath;
  const LoginScreen({super.key, this.nextPath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: _LoginCard(nextPath: nextPath, showClose: false),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Bottom Sheet wrapper
// ─────────────────────────────────────────────────────────────
class _LoginSheet extends StatelessWidget {
  final String? nextPath;
  const _LoginSheet({this.nextPath});

  @override
  Widget build(BuildContext context) {
    return Padding(
      // ดัน sheet ขึ้นเมื่อ keyboard เปิด
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.slate200, borderRadius: BorderRadius.circular(99)),
              ),
            ),
            _LoginCard(nextPath: nextPath, showClose: true),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Card — content จริง (ใช้ร่วมกันทั้ง dialog & fullscreen)
// ─────────────────────────────────────────────────────────────
class _LoginCard extends ConsumerStatefulWidget {
  final String? nextPath;
  final bool showClose;
  const _LoginCard({this.nextPath, required this.showClose});

  @override
  ConsumerState<_LoginCard> createState() => _LoginCardState();
}

class _LoginCardState extends ConsumerState<_LoginCard> {
  _LoginView _view = _LoginView.method;
  _EmailMode _mode = _EmailMode.login;

  final _formKey    = GlobalKey<FormState>();
  final _emailCtrl  = TextEditingController();
  final _passCtrl   = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _otpCtrls   = List.generate(6, (_) => TextEditingController());
  final _otpFocuses = List.generate(6, (_) => FocusNode());

  String _otpType  = 'signup';
  String _errMsg   = '';
  bool   _showPass = false;
  bool   _isLoading = false;
  int    _countdown = 60;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    for (final c in _otpCtrls)   c.dispose();
    for (final f in _otpFocuses) f.dispose();
    super.dispose();
  }

  String get _otpValue => _otpCtrls.map((c) => c.text).join();
  void _setErr(String msg)  => setState(() { _errMsg = msg;  _isLoading = false; });
  void _setLoading(bool v)  => setState(() { _isLoading = v; _errMsg = ''; });

  void _onOtpChanged(int i, String v) {
    if (v.length == 1 && i < 5) _otpFocuses[i + 1].requestFocus();
    if (_otpValue.length == 6) _submitOtp();
  }

  void _onOtpBackspace(int i) {
    if (_otpCtrls[i].text.isEmpty && i > 0) {
      _otpFocuses[i - 1].requestFocus();
      _otpCtrls[i - 1].clear();
    }
  }

  // ── Actions ──────────────────────────────────────────────
  Future<void> _googleSignIn() async {
    _setLoading(true);
    final result = await ref.read(authNotifierProvider.notifier).signInWithGoogle();
    _handleResult(result);
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _setLoading(true);
    final auth = ref.read(authNotifierProvider.notifier);
    final result = await switch (_mode) {
      _EmailMode.login    => auth.signInWithEmail(_emailCtrl.text.trim(), _passCtrl.text),
      _EmailMode.register => auth.signUp(_emailCtrl.text.trim(), _passCtrl.text),
      _EmailMode.forgotPassword => auth.sendPasswordReset(_emailCtrl.text.trim()),
    };
    _handleResult(result);
  }

  Future<void> _submitOtp() async {
    final otp = _otpValue;
    if (otp.length < 6) return;
    _setLoading(true);
    final result = await ref.read(authNotifierProvider.notifier)
        .verifyOtp(_emailCtrl.text.trim(), otp, _otpType);
    _handleResult(result);
  }

  void _handleResult(AuthResult result) {
    if (!mounted) return;
    switch (result) {
      case AuthSuccess():
        setState(() { _view = _LoginView.success; _isLoading = false; });
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          Navigator.of(context).popUntil((r) => r.isFirst); // ปิด dialog
          context.go(widget.nextPath ?? '/');
        });
      case AuthOtpRequired(:final otpType):
        setState(() { _view = _LoginView.otp; _otpType = otpType; _isLoading = false; });
        _startCountdown();
      case AuthPasswordResetSent():
        _setErr('ส่งลิงก์รีเซ็ตรหัสผ่านไปที่อีเมลแล้ว');
        Future.delayed(const Duration(seconds: 3), () {
          if (!mounted) return;
          setState(() { _view = _LoginView.method; _errMsg = ''; });
        });
      case AuthError(:final message):
        _setErr(message);
    }
  }

  void _startCountdown() {
    setState(() => _countdown = 60);
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _countdown--);
      return _countdown > 0;
    });
  }

  // ── Build ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: switch (_view) {
            _LoginView.method    => _buildMethod(),
            _LoginView.emailForm => _buildEmailForm(),
            _LoginView.otp       => _buildOtp(),
            _LoginView.success   => _buildSuccess(),
          },
        ),
      ),
    );
  }

  // ── View: เลือกวิธีเข้าสู่ระบบ ──────────────────────────
  Widget _buildMethod() => Column(
    key: const ValueKey('method'),
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      if (widget.showClose)
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: const Icon(LucideIcons.x, size: 20, color: AppColors.slate400),
            onPressed: () => Navigator.of(context).pop(),
          ),
        )
      else
        const SizedBox(height: AppSpacing.md),
      _buildLogo(),
      const SizedBox(height: AppSpacing.xl),
      // Benefits (Reciprocity — แสดงประโยชน์ก่อนขอ login)
      Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FBF4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
        ),
        child: Column(
          children: [
            _benefitRow(LucideIcons.userCheck,   'autofill ข้อมูลจากบัญชี'),
            const SizedBox(height: 8),
            _benefitRow(LucideIcons.clipboardList, 'บันทึกประวัติการจองทั้งหมด'),
            const SizedBox(height: 8),
            _benefitRow(LucideIcons.bell,          'รับแจ้งเตือนสถานะทันที'),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      // Google
      _socialButton(
        icon: _googleIcon(),
        label: 'ยืนยันด้วย Google — ฟรี',
        onTap: _googleSignIn,
        isLoading: _isLoading,
        color: Colors.white,
        textColor: AppColors.slate700,
        borderColor: AppColors.slate200,
      ),
      const SizedBox(height: AppSpacing.md),
      Row(children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('หรือ', style: AppTextStyles.caption),
        ),
        const Expanded(child: Divider()),
      ]),
      const SizedBox(height: AppSpacing.md),
      // Email
      _socialButton(
        icon: const Icon(LucideIcons.mail, size: 18, color: AppColors.primary),
        label: 'เข้าสู่ระบบด้วยอีเมล',
        onTap: () => setState(() { _view = _LoginView.emailForm; _mode = _EmailMode.login; }),
        color: AppColors.primary.withValues(alpha: 0.06),
        textColor: AppColors.primary,
        borderColor: AppColors.primary.withValues(alpha: 0.2),
      ),
      const SizedBox(height: AppSpacing.lg),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.lock, size: 12, color: AppColors.slate400),
          const SizedBox(width: 4),
          Text('ปลอดภัย · ไม่มีค่าใช้จ่าย', style: AppTextStyles.caption.copyWith(color: AppColors.slate400)),
        ],
      ),
    ],
  );

  // ── View: Email Form ─────────────────────────────────────
  Widget _buildEmailForm() => Form(
    key: _formKey,
    child: Column(
      key: const ValueKey('email'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(children: [
          GestureDetector(
            onTap: () => setState(() => _view = _LoginView.method),
            child: const Icon(LucideIcons.arrowLeft, size: 20, color: AppColors.slate500),
          ),
          const SizedBox(width: 12),
          Expanded(child: Center(child: _buildLogo())),
          if (widget.showClose)
            IconButton(
              icon: const Icon(LucideIcons.x, size: 20, color: AppColors.slate400),
              onPressed: () => Navigator.of(context).pop(),
            ),
        ]),
        const SizedBox(height: AppSpacing.xl),
        // Mode toggle
        if (_mode != _EmailMode.forgotPassword)
          Row(children: [
            _modeTab('เข้าสู่ระบบ', _EmailMode.login),
            const SizedBox(width: AppSpacing.md),
            _modeTab('สมัครสมาชิก', _EmailMode.register),
          ]),
        if (_mode == _EmailMode.forgotPassword)
          Text('ลืมรหัสผ่าน', style: AppTextStyles.h3),
        const SizedBox(height: AppSpacing.lg),
        if (_errMsg.isNotEmpty) _errorBox(_errMsg),
        // Email
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'อีเมล',
            prefixIcon: const Icon(LucideIcons.mail, size: 18),
          ),
          validator: Validators.email,
        ),
        if (_mode != _EmailMode.forgotPassword) ...[
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _passCtrl,
            obscureText: !_showPass,
            decoration: InputDecoration(
              labelText: 'รหัสผ่าน',
              prefixIcon: const Icon(LucideIcons.lock, size: 18),
              suffixIcon: IconButton(
                icon: Icon(_showPass ? LucideIcons.eyeOff : LucideIcons.eye, size: 18),
                onPressed: () => setState(() => _showPass = !_showPass),
              ),
            ),
            validator: Validators.password,
          ),
        ],
        if (_mode == _EmailMode.register) ...[
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _confirmCtrl,
            obscureText: !_showPass,
            decoration: const InputDecoration(
              labelText: 'ยืนยันรหัสผ่าน',
              prefixIcon: Icon(LucideIcons.lock, size: 18),
            ),
            validator: (v) => v != _passCtrl.text ? 'รหัสผ่านไม่ตรงกัน' : null,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton(
          onPressed: _isLoading ? null : _submitEmail,
          child: _isLoading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(_mode == _EmailMode.login ? 'เข้าสู่ระบบ'
                : _mode == _EmailMode.register ? 'สมัครสมาชิก'
                : 'ส่งลิงก์รีเซ็ต'),
        ),
        if (_mode == _EmailMode.login) ...[
          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton(
              onPressed: () => setState(() { _mode = _EmailMode.forgotPassword; _errMsg = ''; }),
              child: const Text('ลืมรหัสผ่าน?'),
            ),
          ),
        ],
      ],
    ),
  );

  // ── View: OTP ────────────────────────────────────────────
  Widget _buildOtp() => Column(
    key: const ValueKey('otp'),
    children: [
      Row(children: [
        GestureDetector(
          onTap: () => setState(() => _view = _LoginView.emailForm),
          child: const Icon(LucideIcons.arrowLeft, size: 20, color: AppColors.slate500),
        ),
        const Spacer(),
        if (widget.showClose)
          IconButton(
            icon: const Icon(LucideIcons.x, size: 20, color: AppColors.slate400),
            onPressed: () => Navigator.of(context).pop(),
          ),
      ]),
      const SizedBox(height: AppSpacing.lg),
      Container(
        width: 64, height: 64,
        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: const Icon(LucideIcons.mailCheck, size: 32, color: AppColors.primary),
      ),
      const SizedBox(height: AppSpacing.md),
      Text('ยืนยัน OTP', style: AppTextStyles.h3),
      const SizedBox(height: 6),
      Text('ส่งรหัส 6 หลักไปที่\n${_emailCtrl.text}',
        textAlign: TextAlign.center, style: AppTextStyles.bodySm),
      const SizedBox(height: AppSpacing.xl),
      if (_errMsg.isNotEmpty) ...[_errorBox(_errMsg), const SizedBox(height: AppSpacing.md)],
      // OTP boxes
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(6, _otpBox),
      ),
      const SizedBox(height: AppSpacing.xl),
      ElevatedButton(
        onPressed: _isLoading || _otpValue.length < 6 ? null : _submitOtp,
        child: _isLoading
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Text('ยืนยัน'),
      ),
      const SizedBox(height: AppSpacing.md),
      if (_countdown > 0)
        Text('ส่งรหัสใหม่ได้ใน $_countdown วินาที', style: AppTextStyles.caption)
      else
        TextButton(
          onPressed: () async {
            await supabase.auth.resend(type: OtpType.signup, email: _emailCtrl.text.trim());
            _startCountdown();
          },
          child: const Text('ส่งรหัสใหม่'),
        ),
    ],
  );

  // ── View: Success ────────────────────────────────────────
  Widget _buildSuccess() => Column(
    key: const ValueKey('success'),
    children: [
      const SizedBox(height: AppSpacing.xl),
      Container(
        width: 72, height: 72,
        decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: const Icon(LucideIcons.checkCircle, size: 44, color: AppColors.success),
      ),
      const SizedBox(height: AppSpacing.lg),
      Text('เข้าสู่ระบบสำเร็จ!', style: AppTextStyles.h3),
      const SizedBox(height: 6),
      Text('กำลังพาคุณเข้าสู่แอป...', style: AppTextStyles.bodySm),
      const SizedBox(height: AppSpacing.xl),
    ],
  );

  // ── Sub Widgets ──────────────────────────────────────────
  Widget _buildLogo() => Column(
    children: [
      const Text('🌿 Marda Tour',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.forest)),
      const SizedBox(height: 2),
      Text('ยินดีต้อนรับ', style: AppTextStyles.bodySm),
    ],
  );

  Widget _otpBox(int i) => Container(
    width: 44, height: 52,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    child: TextFormField(
      controller: _otpCtrls[i],
      focusNode: _otpFocuses[i],
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 1,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        counterText: '',
        contentPadding: EdgeInsets.zero,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: const BorderSide(color: AppColors.slate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      onChanged: (v) => v.isEmpty ? _onOtpBackspace(i) : _onOtpChanged(i, v),
    ),
  );

  Widget _modeTab(String label, _EmailMode mode) => GestureDetector(
    onTap: () => setState(() { _mode = mode; _errMsg = ''; }),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _mode == mode ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600,
          color: _mode == mode ? Colors.white : AppColors.slate500,
        ),
      ),
    ),
  );

  Widget _socialButton({
    required Widget icon,
    required String label,
    required VoidCallback onTap,
    bool isLoading = false,
    required Color color,
    required Color textColor,
    required Color borderColor,
  }) => GestureDetector(
    onTap: isLoading ? null : onTap,
    child: Container(
      width: double.infinity, height: 52,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor),
      ),
      child: isLoading
        ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)))
        : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            icon, const SizedBox(width: 10),
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
          ]),
    ),
  );

  Widget _googleIcon() => Container(
    width: 20, height: 20,
    decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
    child: const Center(
      child: Text('G', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF4285F4))),
    ),
  );

  Widget _benefitRow(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 16, color: AppColors.primary),
      const SizedBox(width: 10),
      Text(text, style: AppTextStyles.bodySm.copyWith(color: AppColors.slate600)),
    ],
  );

  Widget _errorBox(String msg) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.error.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
    ),
    child: Text(msg, style: const TextStyle(fontSize: 13, color: AppColors.error)),
  );
}

// ── Shared radius constants ───────────────────────────────────
class AppRadius {
  static const sm   = 8.0;
  static const md   = 12.0;
  static const lg   = 16.0;
  static const xl   = 24.0;
  static const full = 999.0;
}
