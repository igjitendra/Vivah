import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Navigation helpers that safely handle both normal in-app stacked routes
/// and standalone quick-action routes launched from Android App Shortcuts or Widgets.
class AppNavUtils {
  AppNavUtils._();

  /// Pops the active route when there is an underlying route in the stack,
  /// or exits cleanly back to the Android launcher if launched standalone.
  static void safePop(BuildContext context, [Object? result]) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(result);
    } else {
      SystemNavigator.pop();
    }
  }

  /// Provides a clean back/close button when a screen is opened standalone
  /// from a launcher shortcut or widget (i.e. without an underlying route),
  /// while letting normal stacked routes use their default back button.
  static Widget? maybeBackLeading(BuildContext context, {Color? iconColor}) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    if (canPop) return null;
    return IconButton(
      icon: Icon(Icons.arrow_back, color: iconColor),
      onPressed: () => safePop(context),
    );
  }
}
