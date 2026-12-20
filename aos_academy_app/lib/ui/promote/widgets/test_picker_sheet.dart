// AOS26: A-20 Test picker bottom sheet on Promote (AD-25, #80): search by
// test name, newest first with dates, tick several, Last 3 tests shortcut,
// and Done keeps the choice.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/search_box.dart';

Future<Set<int>?> showTestPickerSheet(
  BuildContext context, {
  required List<PromoteTest> tests,
  required Set<int> selected,
}) =>
    showModalBottomSheet<Set<int>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _TestPickerSheet(tests: tests, initialSelected: selected),
    );

class _TestPickerSheet extends StatefulWidget {
  const _TestPickerSheet({required this.tests, required this.initialSelected});

  final List<PromoteTest> tests;
  final Set<int> initialSelected;

  @override
  State<_TestPickerSheet> createState() => _TestPickerSheetState();
}

class _TestPickerSheetState extends State<_TestPickerSheet> {
  late final Set<int> _picked = {...widget.initialSelected};
  String _query = '';

  List<PromoteTest> get _filtered {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return widget.tests;
    return [
      for (final t in widget.tests)
        if (t.name.toLowerCase().contains(needle)) t,
    ];
  }

  void _pickLast3() {
    setState(() {
      _picked
        ..clear()
        ..addAll(widget.tests.take(3).map((t) => t.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _filtered;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space2, 0),
              child: Row(
                children: [
                  const Expanded(child: Text('Pick tests', style: AppText.heading)),
                  TextButton(
                    key: const Key('promote-tests-done'),
                    onPressed: () => Navigator.of(context).pop(_picked),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            SearchBox(
              fieldKey: const Key('promote-tests-search'),
              clearKey: const Key('promote-tests-search-clear'),
              hintText: 'Search test name',
              value: _query,
              onChanged: (q) => setState(() => _query = q),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  key: const Key('promote-tests-last3'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                  onPressed: widget.tests.isEmpty ? null : _pickLast3,
                  child: const Text('Last 3 tests'),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.space2),
            const Divider(),
            Expanded(
              child: shown.isEmpty
                  ? (_query.trim().isNotEmpty
                      ? NoSearchMatches(query: _query.trim(), onClear: () => setState(() => _query = ''))
                      : const Center(child: Text('No tests yet.', style: AppText.secondary)))
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, i) {
                        final t = shown[i];
                        return CheckboxListTile(
                          key: Key('promote-test-${t.id}'),
                          value: _picked.contains(t.id),
                          onChanged: (_) => setState(() {
                            if (!_picked.remove(t.id)) _picked.add(t.id);
                          }),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(t.name, style: AppText.label),
                          subtitle: t.sentAt == null ? null : Text(formatDay(t.sentAt!), style: AppText.secondary),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
