// AOS26: one roomy list row for Competitions and Assessments (owner's review,
// 21 Dec 2026: the rows looked congested). The name gets its own line with a
// small status badge beside it, or under it in large text, each fact line sits under it on its own, and
// the row keeps clear padding all round. It never squeezes the name to make
// room for a wide chip, at any width.

import 'package:material_ui/material_ui.dart';

import '../text_fit.dart';
import '../themes/app_theme.dart';
import 'text_beside.dart';

/// How a status badge is coloured.
enum BadgeTone { brand, accent, success, warning, danger, neutral }

/// A small status label, quieter than a button so it isn't mistaken for one.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.words, this.tone = BadgeTone.neutral});

  final String words;
  final BadgeTone tone;

  static final _style = AppText.secondary.copyWith(fontWeight: FontWeight.w600);

  /// How wide it is with its words on one line.
  double widthIn(BuildContext context) => widestTextIn(context, [words], _style) + 2 * AppSizes.space2;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      BadgeTone.brand => (AppColors.bgBrandMuted, AppColors.textBrandStrong),
      BadgeTone.accent => (AppColors.bgAccentMuted, AppColors.textAccentStrong),
      BadgeTone.success => (AppColors.bgSuccessMuted, AppColors.textSuccess),
      BadgeTone.warning => (AppColors.bgWarningMuted, AppColors.textWarningStrong),
      BadgeTone.danger => (AppColors.bgDangerMuted, AppColors.textDangerStrong),
      BadgeTone.neutral => (AppColors.bgSubtle, AppColors.textSecondary),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppSizes.radiusPill)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space2, vertical: AppSizes.space1 / 2),
        child: Text(
          words,
          style: _style.copyWith(color: foreground),
        ),
      ),
    );
  }
}

/// [text] with a [badge] at its right, or under it when it doesn't fit there.
class TextWithBadge extends StatelessWidget {
  const TextWithBadge({super.key, required this.text, required this.style, required this.badge, this.textKey});

  final String text;
  final TextStyle style;
  final Key? textKey;
  final StatusBadge badge;

  @override
  Widget build(BuildContext context) =>
      TextBeside(text: text, style: style, textKey: textKey, side: badge, sideWidth: badge.widthIn(context));
}

/// A list row: the name with its [badge], then each of [lines] on its own line.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.title,
    required this.badge,
    this.lines = const [],
    this.onTap,
  });

  final String title;
  final StatusBadge badge;
  final List<Widget> lines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextWithBadge(text: title, style: AppText.label, badge: badge),
            for (final line in lines) ...[const SizedBox(height: AppSizes.space1), line],
          ],
        ),
      ),
    );
  }
}
