import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:io' show Platform;

/// Global flag set during app startup via native MethodChannel.
/// True if the device runs Android TV (PackageManager.FEATURE_LEANBACK).
bool isNativeTV = false;

/// MethodChannel for querying Android TV hardware features natively.
const MethodChannel _tvChannel = MethodChannel('com.example.movie_explorer/tv_detection');

/// Restores the app's preferred orientations safely based on platform and TV status.
/// Prevents lock-in to portraitUp when returning from video playback on TV or landscape devices.
void resetPreferredOrientations() {
  if (isNativeTV) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  } else {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }
}

/// Detects natively whether the app is running on an Android TV device.
/// Must be called in main() before runApp().
Future<void> initTVDetection() async {
  if (!kIsWeb && Platform.isAndroid) {
    try {
      final bool result = await _tvChannel.invokeMethod('isAndroidTV');
      isNativeTV = result;
    } catch (e) {
      debugPrint('Failed to detect native TV status: $e');
    }
  }
}

/// Below this width the app uses the original phone-style layout
/// (bottom nav bar, single/double column grids).
/// At or above it, the app switches to a laptop/desktop-style layout
/// (top navigation bar, wider grids, centered content).
/// Kept equal to AppBreakpoints.desktop so the shell's nav switch and
/// each screen's own layout logic change at the same width.
const double kDesktopBreakpoint = 1024;

/// Content is centered and capped at this width on very wide screens
/// (e.g. a maximized window on a large monitor or TV) so text and rows
/// of cards don't stretch uncomfortably edge-to-edge. Matches
/// AppBreakpoints.maxContentWidth used by the Home screen.
const double kMaxContentWidth = 1600;

/// Returns true if layout should use top navigation bar and desktop/TV grid layout.
bool isDesktopWidth(BuildContext context) {
  final media = MediaQuery.of(context);
  return isNativeTV ||
      media.size.width >= kDesktopBreakpoint ||
      media.navigationMode == NavigationMode.directional;
}

/// Returns true if the device is operating as a TV (Android TV native flag,
/// D-pad directional navigation, or large TV viewport).
bool isTV(BuildContext context) {
  final media = MediaQuery.of(context);
  return isNativeTV ||
      media.navigationMode == NavigationMode.directional ||
      media.size.width >= 1400;
}

/// True on platforms that don't support the mobile WebView / embedded
/// YouTube player plugins (Windows, Linux). On these, playback screens
/// fall back to opening the link in the system's default browser.
bool get isDesktopPlatform {
  if (kIsWeb) return false;
  return Platform.isWindows || Platform.isLinux;
}

/// Wraps [child] so it is centered and width-capped on large screens,
/// while behaving exactly like a plain full-width child on phones.
class CenteredContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const CenteredContent({super.key, required this.child, this.maxWidth = kMaxContentWidth});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
