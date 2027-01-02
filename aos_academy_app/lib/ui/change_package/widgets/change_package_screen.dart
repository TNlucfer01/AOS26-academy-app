// AOS26: Change package (ticket #24): each package with what changing now
// costs for the days left; the end date stays. A package below the
// academy's students shows the server's warning.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/plan.dart';
import '../../../utils/dates.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/show_payment.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/dialog_button.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/pick_circle.dart';
import '../../core/ui/purchase_bar.dart';
import '../../core/ui/warning_box.dart';
import '../../core/ui/info_row.dart';
import '../view_models/change_package_viewmodel.dart';

/// "+300 credits", "-22 credits", or null. An older server's loss can be too
/// big ([creditsLeft] is null then), so it gets no number.
String? creditsChangeWords(int change, {required int? creditsLeft}) {
  if (change == 0) return null;
  if (change > 0) return '+${plural(change, 'credit')}';
  return creditsLeft == null ? 'You may lose credits' : '-${plural(-change, 'credit')}';
}

/// "Package changed to Starter."
String packageChangedWords(String name) => 'Package changed to $name.';

class ChangePackageScreen extends StatelessWidget {
  const ChangePackageScreen({super.key, required this.viewModel});

  final ChangePackageViewModel viewModel;

  Future<void> _change(BuildContext context) async {
    final picked = viewModel.picked;
    if (picked == null) return;
    final name = picked.name;
    if (picked.creditsChange < 0 && !await _confirmLoss(context, picked)) return;
    await viewModel.pay.execute();
    if (!context.mounted || !isScreenOpen(context)) return;
    final result = viewModel.pay.result;
    if (result case Ok(:final value)) {
      if (value.applied) {
        Navigator.of(context).pop(packageChangedWords(name));
      } else {
        await showPayment(context, value.paymentId);
      }
    }
  }

  /// Asks before credits are taken away. True when the academy wants the change.
  Future<bool> _confirmLoss(BuildContext context, PackageChoice choice) async {
    final left = viewModel.quote?.creditsLeft;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('lose-credits-dialog'),
        title: Text('Change to ${choice.name}?'),
        content: Text(
          left == null
              ? 'You may lose credits.'
              : 'Your credits go from $left to ${left + choice.creditsChange}.',
        ),
        actions: [
          TextButton(
            key: const Key('lose-credits-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('lose-credits-confirm'),
            style: dialogButtonStyle(),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    return sure ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HeaderTitle('Change package')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.pay]),
        builder: (context, _) {
          final choices = viewModel.quote;
          if (choices == null) {
            return AsyncLoadView(
              running: viewModel.load.running,
              error: viewModel.loadError,
              retryKey: const Key('change-package-retry'),
              onRetry: viewModel.load.execute,
            );
          }
          final picked = viewModel.picked;
          final ends = choices.planEndsAt;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSizes.space4),
                  children: [
                    // The current package is marked on its card, as in the design.
                    if (ends != null) ...[
                      Text(
                        'The new limits start at once and your plan still ends on ${formatDay(ends)}.',
                        key: const Key('change-package-ends'),
                        style: AppText.secondary,
                      ),
                    ],
                    const SizedBox(height: AppSizes.space4),
                    // Every package as a card, the current one marked (#134).
                    for (final p in choices.packages)
                      _PackageTile(
                        choice: p,
                        creditsLeft: choices.creditsLeft,
                        picked: p.id == picked?.id,
                        onTap: p.current ? null : () => viewModel.pick(p),
                      ),
                  ],
                ),
              ),
              PurchaseBar(
                purchase: viewModel,
                buttonKey: const Key('change-package-confirm'),
                errorKey: const Key('change-package-error'),
                label: picked == null
                    ? 'Change package'
                    : picked.amountPaise == 0
                        ? 'Change to ${picked.name}'
                        : 'Pay ${formatRupees(picked.amountPaise)}',
                pickHint: 'Choose a package',
                takesMoney: picked?.amountPaise != 0,
                onPressed: () => _change(context),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({required this.choice, required this.creditsLeft, required this.picked, this.onTap});

  final PackageChoice choice;

  /// Null on an older server.
  final int? creditsLeft;
  final bool picked;

  /// Null for the package you are on now.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final credits = creditsChangeWords(choice.creditsChange, creditsLeft: creditsLeft);
    final price = choice.amountPaise == 0
        ? 'Nothing to pay'
        : '${formatRupees(choice.amountPaise)} (${formatRupees(choice.baseAmountPaise)} + ${formatRupees(choice.gstPaise)} GST)';
    final warning = choice.overLimitWarning;
    final enabled = onTap != null && choice.studentsFit;
    Widget stat(String value, String label) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppText.heading.copyWith(fontWeight: FontWeight.w700)),
            Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
          ],
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space3),
      child: Semantics(
        selected: picked,
        button: onTap != null,
        enabled: enabled,
        child: Material(
          color: picked ? AppColors.bgBrandSubtle : AppColors.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
            side: BorderSide(color: picked ? AppColors.bgBrand : AppColors.borderSubtle, width: picked ? 2 : 1),
          ),
          child: InkWell(
            key: Key(choice.current ? 'change-package-current-card' : 'change-package-${choice.id}'),
            customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.space4),
              child: Opacity(
                opacity: onTap != null && !choice.studentsFit ? 0.6 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (!choice.current) ...[
                          PickCircle(picked: picked),
                          const SizedBox(width: AppSizes.space3),
                        ],
                        Expanded(
                          child: choice.current
                              ? TextWithBadge(
                                  text: choice.name,
                                  style: AppText.heading,
                                  badge: const StatusBadge(words: 'Current', tone: BadgeTone.brand),
                                )
                              : Text(choice.name, style: AppText.heading),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.space2),
                    Row(
                      children: [
                        Expanded(child: stat('${choice.studentLimit}', 'students')),
                        Expanded(child: stat('${choice.creditsPerMonth}', 'credits a month')),
                      ],
                    ),
                    const SizedBox(height: AppSizes.space2),
                    Text(
                      choice.current
                          ? 'Your package now'
                          : '$price${credits == null ? '' : ' · $credits'}',
                      style: AppText.secondary,
                    ),
                    if (warning != null) ...[
                      const SizedBox(height: AppSizes.space2),
                      WarningBox(
                        key: Key('change-package-warning-${choice.id}'),
                        child: Text(warning, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
