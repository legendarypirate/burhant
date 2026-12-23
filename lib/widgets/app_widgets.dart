import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/attendance.dart';
import '../theme/app_theme.dart';

/// The Nandin meat mark. Transparent PNG, so it sits on any light surface.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 72});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/logo.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Nandin meat',
    );
  }
}

/// AppBar title that shrinks instead of being cut off on narrow screens.
class AppBarTitle extends StatelessWidget {
  const AppBarTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    // End padding keeps long titles off the screen edge.
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppTheme.gutter),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(text, maxLines: 1),
      ),
    );
  }
}

/// Section heading (18/w700) with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A white card with an optional title row and trailing action.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
    required this.child,
  });

  final String? title;
  final Widget? trailing;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Material (not a coloured box) so tap ripples of rows inside show.
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                SectionHeader(title: title!, trailing: trailing),
                const SizedBox(height: 8),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon for a status, so a status is never shown by colour alone.
IconData statusIconOf(StatusStyle style) {
  String? codeIn(Map<String, StatusStyle> styles) {
    for (final entry in styles.entries) {
      if (identical(entry.value, style) || entry.value.label == style.label) {
        return entry.key;
      }
    }
    return null;
  }

  switch (codeIn(attendanceStatusStyles)) {
    case 'present':
      return Icons.check_rounded;
    case 'late':
      return Icons.schedule_rounded;
    case 'absent':
      return Icons.close_rounded;
    case 'leave':
      return Icons.event_outlined;
    case 'half_day':
      return Icons.timelapse_rounded;
  }
  switch (codeIn(reviewStatusStyles)) {
    case 'pending':
      return Icons.schedule_rounded;
    case 'approved':
      return Icons.check_rounded;
    case 'rejected':
      return Icons.close_rounded;
  }
  return Icons.help_outline_rounded;
}

/// A status as icon + word in the status colour.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.style, this.dense = false});

  final StatusStyle style;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final size = dense ? 14.0 : 15.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(statusIconOf(style), size: size + 3, color: style.color),
        const SizedBox(width: 5),
        Text(
          style.label,
          maxLines: 1,
          style: TextStyle(
            color: style.color,
            fontSize: size,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Label beside value, used on the detail pages.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.trailing,
  });

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              SizedBox(
                // 128 as in the mockup, growing with the text size.
                width: [
                  MediaQuery.textScalerOf(context).scale(128),
                  constraints.maxWidth * 0.42,
                ].reduce((a, b) => a < b ? a : b),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value.isEmpty ? '—' : value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// A flat, tappable list row with a chevron and a divider underneath.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.title,
    required this.onTap,
    this.value,
    this.warn = false,
    this.showDivider = true,
  });

  final String title;
  final String? value;

  /// Shows [value] as a warning (icon + warning colour).
  final bool warn;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final valueColor = warn ? AppTheme.warning : AppTheme.textMuted;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: showDivider
              ? const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppTheme.border)),
                )
              : null,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 16)),
                ),
                if (value != null && value!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  if (warn) ...[
                    Icon(
                      Icons.error_outline_rounded,
                      size: 20,
                      color: valueColor,
                    ),
                    const SizedBox(width: 6),
                  ],
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.4,
                    ),
                    child: Text(
                      value!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 15,
                        color: valueColor,
                        fontWeight: warn ? FontWeight.w600 : FontWeight.w400,
                        fontFeatures: AppTheme.tabular,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum NoticeTone { warning, danger, success, info }

/// A tinted panel (radius 18) with an icon, an optional bold title and lines.
class NoticePanel extends StatelessWidget {
  const NoticePanel({
    super.key,
    required this.tone,
    required this.icon,
    this.title,
    this.lines = const [],
    this.action,
  });

  final NoticeTone tone;
  final IconData icon;
  final String? title;
  final List<String> lines;
  final Widget? action;

  (Color, Color) get _colors => switch (tone) {
    NoticeTone.warning => (AppTheme.warningTint, AppTheme.warningOnTint),
    NoticeTone.danger => (AppTheme.dangerTint, AppTheme.dangerOnTint),
    NoticeTone.success => (AppTheme.successTint, AppTheme.success),
    NoticeTone.info => (AppTheme.brandTint, AppTheme.textPrimary),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors;
    final hasTitle = title != null && title!.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusNotice),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20, color: foreground),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasTitle)
                  Text(
                    title!,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 17,
                      height: 24 / 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                for (var i = 0; i < lines.length; i += 1)
                  Padding(
                    padding: EdgeInsets.only(top: hasTitle || i > 0 ? 6 : 0),
                    child: Text(
                      lines[i],
                      style: TextStyle(
                        color: foreground,
                        fontSize: 15,
                        height: 22 / 15,
                      ),
                    ),
                  ),
                ?action,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          children: [
            Icon(
              icon ?? Icons.inbox_outlined,
              size: 40,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class ErrorNotice extends StatelessWidget {
  const ErrorNotice({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return NoticePanel(
      tone: NoticeTone.danger,
      icon: Icons.error_outline_rounded,
      lines: [message],
      action: onRetry == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.dangerOnTint,
                  padding: EdgeInsets.zero,
                  alignment: AlignmentDirectional.centerStart,
                ),
                child: const Text('Дахин оролдох'),
              ),
            ),
    );
  }
}

/// The brand spinner on its pale track.
class BrandSpinner extends StatelessWidget {
  const BrandSpinner({
    super.key,
    this.size = 28,
    this.color = AppTheme.brand,
    this.trackColor = AppTheme.ringTrack,
  });

  final double size;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        color: color,
        backgroundColor: trackColor,
        strokeWidth: size / 9,
        strokeCap: StrokeCap.round,
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(child: BrandSpinner()),
    );
  }
}

/// The main full-width action. While [loading] it shows a spinner and
/// ignores taps, so a request can't be sent twice.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.height = AppTheme.buttonHeight,
    this.fontSize = 18,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(height),
        disabledBackgroundColor: loading ? AppTheme.brand : AppTheme.fill,
        disabledForegroundColor: loading
            ? AppTheme.onBrand
            : AppTheme.textMuted,
        textStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
      child: loading
          ? Semantics(
              label: '$label — түр хүлээнэ үү',
              child: const BrandSpinner(
                size: 24,
                color: AppTheme.onBrand,
                trackColor: Colors.transparent,
              ),
            )
          : _ButtonLabel(icon: icon, label: label),
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({required this.icon, required this.label});

  final IconData? icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 22), const SizedBox(width: 10)],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

/// Pins one action to the bottom of a screen, above the navigation bar.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.gutter,
          12,
          AppTheme.gutter,
          16,
        ),
        child: child,
      ),
    );
  }
}

/// A form field with its label above it.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final Widget child;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          required ? '$label *' : label,
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Tappable "label …… value ›" row used for date/time pickers in forms.
class PickerRow extends StatelessWidget {
  const PickerRow({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusInput),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        // The label takes the free space, so value + chevron sit at the right
        // edge of the card. The value may use up to half the row.
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Icon(icon, size: 22, color: AppTheme.brand),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 16)),
              ),
              if (value.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.5,
                  ),
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppTheme.tabular,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A radio-style option row.
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusInput),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppTheme.brand : AppTheme.textMuted,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two-or-more segment switch bound to a [TabController], so swiping the
/// [TabBarView] and tapping a segment stay in sync.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.controller,
    required this.labels,
  });

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller.animation ?? controller,
      builder: (context, _) {
        final current = (controller.animation?.value ?? controller.index)
            .round()
            .clamp(0, labels.length - 1);
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppTheme.fill,
            borderRadius: BorderRadius.circular(AppTheme.radiusButton),
          ),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i += 1)
                Expanded(
                  child: Semantics(
                    selected: i == current,
                    button: true,
                    child: Material(
                      color: i == current ? AppTheme.brand : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => controller.animateTo(i),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: i == current
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: i == current
                                  ? AppTheme.onBrand
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// For screens without an app bar: keeps the strip behind the status bar
/// filled with [color], so content scrolled up never shows under the clock,
/// and asks for dark status-bar icons.
class StatusBarScrim extends StatelessWidget {
  const StatusBarScrim({
    super.key,
    required this.child,
    this.color = AppTheme.surface,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Stack(
        children: [
          child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: ColoredBox(color: color),
          ),
        ],
      ),
    );
  }
}

/// Puts an unread count on an icon ("9+" above nine). Nothing when zero.
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (count > 0)
          Positioned(
            // Overlaps only the icon's top-right corner ("2" and "9+").
            right: -6,
            top: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.brand,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.surface, width: 1.5),
              ),
              child: Text(
                count > 9 ? '9+' : '$count',
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: AppTheme.onBrand,
                  fontSize: 13,
                  height: 1,
                  letterSpacing: -0.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Circular avatar that falls back to the employee's initials.
class EmployeeAvatar extends StatelessWidget {
  const EmployeeAvatar({
    super.key,
    required this.photoUrl,
    required this.initials,
    this.size = 44,
  });

  final String photoUrl;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials,
        style: TextStyle(
          color: AppTheme.brand,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.brandTint,
      ),
      child: photoUrl.isEmpty
          ? fallback
          : Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

/// Shows a floating message at the bottom of the screen.
void showTopMessage(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: AppTheme.onBrand,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppTheme.onBrand, fontSize: 15),
            ),
          ),
        ],
      ),
      backgroundColor: isError ? AppTheme.danger : AppTheme.success,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      duration: Duration(seconds: isError ? 4 : 2),
    ),
  );
}
