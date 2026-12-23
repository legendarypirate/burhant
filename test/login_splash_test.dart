import 'package:burhant/screens/auth_gate.dart';
import 'package:burhant/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('splash', () {
    for (final screen in layoutScreens) {
      testWidgets('lays out at $screen', (tester) async {
        await pumpScreen(tester, const SplashScreen(), screen: screen);
        expectClearOfSystemBars(tester);
        expect(find.byType(Image), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('БУРХАНТ'), findsNothing);
      });
    }
  });

  group('login', () {
    // Never submitted with valid data: the default API is the live server.
    Widget login() => LoginScreen(onSignedIn: () async {});

    for (final screen in layoutScreens) {
      testWidgets('keeps every control at $screen', (tester) async {
        await pumpScreen(tester, login(), screen: screen);
        expectClearOfSystemBars(tester);
        await expectScrollEndClearsHomeBar(tester);

        expect(find.text('Ажилтны хүний нөөцийн апп'), findsOneWidget);
        expect(find.text('Утасны дугаар'), findsOneWidget);
        expect(find.text('Нууц үг'), findsOneWidget);
        expect(find.text('Дугаарыг сануулах'), findsOneWidget);
        expect(find.byType(Checkbox), findsOneWidget);
        expect(find.text('Нэвтрэх'), findsOneWidget);
        expect(
          find.text('Нэвтрэх мэдээллээ хүний нөөцийн ажилтнаас авна уу.'),
          findsOneWidget,
        );
      });
    }

    testWidgets('scrolls to the button with the keyboard open', (tester) async {
      await pumpScreen(tester, login(), screen: small, keyboardHeight: 300);
      final button = find.text('Нэвтрэх');
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.getBottomLeft(button).dy, lessThan(640 - 300));
    });

    testWidgets('shows validation errors without calling the API', (
      tester,
    ) async {
      await pumpScreen(tester, login(), screen: small);
      await tester.ensureVisible(find.text('Нэвтрэх'));
      await tester.tap(find.text('Нэвтрэх'));
      await tester.pump();
      expect(find.text('Утасны дугаараа оруулна уу'), findsOneWidget);
      expect(find.text('Нууц үгээ оруулна уу'), findsOneWidget);
    });

    testWidgets('toggles password visibility and remember-me', (tester) async {
      await pumpScreen(tester, login());
      expect(find.byTooltip('Нууц үг харах'), findsOneWidget);
      await tester.tap(find.byTooltip('Нууц үг харах'));
      await tester.pump();
      expect(find.byTooltip('Нууц үг нуух'), findsOneWidget);

      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      await tester.tap(find.text('Дугаарыг сануулах'));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    });

    testWidgets('fills in the saved phone number', (tester) async {
      SharedPreferences.setMockInitialValues({'saved_phone': '99112233'});
      await pumpScreen(tester, login());
      await tester.pump();
      expect(find.text('99112233'), findsOneWidget);
    });
  });
}
