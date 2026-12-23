import 'dart:io';
import 'dart:ui' as ui;

import 'package:burhant/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, RenderRepaintBoundary, debugDisableShadows;
import 'package:flutter_test/flutter_test.dart';

/// Screen sizes every layout test runs at. All have a 47 px status bar and a
/// 34 px home indicator, like a current iPhone.
class TestScreen {
  const TestScreen(this.name, this.size, {this.textScale = 1});

  final String name;
  final Size size;
  final double textScale;

  @override
  String toString() => name;
}

const double statusBar = 47;
const double homeBar = 34;

const phone = TestScreen('390x844', Size(390, 844));
const small = TestScreen('360x640', Size(360, 640));
const smallLargeText = TestScreen(
  '360x640 @1.3',
  Size(360, 640),
  textScale: 1.3,
);
const layoutScreens = [phone, small, smallLargeText];

/// Where PNG renders go. Empty means "don't write files".
const screenshotDir = String.fromEnvironment('SCREENSHOT_DIR');

final _boundaryKey = GlobalKey();

/// Pumps [child] inside the real app theme at [screen]'s size and text scale,
/// with the status bar and home indicator insets. Set [pushed] for screens
/// the app opens on top of another (forms, detail pages).
Future<void> pumpScreen(
  WidgetTester tester,
  Widget child, {
  TestScreen screen = phone,
  double keyboardHeight = 0,
  bool pushed = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = screen.size;
  const insets = FakeViewPadding(top: statusBar, bottom: homeBar);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundaryKey,
      child: MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(screen.textScale)),
          child: app!,
        ),
        // [pushed] opens [child] on top of a blank page, as the app does
        // for forms and detail pages, so the back arrow shows.
        home: pushed ? null : child,
        onGenerateRoute: (_) => null,
        onGenerateInitialRoutes: pushed
            ? (_) => [
                MaterialPageRoute<void>(builder: (_) => const Scaffold()),
                MaterialPageRoute<void>(builder: (_) => child),
              ]
            : null,
      ),
    ),
  );
  await tester.pump();
}

/// Fails if any visible text or icon sits under the status bar, or if any
/// text that does not scroll sits under the home indicator. Scrolling content
/// may pass under the home indicator (see [expectScrollEndClearsHomeBar]).
/// Parts clipped away by a scroll view don't count.
void expectClearOfSystemBars(WidgetTester tester) {
  final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final keyboard = tester.view.viewInsets.bottom / tester.view.devicePixelRatio;
  final top = statusBar;
  final bottom = height - (keyboard > 0 ? keyboard : homeBar);

  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject! as RenderBox;
    if (!box.hasSize || box.size.isEmpty) continue;
    var visible = box.localToGlobal(Offset.zero) & box.size;

    final viewport = RenderAbstractViewport.maybeOf(box);
    final scrolls = viewport != null;
    if (viewport != null) {
      final viewportBox = viewport as RenderBox;
      final clip = viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
      visible = visible.intersect(clip);
    }
    if (visible.height <= 0.5 || visible.width <= 0.5) continue;
    if (visible.bottom <= 0 || visible.top >= height) continue;

    final text = (element.widget as RichText).text.toPlainText();
    expect(
      visible.top,
      greaterThanOrEqualTo(top - 0.5),
      reason: '"$text" is under the status bar ($visible)',
    );
    if (scrolls) continue;
    expect(
      visible.bottom,
      lessThanOrEqualTo(bottom + 0.5),
      reason: '"$text" is under the home indicator ($visible)',
    );
  }
}

/// Scrolls every vertical scroll view on screen to its end and fails if its
/// last content is still under the home indicator: the inset must be in the
/// padding.
Future<void> expectScrollEndClearsHomeBar(WidgetTester tester) async {
  final vertical = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable &&
        axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
  );
  for (final element in vertical.evaluate().toList()) {
    final position = (element as StatefulElement).state as ScrollableState;
    position.position.jumpTo(position.position.maxScrollExtent);
  }
  await tester.pump();

  final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject! as RenderBox;
    if (!box.hasSize || box.size.isEmpty) continue;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) continue;
    final viewportBox = viewport as RenderBox;
    final clip = viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
    final visible = (box.localToGlobal(Offset.zero) & box.size).intersect(clip);
    if (visible.height <= 0.5 || visible.width <= 0.5) continue;
    // Only scroll views that reach the bottom edge need the inset.
    if (clip.bottom < height - 0.5) continue;
    final text = (element.widget as RichText).text.toPlainText();
    expect(
      visible.bottom,
      lessThanOrEqualTo(height - homeBar + 0.5),
      reason: '"$text" ends under the home indicator ($visible)',
    );
  }
}

/// Grows the test window until the first scroll view shows all its content,
/// for full-height renders.
Future<void> expandToFullHeight(WidgetTester tester) async {
  // Grow in small steps: a lazy list only knows its exact length once every
  // child is built, and a single big jump can overshoot into blank space.
  for (var i = 0; i < 40; i += 1) {
    final scrollable = find.byType(Scrollable).first;
    final extent = tester
        .state<ScrollableState>(scrollable)
        .position
        .maxScrollExtent;
    if (extent <= 0.5) return;
    final step = extent < 200 ? extent : 200.0;
    final size = tester.view.physicalSize;
    tester.view.physicalSize = Size(size.width, size.height + step);
    await tester.pump();
  }
}

/// Writes the current frame to `$SCREENSHOT_DIR/<name>.png` (1 px = 1 dp).
Future<void> saveScreenshot(WidgetTester tester, String name) async {
  if (screenshotDir.isEmpty) return;
  // Tests draw shadows as solid black outlines by default; renders should
  // look like the app.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  for (final element in find.byType(Material).evaluate()) {
    element.renderObject?.markNeedsPaint();
  }
  // Decode every asset image first, otherwise the frame shows blanks.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pump();
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$screenshotDir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
