import 'package:flutter/material.dart';

import '../features/handover/domain/channel.dart';

/// Brand tokens for Shift Channel: a night-shift navy with a signal amber
/// accent, a color for each work channel, and delivery state colors.
@immutable
class ShiftPalette extends ThemeExtension<ShiftPalette> {
  const ShiftPalette({
    required this.heroStart,
    required this.heroEnd,
    required this.onHero,
    required this.onHeroMuted,
    required this.accent,
    required this.onAccent,
    required this.live,
    required this.queued,
    required this.blocked,
    required this.operations,
    required this.maintenance,
    required this.dispatch,
  });

  final Color heroStart;
  final Color heroEnd;
  final Color onHero;
  final Color onHeroMuted;
  final Color accent;
  final Color onAccent;
  final Color live;
  final Color queued;
  final Color blocked;
  final Color operations;
  final Color maintenance;
  final Color dispatch;

  static const light = ShiftPalette(
    heroStart: Color(0xff15284a),
    heroEnd: Color(0xff2f5687),
    onHero: Colors.white,
    onHeroMuted: Color(0xffcfdcf0),
    accent: Color(0xfff4b740),
    onAccent: Color(0xff2e1f00),
    live: Color(0xff1f8a55),
    queued: Color(0xffb26b00),
    blocked: Color(0xffc0392b),
    operations: Color(0xff2f62c0),
    maintenance: Color(0xffc5622a),
    dispatch: Color(0xff1f8a73),
  );

  static const dark = ShiftPalette(
    heroStart: Color(0xff1c3460),
    heroEnd: Color(0xff36639a),
    onHero: Colors.white,
    onHeroMuted: Color(0xffcfdcf0),
    accent: Color(0xffffc95e),
    onAccent: Color(0xff2e1f00),
    live: Color(0xff7fe0ab),
    queued: Color(0xffffc46b),
    blocked: Color(0xffff8a7d),
    operations: Color(0xff9dbdff),
    maintenance: Color(0xffffaa7a),
    dispatch: Color(0xff7fdcc8),
  );

  LinearGradient get hero => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroStart, heroEnd],
  );

  Color channel(WorkChannel channel) => switch (channel) {
    WorkChannel.operations => operations,
    WorkChannel.maintenance => maintenance,
    WorkChannel.dispatch => dispatch,
  };

  @override
  ShiftPalette copyWith({Color? accent}) => ShiftPalette(
    heroStart: heroStart,
    heroEnd: heroEnd,
    onHero: onHero,
    onHeroMuted: onHeroMuted,
    accent: accent ?? this.accent,
    onAccent: onAccent,
    live: live,
    queued: queued,
    blocked: blocked,
    operations: operations,
    maintenance: maintenance,
    dispatch: dispatch,
  );

  @override
  ShiftPalette lerp(ShiftPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return ShiftPalette(
      heroStart: mix(heroStart, other.heroStart),
      heroEnd: mix(heroEnd, other.heroEnd),
      onHero: mix(onHero, other.onHero),
      onHeroMuted: mix(onHeroMuted, other.onHeroMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      live: mix(live, other.live),
      queued: mix(queued, other.queued),
      blocked: mix(blocked, other.blocked),
      operations: mix(operations, other.operations),
      maintenance: mix(maintenance, other.maintenance),
      dispatch: mix(dispatch, other.dispatch),
    );
  }
}

extension ShiftThemeContext on BuildContext {
  ShiftPalette get shift =>
      Theme.of(this).extension<ShiftPalette>() ?? ShiftPalette.light;
}

ThemeData buildShiftTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xff27507a),
        brightness: brightness,
      ).copyWith(
        surface: light ? const Color(0xfff6f7fb) : const Color(0xff0f1319),
        surfaceContainerLowest: light ? Colors.white : const Color(0xff0a0d12),
        surfaceContainerLow: light
            ? const Color(0xfff0f2f8)
            : const Color(0xff151a22),
        surfaceContainer: light
            ? const Color(0xffeaedf5)
            : const Color(0xff1a2029),
        surfaceContainerHigh: light
            ? const Color(0xffe3e7f0)
            : const Color(0xff222934),
        surfaceContainerHighest: light
            ? const Color(0xffdbe0eb)
            : const Color(0xff2b3340),
      );
  final radius = BorderRadius.circular(16);
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    brightness: brightness,
  );
  final text = base.textTheme.copyWith(
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    ),
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    textTheme: text,
    extensions: [light ? ShiftPalette.light : ShiftPalette.dark],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(
        color: colors.onSurface,
        fontSize: 22,
        letterSpacing: -0.6,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(colors.outlineVariant),
      enabledBorder: border(colors.outlineVariant),
      focusedBorder: border(colors.primary, 2),
      errorBorder: border(colors.error),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: BorderSide(color: colors.outline),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: colors.surfaceContainerLow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.labelMedium?.copyWith(
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
        ),
      ),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: light
          ? ShiftPalette.light.accent
          : ShiftPalette.dark.accent,
      textColor: light
          ? ShiftPalette.light.onAccent
          : ShiftPalette.dark.onAccent,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.secondaryContainer,
    ),
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const Icon(Icons.check_rounded)
            : null,
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.primary,
      linearTrackColor: colors.primaryContainer,
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
  );
}
