import 'package:burhant/features/attendance/attendance_hero.dart';
import 'package:burhant/models/attendance.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import 'support/attendance_fixtures.dart';
import 'support/harness.dart';

/// The night label as shown: "·" glued to the next word.
const _nightLabel = 'Өдөр бүр · шөнийн ээлж';

/// The lines a laid-out Text widget was broken into, re-measured with the
/// same text, scale and width as the paragraph on screen.
List<String> _lines(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: text, matching: find.byType(RichText)).first,
  );
  final painter = TextPainter(
    text: paragraph.text,
    textAlign: paragraph.textAlign,
    textDirection: paragraph.textDirection,
    textScaler: paragraph.textScaler,
  )..layout(maxWidth: paragraph.size.width);
  final plain = paragraph.text.toPlainText();
  final lines = <String>{};
  for (var offset = 0; offset < plain.length; offset += 1) {
    final range = painter.getLineBoundary(TextPosition(offset: offset));
    lines.add(plain.substring(range.start, range.end));
  }
  painter.dispose();
  return lines.toList();
}

Finder _button(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(FilledButton));

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<FilledButton>(_button(label)).onPressed != null;

/// Lays out the whole list (ListView builds lazily) to catch any overflow.
Future<void> _scrollToEnd(WidgetTester tester) async {
  await tester.dragUntilVisible(
    find.text('Ирц бүртгэх байршил'),
    find.byType(ListView),
    const Offset(0, -300),
  );
  await tester.pump();
}

void main() {
  group('Ирц states', () {
    testWidgets('before: current time, start hint and Ирлээ', (tester) async {
      var taps = 0;
      await pumpScreen(
        tester,
        attendanceScreen(before, onCheckIn: () => taps += 1),
      );

      expect(find.text('Сайн байна уу, Бат'), findsOneWidget);
      expect(find.text('12-р сарын 23, Лхагва, 08:52'), findsOneWidget);
      expect(find.text('08:52'), findsOneWidget);
      expect(find.text('Ажил 09:00-д эхэлнэ'), findsOneWidget);
      expect(find.text('Ажлын цаг, Даваа–Баасан'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('18:00'), findsWidgets);
      expect(find.bySemanticsLabel('Ажлын өдөр эхлээгүй'), findsOneWidget);
      expect(find.text('Төлөв'), findsNothing);
      expect(find.text('--:--'), findsNWidgets(2));
      expect(find.text('Мэдэгдэл'), findsNothing);
      expect(find.text('2'), findsOneWidget, reason: 'unread number on bell');

      expect(_enabled(tester, 'Ирлээ'), isTrue);
      await tester.tap(_button('Ирлээ'));
      expect(taps, 1);
    });

    testWidgets('before, once the shift has started: shift hours', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        attendanceScreen(AttendanceState('x', ub(9, 30), before.today)),
      );
      expect(find.text('09:30'), findsOneWidget);
      expect(find.text('09:00–18:00'), findsOneWidget);
      expect(find.text('Ажил 09:00-д эхэлнэ'), findsNothing);
    });

    testWidgets('working: time since check-in, Явлаа and lateness', (
      tester,
    ) async {
      var taps = 0;
      await pumpScreen(
        tester,
        attendanceScreen(working, onCheckOut: () => taps += 1),
      );

      expect(find.text('5ц 39м'), findsOneWidget);
      expect(find.text('ирснээс хойш'), findsOneWidget);
      // 09:00 → 14:51 of a 9-hour shift.
      expect(
        find.bySemanticsLabel('Ажлын цагийн 65% өнгөрсөн'),
        findsOneWidget,
      );
      expect(find.text('Хоцорсон'), findsWidgets);
      expect(find.text('12м'), findsOneWidget);
      expect(find.text('09:12'), findsOneWidget);
      expect(find.text('Ирлээ'), findsNothing);

      await tester.tap(_button('Явлаа'));
      expect(taps, 1);
    });

    testWidgets('working while punching: spinner, no second tap', (
      tester,
    ) async {
      var taps = 0;
      await pumpScreen(
        tester,
        attendanceScreen(working, punching: true, onCheckOut: () => taps += 1),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      await tester.tap(find.byType(FilledButton));
      expect(taps, 0);
    });

    testWidgets('after: worked minutes and the green panel', (tester) async {
      await pumpScreen(tester, attendanceScreen(after));

      expect(find.text('7ц 52м'), findsNWidgets(2));
      expect(find.text('ажилласан'), findsOneWidget);
      expect(find.text('Ирц бүртгэгдсэн'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsWidgets);
      expect(find.text('18:04'), findsOneWidget);
      expect(find.text('Ирлээ'), findsNothing);
      expect(find.text('Явлаа'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('locked: grey button with lock, notice and reasons', (
      tester,
    ) async {
      var taps = 0;
      await pumpScreen(
        tester,
        attendanceScreen(locked, onCheckIn: () => taps += 1),
      );

      expect(_enabled(tester, 'Ирлээ'), isFalse);
      expect(
        find.descendant(
          of: _button('Ирлээ'),
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      await tester.tap(_button('Ирлээ'));
      expect(taps, 0);

      expect(find.text('Ирц бүртгэл хаалттай'), findsOneWidget);
      expect(find.text('Анкетаа 60%-аас 75%-д хүргэнэ үү'), findsOneWidget);
      expect(find.text('Банкны дансаа бүрэн оруулна уу'), findsOneWidget);
    });

    testWidgets('on time: the fourth stat is Төлөв with icon and word', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        attendanceScreen(
          AttendanceState(
            'on-time',
            ub(12, 0),
            today(attendance: record(checkIn: ub(8, 58))),
          ),
        ),
      );
      final hero = find.byType(AttendanceHero);
      expect(
        find.descendant(of: hero, matching: find.text('Төлөв')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: hero, matching: find.text('Хэвийн')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: hero, matching: find.text('Хоцорсон')),
        findsNothing,
      );
    });

    testWidgets('night shift: "+1 өдөр" beside the end time when it fits', (
      tester,
    ) async {
      await pumpScreen(tester, attendanceScreen(nightWorking));
      expect(find.text('20:00'), findsOneWidget);
      expect(find.text('08:00 +1 өдөр'), findsOneWidget);
      // No "Ажлын цаг, " prefix on night shifts, and it fits on one line.
      final label = find.text(_nightLabel);
      expect(label, findsOneWidget);
      expect(_lines(tester, label), hasLength(1));
      expect(
        find.bySemanticsLabel('Ажлын цагийн 50% өнгөрсөн'),
        findsOneWidget,
      );
    });

    for (final screen in [small, smallLargeText]) {
      testWidgets('night shift label never ends a line with "·" at $screen', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          attendanceScreen(nightWorking),
          screen: screen,
        );
        final label = find.textContaining('Өдөр бүр');
        for (final line in _lines(tester, label)) {
          expect(line.trimRight().endsWith('·'), isFalse, reason: line);
        }
      });
    }

    testWidgets('night shift: "+1 өдөр" moves to the label when narrow', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        attendanceScreen(nightWorking),
        screen: smallLargeText,
      );
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('08:00 +1 өдөр'), findsNothing);
      expect(find.text('$_nightLabel\nДуусах цаг +1 өдөр'), findsOneWidget);
    });

    testWidgets('recent days: correction only on incomplete days', (
      tester,
    ) async {
      AttendanceRecord? corrected;
      await pumpScreen(
        tester,
        attendanceScreen(before, onCorrect: (r) => corrected = r),
      );
      await tester.dragUntilVisible(
        find.text('Цаг залруулах'),
        find.byType(ListView),
        const Offset(0, -200),
      );
      expect(find.text('Цаг залруулах'), findsOneWidget);
      await tester.ensureVisible(find.text('Цаг залруулах'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Цаг залруулах'));
      expect(corrected?.workDate, '2026-12-18');

      expect(find.text('Бүгд'), findsOneWidget);
      expect(find.text('Хэвийн'), findsNWidgets(3));
    });
  });

  group('Ирц layout', () {
    for (final screen in layoutScreens) {
      for (final state in [...allStates, nightWorking]) {
        testWidgets('${state.name} fits at $screen', (tester) async {
          await pumpScreen(tester, attendanceScreen(state), screen: screen);
          expectClearOfSystemBars(tester);
          await _scrollToEnd(tester);
          expect(find.text('Төв оффис'), findsOneWidget);

          // Day labels stay on one line (they once wrapped as "12/2" "2").
          for (final day in ['12/21', '12/18', '12/17']) {
            final label = find.text(day);
            if (label.evaluate().isEmpty) continue;
            final lineHeight = 22 * screen.textScale;
            expect(tester.getSize(label).height, lessThan(lineHeight * 1.5));
            expect(
              tester.getSize(label).width,
              lessThanOrEqualTo(54 * screen.textScale),
            );
          }
        });
      }
    }
  });
}
