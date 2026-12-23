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
        title: const Text('Нууц үг солих'),
        automaticallyImplyLeading: !widget.forced,
        actions: [
          if (widget.forced)
            TextButton(
              onPressed: _submitting ? null : _signOut,
              child: const Text('Гарах'),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.forced)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Аюулгүй байдлын үүднээс анхны нууц үгээ солино уу.',
                      style: TextStyle(fontSize: 13, color: AppTheme.warning),
                    ),
                  ),

                if (_error != null) ...[
                  ErrorNotice(message: _error!),
                  const SizedBox(height: 16),
                ],

                SectionCard(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _currentController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Одоогийн нууц үг',
                        ),
                        validator: (value) => (value ?? '').isEmpty
                            ? 'Одоогийн нууц үгээ оруулна уу'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _newController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Шинэ нууц үг',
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
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Шинэ нууц үг давтах',
                        ),
                        validator: (value) => value != _newController.text
                            ? 'Нууц үг таарахгүй байна'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text('Хадгалах'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
