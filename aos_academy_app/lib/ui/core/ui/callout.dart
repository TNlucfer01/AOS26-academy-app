// AOS26: a tinted box that tells the user something about the whole page: a
// warning, a problem, good news or a tip. Each tone has its own colours and
// icon, and the text inside stays readable (tokens_test.dart).

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

enum CalloutTone { info, success, warning, danger }

class Callout extends StatelessWidget {
  const Callout({super.key, required this.child, this.tone = CalloutTone.warning, this.icon});

  final Widget child;
  final CalloutTone tone;

  /// An icon at the start, in the tone's colour. None by default.
  final IconData? icon;

  /// Background, text and border colours for a tone.
  static ({Color background, Color text, Color border}) colours(CalloutTone tone) => switch (tone) {
        CalloutTone.info => (
            background: AppColors.bgBrandSubtle,
            text: AppColors.textBrandStrong,
            border: AppColors.bgBrandMuted,
          ),
        CalloutTone.success => (
            background: AppColors.bgSuccessSubtle,
            text: AppColors.textSuccess,
            border: AppColors.bgSuccessMuted,
          ),
        CalloutTone.warning => (
            background: AppColors.bgWarningSubtle,
            text: AppColors.textWarningStrong,
            border: AppColors.bgWarningMuted,
          ),
        CalloutTone.danger => (
            background: AppColors.bgDangerSubtle,
            text: AppColors.textDangerStrong,
            border: AppColors.bgDangerMuted,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final c = colours(tone);
    final icon = this.icon;
    return Container(
      padding: const EdgeInsets.all(AppSizes.space4),
      decoration: BoxDecoration(
        color: c.background,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: c.text),
        child: icon == null
            ? child
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: c.text),
                  const SizedBox(width: AppSizes.space3),
                  Expanded(child: child),
                ],
              ),
      ),
    );
  }
}
