import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/work_ring.dart';
import 'work_progress.dart';

/// White top panel of the Ирц screen: greeting, date and actions.
class AttendanceHeader extends StatelessWidget {
  const AttendanceHeader({
    super.key,
    required this.firstName,
    required this.now,
    required this.actions,
  });

  final String firstName;
  final DateTime now;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                firstName.isEmpty
                    ? 'Сайн байна уу'
                    : 'Сайн байна уу, $firstName',
                style: const TextStyle(
                  fontSize: 20,
                  height: 26 / 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatLongDateTime(now),
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  color: AppTheme.textMuted,
                  fontFeatures: AppTheme.tabular,
                ),
              ),
            ],
          ),
        ),
        ...actions,
      ],
    );
  }
}

/// Rounded white panel that hosts the header and, once loaded, the ring.
class AttendancePanel extends StatelessWidget {
  const AttendancePanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppTheme.gutter,
        MediaQuery.paddingOf(context).top + 16,
        AppTheme.gutter,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// Header + work ring + the one main button + today's numbers.
///
/// Purely presentational: everything comes in through the constructor, so
/// all four states (before, working, after, locked) can be built in tests.
class AttendanceHero extends StatelessWidget {
  const AttendanceHero({
    super.key,
    required this.firstName,
    required this.now,
    required this.today,
    required this.punching,
    required this.onCheckIn,
    required this.onCheckOut,
    this.actions = const [],
  });

  final String firstName;
  final DateTime now;
  final TodayAttendance today;
  final bool punching;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final record = today.attendance;
    final phase = attendancePhaseOf(record);
    final progress = workProgress(
      workDate: today.workDate,
      shift: today.shift,
      record: record,
      now: now,
    );

    return AttendancePanel(
      children: [
        AttendanceHeader(firstName: firstName, now: now, actions: actions),
        const SizedBox(height: 16),
        WorkRing(
          progress: progress,
          semanticsLabel: _ringLabel(phase, progress),
          child: _RingCenter(today: today, phase: phase, now: now),
        ),
        _ShiftLine(shift: today.shift),
        const SizedBox(height: 20),
        _MainAction(
          phase: phase,
          locked: !today.canRegister,
          punching: punching,
          onCheckIn: onCheckIn,
          onCheckOut: onCheckOut,
        ),
        const SizedBox(height: 18),
        Semantics(
          container: true,
          label: today.shift.overnight
              ? 'Энэ ээлжийн бүртгэл'
              : 'Өнөөдрийн бүртгэл',
          child: _TodayStats(record: record),
        ),
      ],
    );
  }

  String _ringLabel(AttendancePhase phase, double progress) {
    final percent = (progress * 100).round();
    return switch (phase) {
      AttendancePhase.before => 'Ажлын өдөр эхлээгүй',
      AttendancePhase.working => 'Ажлын цагийн $percent% өнгөрсөн',
      AttendancePhase.done => 'Ажлын өдөр дууссан, ажлын цагийн $percent%',
    };
  }
}

String _clock(String time) => time.length >= 5 ? time.substring(0, 5) : time;

class _RingCenter extends StatelessWidget {
  const _RingCenter({
    required this.today,
    required this.phase,
    required this.now,
  });

  final TodayAttendance today;
  final AttendancePhase phase;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final record = today.attendance;
    final (String big, String caption) = switch (phase) {
      AttendancePhase.before => (
        formatTime(now),
        now.isBefore(shiftStartInstant(today.workDate, today.shift))
            ? 'Ажил ${_clock(today.shift.startTime)}-д эхэлнэ'
            : today.shift.hoursLabel,
      ),
      AttendancePhase.working => (
        formatMinutes(
          now.difference(record!.checkInAt!).inMinutes.clamp(0, 1 << 30),
        ),
        'ирснээс хойш',
      ),
      AttendancePhase.done => (
        formatMinutes(record!.workedMinutes),
        'ажилласан',
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            big,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 44,
              height: 48 / 44,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              fontFeatures: AppTheme.tabular,
            ),
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            caption,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: AppTheme.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

/// "09:00   Ажлын цаг, Даваа–Баасан   18:00" under the ring.
///
/// A night shift's end reads "08:00 +1 өдөр". When that leaves too little
/// room for the label (narrow screen, large text), the end stays "08:00" and
/// "Дуусах цаг +1 өдөр" moves onto the label line instead.
class _ShiftLine extends StatelessWidget {
  const _ShiftLine({required this.shift});

  final Shift shift;

  static const _timeStyle = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    fontFeatures: AppTheme.tabular,
  );

  static const _labelStyle = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    color: AppTheme.textMuted,
  );

  /// Room the centre label needs before the "+1 өдөр" moves into it.
  static const double _minLabelWidth = 120;

  @override
  Widget build(BuildContext context) {
    final start = _clock(shift.startTime);
    final end = _clock(shift.endTime);
    final endBeside = '$end +1 өдөр';

    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaler = MediaQuery.textScalerOf(context);
          double widthOf(String text) => (TextPainter(
            text: TextSpan(text: text, style: _timeStyle),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout()).width;

          final besideFits =
              !shift.overnight ||
              constraints.maxWidth - widthOf(start) - widthOf(endBeside) - 16 >=
                  scaler.scale(_minLabelWidth);

          final endText = shift.overnight && besideFits ? endBeside : end;
          // Night shifts drop the "Ажлын цаг, " prefix so the label fits.
          // The "·" is glued to the word after it, so a wrapped line never
          // ends with "·".
          final days = shift.label.replaceAll(' · ', ' · ');
          final base = shift.overnight ? days : 'Ажлын цаг, $days';
          final label = shift.overnight && !besideFits
              ? '$base\nДуусах цаг +1 өдөр'
              : base;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(start, style: _timeStyle),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: _labelStyle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                endText,
                semanticsLabel: shift.overnight ? '$end, дараагийн өдөр' : null,
                style: _timeStyle,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Ирлээ → Явлаа → "Ирц бүртгэгдсэн"; grey with a lock while gated.
class _MainAction extends StatelessWidget {
  const _MainAction({
    required this.phase,
    required this.locked,
    required this.punching,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  final AttendancePhase phase;
  final bool locked;
  final bool punching;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  @override
  Widget build(BuildContext context) {
    if (phase == AttendancePhase.done) {
      return Semantics(
        container: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.successTint,
            borderRadius: BorderRadius.circular(AppTheme.radiusButton),
          ),
          alignment: Alignment.center,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_rounded, color: AppTheme.success, size: 24),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Ирц бүртгэгдсэн',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final checkIn = phase == AttendancePhase.before;
    final label = checkIn ? 'Ирлээ' : 'Явлаа';

    if (locked) {
      return PrimaryButton(
        label: label,
        icon: Icons.lock_outline_rounded,
        height: 60,
        fontSize: 19,
        onPressed: null,
      );
    }

    return PrimaryButton(
      label: label,
      icon: checkIn ? Icons.login_rounded : Icons.logout_rounded,
      height: 60,
      fontSize: 19,
      loading: punching,
      onPressed: checkIn ? onCheckIn : onCheckOut,
    );
  }
}

class _TodayStats extends StatelessWidget {
  const _TodayStats({required this.record});

  final AttendanceRecord? record;

  @override
  Widget build(BuildContext context) {
    final record = this.record;
    final late = (record?.lateMinutes ?? 0) > 0;

    final cells = <Widget>[
      _StatCell(label: 'Ирсэн', value: Text(formatTime(record?.checkInAt))),
      _StatCell(label: 'Явсан', value: Text(formatTime(record?.checkOutAt))),
      _StatCell(
        label: 'Ажилласан',
        value: Text(formatMinutes(record?.workedMinutes)),
      ),
      if (late)
        _StatCell(
          label: 'Хоцорсон',
          color: AppTheme.warning,
          value: Text(formatMinutes(record!.lateMinutes)),
        )
      else if (record != null)
        _StatCell(
          label: 'Төлөв',
          value: StatusChip(
            style: attendanceStyleOf(record.status),
            dense: true,
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final minCell = MediaQuery.textScalerOf(context).scale(72);
        var columns = cells.length;
        while (columns > 2 &&
            (constraints.maxWidth - gap * (columns - 1)) / columns < minCell) {
          columns = (columns / 2).ceil();
        }
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 12,
          children: [
            for (final cell in cells) SizedBox(width: width, child: cell),
          ],
        );
      },
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value, this.color});

  final String label;
  final Widget value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            height: 18 / 13,
            color: color ?? AppTheme.textMuted,
          ),
        ),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 17,
              height: 24 / 17,
              fontWeight: FontWeight.w700,
              color: color ?? AppTheme.textPrimary,
              fontFeatures: AppTheme.tabular,
            ),
            child: value,
          ),
        ),
      ],
    );
  }
}
