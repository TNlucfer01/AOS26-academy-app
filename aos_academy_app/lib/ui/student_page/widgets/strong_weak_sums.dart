// AOS26: Strong and weak sums on a student's page (AD-38): accuracy for each
// type of sum over the latest tests, so the academy knows what to practise.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../../domain/models/student_sums.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';

class StrongWeakSums extends StatelessWidget {
  const StrongWeakSums({super.key, required this.sums});

  final StudentSums sums;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('student-sums'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: const Text('Strong and weak sums', style: AppText.heading)),
          Text(
            sums.tests == 1 ? 'From the last test' : 'From the last ${plural(sums.tests, 'test')}',
            style: AppText.secondary,
          ),
          for (final t in sums.types) ...[
            const SizedBox(height: AppSizes.space3),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(t.typeWords, style: AppText.label)),
                      Text('${t.right} of ${t.total} right · ${formatPercent(t.percent)}', style: AppText.secondary),
                    ],
                  ),
                  const SizedBox(height: AppSizes.space1),
                  // The words above say the same, so the bar is not read out.
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: t.percent / 100,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      backgroundColor: AppColors.bgSubtle,
                      color: switch (accuracyBandOf(t.percent)) {
                        AccuracyBand.good => AppColors.bgSuccess,
                        AccuracyBand.warning => AppColors.bgAccent,
                        AccuracyBand.danger => AppColors.bgDanger,
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
