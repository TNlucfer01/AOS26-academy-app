// AOS26: Change package (ticket #24): each package with what changing now
// costs for the days left; the end date stays. A package below the
// academy's students shows the server's warning.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/plan.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/warning_box.dart';
import '../view_models/change_package_viewmodel.dart';

/// "+300 credits for the days left", "-150 credits for the days left", or null.
String? creditsChangeWords(int change) => change == 0
    ? null
    : '${change > 0 ? '+' : ''}$change credits for the days left';

/// "Package changed to Starter."
String packageChangedWords(String name) => 'Package changed to $name.';

class ChangePackageScreen extends StatelessWidget {
  const ChangePackageScreen({super.key, required this.viewModel});

  final ChangePackageViewModel viewModel;

  Future<void> _change(BuildContext context) async {
    final navigator = Navigator.of(context);
    final name = viewModel.picked?.name ?? '';
    await viewModel.change.execute();
    final result = viewModel.change.result;
    if (result case Ok(:final value)) {
      if (value.applied) {
        navigator.pop(packageChangedWords(name));
      } else {
        await navigator.pushReplacementNamed(Routes.payment(value.paymentId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change package')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.change]),
        builder: (context, _) {
          final choices = viewModel.choices;
          if (choices == null) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('change-package-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          final current = viewModel.current;
          final picked = viewModel.picked;
          final ends = choices.planEndsAt;
          final refusal = viewModel.refusal;
          return ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              if (current != null)
                Text('You are on ${current.name}.', key: const Key('change-package-current'), style: AppText.heading),
              if (ends != null) ...[
                const SizedBox(height: AppSizes.space1),
                Text(
                  'The new limits start at once and your plan still ends on ${formatDay(ends)}.',
                  key: const Key('change-package-ends'),
                  style: AppText.secondary,
                ),
              ],
              const SizedBox(height: AppSizes.space4),
              for (final p in viewModel.others) _PackageTile(choice: p, picked: p.id == picked?.id, onTap: () => viewModel.pick(p)),
              if (refusal != null) ...[
                const SizedBox(height: AppSizes.space4),
                RefusalPanel(refusal: refusal),
              ] else if (viewModel.changeError != null) ...[
                const SizedBox(height: AppSizes.space4),
                Text(
                  viewModel.changeError!,
                  key: const Key('change-package-error'),
                  style: AppText.body.copyWith(color: AppColors.textDanger),
                ),
              ],
              const SizedBox(height: AppSizes.space6),
              FilledButton(
                key: const Key('change-package-confirm'),
                onPressed: picked == null || viewModel.change.running || viewModel.load.running
                    ? null
                    : () => _change(context),
                child: BusyLabel(
                  busy: viewModel.change.running,
                  label: picked == null
                      ? 'Change package'
                      : picked.amountPaise == 0
                          ? 'Change to ${picked.name}'
                          : 'Change to ${picked.name} · Pay ${formatRupees(picked.amountPaise)}',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({required this.choice, required this.picked, required this.onTap});

  final PackageChoice choice;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final credits = creditsChangeWords(choice.creditsChange);
    final price = choice.amountPaise == 0
        ? 'Nothing to pay'
        : '${formatRupees(choice.amountPaise)} (${formatRupees(choice.baseAmountPaise)} + ${formatRupees(choice.gstPaise)} GST)';
    final warning = choice.overLimitWarning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: Key('change-package-${choice.id}'),
          selected: picked,
          enabled: choice.studentsFit,
          contentPadding: EdgeInsets.zero,
          leading: Icon(picked ? Icons.radio_button_checked : Icons.radio_button_unchecked),
          title: Text(choice.name, style: AppText.label),
          subtitle: Text(
            '${choice.studentLimit} students · ${choice.creditsPerMonth} credits a month\n'
            '$price${credits == null ? '' : ' · $credits'}',
            style: AppText.secondary,
          ),
          isThreeLine: true,
          onTap: onTap,
        ),
        if (warning != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.space3),
            child: WarningBox(
              key: Key('change-package-warning-${choice.id}'),
              child: Text(warning, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
            ),
          ),
      ],
    );
  }
}
