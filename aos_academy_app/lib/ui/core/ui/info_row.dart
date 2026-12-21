// AOS26: one roomy list row for Competitions and Assessments (owner's review,
// 21 Dec 2026: the rows looked congested). The name gets its own line with a
// small status badge beside it, each fact line sits under it on its own, and
// the row keeps clear padding all round. It never squeezes the name to make
// room for a wide chip, at any width.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// How a status badge is coloured.
enum BadgeTone { brand, accent, success, warning, danger, neutral }

/// A small status label, quieter than a button so it isn't mistaken for one.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.words, this.tone = BadgeTone.neutral});

  final String words;
  final BadgeTone tone;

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
          maxLines: 1,
          style: AppText.secondary.copyWith(color: foreground, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// A list row: the name (two lines at most) with its [badge] at the top
/// right, then each of [lines] on its own line.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.title,
    this.badge,
    this.lines = const [],
    this.onTap,
  });

  final String title;
  final Widget? badge;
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.label),
                ),
                if (badge != null) ...[const SizedBox(width: AppSizes.space3), badge!],
              ],
            ),
            for (final line in lines) ...[const SizedBox(height: AppSizes.space1), line],
          ],
        ),
      ),
    );
  }
}
