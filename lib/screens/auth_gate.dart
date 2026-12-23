import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/session_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'change_password_screen.dart';
import 'home_shell.dart';
import 'login_screen.dart';

/// Decides the first screen: login, forced password change, or the app shell.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

enum _Destination { loading, login, changePassword, home }

class _AuthGateState extends State<AuthGate> {
  _Destination _destination = _Destination.loading;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    await ApiClient.instance.restore();

    if (!ApiClient.instance.hasSession) {
      if (mounted) setState(() => _destination = _Destination.login);
      return;
    }

    try {
      final me = await ApiClient.instance.me();
      if (me['mustChangePassword'] == true) {
        SessionStore.instance.setMustChangePassword(true);
        if (mounted) setState(() => _destination = _Destination.changePassword);
        return;
      }

      await SessionStore.instance.refresh();
      if (mounted) setState(() => _destination = _Destination.home);
    } catch (_) {
      // Expired or revoked session — start over at login.
      await ApiClient.instance.clearSession();
      SessionStore.instance.clear();
      if (mounted) setState(() => _destination = _Destination.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_destination) {
      case _Destination.loading:
        return const SplashScreen();
      case _Destination.login:
        return LoginScreen(onSignedIn: _resolve);
      case _Destination.changePassword:
        return ChangePasswordScreen(forced: true, onCompleted: _resolve);
      case _Destination.home:
        return HomeShell(onSignedOut: _resolve);
    }
  }
}

/// White screen with the logo and a brand spinner while the session resolves.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // 230 on a 844-high screen, smaller on short ones.
          final logoHeight = (constraints.maxHeight * 0.27).clamp(140.0, 230.0);
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLogo(height: logoHeight),
                const SizedBox(height: 40),
                Semantics(
                  label: 'Ачаалж байна',
                  child: const BrandSpinner(size: 28),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
