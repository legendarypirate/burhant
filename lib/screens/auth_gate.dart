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
        return const _SplashScreen();
      case _Destination.login:
        return LoginScreen(onSignedIn: _resolve);
      case _Destination.changePassword:
        return ChangePasswordScreen(forced: true, onCompleted: _resolve);
      case _Destination.home:
        return HomeShell(onSignedOut: _resolve);
    }
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(height: 96),
            SizedBox(height: 20),
            Text(
              'БУРХАНТ',
              style: TextStyle(
                color: AppTheme.brand,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
              ),
            ),
            SizedBox(height: 28),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                color: AppTheme.brand,
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
