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

/// Spotify's palette: near-black surfaces, white type, one green accent.
const spotifyGreen = Color(0xFF1ED760);
const spotifyBlack = Color(0xFF000000);
const spotifyBackground = Color(0xFF121212);
const spotifyCard = Color(0xFF181818);
const spotifyCardHover = Color(0xFF282828);
const spotifyElevated = Color(0xFF1F1F1F);
const spotifyText = Color(0xFFFFFFFF);
const spotifyTextSecondary = Color(0xFFB3B3B3);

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
      : (isPureBlack ? spotifyBlack : spotifyBackground);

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
              onPrimary: spotifyBlack,
              primaryContainer: spotifyElevated,
              onPrimaryContainer: accent,
              secondary: spotifyText,
              onSecondary: spotifyBlack,
              secondaryContainer: spotifyElevated,
              onSecondaryContainer: spotifyText,
              surface: bgColor,
              onSurface: spotifyText,
              onSurfaceVariant: spotifyTextSecondary,
              surfaceContainerLowest: spotifyBlack,
              surfaceContainerLow: spotifyBackground,
              surfaceContainer: spotifyCard,
              surfaceContainerHigh: spotifyElevated,
              surfaceContainerHighest: spotifyCardHover,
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
    cardColor: isLight ? Colors.white : spotifyCard,
    cardTheme: base.cardTheme.copyWith(
      elevation: 0,
      color: isLight ? Colors.white : spotifyCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: titleColor,
        letterSpacing: -0.6,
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
      activeTrackColor: spotifyText,
      inactiveTrackColor: Colors.white.withValues(alpha: 0.24),
      thumbColor: spotifyText,
      overlayColor: Colors.transparent,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
      overlayShape: SliderComponentShape.noOverlay,
      trackShape: const RoundedRectSliderTrackShape(),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: isLight ? Colors.white : spotifyElevated,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: isLight ? Colors.white : spotifyElevated,
      modalBarrierColor: Colors.black.withValues(alpha: 0.7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      isDense: true,
      fillColor: isLight ? Colors.white : spotifyCardHover,
      hintStyle: TextStyle(color: secondaryColor, fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: spotifyText.withValues(alpha: 0.6)),
      ),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: isLight ? Colors.white : spotifyCardHover,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: titleColor,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14,
        color: secondaryColor,
      ),
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      backgroundColor: isLight ? Colors.white : (isPureBlack ? spotifyBlack : spotifyBlack),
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
      backgroundColor: isLight ? Colors.white : spotifyBlack,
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
      color: isLight ? Colors.white : spotifyCardHover,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(
        fontSize: 14,
        color: titleColor,
      ),
    ),
    dividerTheme: base.dividerTheme.copyWith(
      color: effectiveColorScheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isLight ? const Color(0xFF282828) : const Color(0xFF2A2A2A),
      closeIconColor: Colors.white,
      contentTextStyle: const TextStyle(
        fontWeight: FontWeight.w500,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 6,
      actionTextColor: spotifyGreen,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: isLight ? const Color(0xFFEDEDED) : spotifyCardHover,
      selectedColor: spotifyText,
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
      foregroundColor: spotifyBlack,
      elevation: 4,
      shape: const CircleBorder(),
    ),
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}
