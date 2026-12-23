import 'package:burhant/features/notes/notes_screen.dart';
import 'package:burhant/features/peer_review/peer_review_screen.dart';
import 'package:burhant/features/profile/anket_section_screen.dart';
import 'package:burhant/features/profile/profile_edit_screen.dart';
import 'package:burhant/features/profile/profile_tab.dart';
import 'package:burhant/screens/change_password_screen.dart';
import 'package:burhant/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/other_fixtures.dart';
import 'support/profile_fixtures.dart';

/// Every test here uses fake data. Forms are only submitted empty or with
/// invalid values, which validation stops before any request.

BuildContext _page(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).last);

Future<void> _submitEmpty(WidgetTester tester, String button) async {
  await tester.scrollUntilVisible(
    find.text(button),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text(button));
  await tester.pumpAndSettle();
  await tester.tap(find.text(button));
  await tester.pump();
}

void main() {
  group('Ирцийн түүх', () {
    testWidgets('month, totals, days and the month buttons', (tester) async {
      final shifts = <int>[];
      await pumpScreen(
        tester,
        historyScreen(onShift: shifts.add),
        pushed: true,
      );
      expect(find.text('Ирцийн түүх'), findsOneWidget);
      expect(find.text('2026 оны 12 сар'), findsOneWidget);
      for (final label in ['Ирсэн өдөр', 'Ажилласан', 'Өдрүүд']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // A stat tile and the 12/17 day's status.
      expect(find.text('Хоцорсон'), findsNWidgets(2));
      expect(find.text('4'), findsOneWidget);
      expect(find.text('12/22'), findsOneWidget);
      await tester.tap(find.byTooltip('Өмнөх сар'));
      expect(shifts, [-1]);
    });

    testWidgets('empty, loading and error states', (tester) async {
      await pumpScreen(tester, historyScreen(records: const []), pushed: true);
      expect(find.text('Энэ сард бүртгэл байхгүй байна'), findsOneWidget);
      await pumpScreen(tester, historyScreen(loading: true), pushed: true);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await pumpScreen(tester, historyScreen(error: 'Алдаа'), pushed: true);
      expect(find.text('Дахин оролдох'), findsOneWidget);
    });
  });

  group('Мэдэгдэл', () {
    testWidgets('rows, unread as dot + word', (tester) async {
      await pumpScreen(tester, notificationsScreen(), pushed: true);
      expect(find.text('Чөлөөний хүсэлт зөвшөөрөгдлөө'), findsOneWidget);
      expect(find.text('Баталгаажуулах боломжгүй'), findsOneWidget);
      expect(find.text('12/23 11:20'), findsOneWidget);
      expect(find.text('Шинэ'), findsOneWidget);
    });

    testWidgets('empty, loading and error states', (tester) async {
      await pumpScreen(
        tester,
        notificationsScreen(items: const []),
        pushed: true,
      );
      expect(find.text('Мэдэгдэл байхгүй байна'), findsOneWidget);
      await pumpScreen(
        tester,
        notificationsScreen(loading: true),
        pushed: true,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await pumpScreen(
        tester,
        notificationsScreen(error: 'Алдаа'),
        pushed: true,
      );
      expect(find.text('Дахин оролдох'), findsOneWidget);
    });
  });

  group('Тэмдэглэл', () {
    testWidgets('rows, overdue word, toggle, delete and add', (tester) async {
      final taps = <String>[];
      await pumpScreen(tester, notesScreen(onTap: taps.add), pushed: true);
      expect(find.text('Агуулахын тооллого'), findsOneWidget);
      expect(find.text('2026-12-20 · хугацаа хэтэрсэн'), findsOneWidget);
      expect(find.text('2026-12-28'), findsOneWidget);
      expect(find.byTooltip('Дуусаагүй болгох'), findsOneWidget);

      await tester.tap(find.byTooltip('Дууссан гэж тэмдэглэх').first);
      await tester.tap(find.byTooltip('Устгах').first);
      await tester.tap(find.text('Нэмэх'));
      expect(taps, ['toggle 1', 'delete 1', 'add']);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('empty, loading and error states', (tester) async {
      await pumpScreen(tester, notesScreen(list: const []), pushed: true);
      expect(find.text('Тэмдэглэл байхгүй байна'), findsOneWidget);
      await pumpScreen(tester, notesScreen(loading: true), pushed: true);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      await pumpScreen(tester, notesScreen(error: 'Алдаа'), pushed: true);
      expect(find.text('Дахин оролдох'), findsOneWidget);
    });

    testWidgets('add sheet keeps its fields and validation', (tester) async {
      await pumpScreen(tester, notesScreen(), pushed: true);
      showModalBottomSheet<void>(
        context: _page(tester),
        isScrollControlled: true,
        builder: (_) => const NoteSheet(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Тэмдэглэл нэмэх'), findsOneWidget);
      expect(find.text('Гарчиг *'), findsOneWidget);
      expect(find.text('Тайлбар'), findsOneWidget);
      expect(find.text('Хугацаа'), findsOneWidget);
      expect(find.text('Сонгох'), findsOneWidget);
      await tester.tap(find.text('Хадгалах'));
      await tester.pump();
      expect(find.text('Гарчиг бичнэ үү'), findsOneWidget);
    });
  });

  group('Хамт ажиллагчийн үнэлгээ', () {
    testWidgets('Үнэлэх tab: intro, rate and reviewed', (tester) async {
      final rated = <String>[];
      await pumpScreen(
        tester,
        PeerReviewHost(onRate: (peer) => rated.add(peer.fullName)),
        pushed: true,
      );
      expect(find.textContaining('хамт ажиллагчаа үнэлээрэй'), findsOneWidget);
      expect(find.text('Сүх Болд'), findsOneWidget);
      expect(find.text('Үнэлсэн'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Үнэлэх'));
      expect(rated, ['Сүх Болд']);
    });

    testWidgets('Миний үнэлгээ tab: average, reviews and reply', (
      tester,
    ) async {
      final replied = <int>[];
      await pumpScreen(
        tester,
        PeerReviewHost(
          initialTab: 1,
          onReply: (review) => replied.add(review.id),
        ),
        pushed: true,
      );
      expect(find.text('4.25'), findsOneWidget);
      expect(find.text('Дундаж үнэлгээ (5 онооноос)'), findsOneWidget);
      expect(find.text('2 үнэлгээ хүлээн авсан'), findsOneWidget);
      expect(find.text('Хариу: Баярлалаа!'), findsOneWidget);
      expect(find.bySemanticsLabel('5 / 5'), findsOneWidget);
      await tester.tap(find.text('Хариу бичих'));
      expect(replied, [1]);
      await tester.dragUntilVisible(
        find.text('Ганбаатар Саруул'),
        find.byType(TabBarView),
        const Offset(0, -200),
      );
      expect(find.text('Миний өгсөн үнэлгээ'), findsOneWidget);
    });

    testWidgets('segments and swipe switch tabs', (tester) async {
      await pumpScreen(tester, const PeerReviewHost(), pushed: true);
      await tester.tap(find.text('Миний үнэлгээ'));
      await tester.pumpAndSettle();
      expect(find.text('4.25'), findsOneWidget);
      await tester.fling(find.byType(TabBarView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Сүх Болд'), findsOneWidget);
    });

    testWidgets('loading and error states', (tester) async {
      await pumpScreen(
        tester,
        const PeerReviewHost(loading: true),
        pushed: true,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await pumpScreen(
        tester,
        const PeerReviewHost(error: 'Алдаа'),
        pushed: true,
      );
      expect(find.text('Дахин оролдох'), findsOneWidget);
    });

    testWidgets('rating sheet: stars, score and comment', (tester) async {
      await pumpScreen(tester, const PeerReviewHost(), pushed: true);
      showModalBottomSheet<void>(
        context: _page(tester),
        isScrollControlled: true,
        builder: (_) => RatingSheet(peer: peers.peers.first),
      );
      await tester.pumpAndSettle();
      expect(find.text('5 / 5'), findsOneWidget);
      await tester.tap(find.byTooltip('3 / 5'));
      await tester.pump();
      expect(find.text('3 / 5'), findsWidgets);
      expect(find.text('Санал (заавал биш)'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Үнэлэх'), findsOneWidget);
    });
  });

  group('Мэдээлэл засах', () {
    testWidgets('keeps every field; validation still runs', (tester) async {
      await pumpScreen(
        tester,
        ProfileEditScreen(profile: completeProfile),
        pushed: true,
      );
      for (final label in [
        'Хувийн мэдээлэл',
        'Овог *',
        'Нэр *',
        'Регистрийн дугаар',
        'Хүйс',
        'Эрэгтэй',
        'Эмэгтэй',
        'Төрсөн өдөр',
        'Холбоо барих',
        'Утас *',
        'И-мэйл',
        'Гэрийн хаяг',
        'Банкны мэдээлэл',
        'Банк',
        'Дансны дугаар',
        '10 оронтой',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget, reason: label);
      }

      await tester.scrollUntilVisible(
        find.text('Хүйс'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(LabeledField, 'Регистрийн дугаар'),
          matching: find.byType(TextFormField),
        ),
        'AB',
      );
      await _submitEmpty(tester, 'Хадгалах');
      await tester.scrollUntilVisible(
        find.text('Регистр (2 кирилл үсэг + 8 тоо) буруу байна'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
    });
  });

  group('Анкет', () {
    testWidgets('section: required notice, rows, delete and add sheet', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        AnketSectionScreen(config: educationSection(empty: true)),
        pushed: true,
      );
      expect(
        find.textContaining('хамгийн багадаа нэг бүртгэл'),
        findsOneWidget,
      );
      expect(find.text('Бүртгэл байхгүй байна'), findsOneWidget);

      await pumpScreen(
        tester,
        AnketSectionScreen(config: familySection()),
        pushed: true,
      );
      expect(find.text('Дорж Сараа'), findsOneWidget);
      expect(find.byTooltip('Устгах'), findsNWidgets(2));

      await tester.tap(find.text('Нэмэх'));
      await tester.pumpAndSettle();
      expect(find.text('Гэр бүлийн мэдээлэл нэмэх'), findsOneWidget);
      for (final label in [
        'Овог нэр *',
        'Хамаарал *',
        'Төрсөн өдөр',
        'Утас',
        'Ажил, мэргэжил',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await tester.tap(find.text('Хадгалах'));
      await tester.pump();
      expect(find.text('Овог нэр шаардлагатай'), findsOneWidget);
    });
  });

  group('Нууц үг солих', () {
    testWidgets('normal: back arrow, three fields, validation', (tester) async {
      await pumpScreen(tester, const ChangePasswordScreen(), pushed: true);
      expect(find.byType(BackButton), findsOneWidget);
      expect(
        find.text('Аюулгүй байдлын үүднээс анхны нууц үгээ солино уу.'),
        findsNothing,
      );
      for (final label in [
        'Одоогийн нууц үг',
        'Шинэ нууц үг',
        'Доод тал нь 6 тэмдэгт',
        'Шинэ нууц үг давтах',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await _submitEmpty(tester, 'Хадгалах');
      expect(find.text('Одоогийн нууц үгээ оруулна уу'), findsOneWidget);
      expect(find.text('Доод тал нь 6 тэмдэгт байх ёстой'), findsOneWidget);
    });

    testWidgets('forced: notice, Гарах, no back arrow', (tester) async {
      await pumpScreen(
        tester,
        ChangePasswordScreen(forced: true, onCompleted: () async {}),
      );
      expect(find.byType(BackButton), findsNothing);
      expect(
        find.text('Аюулгүй байдлын үүднээс анхны нууц үгээ солино уу.'),
        findsOneWidget,
      );
      expect(find.text('Гарах'), findsOneWidget);
    });
  });

  group('dialogs and messages', () {
    testWidgets('Гарах dialog keeps its text and both buttons', (tester) async {
      await pumpScreen(tester, profileScreen(completeProfile));
      final result = showSignOutDialog(_page(tester));
      await tester.pumpAndSettle();
      expect(
        find.text('Системээс гарахдаа итгэлтэй байна уу?'),
        findsOneWidget,
      );
      expect(find.text('Болих'), findsOneWidget);
      await tester.tap(find.text('Болих'));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
    });

    testWidgets('messages carry an icon and the text', (tester) async {
      await pumpScreen(tester, profileScreen(completeProfile));
      showTopMessage(_page(tester), 'Зураг шинэчлэгдлээ');
      await tester.pump();
      expect(find.text('Зураг шинэчлэгдлээ'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      showTopMessage(
        _page(tester),
        'Зураг хуулахад алдаа гарлаа',
        isError: true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Зураг хуулахад алдаа гарлаа'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });
  });

  group('layout', () {
    final screens = <String, Widget Function()>{
      'history': historyScreen,
      'notifications': notificationsScreen,
      'notes': notesScreen,
      'peer rate': () => const PeerReviewHost(),
      'peer mine': () => const PeerReviewHost(initialTab: 1),
      'profile edit': () => ProfileEditScreen(profile: completeProfile),
      'anket section': () => AnketSectionScreen(config: familySection()),
      'password': () => const ChangePasswordScreen(),
    };
    for (final screen in layoutScreens) {
      for (final entry in screens.entries) {
        testWidgets('${entry.key} fits at $screen', (tester) async {
          await pumpScreen(tester, entry.value(), screen: screen, pushed: true);
          expectClearOfSystemBars(tester);
          await expectScrollEndClearsHomeBar(tester);
        });
      }
      testWidgets('forced password fits at $screen', (tester) async {
        await pumpScreen(
          tester,
          ChangePasswordScreen(forced: true, onCompleted: () async {}),
          screen: screen,
        );
        expectClearOfSystemBars(tester);
        await expectScrollEndClearsHomeBar(tester);
      });
    }
  });
}
