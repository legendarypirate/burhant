import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/session_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({
    super.key,
    this.forced = false,
    this.onCompleted,
  });

  /// When forced, the screen cannot be dismissed and offers a sign-out escape.
  final bool forced;
  final Future<void> Function()? onCompleted;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ApiClient.instance.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      SessionStore.instance.setMustChangePassword(false);

      if (!mounted) return;
      if (widget.onCompleted != null) {
        await widget.onCompleted!();
      } else {
        Navigator.of(context).pop();
        showTopMessage(context, 'Нууц үг амжилттай солигдлоо');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Нууц үг солиход алдаа гарлаа');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signOut() async {
    await ApiClient.instance.logout();
    SessionStore.instance.clear();
    await widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppBarTitle('Нууц үг солих'),
        automaticallyImplyLeading: !widget.forced,
        // Without a back arrow the title lines up with the page gutter.
        titleSpacing: widget.forced ? AppTheme.gutter : null,
        actions: [
          if (widget.forced)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _submitting ? null : _signOut,
                style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Гарах'),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppTheme.gutter,
          4,
          AppTheme.gutter,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.forced) ...[
                const NoticePanel(
                  tone: NoticeTone.warning,
                  icon: Icons.lock_reset_rounded,
                  lines: ['Аюулгүй байдлын үүднээс анхны нууц үгээ солино уу.'],
                ),
                const SizedBox(height: 20),
              ],

              LabeledField(
                label: 'Одоогийн нууц үг',
                child: TextFormField(
                  controller: _currentController,
                  obscureText: true,
                  style: const TextStyle(fontSize: 17),
                  validator: (value) => (value ?? '').isEmpty
                      ? 'Одоогийн нууц үгээ оруулна уу'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Шинэ нууц үг',
                child: TextFormField(
                  controller: _newController,
                  obscureText: true,
                  style: const TextStyle(fontSize: 17),
                  decoration: const InputDecoration(
                    helperText: 'Доод тал нь 6 тэмдэгт',
                  ),
                  validator: (value) {
                    final text = value ?? '';
                    if (text.length < 6) {
                      return 'Доод тал нь 6 тэмдэгт байх ёстой';
                    }
                    if (text == _currentController.text) {
                      return 'Одоогийн нууц үгээс өөр байх ёстой';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Шинэ нууц үг давтах',
                child: TextFormField(
                  controller: _confirmController,
                  obscureText: true,
                  style: const TextStyle(fontSize: 17),
                  validator: (value) => value != _newController.text
                      ? 'Нууц үг таарахгүй байна'
                      : null,
                ),
              ),
              const SizedBox(height: 24),

              // Shown next to the button the user just pressed.
              if (_error != null) ...[
                ErrorNotice(message: _error!),
                const SizedBox(height: 16),
              ],
              PrimaryButton(
                label: 'Хадгалах',
                loading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
