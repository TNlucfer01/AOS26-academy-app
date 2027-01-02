// AOS26: the main button of a dialog, beside Cancel as in the design. The
// theme makes buttons full width, which drops this one under Cancel; in a
// dialog's row it must size to its words.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// The style for a dialog's FilledButton; red with [danger], for what takes
/// something away.
ButtonStyle dialogButtonStyle({bool danger = false}) => FilledButton.styleFrom(
      minimumSize: const Size(0, AppSizes.buttonHeight),
      backgroundColor: danger ? AppColors.bgDanger : null,
    );
