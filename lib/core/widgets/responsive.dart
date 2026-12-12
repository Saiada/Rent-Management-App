import 'package:flutter/widgets.dart';

/// Single source of truth for responsive breakpoints.
/// Use [Responsive.isWide] in shell/layout code, and always pair
/// user-facing Text with maxLines + TextOverflow.ellipsis.
class Responsive {
  static const double wideBreakpoint = 600;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideBreakpoint;
}