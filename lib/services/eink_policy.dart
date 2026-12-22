import 'package:finamp/services/display_progress.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Never overwrite the user's normal theme when switching display modes.
final effectiveThemeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(finampSettingsProvider.einkMode) ? ThemeMode.light : ref.watch(finampSettingsProvider.themeMode);
});

/// Shared by the navigator, overlays and both halves of a split screen.
/// Artwork stays in its original colors. Only the surrounding surfaces change.
class EinkPolicy extends InheritedWidget {
  const EinkPolicy({super.key, required this.enabled, this.progress, required super.child});
  final bool enabled;
  final DisplayProgress? progress;
  static DisplayProgress? progressOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EinkPolicy>()?.progress;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<EinkPolicy>()?.enabled ?? false;

  @override
  bool updateShouldNotify(EinkPolicy oldWidget) => enabled != oldWidget.enabled || progress != oldWidget.progress;

  static bool reduceMotion(BuildContext context) => of(context) || MediaQuery.disableAnimationsOf(context);

  static AnimationStyle? sheetAnimation(BuildContext context) =>
      reduceMotion(context) ? AnimationStyle.noAnimation : null;

  static final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff004a80),
    contrastLevel: 0.6,
    primary: const Color(0xff004474),
    onPrimary: Colors.white,
    surface: Colors.white,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: const Color(0xffe1edf6),
    surfaceContainerHigh: Colors.white,
    surfaceContainerHighest: const Color(0xffd0dce5),
    onSurface: Colors.black,
    onSurfaceVariant: const Color(0xff171717),
    outline: Colors.black,
    outlineVariant: const Color(0xff444444),
    surfaceTint: Colors.transparent,
    shadow: Colors.transparent,
  );

  static ThemeData theme(PageTransitionsTheme? transitions) => ThemeData(
    colorScheme: colors,
    splashFactory: NoSplash.splashFactory,
    pageTransitionsTheme: transitions,
    shadowColor: Colors.transparent,
    scaffoldBackgroundColor: Colors.white,
    dividerColor: colors.outline,
    focusColor: const Color(0xffb6dafe),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(side: BorderSide()),
    ),
    appBarTheme: const AppBarThemeData(backgroundColor: Colors.white, elevation: 0, scrolledUnderElevation: 0),
    listTileTheme: ListTileThemeData(selectedTileColor: colors.surfaceContainer, selectedColor: colors.primary),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(side: BorderSide()),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, elevation: 0, modalElevation: 0),
    snackBarTheme: const SnackBarThemeData(
      elevation: 0,
      backgroundColor: Colors.black,
      dismissDirection: DismissDirection.horizontal,
    ),
  );
}
