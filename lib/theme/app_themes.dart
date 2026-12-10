/*
 *     Copyright (C) 2026 Valeri Gokadze
 *
 *     Musify is free software: you can redistribute it and/or modify
 *     it under the terms of the GNU General Public License as published by
 *     the Free Software Foundation, either version 3 of the License, or
 *     (at your option) any later version.
 *
 *     Musify is distributed in the hope that it will be useful,
 *     but WITHOUT ANY WARRANTY; without even the implied warranty of
 *     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *     GNU General Public License for more details.
 *
 *     You should have received a copy of the GNU General Public License
 *     along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 *
 *     For more information about Musify, including how to contribute,
 *     please visit: https://github.com/gokadzev/Musify
 */

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/services/settings_manager.dart';

ThemeMode themeMode = getThemeMode(themeModeSetting);
Brightness brightness = getBrightnessFromThemeMode(themeMode);

/// Tuneify's palette: Spotify-grade dark surfaces, white type, green accent.
const tuneifyGreen = Color(0xFF1DB954);
const tuneifyBlack = Color(0xFF000000);
const tuneifyBackground = Color(0xFF121212);
const tuneifyCard = Color(0xFF181818);
const tuneifyCardHover = Color(0xFF282828);
const tuneifyElevated = Color(0xFF242424);
const tuneifyText = Color(0xFFFFFFFF);
const tuneifyTextSecondary = Color(0xFFB3B3B3);

const _pureBlack = Color(0xFF000000);
const _pureBlackElevated = Color(0xFF0A0A0A);
const _pureBlackContainer = Color(0xFF121212);
const _pureBlackContainerHigh = Color(0xFF1A1A1A);

ColorScheme _withPureBlackSurfaces(ColorScheme scheme) => scheme.copyWith(
  surface: _pureBlack,
  surfaceDim: _pureBlack,
  surfaceContainerLowest: _pureBlack,
  surfaceContainerLow: _pureBlackElevated,
  surfaceContainer: _pureBlackContainer,
  surfaceContainerHigh: _pureBlackContainerHigh,
  surfaceContainerHighest: _pureBlackContainerHigh,
);

Brightness getBrightnessFromThemeMode(ThemeMode mode) => switch (mode) {
  ThemeMode.light => Brightness.light,
  ThemeMode.dark => Brightness.dark,
  ThemeMode.system =>
    SchedulerBinding.instance.platformDispatcher.platformBrightness,
};

ThemeMode getThemeMode(int themeModeIndex) {
  const themeModes = ThemeMode.values;
  if (themeModeIndex >= 0 && themeModeIndex < themeModes.length) {
    return themeModes[themeModeIndex];
  }
  return ThemeMode.system;
}

ThemeData getAppTheme(ColorScheme colorScheme) {
  final base = colorScheme.brightness == Brightness.light
      ? ThemeData.light()
      : ThemeData.dark();

  final isLight = colorScheme.brightness == Brightness.light;
  final isPureBlack =
      colorScheme.brightness == Brightness.dark && usePureBlackColor.value;

  final bgColor = isLight
      ? const Color(0xFFF6F6F6)
      : (isPureBlack ? tuneifyBlack : tuneifyBackground);

  final accent = primaryColorSetting;

  final effectiveColorScheme = isLight
      ? colorScheme.copyWith(
          primary: accent,
          onPrimary: Colors.white,
          secondary: const Color(0xFF121212),
          onSecondary: Colors.white,
          surface: bgColor,
          onSurface: const Color(0xFF121212),
          onSurfaceVariant: const Color(0xFF5A5A5A),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Colors.white,
          surfaceContainer: const Color(0xFFEFEFEF),
          surfaceContainerHigh: const Color(0xFFE8E8E8),
          surfaceContainerHighest: const Color(0xFFE0E0E0),
          outlineVariant: Colors.black.withValues(alpha: 0.1),
        )
      : (isPureBlack ? _withPureBlackSurfaces(colorScheme) : colorScheme)
            .copyWith(
              primary: accent,
              onPrimary: tuneifyBlack,
              primaryContainer: tuneifyElevated,
              onPrimaryContainer: accent,
              secondary: tuneifyText,
              onSecondary: tuneifyBlack,
              secondaryContainer: tuneifyElevated,
              onSecondaryContainer: tuneifyText,
              surface: bgColor,
              onSurface: tuneifyText,
              onSurfaceVariant: tuneifyTextSecondary,
              surfaceContainerLowest: tuneifyBlack,
              surfaceContainerLow: tuneifyBackground,
              surfaceContainer: tuneifyCard,
              surfaceContainerHigh: tuneifyElevated,
              surfaceContainerHighest: tuneifyCardHover,
              outlineVariant: Colors.white.withValues(alpha: 0.12),
              outline: Colors.white.withValues(alpha: 0.24),
              shadow: Colors.black,
            );

  final titleColor = effectiveColorScheme.onSurface;
  final secondaryColor = effectiveColorScheme.onSurfaceVariant;

  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: bgColor,
    canvasColor: bgColor,
    colorScheme: effectiveColorScheme,
    cardColor: isLight ? Colors.white : tuneifyCard,
    cardTheme: base.cardTheme.copyWith(
      elevation: 0,
      color: isLight ? Colors.white : tuneifyCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      foregroundColor: titleColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      titleTextStyle: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w900,
        color: titleColor,
        letterSpacing: -0.8,
      ),
      toolbarHeight: 56,
      iconTheme: IconThemeData(color: titleColor, size: 24),
      actionsIconTheme: IconThemeData(color: secondaryColor, size: 24),
    ),
    listTileTheme: base.listTileTheme.copyWith(
      textColor: titleColor,
      iconColor: secondaryColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    sliderTheme: base.sliderTheme.copyWith(
      year2023: false,
      trackHeight: 4,
      activeTrackColor: tuneifyText,
      inactiveTrackColor: Colors.white.withValues(alpha: 0.24),
      thumbColor: tuneifyText,
      overlayColor: Colors.transparent,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
      overlayShape: SliderComponentShape.noOverlay,
      trackShape: const RoundedRectSliderTrackShape(),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: isLight ? Colors.white : tuneifyElevated,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: isLight ? Colors.white : tuneifyElevated,
      modalBarrierColor: Colors.black.withValues(alpha: 0.7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      isDense: true,
      fillColor: isLight ? Colors.white : tuneifyCardHover,
      hintStyle: TextStyle(color: secondaryColor, fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: tuneifyText.withValues(alpha: 0.6)),
      ),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: isLight ? Colors.white : tuneifyCardHover,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: titleColor,
      ),
      contentTextStyle: TextStyle(fontSize: 14, color: secondaryColor),
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      backgroundColor: isLight
          ? Colors.white
          : (isPureBlack ? tuneifyBlack : tuneifyBlack),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      indicatorColor: Colors.transparent,
      indicatorShape: const RoundedRectangleBorder(),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: accent, size: 24);
        }
        return IconThemeData(color: secondaryColor, size: 24);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return TextStyle(
            color: titleColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          );
        }
        return TextStyle(
          color: secondaryColor,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        );
      }),
    ),
    navigationRailTheme: base.navigationRailTheme.copyWith(
      backgroundColor: isLight ? Colors.white : tuneifyBlack,
      elevation: 0,
      indicatorColor: Colors.transparent,
      selectedIconTheme: IconThemeData(color: accent, size: 24),
      unselectedIconTheme: IconThemeData(color: secondaryColor, size: 24),
      selectedLabelTextStyle: TextStyle(
        color: titleColor,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: secondaryColor,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    ),
    popupMenuTheme: base.popupMenuTheme.copyWith(
      color: isLight ? Colors.white : tuneifyCardHover,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: TextStyle(fontSize: 14, color: titleColor),
    ),
    dividerTheme: base.dividerTheme.copyWith(
      color: effectiveColorScheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isLight
          ? const Color(0xFF282828)
          : const Color(0xFF2A2A2A),
      closeIconColor: Colors.white,
      contentTextStyle: const TextStyle(
        fontWeight: FontWeight.w500,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 6,
      actionTextColor: tuneifyGreen,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: isLight ? const Color(0xFFEDEDED) : tuneifyCardHover,
      selectedColor: tuneifyText,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: titleColor,
      ),
    ),
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      backgroundColor: accent,
      foregroundColor: tuneifyBlack,
      elevation: 4,
      shape: const CircleBorder(),
    ),
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}
