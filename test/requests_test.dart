import 'package:burhant/features/requests/correction_form_screen.dart';
import 'package:burhant/features/requests/leave_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/request_fixtures.dart';

Finder _inList(Finder finder) =>
    find.descendant(of: find.byType(TabBarView), matching: finder);

void main() {
  group('Хүсэлт', () {
    testWidgets('leave tab: pending card on top, decided rows below', (
      tester,
    ) async {
      int? created;
      await pumpScreen(tester, requestsScreen(onCreate: (t) => created = t));

      expect(find.text('Хүсэлт'), findsWidgets);
      expect(find.text('Хүлээгдэж буй'), findsOneWidget);
      expect(find.text('12/28 – 12/29'), findsOneWidget);
      expect(find.text('Цалинтай, 16ц'), findsOneWidget);
      expect(find.text('Гэр бүлийн ажил'), findsOneWidget);
      expect(find.text('Илгээсэн: 12/22 10:14'), findsOneWidget);
      expect(find.text('Шийдвэрлэсэн'), findsOneWidget);
      expect(find.text('Өвчтэй, 8ц'), findsOneWidget);
      expect(find.text('Зөвшөөрсөн'), findsOneWidget);
      expect(find.text('Татгалзсан'), findsOneWidget);
      expect(find.text('Шийдвэрийн тайлбар'), findsOneWidget);
      expect(find.text('Ээлж дутуу байна'), findsOneWidget);
      // Status is never colour alone.
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      // Pending sits above the decided section.
      expect(
        tester.getTopLeft(find.text('Хүлээгдэж буй')).dy,
        lessThan(tester.getTopLeft(find.text('Шийдвэрлэсэн')).dy),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.tap(find.text('Чөлөө хүсэх'));
      expect(created, 0);
    });

    testWidgets('segments switch to corrections and the button follows', (
      tester,
    ) async {
      int? created;
      await pumpScreen(tester, requestsScreen(onCreate: (t) => created = t));

      await tester.tap(find.text('Цаг залруулга'));
      await tester.pumpAndSettle();

      expect(_inList(find.text('Явсан цаг 18:05')), findsOneWidget);
      expect(_inList(find.text('Утас цэнэггүй болсон')), findsOneWidget);
      expect(_inList(find.text('Ирсэн цаг')), findsOneWidget);
      expect(_inList(find.text('08:56, бүртгэхээ мартсан')), findsOneWidget);
      expect(
        _inList(find.text('09:00 – 18:00, гадуур ажилласан')),
        findsOneWidget,
      );
      expect(_inList(find.text('Баталгаажуулах боломжгүй')), findsOneWidget);

      await tester.tap(find.text('Цаг залруулах'));
      expect(created, 1);
    });

    testWidgets('swiping still changes tabs', (tester) async {
      await pumpScreen(tester, requestsScreen());
      await tester.fling(find.byType(TabBarView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Цаг залруулах'), findsOneWidget);
      expect(_inList(find.text('Явсан цаг 18:05')), findsOneWidget);
    });

    testWidgets('empty, loading and error states are kept', (tester) async {
      await pumpScreen(
        tester,
        requestsScreen(leaveList: const [], correctionList: const []),
      );
      expect(find.text('Чөлөөний хүсэлт байхгүй байна'), findsOneWidget);

      await pumpScreen(tester, requestsScreen(loading: true));
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      await pumpScreen(tester, requestsScreen(error: 'Сүлжээний алдаа'));
      expect(find.text('Сүлжээний алдаа'), findsWidgets);
      expect(find.text('Дахин оролдох'), findsWidgets);
    });

    for (final screen in layoutScreens) {
      for (final tab in [0, 1]) {
        testWidgets('tab $tab fits at $screen', (tester) async {
          await pumpScreen(
            tester,
            requestsScreen(initialTab: tab),
            screen: screen,
          );
          expectClearOfSystemBars(tester);
          await tester.drag(find.byType(TabBarView), const Offset(0, -2000));
          await tester.pump();
        });
      }
      testWidgets('empty state fits at $screen', (tester) async {
        await pumpScreen(
          tester,
          requestsScreen(leaveList: const [], correctionList: const []),
          screen: screen,
        );
        expectClearOfSystemBars(tester);
      });
    }
  });

  group('forms', () {
    // Submitting is only ever tried with an empty reason: validation stops
    // it before any request is made.
    testWidgets('leave form keeps every field', (tester) async {
      await pumpScreen(tester, const LeaveFormScreen(), pushed: true);
      for (final text in [
        'Цалинтай чөлөө',
        'Цалингүй чөлөө',
        'Өвчний чөлөө',
        'Эхлэх огноо',
        'Дуусах огноо',
        'Цагийн чөлөө',
        'Тооцоолсон чөлөөний цаг',
        'Шалтгаан',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      await tester.tap(find.text('Цагийн чөлөө'));
      await tester.pump();
      expect(find.text('Эхлэх цаг'), findsOneWidget);
      expect(find.text('Дуусах цаг'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Хүсэлт илгээх'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Хүсэлт илгээх'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Хүсэлт илгээх'));
      await tester.pump();
      expect(find.text('Шалтгаанаа бичнэ үү'), findsOneWidget);
    });

    testWidgets('picker rows: one-line date, value and chevron at the edge', (
      tester,
    ) async {
      await pumpScreen(tester, const CorrectionFormScreen(), pushed: true);
      final date = find.textContaining(' гараг');
      expect(tester.getSize(date).height, lessThan(16 * 1.5 * 1.5));

      // Each chevron sits at the card's inner right edge (390 − 20 − 20).
      final chevrons = find.byIcon(Icons.chevron_right_rounded);
      expect(chevrons, findsWidgets);
      for (var i = 0; i < chevrons.evaluate().length; i += 1) {
        expect(tester.getTopRight(chevrons.at(i)).dx, closeTo(350, 1));
      }
      expect(find.text('09:00'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('09:00')).dx,
        greaterThan(300),
        reason: 'value sits next to the chevron',
      );
    });

    testWidgets('correction form shows its error', (tester) async {
      await pumpScreen(tester, const CorrectionFormScreen(), pushed: true);
      expect(find.text('Ирсэн ба явсан цаг'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Хүсэлт илгээх'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Хүсэлт илгээх'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Хүсэлт илгээх'));
      await tester.pump();
      expect(find.text('Шалтгаанаа бичнэ үү'), findsOneWidget);
    });

    for (final screen in layoutScreens) {
      testWidgets('leave form fits at $screen', (tester) async {
        await pumpScreen(
          tester,
          const LeaveFormScreen(),
          screen: screen,
          pushed: true,
        );
        expectClearOfSystemBars(tester);
        await tester.tap(find.text('Цагийн чөлөө'));
        await tester.pump();
        await expectScrollEndClearsHomeBar(tester);
      });

      testWidgets('correction form fits at $screen', (tester) async {
        await pumpScreen(
          tester,
          const CorrectionFormScreen(),
          screen: screen,
          pushed: true,
        );
        expectClearOfSystemBars(tester);
        await expectScrollEndClearsHomeBar(tester);
      });
    }
  });
}
