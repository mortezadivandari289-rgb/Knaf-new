import 'package:flutter/material.dart';
import '../navigation/app_nav.dart';
import '../services/biometric_auth_service.dart';
import '../widgets/exit_confirmation_scope.dart';

const _navy = Color(0xFF07172D);
const _navyMid = Color(0xFF0A2B4B);
const _cyan = Color(0xFF5AD6E8);
const _cyanLight = Color(0xFFB7F5F8);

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
      goHomeAfterLogin(asSeller: account.asSeller, phone: account.phone);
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

  void _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _isLoading = false);
    goHomeAfterLogin(asSeller: _asSeller, phone: _phoneController.text.trim());
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF1686A5)),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: Color(0xFF607887), fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFD8E6EC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFD8E6EC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFF1686A5), width: 1.7),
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
                                colors: [_cyanLight, _cyan, Color(0xFF126C96)],
                              ),
                              boxShadow: [
                                BoxShadow(color: _cyan.withOpacity(.22), blurRadius: 28, spreadRadius: 1),
                                const BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 9)),
                              ],
                            ),
                            child: Container(
                              margin: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF09233D),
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
                                        Text('S', style: TextStyle(fontSize: 53, height: 1, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -2)),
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
                          style: TextStyle(fontSize: 29, height: 1.4, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 7),
                        const Text('مدیریت هوشمند سفارش و فروش', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 14, color: Color(0xFFD8EAF3), fontWeight: FontWeight.w500)),
                        const SizedBox(height: 34),
                        const Text('برای ادامه، نوع حساب خود را انتخاب کنید', textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                          style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w700)),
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
                          style: TextStyle(color: Color(0xFF91AFC2), fontSize: 11)),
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
                                  colors: [_cyanLight, _cyan, Color(0xFF126C96)],
                                ),
                                boxShadow: [
                                  BoxShadow(color: _cyan.withOpacity(.22), blurRadius: 28, spreadRadius: 1),
                                  const BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 9)),
                                ],
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF09233D),
                                  borderRadius: BorderRadius.circular(25),
                                  border: Border.all(color: _cyanLight.withOpacity(.55)),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    const Positioned(
                                      top: 8,
                                      child: Icon(Icons.roofing_rounded, color: _cyan, size: 23),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.only(top: 13),
                                      child: Row(
                                        textDirection: TextDirection.ltr,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text('I', style: TextStyle(fontSize: 57, height: 1, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -2)),
                                          Text('S', style: TextStyle(fontSize: 57, height: 1, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -2)),
                                        ],
                                      ),
                                    ),
                                    const Positioned(
                                      bottom: 7,
                                      child: Text('IRAN SAGHF', style: TextStyle(color: _cyanLight, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 19),
                          const Text(
                            'ایران سقف',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(fontSize: 29, height: 1.4, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'مدیریت هوشمند سفارش و فروش',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(fontSize: 14, color: Color(0xFFD8EAF3), fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 25),
                          Container(
                            padding: const EdgeInsets.fromLTRB(19, 21, 19, 19),
                            decoration: BoxDecoration(
                              color: const Color(0xFF102B45),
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
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                                if (pendingOrderId != null) ...[
                                  const SizedBox(height: 9),
                                  Text(
                                    'پس از ورود به سفارش مربوط به اعلان هدایت می‌شوید',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: _cyanLight, fontSize: 12),
                                  ),
                                ],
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
                                const SizedBox(height: 19),
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.left,
                                  style: const TextStyle(color: Color(0xFF102B43), fontSize: 15, fontWeight: FontWeight.w600),
                                  cursorColor: const Color(0xFF087FA7),
                                  decoration: _inputDecoration(label: 'شماره موبایل', icon: Icons.phone_android_rounded),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'شماره موبایل را وارد کنید';
                                    if (value.length < 10) return 'شماره موبایل معتبر نیست';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 13),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  style: const TextStyle(color: Color(0xFF102B43), fontSize: 15, fontWeight: FontWeight.w600),
                                  cursorColor: const Color(0xFF087FA7),
                                  decoration: _inputDecoration(
                                    label: 'رمز عبور',
                                    icon: Icons.lock_outline_rounded,
                                    suffix: IconButton(
                                      icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: const Color(0xFF607887)),
                                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'رمز عبور را وارد کنید';
                                    if (value.length < 4) return 'رمز عبور کوتاه است';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _login,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF087FA7),
                                      foregroundColor: Colors.white,
                                      elevation: 3,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(width: 23, height: 23, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
                                        : Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(_asSeller ? Icons.storefront_rounded : Icons.login_rounded, size: 20),
                                              const SizedBox(width: 9),
                                              Text(_asSeller ? 'ورود فروشنده' : 'ورود مشتری', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                            ],
                                          ),
                                  ),
                                ),
                                if (_biometricEnabled) ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 50,
                                    child: OutlinedButton.icon(
                                      onPressed: _biometricLoading ? null : _loginWithBiometrics,
                                      icon: _biometricLoading
                                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                          : const Icon(Icons.fingerprint_rounded, size: 24),
                                      label: Text(_asSeller ? 'ورود فروشنده با اثر انگشت' : 'ورود مشتری با اثر انگشت'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _cyanLight,
                                        side: const BorderSide(color: _cyan, width: 1.2),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 17),
                          const Text(
                            'برای تست: هر شماره و رمزی کافی است',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF91AFC2), fontSize: 11),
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
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: .94, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0, 1),
        child: Transform.scale(scale: value, child: child),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF123B5B), Color(0xFF0A263F)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _cyan.withOpacity(.55), width: 1.2),
              boxShadow: [BoxShadow(color: _cyan.withOpacity(.10), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Row(
              textDirection: TextDirection.rtl,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: _cyan.withOpacity(.14),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: _cyan.withOpacity(.35)),
                  ),
                  child: Icon(icon, color: _cyan, size: 31),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(subtitle, textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFC2D9E5), fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: _cyan, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleButton({required this.title, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF0B789D) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: selected ? Colors.white : const Color(0xFF526B7C)),
              const SizedBox(width: 6),
              Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? Colors.white : const Color(0xFF526B7C))),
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
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0x3338BBD7), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width * .78, size.height * .10), radius: size.width * .9));
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..color = const Color(0xFF8BDCE8).withOpacity(.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final roof = Path()
      ..moveTo(-size.width * .08, size.height * .18)
      ..lineTo(size.width * .50, size.height * .025)
      ..lineTo(size.width * 1.08, size.height * .18)
      ..moveTo(-size.width * .08, size.height * .23)
      ..lineTo(size.width * .50, size.height * .075)
      ..lineTo(size.width * 1.08, size.height * .23);
    canvas.drawPath(roof, line);

    final dots = Paint()..color = const Color(0xFF9AEAF0).withOpacity(.22);
    for (var i = 0; i < 18; i++) {
      final x = (i * 79.0) % size.width;
      final y = (i * 137.0) % size.height;
      canvas.drawCircle(Offset(x, y), i % 4 == 0 ? 1.5 : .8, dots);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
