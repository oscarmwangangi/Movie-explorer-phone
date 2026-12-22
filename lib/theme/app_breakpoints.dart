import 'package:flutter/material.dart';
import 'package:movie_explorer/reusable/responsive.dart';

/// Screen-size tiers used throughout the app so every screen reasons
/// about "mobile / tablet / desktop / large desktop-TV" the same way.
enum ScreenTier { mobile, tablet, desktop, tv }

class AppBreakpoints {
  AppBreakpoints._();

  static const double tablet = 600;
  static const double desktop = 1024;
  static const double tv = 1600;

  /// Maximum width the main content column ever grows to.
  static const double maxContentWidth = 1600;

  static ScreenTier tierOf(BuildContext context) {
    if (isTV(context)) return ScreenTier.tv;
    return tierForWidth(MediaQuery.of(context).size.width);
  }

  static ScreenTier tierForWidth(double width) {
    if (width >= tv) return ScreenTier.tv;
    if (width >= desktop) return ScreenTier.desktop;
    if (width >= tablet) return ScreenTier.tablet;
    return ScreenTier.mobile;
  }

  static bool isDesktopOrTV(BuildContext context) {
    return isDesktopWidth(context) || isTV(context);
  }

  /// Picks a value based on the current screen tier.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
    T? tv,
  }) {
    switch (tierOf(context)) {
      case ScreenTier.tv:
        return tv ?? desktop ?? tablet ?? mobile;
      case ScreenTier.desktop:
        return desktop ?? tablet ?? mobile;
      case ScreenTier.tablet:
        return tablet ?? mobile;
      case ScreenTier.mobile:
        return mobile;
    }
  }

  /// Target width for a poster-card grid cell.
  static double gridCardExtent(BuildContext context) {
    return value(context, mobile: 150, tablet: 160, desktop: 180, tv: 220);
  }

  /// Height for the Home screen's hero banner.
  /// On TV viewports (e.g. 960x540), scales dynamically so hero banner buttons
  /// are never pushed off-screen.
  static double heroHeight(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    if (isTV(context)) {
      return (screenHeight * 0.70).clamp(360.0, 640.0);
    }
    return value(context, mobile: 460, tablet: 520, desktop: 620, tv: 680);
  }
}
