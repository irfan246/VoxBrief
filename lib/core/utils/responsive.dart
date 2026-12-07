import 'package:material_ui/material_ui.dart';

/// Responsive layout helpers for small phones (<360dp), phones, and tablets (>=600dp).
abstract final class Responsive {
  static const double smallPhoneBreakpoint = 360;
  static const double tabletBreakpoint = 600;
  static const double maxContentWidth = 720;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isSmallPhone(BuildContext context) =>
      width(context) < smallPhoneBreakpoint;

  static bool isTablet(BuildContext context) =>
      width(context) >= tabletBreakpoint;

  static double horizontalPadding(BuildContext context) {
    final w = width(context);
    if (w >= tabletBreakpoint) return 28;
    if (w < smallPhoneBreakpoint) return 12;
    return 16;
  }

  /// Constrains content width on tablets while keeping full width on phones.
  static Widget constrain({
    required BuildContext context,
    required Widget child,
  }) {
    if (!isTablet(context)) return child;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }
}
