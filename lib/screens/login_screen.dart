import 'package:flutter/material.dart';
import '../utils/phone_format.dart';
import '../navigation/app_nav.dart';
import '../services/biometric_auth_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/exit_confirmation_scope.dart';

const _navy = Color(0xFFFFFFFF);
const _navyMid = Color(0xFFE5F5F0);
const _cyan = Color(0xFF159B68);
const _cyanLight = Color(0xFF159B68);

class LoginScreen extends StatefulWidget {
  final bool startAtCredentials;
  final bool initialAsSeller;

  const LoginScreen({super.key, this.startAtCredentials = false, this.initialAsSeller = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _asSeller = false;
  bool _biometricEnabled = false;
  bool _biometricLoading = false;

  @override
  void initState() {
    super.initState();
    _asSeller = widget.initialAsSeller;
    _loadBiometricOption();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadBiometricOption() async {
    final enabled = await BiometricAuthService.instance.isConfigured(asSeller: _asSeller);
    if (mounted) setState(() => _biometricEnabled = enabled);
  }

  Future<void> _loginWithBiometrics() async {
    setState(() => _biometricLoading = true);
    try {
      final account = await BiometricAuthService.instance.authenticateAccount(expectedAsSeller: _asSeller);
      if (!mounted) return;
      if (account == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ورود با اثر انگشت انجام نشد؛ با شماره موبایل و رمز وارد شوید')),
        );
        return;
      }
      final customerName = await _resolveCustomerName(
        asSeller: account.asSeller,
        phone: account.phone,
      );
      if (!mounted) return;
      if (!account.asSeller && customerName == null) return;
      goHomeAfterLogin(
        asSeller: account.asSeller,
        phone: account.phone,
        displayName: customerName ?? '',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطا در احراز هویت؛ با شماره موبایل و رمز وارد شوید')),
        );
      }
    } finally {
      if (mounted) setState(() => _biometricLoading = false);
    }
  }

  Future<String?> _resolveCustomerName({
    required bool asSeller,
    required String phone,
  }) async {
    if (asSeller) return '';
    final savedName = await Session.instance.getSavedDisplayName(
      asSeller: false,
      phone: phone,
    );
    if (savedName.isNotEmpty) return savedName;
    if (!mounted) return null;

    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final enteredName = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تکمیل ثبت‌نام مشتری'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            decoration: const InputDecoration(
              labelText: 'نام مشتری',
              hintText: 'نام واقعی یا نام دلخواه شما',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'وارد کردن نام برای ثبت‌نام الزامی است'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
            child: const Text('ثبت نام و ادامه'),
          ),
        ],
      ),
    );
    controller.dispose();
    return enteredName?.trim().isNotEmpty == true ? enteredName!.trim() : null;
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final phone = PhoneFormat.normalize(_phoneController.text);
    final customerName = await _resolveCustomerName(
      asSeller: _asSeller,
      phone: phone,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!_asSeller && customerName == null) return;
    goHomeAfterLogin(
      asSeller: _asSeller,
      phone: phone,
      displayName: customerName ?? '',
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF12845A)),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(fontFamily: AppTheme.fontFamily, color: Color(0xFF607887), fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFF172B3A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFF172B3A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFF12845A), width: 1.7),
      ),
    );
  }

  Widget _buildRoleSelectionScreen() {
    void openCredentials(bool asSeller) {
      Navigator.of(context).push(PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) => LoginScreen(
          startAtCredentials: true,
          initialAsSeller: asSeller,
        ),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(.08, 0), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      ));
    }

    return ExitConfirmationScope(
      child: Scaffold(
        backgroundColor: _navy,
        body: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _LoginArchitecturePainter())),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(27),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [_cyanLight, _cyan, Color(0xFF12845A)],
                              ),
                              boxShadow: [
                                BoxShadow(color: _cyan.withOpacity(.22), blurRadius: 28, spreadRadius: 1),
                                const BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 9)),
                              ],
                            ),
                            child: Container(
                              margin: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFFFF),
                                borderRadius: BorderRadius.circular(23),
                                border: Border.all(color: _cyanLight.withOpacity(.55)),
                              ),
                              child: const Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned(top: 7, child: Icon(Icons.roofing_rounded, color: _cyan, size: 22)),
                                  Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: Row(
                                      textDirection: TextDirection.ltr,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text('I', style: TextStyle(fontSize: 53, height: 1, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -2)),
                                        Text('S', style: TextStyle(fontSize: 53, height: 1, fontWeight: FontWeight.w900, color: Color(0xFF172B3A), letterSpacing: -2)),
                                      ],
                                    ),
                                  ),
                                  Positioned(bottom: 6, child: Text('IRAN SAGHF', style: TextStyle(color: _cyanLight, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: 1.8))),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text('ایران سقف', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 29, height: 1.4, fontWeight: FontWeight.w800, color: Color(0xFF172B3A))),
                        const SizedBox(height: 7),
                        const Text('مدیریت هوشمند سفارش و فروش', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 14, color: Color(0xFF172B3A), fontWeight: FontWeight.w500)),
                        const SizedBox(height: 34),
                        const Text('برای ادامه، نوع حساب خود را انتخاب کنید', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 16, color: Color(0xFF172B3A), fontWeight: FontWeight.w700)),
                        const SizedBox(height: 20),
                        _RoleChoiceCard(
                          title: 'ورود مشتری',
                          subtitle: 'برای ثبت سفارش و پیگیری خرید',
                          icon: Icons.person_rounded,
                          onTap: () => openCredentials(false),
                        ),
                        const SizedBox(height: 15),
                        _RoleChoiceCard(
                          title: 'ورود فروشنده',
                          subtitle: 'برای مدیریت سفارش‌ها و فروش',
                          icon: Icons.storefront_rounded,
                          onTap: () => openCredentials(true),
                        ),
                        const SizedBox(height: 20),
                        const Text('ایران سقف؛ همراه مطمئن سفارش‌های شما', textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF788794), fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.startAtCredentials) {
      return ExitConfirmationScope(child: _buildRoleSelectionScreen());
    }
    return Scaffold(
      backgroundColor: _navy,
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _LoginArchitecturePainter())),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 52),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        Center(
                          child: Container(
                            width: 112,
                            height: 112,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(29),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [_cyanLight, _cyan, Color(0xFF12845A)],
                              ),
                              boxShadow: [
                                BoxShadow(color: _cyan.withOpacity(.22), blurRadius: 28, spreadRadius: 1),
                                const BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 9)),
                              ],
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFFFF),
                                borderRadius: BorderRadius.circular(25),
                                border: Border.all(color: _cyanLight.withOpacity(.55)),
                              ),
                              child: const Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned(top: 8, child: Icon(Icons.roofing_rounded, color: _cyan, size: 23)),
                                  Padding(
                                    padding: EdgeInsets.only(top: 13),
                                    child: Row(
                                      textDirection: TextDirection.ltr,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text('I', style: TextStyle(fontSize: 57, height: 1, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -2)),
                                        Text('S', style: TextStyle(fontSize: 57, height: 1, fontWeight: FontWeight.w900, color: Color(0xFF172B3A), letterSpacing: -2)),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 7,
                                    child: Text('IRAN SAGHF', style: TextStyle(color: _cyanLight, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 19),
                        const Text('ایران سقف', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 29, height: 1.4, fontWeight: FontWeight.w800, color: Color(0xFF172B3A))),
                        const SizedBox(height: 7),
                        const Text('مدیریت هوشمند سفارش و فروش', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 14, color: Color(0xFF172B3A), fontWeight: FontWeight.w500)),
                        const SizedBox(height: 25),
                        Container(
                          padding: const EdgeInsets.fromLTRB(19, 21, 19, 19),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(color: _cyan.withOpacity(.55), width: 1),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 24, offset: Offset(0, 12)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _asSeller ? 'ورود فروشنده' : 'ورود مشتری',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF172B3A)),
                              ),
                              const SizedBox(height: 19),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => Navigator.of(context).maybePop(),
                                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                                  label: const Text('تغییر نوع حساب'),
                                  style: TextButton.styleFrom(foregroundColor: _cyanLight),
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                textDirection: TextDirection.ltr,
                                textAlign: TextAlign.left,
                                style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 15, fontWeight: FontWeight.w600),
                                cursorColor: const Color(0xFF159B68),
                                decoration: _inputDecoration(label: 'شماره موبایل', icon: Icons.phone_android_rounded),
                                validator: (value) => PhoneFormat.validateMessage(value),
                              ),
                              const SizedBox(height: 13),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 15, fontWeight: FontWeight.w600),
                                cursorColor: const Color(0xFF159B68),
                                decoration: _inputDecoration(
                                  label: 'رمز عبور',
                                  icon: Icons.lock_outline_rounded,
                                  suffix: IconButton(
                                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                    icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: const Color(0xFF12845A)),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'رمز عبور را وارد کنید';
                                  if (value.length < 4) return 'رمز عبور کوتاه است';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _login,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _cyan,
                                    foregroundColor: _navy,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: _navy))
                                      : const Text('ورود', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                ),
                              ),
                              if (_biometricEnabled) ...[
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _biometricLoading ? null : _loginWithBiometrics,
                                  icon: const Icon(Icons.fingerprint_rounded),
                                  label: Text(_biometricLoading ? 'در حال بررسی...' : 'ورود با اثر انگشت'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _cyanLight,
                                    side: BorderSide(color: _cyan.withOpacity(.6)),
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _RoleChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _cyan.withOpacity(.45)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _cyan.withOpacity(.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: _cyan, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Color(0xFF172B3A), fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Color(0xFF788794), fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_back_ios_new_rounded, color: _cyan, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginArchitecturePainter extends CustomPainter {
  const _LoginArchitecturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF159B68).withOpacity(.06)
      ..strokeWidth = 1;
    for (var i = -size.height; i < size.width + size.height; i += 28) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i - size.height, size.height), p);
    }
  }

  @override
  bool shouldRepaint(covariant _LoginArchitecturePainter oldDelegate) => false;
}
