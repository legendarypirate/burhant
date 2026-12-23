// Renders screens to PNG for review. Skipped entirely unless run with
//   flutter test test/screenshots_test.dart --dart-define=SCREENSHOT_DIR=<dir>
// so a normal `flutter test` never writes files. All data is fake; no API is
// called (forms are only ever submitted empty, which validation stops).
import 'package:burhant/features/profile/profile_details_screen.dart';
import 'package:burhant/features/requests/correction_form_screen.dart';
import 'package:burhant/features/requests/leave_form_screen.dart';
import 'package:burhant/screens/auth_gate.dart';
import 'package:burhant/screens/login_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/attendance_fixtures.dart';
import 'support/harness.dart';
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

  _render('11-leave-form', () => const LeaveFormScreen(), pushed: true);
  _render(
    '12-correction-form',
    () => const CorrectionFormScreen(),
    pushed: true,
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
}
