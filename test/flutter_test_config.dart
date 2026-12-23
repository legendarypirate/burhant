import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Runs before every test file.
///
/// Loads the real Golos Text weights and the Material icon font up front, so
/// layout tests measure real text and renders show real glyphs. Nothing is
/// ever fetched from the network.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final golos = FontLoader('GolosText');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    golos.addFont(rootBundle.load('assets/google_fonts/GolosText-$weight.ttf'));
  }
  await golos.load();

  final icons = _materialIconsFont();
  if (icons != null) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }

  await testMain();
}

/// flutter_tester lives under `<flutter>/bin/cache/artifacts/engine/…`; the
/// icon font sits next to it under artifacts/material_fonts.
File? _materialIconsFont() {
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    final candidate = File(
      '${dir.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (candidate.existsSync()) return candidate;
    dir = dir.parent;
  }
  return null;
}
