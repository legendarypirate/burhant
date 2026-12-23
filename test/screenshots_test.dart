// Renders screens to PNG for review. Skipped entirely unless run with
//   flutter test test/screenshots_test.dart --dart-define=SCREENSHOT_DIR=<dir>
// so a normal `flutter test` never writes files. All data is fake; no API is
// called (forms are only ever submitted empty, which validation stops).
import 'package:burhant/features/notes/notes_screen.dart';
import 'package:burhant/features/peer_review/peer_review_screen.dart';
import 'package:burhant/features/profile/anket_section_screen.dart';
import 'package:burhant/features/profile/profile_details_screen.dart';
import 'package:burhant/features/profile/profile_edit_screen.dart';
import 'package:burhant/features/profile/profile_tab.dart';
import 'package:burhant/features/requests/correction_form_screen.dart';
import 'package:burhant/features/requests/leave_form_screen.dart';
import 'package:burhant/screens/auth_gate.dart';
import 'package:burhant/screens/change_password_screen.dart';
import 'package:burhant/screens/login_screen.dart';
import 'package:burhant/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/attendance_fixtures.dart';
import 'support/harness.dart';
import 'support/other_fixtures.dart';
import 'support/profile_fixtures.dart';
import 'support/request_fixtures.dart';

/// Nothing to write to: skip every render.
const _skip = screenshotDir == '';

void _render(
  String name,
  Widget Function() screen, {
  bool fullHeight = false,
  bool pushed = false,
  Future<void> Function(WidgetTester tester)? before,
}) {
  testWidgets(name, skip: _skip, (tester) async {
    await pumpScreen(tester, screen(), pushed: pushed);
    if (before != null) await before(tester);
    if (fullHeight) await expandToFullHeight(tester);
    await saveScreenshot(tester, name);
  });
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  _render('00-splash', () => const SplashScreen());
  _render('01-login', () => LoginScreen(onSignedIn: () async {}));

  for (final state in [...allStates, nightWorking]) {
    _render(state.name, () => attendanceScreen(state));
  }

  _render('06-requests-leave', () => requestsScreen());
  _render('07-requests-corrections', () => requestsScreen(initialTab: 1));
  _render(
    '06b-requests-empty',
    () => requestsScreen(leaveList: const [], correctionList: const []),
  );

  _render(
    '11-leave-form',
    () => const LeaveFormScreen(),
    pushed: true,
    fullHeight: true,
  );
  _render(
    '12-correction-form',
    () => const CorrectionFormScreen(),
    pushed: true,
    fullHeight: true,
  );
  _render(
    '12b-correction-form-error',
    () => const CorrectionFormScreen(),
    pushed: true,
    before: (tester) async {
      final submit = find.text('Хүсэлт илгээх');
      await tester.scrollUntilVisible(
        submit,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      // Bring the error and the button fully into view.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    },
  );

  _render('08-profile', () => profileScreen(completeProfile), fullHeight: true);
  _render(
    '09-profile-incomplete',
    () => profileScreen(incompleteProfile),
    fullHeight: true,
  );

  _render(
    '10-personal-details',
    () => ProfileDetailsScreen(
      kind: ProfileDetailsKind.personal,
      profile: completeProfile,
    ),
    pushed: true,
  );
  _render(
    '10b-work-details',
    () => ProfileDetailsScreen(
      kind: ProfileDetailsKind.work,
      profile: completeProfile,
    ),
    pushed: true,
  );
  _render(
    '10c-bank-details-hidden',
    () => ProfileDetailsScreen(
      kind: ProfileDetailsKind.bank,
      profile: completeProfile,
    ),
    pushed: true,
  );
  _render(
    '10d-bank-details-shown',
    () => ProfileDetailsScreen(
      kind: ProfileDetailsKind.bank,
      profile: completeProfile,
      revealAccount: true,
    ),
    pushed: true,
  );

  // Step 6 screens.
  _render('13-history', () => historyScreen(), pushed: true);
  _render('14-notifications', () => notificationsScreen(), pushed: true);
  _render('15-notes', () => notesScreen(), pushed: true);
  _render(
    '15b-notes-add-sheet',
    () => notesScreen(),
    pushed: true,
    before: (tester) => _overlay(
      tester,
      (context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const NoteSheet(),
      ),
    ),
  );
  _render('16-peer-review-rate', () => const PeerReviewHost(), pushed: true);
  _render(
    '16b-peer-review-mine',
    () => const PeerReviewHost(initialTab: 1),
    pushed: true,
  );
  _render(
    '16c-rating-sheet',
    () => const PeerReviewHost(),
    pushed: true,
    before: (tester) => _overlay(
      tester,
      (context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => RatingSheet(peer: peers.peers.first),
      ),
    ),
  );
  _render(
    '17-profile-edit',
    () => ProfileEditScreen(profile: completeProfile),
    pushed: true,
    fullHeight: true,
  );
  _render(
    '18-anket-section',
    () => AnketSectionScreen(config: familySection()),
    pushed: true,
  );
  _render(
    '18b-anket-add-sheet',
    () => AnketSectionScreen(config: familySection()),
    pushed: true,
    before: (tester) async {
      await tester.tap(find.text('Нэмэх'));
      await tester.pumpAndSettle();
    },
  );
  _render('19-password', () => const ChangePasswordScreen(), pushed: true);
  _render(
    '19b-password-forced',
    () => ChangePasswordScreen(forced: true, onCompleted: () async {}),
  );
  _render(
    '20-signout-dialog',
    () => profileScreen(completeProfile),
    before: (tester) => _overlay(tester, showSignOutDialog),
  );
  _render(
    '21-message-success',
    () => attendanceScreen(after),
    before: (tester) => _message(tester, 'Явсан цаг 18:04-д бүртгэгдлээ'),
  );
  _render(
    '21b-message-error',
    () => attendanceScreen(working),
    before: (tester) =>
        _message(tester, 'Ирц бүртгэхэд алдаа гарлаа', isError: true),
  );
}

BuildContext _page(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).last);

/// Opens a sheet or dialog the way the screen does, then lets it settle.
Future<void> _overlay(
  WidgetTester tester,
  void Function(BuildContext context) open,
) async {
  open(_page(tester));
  await tester.pumpAndSettle();
}

Future<void> _message(
  WidgetTester tester,
  String text, {
  bool isError = false,
}) async {
  showTopMessage(_page(tester), text, isError: isError);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
