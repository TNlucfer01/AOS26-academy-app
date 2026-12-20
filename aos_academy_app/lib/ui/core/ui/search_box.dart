// AOS26: shared search box with 350 ms debounce, Clear (x) button, and the
// "No matches for ..." empty state (AD-26, #89).

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// Search input that waits [delay] (350 ms by default) after typing stops before
/// calling [onChanged], and shows a Clear (x) icon when non-empty.
class SearchBox extends StatefulWidget {
  const SearchBox({
    super.key,
    this.fieldKey,
    this.clearKey,
    required this.hintText,
    required this.onChanged,
    this.value = '',
    this.delay = const Duration(milliseconds: 350),
    this.padding = const EdgeInsets.fromLTRB(
      AppSizes.space4,
      AppSizes.space3,
      AppSizes.space4,
      AppSizes.space2,
    ),
  });

  final Key? fieldKey;
  final Key? clearKey;
  final String hintText;
  final ValueChanged<String> onChanged;
  final String value;
  final Duration delay;
  final EdgeInsetsGeometry padding;

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  Timer? _debounce;

  @override
  void didUpdateWidget(SearchBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _debounce?.cancel();
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  void _onTextChanged(String text) {
    setState(() {});
    _debounce?.cancel();
    if (widget.delay == Duration.zero) {
      widget.onChanged(text);
      return;
    }
    _debounce = Timer(widget.delay, () => widget.onChanged(text));
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {});
    widget.onChanged('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: widget.padding,
      child: TextField(
        key: widget.fieldKey,
        controller: _controller,
        onChanged: _onTextChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: widget.hintText,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  key: widget.clearKey,
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: _clear,
                ),
        ),
      ),
    );
  }
}

/// Matches a student (or registration) by name or roll number.
bool matchesStudentQuery(String name, String? rollNo, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  if (name.toLowerCase().contains(needle)) return true;
  return rollNo != null && rollNo.toLowerCase().contains(needle);
}

/// Empty state when a search query matches nothing, with a Clear search button.
class NoSearchMatches extends StatelessWidget {
  const NoSearchMatches({
    super.key,
    required this.query,
    required this.onClear,
    this.clearKey,
  });

  final String query;
  final VoidCallback onClear;
  final Key? clearKey;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No matches for "$query".', style: AppText.secondary, textAlign: TextAlign.center),
            const SizedBox(height: AppSizes.space3),
            TextButton(key: clearKey, onPressed: onClear, child: const Text('Clear search')),
          ],
        ),
      ),
    );
  }
}
