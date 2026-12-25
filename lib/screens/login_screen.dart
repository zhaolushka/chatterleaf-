import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Screen 1. Sign in (M1).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: kUseFirebase ? '' : 'aigul@tamyr.app');
  final _password = TextEditingController();
  bool _loading = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await authRepository.signIn(_email.text, _password.text);
    } on AuthFailure catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Something went wrong. Try again');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Landscape photo behind a frosted glass card (new Tamyr design).
          Positioned.fill(child: Image.asset('assets/images/login_bg.jpg', fit: BoxFit.cover)),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x40142814), Color(0x00000000), Color(0x00000000), Color(0x59142810)],
                  stops: [0, 0.22, 0.7, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
                    decoration: BoxDecoration(
                      color: const Color(0x38283C1E),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: const Color(0x80FFFFFF)),
                    ),
                    child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Logo(),
                        const SizedBox(height: 10),
                        Text('Login',
                            textAlign: TextAlign.center,
                            style: nunito(34, FontWeight.w800, color: Colors.white, spacing: -0.5, height: 1.1)),
                        const SizedBox(height: 6),
                        Text('Welcome back, please log in to your account.',
                            textAlign: TextAlign.center, style: nunito(14, FontWeight.w500, color: Colors.white, height: 1.35)),
                        const SizedBox(height: 28),
                        _Field(
                          controller: _email,
                          hint: 'Email',
                          icon: Icons.mail_outline_rounded,
                          keyboard: TextInputType.emailAddress,
                          autofill: AutofillHints.email,
                        ),
                        const SizedBox(height: 14),
                        _Field(
                          controller: _password,
                          hint: 'Password',
                          icon: Icons.lock_outline_rounded,
                          obscure: _hide,
                          autofill: AutofillHints.password,
                          onSubmitted: (_) => _loading ? null : _signIn(),
                          suffix: IconButton(
                            tooltip: _hide ? 'Show password' : 'Hide password',
                            icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.muted),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Row(children: [
                            const Icon(Icons.error_rounded, color: Color(0xFFFFD2CB), size: 20),
                            const SizedBox(width: 8),
                            Expanded(child: Text(_error!, style: nunito(14, FontWeight.w600, color: const Color(0xFFFFD2CB)))),
                          ]),
                        ],
                        const SizedBox(height: 24),
                        Center(
                          child: SizedBox(
                            width: double.infinity,
                            child: PillButton(label: 'Log in', loading: _loading, onTap: _signIn),
                          ),
                        ),
                        if (!kUseFirebase) ...[
                          const SizedBox(height: 22),
                          Row(children: [
                            const Expanded(child: Divider(color: Color(0x80FFFFFF))),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text('demo', style: nunito(13, FontWeight.w600, color: Colors.white)),
                            ),
                            const Expanded(child: Divider(color: Color(0x80FFFFFF))),
                          ]),
                          const SizedBox(height: 8),
                          Text('aigul@tamyr.app or school5@tamyr.app · password123',
                              textAlign: TextAlign.center, style: nunito(12, FontWeight.w600, color: Colors.white)),
                        ],
                      ],
                    ),
                  ),
                  ),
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

/// Green house outline with a sprout inside — the logo from the Figma login screen.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 104,
          height: 96,
          child: CustomPaint(
            painter: _HousePainter(),
            child: const Padding(
              padding: EdgeInsets.only(top: 30),
              child: Center(child: Icon(Icons.eco_rounded, size: 50, color: Colors.white)),
            ),
          ),
        ),
      );
}

class _HousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, sw = w * 0.07;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(sw, h * 0.42)
      ..lineTo(w / 2, sw)
      ..lineTo(w - sw, h * 0.42)
      ..lineTo(w - sw, h - sw)
      ..lineTo(sw, h - sw)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Big pale leaf used as a background decoration.
class _Leaf extends StatelessWidget {
  const _Leaf({required this.size, required this.angle});
  final double size;
  final double angle;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: size,
            height: size * 0.6,
            decoration: BoxDecoration(
              color: const Color(0xFFD5E8CF).withValues(alpha: 0.7),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(size),
                bottomRight: Radius.circular(size),
                topRight: Radius.circular(size * 0.08),
                bottomLeft: Radius.circular(size * 0.08),
              ),
            ),
          ),
        ),
      );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.obscure = false,
    this.autofill,
    this.onSubmitted,
    this.suffix,
  });
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final bool obscure;
  final String? autofill;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), boxShadow: AppColors.softShadow),
        child: TextField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: obscure,
          autofillHints: autofill == null ? null : [autofill!],
          onSubmitted: onSubmitted,
          style: nunito(16, FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            labelText: hint,
            floatingLabelBehavior: FloatingLabelBehavior.never,
            fillColor: AppColors.field,
            prefixIcon: Icon(icon, color: AppColors.muted),
            suffixIcon: suffix,
          ),
        ),
      );
}
