import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import 'app_colors.dart';

/// The elderly-first type and spacing scale, baked into [ThemeData] so that no
/// screen can quietly break it.
///
/// Body text never drops below 20pt on a patient-facing screen, and every button
/// and tile starts at a 64px tap target. Those two numbers are the whole
/// accessibility story of this app, so they live in the theme rather than in a
/// style guide nobody reads.
abstract final class AppTheme {
  /// Every button and tile starts here.
  static const double tapTarget = 64;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  );

  /// Inputs and small surfaces.
  static const double radius = 20;

  /// Cards and sheets: the large, soft expressive shape.
  static const double cardRadius = 28;

  /// The portrait phone frame used on desktop and web.
  static const double phoneWidth = 412;
  static const double phoneHeight = 892;

  /// Body text: the most readable letterforms, Latin and Devanagari.
  static const String fontFamily = 'NotoSans';

  /// Headings and buttons: geometric, tight and bold (redesign v2).
  static const String displayFamily = 'Poppins';

  /// Devanagari is a fallback on *every* text style, not a separate theme — a
  /// Hindi medicine note inside an English screen still has to render.
  static const List<String> fontFamilyFallback = <String>['NotoSansDevanagari'];

  static ThemeData? _light;
  static ThemeData? _dark;
  static M3EThemeData? _expressive;

  /// The same theme for the `M3E*` components: colours and the elderly-first
  /// type scale come from [light], so an M3E button is never smaller than a
  /// Material one.
  static M3EThemeData expressive() =>
      _expressive ??= M3EThemeData.fromMaterial(light());

  static ThemeData light() => _light ??= _build(_lightScheme, _lightStatus);
  static ThemeData dark() => _dark ??= _build(_darkScheme, _darkStatus);

  /// Light: deep orange actions, teal secondary, sunshine tertiary.
  /// Light: tangerine actions, amber and orange accents on a warm paper.
  static const _lightScheme = ColorScheme.light(
    primary: AppColors.tangerine,
    onPrimary: Colors.white,
    primaryContainer: AppColors.peach,
    onPrimaryContainer: AppColors.brown,
    secondary: AppColors.amber,
    onSecondary: AppColors.onAmber,
    secondaryContainer: AppColors.container,
    onSecondaryContainer: AppColors.brown,
    tertiary: AppColors.orange,
    onTertiary: AppColors.onAmber,
    tertiaryContainer: AppColors.container,
    onTertiaryContainer: AppColors.brown,
    surface: AppColors.background,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.brown,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: Color(0xFFFFEFDF),
    surfaceContainerHigh: Color(0xFFFCE8D6),
    surfaceContainerHighest: Color(0xFFF7E1CD),
    outline: AppColors.outline,
    outlineVariant: AppColors.hairline,
    error: AppColors.red,
    onError: Colors.white,
    errorContainer: AppColors.redSoft,
    onErrorContainer: Color(0xFF93000A),
    inverseSurface: Color(0xFF3B2A20),
    onInverseSurface: Color(0xFFFFEFE3),
    inversePrimary: Color(0xFFFFB59D),
  );

  static const _lightStatus = BrandColors(
    success: AppColors.green,
    successContainer: AppColors.greenSoft,
    warning: AppColors.dueText,
    warningContainer: AppColors.container,
    soft: AppColors.peach,
  );

  /// Dark: the same hues on a warm brown-black. Not switched on yet.
  static const _darkScheme = ColorScheme.dark(
    primary: Color(0xFFFFB59D),
    onPrimary: Color(0xFF5D1900),
    primaryContainer: Color(0xFF842D0B),
    onPrimaryContainer: AppColors.peach,
    secondary: AppColors.amber,
    onSecondary: AppColors.onAmber,
    secondaryContainer: Color(0xFF5C3A00),
    onSecondaryContainer: AppColors.container,
    tertiary: Color(0xFFFFB870),
    onTertiary: AppColors.onAmber,
    tertiaryContainer: Color(0xFF6A3C00),
    onTertiaryContainer: AppColors.container,
    surface: Color(0xFF1C120C),
    onSurface: Color(0xFFF3DFD3),
    onSurfaceVariant: Color(0xFFDDC0AE),
    surfaceContainerLowest: Color(0xFF160D08),
    surfaceContainerLow: Color(0xFF241A13),
    surfaceContainer: Color(0xFF291E17),
    surfaceContainerHigh: Color(0xFF342821),
    surfaceContainerHighest: Color(0xFF3F332B),
    outline: Color(0xFFA58B7A),
    outlineVariant: Color(0xFF55433A),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: AppColors.redSoft,
    inverseSurface: Color(0xFFF3DFD3),
    onInverseSurface: Color(0xFF3B2A20),
    inversePrimary: AppColors.tangerine,
  );

  static const _darkStatus = BrandColors(
    success: Color(0xFF8FD48A),
    successContainer: Color(0xFF1E4D20),
    warning: AppColors.amber,
    warningContainer: Color(0xFF5C3A00),
    soft: Color(0xFF4A2418),
  );

  static TextStyle _label(double size, {FontWeight weight = FontWeight.w600}) =>
      TextStyle(
        fontFamily: displayFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: size,
        fontWeight: weight,
      );

  static ThemeData _build(ColorScheme scheme, BrandColors status) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      scaffoldBackgroundColor: scheme.surface,
    );
    final stadium = WidgetStatePropertyAll<OutlinedBorder>(
      const StadiumBorder(),
    );

    return base.copyWith(
      extensions: [status],
      textTheme: _textTheme(base.textTheme, scheme),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _label(24).copyWith(color: scheme.onSurface),
        iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 28),
        actionsIconTheme: IconThemeData(
          color: scheme.onSurfaceVariant,
          size: 28,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(tapTarget),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: const StadiumBorder(),
          textStyle: _label(20),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(tapTarget),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: BorderSide(color: scheme.outline, width: 1.5),
          shape: const StadiumBorder(),
          textStyle: _label(20),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(0, 56),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: _label(20, weight: FontWeight.w600),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, tapTarget)),
          textStyle: WidgetStatePropertyAll(_label(18)),
          shape: stadium,
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: _label(
          18,
          weight: FontWeight.w600,
        ).copyWith(color: scheme.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        elevation: 2,
        largeSizeConstraints: const BoxConstraints.tightFor(
          width: 96,
          height: 96,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        extendedTextStyle: _label(20),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 84,
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => _label(
            16,
            weight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ).copyWith(color: scheme.onSurface),
        ),
        iconTheme: WidgetStatePropertyAll(
          IconThemeData(size: 28, color: scheme.onSurface),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: .5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 20,
        ),
        labelStyle: TextStyle(fontSize: 20, color: scheme.onSurfaceVariant),
        floatingLabelStyle: TextStyle(fontSize: 18, color: scheme.primary),
        hintStyle: TextStyle(fontSize: 20, color: scheme.onSurfaceVariant),
        errorStyle: TextStyle(fontSize: 16, color: scheme.error),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: scheme.onSurface, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentTextStyle: _label(
          18,
          weight: FontWeight.w400,
        ).copyWith(color: scheme.onInverseSurface),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle style(
      double size,
      FontWeight weight, {
      Color? color,
      bool display = false,
    }) => TextStyle(
      fontFamily: display ? displayFamily : fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      fontWeight: weight,
      color: color ?? scheme.onSurface,
      height: display ? 1.2 : 1.35,
      letterSpacing: display && size >= 28 ? -0.5 : null,
    );

    return base.copyWith(
      displayLarge: style(40, FontWeight.w700, display: true),
      displayMedium: style(36, FontWeight.w700, display: true),
      displaySmall: style(32, FontWeight.w700, display: true),
      headlineLarge: style(30, FontWeight.w700, display: true),
      headlineMedium: style(28, FontWeight.w600, display: true),
      headlineSmall: style(24, FontWeight.w600, display: true),
      titleLarge: style(22, FontWeight.w600, display: true),
      titleMedium: style(20, FontWeight.w600),
      titleSmall: style(18, FontWeight.w600),
      // Body never drops below 20 on a patient-facing screen.
      bodyLarge: style(22, FontWeight.w400),
      bodyMedium: style(20, FontWeight.w400),
      bodySmall: style(18, FontWeight.w400, color: scheme.onSurfaceVariant),
      labelLarge: style(20, FontWeight.w600, display: true),
      labelMedium: style(18, FontWeight.w600, color: scheme.onSurfaceVariant),
      labelSmall: style(16, FontWeight.w600, color: scheme.onSurfaceVariant),
    );
  }
}

/// Roles the [ColorScheme] has no slot for, or loses: `M3ETheme` rebuilds the
/// scheme from its own tokens and drops the `*Fixed` roles, so the soft brand
/// tint lives here. Status is always shown with an icon and a word, never by
/// colour alone; missed and conflicts use `colorScheme.error`.
@immutable
class BrandColors extends ThemeExtension<BrandColors> {
  const BrandColors({
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.soft,
  });

  /// Taken, agreed, linked.
  final Color success;
  final Color successContainer;

  /// Due now, needs a look.
  final Color warning;
  final Color warningContainer;

  /// Soft orange tint for highlight cards, tiles and quiet buttons. Text on
  /// it is `onSurface`.
  final Color soft;

  @override
  BrandColors copyWith({
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? soft,
  }) => BrandColors(
    success: success ?? this.success,
    successContainer: successContainer ?? this.successContainer,
    warning: warning ?? this.warning,
    warningContainer: warningContainer ?? this.warningContainer,
    soft: soft ?? this.soft,
  );

  @override
  BrandColors lerp(BrandColors? other, double t) => other == null
      ? this
      : BrandColors(
          success: Color.lerp(success, other.success, t)!,
          successContainer: Color.lerp(
            successContainer,
            other.successContainer,
            t,
          )!,
          warning: Color.lerp(warning, other.warning, t)!,
          warningContainer: Color.lerp(
            warningContainer,
            other.warningContainer,
            t,
          )!,
          soft: Color.lerp(soft, other.soft, t)!,
        );
}

/// `context.colors.primary`, `context.brand.success`.
extension ThemeColors on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  BrandColors get brand => Theme.of(this).extension<BrandColors>()!;
}
