// AOS26: shared horizontal bar of level filter chips (with optional leading chips).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../themes/app_theme.dart';

/// Below this width the levels go into one labelled menu button.
const levelChipBarNarrowWidth = 400.0;

class LevelChipBar extends StatefulWidget {
  const LevelChipBar({
    super.key,
    required this.choices,
    required this.selected,
    required this.keyPrefix,
    required this.onSelected,
    this.leading = const [],
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
  });

  final List<LevelChoice> choices;
  final int? selected;
  final String keyPrefix;
  final ValueChanged<int> onSelected;
  final List<Widget> leading;
  final EdgeInsetsGeometry padding;

  @override
  State<LevelChipBar> createState() => _LevelChipBarState();
}

class _LevelChipBarState extends State<LevelChipBar> {
  final _scrollController = ScrollController();
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollCue);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollCue());
  }

  @override
  void didUpdateWidget(covariant LevelChipBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollCue());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollCue);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateScrollCue() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (!pos.hasContentDimensions) return;
    final canRight = pos.maxScrollExtent > 4 && pos.pixels < pos.maxScrollExtent - 4;
    if (canRight != _canScrollRight) {
      setState(() => _canScrollRight = canRight);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The bar's own width, not the screen's, so split screen counts too.
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < levelChipBarNarrowWidth && widget.choices.isNotEmpty ? _narrow() : _wide(),
    );
  }

  /// Narrow (UX review, 21 Dec 2026): the level chips would be cut to "Lev",
  /// so the levels go into one labelled menu button that names the chosen
  /// level. Any leading chips (Students' statuses) still scroll beside it.
  Widget _narrow() {
    LevelChoice? chosen;
    for (final c in widget.choices) {
      if (c.value == widget.selected) chosen = c;
    }
    return SizedBox(
      height: AppSizes.buttonHeight,
      child: Row(
        children: [
          if (widget.leading.isNotEmpty)
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: widget.padding,
                child: Row(children: widget.leading),
              ),
            )
          else
            SizedBox(width: widget.padding.horizontal / 2),
          _menu(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space2, vertical: AppSizes.space1),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    chosen?.words ?? 'All levels',
                    key: Key('${widget.keyPrefix}-chosen'),
                    style: AppText.label,
                  ),
                  const SizedBox(width: AppSizes.space1),
                  const Icon(Icons.arrow_drop_down, size: 20, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
          if (widget.leading.isEmpty) const Spacer(),
        ],
      ),
    );
  }

  Widget _menu({required Widget child}) => PopupMenuButton<int>(
        key: Key('${widget.keyPrefix}-dropdown'),
        tooltip: 'Choose level',
        onSelected: widget.onSelected,
        itemBuilder: (context) => [
          for (final level in widget.choices)
            PopupMenuItem<int>(
              value: level.value,
              key: Key('${widget.keyPrefix}-menu-${level.value}'),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: widget.selected == level.value
                        ? const Icon(Icons.check, size: 16, color: AppColors.textBrand)
                        : null,
                  ),
                  const SizedBox(width: AppSizes.space2),
                  Text(level.words),
                ],
              ),
            ),
        ],
        child: child,
      );

  Widget _wide() {
    return SizedBox(
      height: AppSizes.buttonHeight,
      child: Row(
        children: [
          Expanded(
            child: Stack(
              children: [
                // Not a lazy ListView: a few chips are cheap to build, and every chip must
                // exist so it can be scrolled to (ensureVisible, screen readers).
                NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    _updateScrollCue();
                    return false;
                  },
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    padding: widget.padding,
                    child: Row(
                      children: [
                        ...widget.leading,
                        for (final level in widget.choices) ...[
                          FilterChip(
                            key: Key('${widget.keyPrefix}-${level.value}'),
                            label: Text(level.words),
                            selected: widget.selected == level.value,
                            onSelected: (_) => widget.onSelected(level.value),
                          ),
                          const SizedBox(width: AppSizes.space2),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_canScrollRight)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Container(
                        width: 28,
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.bgPage.withValues(alpha: 0),
                              AppColors.bgPage.withValues(alpha: 0.92),
                              AppColors.bgPage,
                            ],
                          ),
                        ),
                        child: const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.choices.isNotEmpty)
            _menu(
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSizes.space2, vertical: AppSizes.space1),
                child: Icon(Icons.arrow_drop_down_circle_outlined, size: 20, color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
