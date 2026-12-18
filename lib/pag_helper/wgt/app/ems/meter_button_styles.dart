import 'package:material_ui/material_ui.dart';

import '../../../../xt_ui/style/evs2_colors.dart';

/// Match the assignment toolbar while keeping Material keyboard and focus states.
abstract final class MeterButtonStyles {
  static const _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(5)),
  );

  static final primary = FilledButton.styleFrom(
    backgroundColor: pagCallToActionFace.withAlpha(230),
    foregroundColor: pagCallToActionText ?? Colors.white,
    minimumSize: const Size(64, 35),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
    shape: _shape,
  );

  static ButtonStyle outlined(BuildContext context) => OutlinedButton.styleFrom(
    foregroundColor: Theme.of(context).colorScheme.onSurface,
    side: BorderSide(color: Theme.of(context).hintColor),
    shape: _shape,
  );

  static ButtonStyle text(BuildContext context) => TextButton.styleFrom(
    foregroundColor: Theme.of(context).colorScheme.onSurface,
    shape: _shape,
  );

  static Widget datePicker(BuildContext context, Widget? child) {
    final theme = Theme.of(context);
    final action = text(context);
    return Theme(
      data: theme.copyWith(
        datePickerTheme: theme.datePickerTheme.copyWith(
          cancelButtonStyle: action,
          confirmButtonStyle: action,
        ),
      ),
      child: child!,
    );
  }
}
