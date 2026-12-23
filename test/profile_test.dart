import 'package:burhant/features/profile/profile_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/profile_fixtures.dart';

Future<void> _scrollToEnd(WidgetTester tester) async {
  await tester.dragUntilVisible(
    find.text('Гарах'),
    find.byType(ListView),
    const Offset(0, -300),
  );
  await tester.pump();
}

void main() {
  group('Профайл', () {
    testWidgets('complete: header, shortcuts, rows and actions', (
      tester,
    ) async {
      final taps = ProfileTaps();
      await pumpScreen(tester, profileScreen(completeProfile, taps: taps));

      expect(find.text('Дорж Бат'), findsOneWidget);
      expect(find.text('Нярав, Агуулах'), findsOneWidget);
      expect(find.text('Анкет 92% бүрдсэн'), findsOneWidget);
      expect(find.text('ДБ'), findsOneWidget);
      expect(find.byTooltip('Зураг солих'), findsOneWidget);

      for (final label in ['Мэдэгдэл', 'Тэмдэглэл', 'Үнэлгээ']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('2'), findsOneWidget, reason: 'unread count');

      expect(find.text('Миний анкет'), findsOneWidget);
      expect(find.text('E-001'), findsOneWidget);
      expect(find.text('•••• 0000'), findsOneWidget);
      expect(find.text('Дутуу'), findsNothing);
      expect(find.textContaining('Цалин олгоход'), findsNothing);

      await tester.tap(find.text('Мэдэгдэл'));
      await tester.tap(find.text('Тэмдэглэл'));
      await tester.tap(find.text('Үнэлгээ'));
      await tester.tap(find.byTooltip('Зураг солих'));
      await tester.tap(find.text('Хувийн мэдээлэл'));
      await tester.tap(find.text('Ажлын мэдээлэл'));
      await tester.tap(find.text('Банкны мэдээлэл'));

      await _scrollToEnd(tester);
      expect(find.text('1 бүртгэл'), findsNWidgets(2));
      expect(find.text('2 бүртгэл'), findsOneWidget);
      expect(find.text('Байхгүй'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsNothing);

      await tester.tap(find.text('Боловсрол'));
      await tester.tap(find.text('Нууц үг солих'));
      await tester.tap(find.text('Гарах'));

      expect(taps.other, [
        'notifications',
        'notes',
        'peer',
        'photo',
        'password',
        'signout',
      ]);
      expect(taps.details, [
        ProfileDetailsKind.personal,
        ProfileDetailsKind.work,
        ProfileDetailsKind.bank,
      ]);
      expect(taps.sections, ['Боловсрол']);
      expect(find.byTooltip('Гарах'), findsNothing, reason: 'one Гарах');
    });

    testWidgets('incomplete: notice, bank warning and warning rows', (
      tester,
    ) async {
      await pumpScreen(tester, profileScreen(incompleteProfile));

      expect(find.text('Анкет 60% бүрдсэн'), findsOneWidget);
      expect(
        find.text('Дутуу: банкны данс, боловсрол, яаралтай холбоо'),
        findsOneWidget,
      );
      expect(
        find.text('Цалин олгоход дансны мэдээлэл бүрэн байх шаардлагатай.'),
        findsOneWidget,
      );
      expect(find.text('Дутуу'), findsOneWidget);

      await _scrollToEnd(tester);
      // The notice plus Bank, Боловсрол and Яаралтай: icon + word, never
      // colour alone.
      expect(find.byIcon(Icons.error_outline_rounded), findsNWidgets(4));
      expect(find.text('Байхгүй'), findsNWidgets(3));
    });

    testWidgets('incomplete without details uses the fallback text', (
      tester,
    ) async {
      await pumpScreen(tester, profileScreen(fallbackProfile));
      expect(
        find.text('Анкетаа бүрэн болгосны дараа ирц бүртгэх боломжтой болно.'),
        findsOneWidget,
      );
    });

    testWidgets('loading and error states are kept', (tester) async {
      await pumpScreen(tester, profileScreen(null, loading: true));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await pumpScreen(tester, profileScreen(null, error: 'Сүлжээний алдаа'));
      expect(find.text('Сүлжээний алдаа'), findsOneWidget);
      expect(find.text('Дахин оролдох'), findsOneWidget);
    });

    for (final screen in layoutScreens) {
      for (final (name, profile) in [
        ('complete', completeProfile),
        ('incomplete', incompleteProfile),
      ]) {
        testWidgets('$name fits at $screen', (tester) async {
          await pumpScreen(tester, profileScreen(profile), screen: screen);
          expectClearOfSystemBars(tester);
          await _scrollToEnd(tester);
        });
      }
    }
  });

  group('details', () {
    testWidgets('personal: same fields as before, with Засах', (tester) async {
      await pumpScreen(
        tester,
        ProfileDetailsScreen(
          kind: ProfileDetailsKind.personal,
          profile: completeProfile,
        ),
        pushed: true,
      );
      for (final text in [
        'Хувийн мэдээлэл',
        'Овог',
        'Дорж',
        'Нэр',
        'Бат',
        'Регистр',
        'УБ95010112',
        'Утас',
        '99000000',
        'И-мэйл',
        'bat@example.mn',
        'Хүйс',
        'Эрэгтэй',
        'Төрсөн өдөр',
        '1995-01-01',
        'Хаяг',
        'Улаанбаатар',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      await tester.tap(find.text('Засах'));
      await tester.pumpAndSettle();
      expect(find.text('Мэдээлэл засах'), findsOneWidget);
    });

    testWidgets('work: no Засах', (tester) async {
      await pumpScreen(
        tester,
        ProfileDetailsScreen(
          kind: ProfileDetailsKind.work,
          profile: completeProfile,
        ),
        pushed: true,
      );
      expect(find.text('E-001'), findsOneWidget);
      expect(find.text('Агуулах'), findsOneWidget);
      expect(find.text('Нярав'), findsOneWidget);
      expect(find.text('09:00–18:00'), findsOneWidget);
      expect(find.text('Засах'), findsNothing);
    });

    testWidgets('bank: last four digits until the eye is tapped', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        ProfileDetailsScreen(
          kind: ProfileDetailsKind.bank,
          profile: completeProfile,
        ),
        pushed: true,
      );
      expect(find.text('Хаан банк'), findsOneWidget);
      expect(find.text('•••• 0000'), findsOneWidget);
      expect(find.text('5012340000'), findsNothing);

      await tester.tap(find.byTooltip('Дансны дугаар харах'));
      await tester.pump();
      expect(find.text('5012340000'), findsOneWidget);

      await tester.tap(find.byTooltip('Дансны дугаар нуух'));
      await tester.pump();
      expect(find.text('•••• 0000'), findsOneWidget);
      expect(find.text('Засах'), findsOneWidget);
    });

    testWidgets('bank: missing account keeps the warning', (tester) async {
      await pumpScreen(
        tester,
        ProfileDetailsScreen(
          kind: ProfileDetailsKind.bank,
          profile: incompleteProfile,
        ),
        pushed: true,
      );
      expect(
        find.text('Цалин олгоход дансны мэдээлэл бүрэн байх шаардлагатай.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Дансны дугаар харах'), findsNothing);
    });

    for (final screen in layoutScreens) {
      for (final kind in ProfileDetailsKind.values) {
        testWidgets('${kind.name} fits at $screen', (tester) async {
          await pumpScreen(
            tester,
            ProfileDetailsScreen(
              kind: kind,
              profile: completeProfile,
              revealAccount: true,
            ),
            screen: screen,
            pushed: true,
          );
          expectClearOfSystemBars(tester);
          await expectScrollEndClearsHomeBar(tester);
        });
      }
    }
  });
}
