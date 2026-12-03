import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const brandColor = Color(0xFF0F9D8A);

/// App-specific colours that change between light and dark mode.
/// Use with `context.colors.positive` etc.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color positive; // money you get back
  final Color negative; // money you owe
  final Color muted; // secondary text
  final Color border; // card / divider lines
  final Color subtle; // soft fills (pills, chips, tracks)
  final List<Color> heroGradient; // balance card

  const AppColors({
    required this.positive,
    required this.negative,
    required this.muted,
    required this.border,
    required this.subtle,
    required this.heroGradient,
  });

  static const light = AppColors(
    positive: Color(0xFF15A34A),
    negative: Color(0xFFE5484D),
    muted: Color(0xFF6B7680),
    border: Color(0xFFE8ECEF),
    subtle: Color(0xFFEEF2F4),
    heroGradient: [Color(0xFF12A594), Color(0xFF0B7A8F)],
  );

  static const dark = AppColors(
    positive: Color(0xFF4ADE80),
    negative: Color(0xFFFF6B6B),
    muted: Color(0xFF94A0A8),
    border: Color(0xFF252C31),
    subtle: Color(0xFF1D2428),
    heroGradient: [Color(0xFF0E7C70), Color(0xFF0A4F5E)],
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      positive: l(positive, other.positive),
      negative: l(negative, other.negative),
      muted: l(muted, other.muted),
      border: l(border, other.border),
      subtle: l(subtle, other.subtle),
      heroGradient: [
        l(heroGradient[0], other.heroGradient[0]),
        l(heroGradient[1], other.heroGradient[1]),
      ],
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final app = light ? AppColors.light : AppColors.dark;
  final background = light ? const Color(0xFFF5F7F8) : const Color(0xFF0D1113);
  final surface = light ? Colors.white : const Color(0xFF151B1E);
  final scheme = ColorScheme.fromSeed(
    seedColor: brandColor,
    brightness: brightness,
  ).copyWith(
    primary: light ? const Color(0xFF0E8C7B) : const Color(0xFF3DD6BF),
    onPrimary: light ? Colors.white : const Color(0xFF00201B),
    surface: surface,
    surfaceContainerLowest: background,
    surfaceContainerLow: light ? const Color(0xFFF9FAFB) : const Color(0xFF12181A),
    surfaceContainer: light ? const Color(0xFFF1F4F5) : const Color(0xFF1A2124),
    surfaceContainerHigh: light ? const Color(0xFFEAEFF1) : const Color(0xFF20282B),
    surfaceContainerHighest:
        light ? const Color(0xFFE3E9EC) : const Color(0xFF263033),
    outlineVariant: app.border,
    onSurfaceVariant: app.muted,
  );

  final baseText = (light ? ThemeData.light() : ThemeData.dark()).textTheme;
  final textTheme = GoogleFonts.interTextTheme(baseText).apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  final r14 = BorderRadius.circular(14);
  final r20 = BorderRadius.circular(20);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    textTheme: textTheme,
    extensions: [app],
    scaffoldBackgroundColor: background,
    splashFactory: kIsWeb ? InkRipple.splashFactory : InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: overlayStyle(brightness, background),
      titleTextStyle: textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
    ),
    cardTheme: CardTheme(
      elevation: 0,
      color: surface,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: r20,
        side: BorderSide(color: app.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: app.border, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: r14),
      iconColor: app.muted,
      titleTextStyle: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: textTheme.bodySmall?.copyWith(color: app.muted),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: light ? Colors.white : scheme.surfaceContainer,
      hintStyle: TextStyle(color: app.muted),
      prefixIconColor: app.muted,
      suffixIconColor: app.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: r14, borderSide: BorderSide(color: app.border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: r14, borderSide: BorderSide(color: app.border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: r14,
          borderSide: BorderSide(color: scheme.primary, width: 1.6)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: r14),
        textStyle: textTheme.titleSmall
            ?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: r14),
        side: BorderSide(color: app.border),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: r14),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(BorderSide(color: app.border)),
        shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 3,
      highlightElevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle:
          textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: scheme.primary.withOpacity(light ? 0.12 : 0.25),
      labelStyle: textTheme.labelLarge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: app.border),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      elevation: 0,
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withOpacity(light ? 0.12 : 0.22),
      indicatorShape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => textTheme
          .labelMedium
          ?.copyWith(
              fontWeight: s.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: s.contains(WidgetState.selected)
                  ? scheme.onSurface
                  : app.muted)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? scheme.primary : app.muted)),
    ),
    tabBarTheme: TabBarTheme(
      dividerHeight: 0,
      labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle:
          textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
      labelColor: scheme.onSurface,
      unselectedLabelColor: app.muted,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: app.border,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: r14, side: BorderSide(color: app.border)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: light ? const Color(0xFF1B2226) : const Color(0xFFE8EDEF),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: light ? Colors.white : const Color(0xFF111618),
          fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: r14),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
  );
}

SystemUiOverlayStyle overlayStyle(Brightness brightness, Color navBar) {
  final light = brightness == Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: light ? Brightness.dark : Brightness.light,
    statusBarBrightness: brightness,
    systemNavigationBarColor: navBar,
    systemNavigationBarIconBrightness:
        light ? Brightness.dark : Brightness.light,
  );
}

/// Remembers System / Light / Dark on this device.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._(super.mode);
  static late final ThemeController instance;
  static const _key = 'themeMode';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    instance = ThemeController._(ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system));
  }

  Future<void> set(ThemeMode mode) async {
    value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}
