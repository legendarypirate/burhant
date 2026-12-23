import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'config/app_config.dart';
import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

void main() {
  // Golos Text ships in assets/google_fonts/, so it never has to be fetched.
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(const BurhantApp());
}

class BurhantApp extends StatelessWidget {
  const BurhantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}
