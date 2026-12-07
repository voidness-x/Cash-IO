import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/theme_controller.dart';

/// Synchronizes Cash-IO's outside home-screen launcher icon with the user's
/// committed in-app theme color via pre-bundled Android `<activity-alias>` variants.
class AppIconService {
  AppIconService._();

  static final AppIconService instance = AppIconService._();
  static const MethodChannel _channel = MethodChannel('com.cashio.app/app_icon');

  static const String defaultIconKey = 'indigo';

  static const Map<String, String> _presetIdToIconKey = {
    'indigo_obsidian': 'indigo',
    'cyber_teal_original': 'teal',
    'emerald_vault': 'emerald',
    'ocean_sapphire': 'blue',
    'solar_amber': 'amber',
    'royal_amethyst': 'amethyst',
    'rose_quartz': 'rose',
    'midnight_mono': 'frost',
  };

  /// Optional test hook invoked with the resolved icon key on committed theme changes.
  @visibleForTesting
  Future<void> Function(String iconKey)? debugIconSwitcher;

  /// Resolves the Android launcher icon key matching [preset].
  ///
  /// Built-in presets map 1:1 to dedicated color-matched vector icon sets;
  /// custom theme colors resolve to the visually closest preset hue so yellow,
  /// blue, green, purple, rose, or frost themes update the external icon cleanly.
  static String resolveIconKeyForPreset(CashIOThemePreset preset) {
    final direct = _presetIdToIconKey[preset.id];
    if (direct != null) return direct;
    return resolveIconKeyForColor(preset.accentColor);
  }

  /// Resolves a custom accent [color] to the closest bundled launcher icon key.
  static String resolveIconKeyForColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    if (hsl.saturation < 0.14) {
      return 'frost';
    }

    final hue = hsl.hue; // 0..360
    if (hue >= 22 && hue < 70) {
      return 'amber'; // Yellow / Amber / Orange
    }
    if (hue >= 70 && hue < 165) {
      return 'emerald'; // Lime / Emerald / Green
    }
    if (hue >= 165 && hue < 192) {
      return 'teal'; // Cyan / Teal
    }
    if (hue >= 192 && hue < 245) {
      if (hue < 210 && hsl.lightness >= 0.56) {
        return 'frost'; // Ice Blue / Sky
      }
      return 'blue'; // Sapphire / Cobalt / Blue
    }
    if (hue >= 245 && hue < 265) {
      return 'indigo'; // Lavender / Indigo
    }
    if (hue >= 265 && hue < 315) {
      return 'amethyst'; // Violet / Purple
    }
    return 'rose'; // Pink / Crimson / Rose / Red
  }

  /// Updates the native home-screen launcher icon to match [preset].
  ///
  /// Safe no-op on Web, Desktop, iOS, or unit-test environments without native bindings.
  Future<void> syncWithPreset(CashIOThemePreset preset) async {
    final iconKey = resolveIconKeyForPreset(preset);
    if (debugIconSwitcher != null) {
      await debugIconSwitcher!(iconKey);
      return;
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await _channel.invokeMethod<bool>('setLauncherIcon', {
        'iconKey': iconKey,
      });
    } on MissingPluginException {
      // Expected in widget tests or headless bindings without Android host.
    } catch (_) {
      // Never block theme persistence if launcher update cannot complete.
    }
  }

  /// Fires an asynchronous icon update without blocking the UI thread.
  void scheduleSyncWithPreset(CashIOThemePreset preset) {
    unawaited(syncWithPreset(preset));
  }
}
