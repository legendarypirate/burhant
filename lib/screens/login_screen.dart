import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/work_ring.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onSignedIn});

  final Future<void> Function() onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscure = true;
  bool _remember = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    ApiClient.instance.savedPhone().then((phone) {
      if (phone != null && mounted) _phoneController.text = phone;
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ApiClient.instance.login(
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
      );
      await ApiClient.instance.rememberPhone(
        _remember ? _phoneController.text.trim() : null,
      );
      await widget.onSignedIn();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Нэвтрэхэд алдаа гарлаа');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      // The backdrop runs up behind the status bar. The page scrolls to the
      // screen edge, with the home-bar space inside the bottom padding.
      body: Builder(
        builder: (context) => LayoutBuilder(
          builder: (context, constraints) {
            // The backdrop is drawn on a 390-wide design and scaled to fit.
            final scale = constraints.maxWidth / 390;
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: CustomPaint(
                  painter: _LoginBackdropPainter(scale: scale),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          28,
                          math.max(190 * scale, 150),
                          28,
                          24 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: _buildForm(),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: AppLogo(height: 180)),
          const SizedBox(height: 4),
          const Text(
            'Ажилтны хүний нөөцийн апп',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 22),

          if (_error != null) ...[
            ErrorNotice(message: _error!),
            const SizedBox(height: 16),
          ],

          LabeledField(
            label: 'Утасны дугаар',
            child: TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 17),
              decoration: const InputDecoration(hintText: '8 оронтой дугаар'),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Утасны дугаараа оруулна уу';
                if (text.length != 8) return '8 оронтой дугаар оруулна уу';
                return null;
              },
            ),
          ),
          const SizedBox(height: 16),

          LabeledField(
            label: 'Нууц үг',
            child: TextFormField(
              controller: _passwordController,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Нууц үг харах' : 'Нууц үг нуух',
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (value) =>
                  (value ?? '').isEmpty ? 'Нууц үгээ оруулна уу' : null,
            ),
          ),
          const SizedBox(height: 8),

          MergeSemantics(
            child: InkWell(
              onTap: () => setState(() => _remember = !_remember),
              borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Checkbox(
                        value: _remember,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (value) =>
                            setState(() => _remember = value ?? false),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Дугаарыг сануулах',
                        style: TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          PrimaryButton(
            label: 'Нэвтрэх',
            loading: _submitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 18),

          const Text(
            'Нэвтрэх мэдээллээ хүний нөөцийн ажилтнаас авна уу.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// Pale brand backdrop with the logo's two arcs; white below the arcs.
class _LoginBackdropPainter extends CustomPainter {
  const _LoginBackdropPainter({required this.scale});

  final double scale;

  static const Offset _center = Offset(195, 430);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(scale);
    final height = size.height / scale;
    final paint = Paint()..isAntiAlias = true;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, 390, height),
      paint..color = AppTheme.brandTint,
    );

    // White dome inside the brand arc, ~10 px clear of its inner edge at the
    // top (outer 296 − thickness 24 = 272), and white below the centre line.
    canvas.drawPath(
      Path()
        ..addOval(Rect.fromCircle(center: _center, radius: 262))
        ..addRect(Rect.fromLTRB(-200, _center.dy, 590, height + 1)),
      paint..color = AppTheme.surface,
    );

    // Thin outer arc.
    const outerEnd = 0.314;
    canvas.drawPath(
      taperedArcPath(
        center: _center,
        outerRadius: 322,
        fromAngle: math.pi - outerEnd,
        toAngle: outerEnd,
        thickness: (t) =>
            3 + 4 * math.pow(math.sin(math.pi * t), 0.8).toDouble(),
      ),
      paint..color = AppTheme.ringSoft,
    );

    // Main brand arc, thick at the top like the logo.
    const innerEnd = 0.2513;
    canvas.drawPath(
      taperedArcPath(
        center: _center,
        outerRadius: 296,
        fromAngle: math.pi - innerEnd,
        toAngle: innerEnd,
        thickness: (t) =>
            10 + 14 * math.pow(math.sin(math.pi * t), 0.8).toDouble(),
      ),
      paint..color = AppTheme.brand,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoginBackdropPainter oldDelegate) =>
      oldDelegate.scale != scale;
}
