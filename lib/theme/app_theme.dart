import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'motion.dart';
import 'material_symbols.dart';

class VeloraPalette {
  VeloraPalette._();

  static const Color cloudDancer = Color(0xFFEDE9DF);

  static const Color softSky = Color(0xFFB7CFE2);
  static const Color seaGlass = Color(0xFFA8C8C0);
  static const Color powderedRose = Color(0xFFE5C8C5);
  static const Color softShadow = Color(0xFF6F7A82);

  static const Color seed = softSky;

  static const Color accentSeed = seaGlass;
}

enum ThemeFlavor { pantone, monet, amoled }

enum ReaderFontPreset { notoSerif, notoSans, literata, merriweather, lora }

const systemReaderFont = 'system';

abstract final class M3Shape {
  static const small = BorderRadius.all(Radius.circular(8));
  static const medium = BorderRadius.all(Radius.circular(12));
  static const large = BorderRadius.all(Radius.circular(16));
  static const extraLarge = BorderRadius.all(Radius.circular(28));
  static const full = StadiumBorder();

  static const action = WidgetStateProperty<OutlinedBorder>.fromMap({
    WidgetState.pressed: RoundedRectangleBorder(borderRadius: medium),
    WidgetState.any: full,
  });
}

class AppTheme {
  AppTheme._();

  static bool useGoogleFonts = true;

  static TextTheme _textTheme(TextTheme base) {
    return base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(height: 1.25),
      bodyLarge: base.bodyLarge?.copyWith(height: 1.6),
      bodyMedium: base.bodyMedium?.copyWith(height: 1.55),
      bodySmall: base.bodySmall?.copyWith(height: 1.5),
    );
  }

  static TextStyle readingTextStyle(
    TextStyle base,
    ReaderFontPreset preset, {
    String? fontFamily,
  }) {
    final requestedFamily = fontFamily?.trim() ?? '';
    if (requestedFamily == systemReaderFont) return base;
    if (requestedFamily.startsWith('VeloraLocal_')) {
      return base.copyWith(fontFamily: requestedFamily);
    }
    if (useGoogleFonts &&
        requestedFamily.isNotEmpty &&
        GoogleFonts.asMap().containsKey(requestedFamily)) {
      return GoogleFonts.getFont(requestedFamily, textStyle: base);
    }
    final style = switch (preset) {
      ReaderFontPreset.notoSerif =>
        useGoogleFonts
            ? GoogleFonts.notoSerifSc(textStyle: base)
            : base.copyWith(fontFamily: 'Noto Serif SC'),
      ReaderFontPreset.notoSans =>
        useGoogleFonts
            ? GoogleFonts.notoSansSc(textStyle: base)
            : base.copyWith(fontFamily: 'Noto Sans SC'),
      ReaderFontPreset.literata =>
        useGoogleFonts
            ? GoogleFonts.literata(textStyle: base)
            : base.copyWith(fontFamily: 'Literata'),
      ReaderFontPreset.merriweather =>
        useGoogleFonts
            ? GoogleFonts.merriweather(textStyle: base)
            : base.copyWith(fontFamily: 'Merriweather'),
      ReaderFontPreset.lora =>
        useGoogleFonts
            ? GoogleFonts.lora(textStyle: base)
            : base.copyWith(fontFamily: 'Lora'),
    };
    return style;
  }

  static ThemeData _build(ColorScheme scheme, {bool amoled = false}) {
    final ColorScheme s = amoled
        ? scheme.copyWith(
            surface: Colors.black,
            surfaceContainerLowest: Colors.black,
            surfaceContainerLow: const Color(0xFF050505),
            surfaceContainer: const Color(0xFF0A0A0A),
            surfaceContainerHigh: const Color(0xFF111111),
            surfaceContainerHighest: const Color(0xFF1A1A1A),
          )
        : scheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: s,
      brightness: s.brightness,
      scaffoldBackgroundColor: s.surface,
      iconTheme: IconThemeData(color: s.onSurfaceVariant, opticalSize: 24),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Symbols.arrow_back_rounded),
        closeButtonIconBuilder: (_) => const Icon(Symbols.close_rounded),
      ),
      visualDensity: VisualDensity.standard,
      textTheme: _textTheme(
        Typography.material2021(platform: defaultTargetPlatform).black,
      ).apply(bodyColor: s.onSurface, displayColor: s.onSurface),
      appBarTheme: AppBarTheme(
        backgroundColor: s.surface,
        foregroundColor: s.onSurface,
        elevation: 0,
        scrolledUnderElevation: 3,
        surfaceTintColor: s.surfaceTint,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: s.brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
          statusBarBrightness: s.brightness,
          systemNavigationBarColor: Colors.transparent,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.surfaceContainer,
        indicatorColor: s.secondaryContainer,
        indicatorShape: M3Shape.full,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? s.onSecondaryContainer
                : s.onSurfaceVariant,
            opticalSize: 24,
          ),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 12,
            color: s.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        height: 80,
        elevation: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: s.surface,
        indicatorColor: s.secondaryContainer,
        indicatorShape: M3Shape.full,
        selectedIconTheme: IconThemeData(color: s.onSecondaryContainer),
        unselectedIconTheme: IconThemeData(color: s.onSurfaceVariant),
        useIndicator: true,
      ),
      cardTheme: CardThemeData(
        color: s.surfaceContainerLow,
        surfaceTintColor: s.surfaceTint,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: M3Shape.large),
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, 48)),
          shape: M3Shape.action,
          animationDuration: M3Motion.short3,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, 48)),
          shape: M3Shape.action,
          animationDuration: M3Motion.short3,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, 48)),
          shape: M3Shape.action,
          animationDuration: M3Motion.short3,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: const ButtonStyle(
          shape: M3Shape.action,
          animationDuration: M3Motion.short3,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        shape: RoundedRectangleBorder(borderRadius: M3Shape.large),
      ),
      chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(borderRadius: M3Shape.small),
        side: BorderSide(color: s.outlineVariant),
      ),
      sliderTheme: SliderThemeData(
        // Flutter selects its updated Material 3 geometry through this flag.
        // ignore: deprecated_member_use
        year2023: false,
        activeTrackColor: s.primary,
        thumbColor: s.primary,
        overlayColor: s.primary.withValues(alpha: 0.12),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        // ignore: deprecated_member_use
        year2023: false,
      ),
      dividerTheme: DividerThemeData(
        color: s.outlineVariant,
        space: 1,
        thickness: 0.5,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: s.inverseSurface,
        contentTextStyle: TextStyle(color: s.onInverseSurface),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: M3Shape.medium),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surfaceContainerHigh,
        surfaceTintColor: s.surfaceTint,
        shape: const RoundedRectangleBorder(borderRadius: M3Shape.extraLarge),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.surfaceContainerLow,
        surfaceTintColor: s.surfaceTint,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
      ),
    );
  }

  static ThemeData light({
    ColorScheme? dynamicScheme,
    ThemeFlavor flavor = ThemeFlavor.pantone,
  }) {
    final ColorScheme scheme = switch (flavor) {
      ThemeFlavor.monet =>
        (dynamicScheme ?? ColorScheme.fromSeed(seedColor: VeloraPalette.seed))
            .harmonized(),
      ThemeFlavor.pantone || ThemeFlavor.amoled =>
        (dynamicScheme?.harmonized() ??
            ColorScheme.fromSeed(
              seedColor: VeloraPalette.seed,
              brightness: Brightness.light,
            ).copyWith(surface: VeloraPalette.cloudDancer)),
    };
    return _build(scheme);
  }

  static ThemeData dark({
    ColorScheme? dynamicScheme,
    ThemeFlavor flavor = ThemeFlavor.pantone,
  }) {
    final ColorScheme scheme = switch (flavor) {
      ThemeFlavor.monet =>
        (dynamicScheme ??
                ColorScheme.fromSeed(
                  seedColor: VeloraPalette.seed,
                  brightness: Brightness.dark,
                ))
            .harmonized(),
      ThemeFlavor.pantone =>
        dynamicScheme?.harmonized() ??
            ColorScheme.fromSeed(
              seedColor: VeloraPalette.seed,
              brightness: Brightness.dark,
            ),
      ThemeFlavor.amoled =>
        dynamicScheme?.harmonized() ??
            ColorScheme.fromSeed(
              seedColor: VeloraPalette.seed,
              brightness: Brightness.dark,
            ),
    };
    return _build(scheme, amoled: flavor == ThemeFlavor.amoled);
  }
}
