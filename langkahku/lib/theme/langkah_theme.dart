import 'package:material_ui/material_ui.dart';

/// Palet biru tenang khas Langkahku.
///
/// Disimpan sebagai ThemeExtension agar seluruh kartu, chip, dan grafik
/// otomatis mengikuti mode terang/gelap yang dipilih di Profil.
class LangkahPalette extends ThemeExtension<LangkahPalette> {
  const LangkahPalette({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.primary,
    required this.primarySoft,
    required this.onPrimary,
    required this.text,
    required this.muted,
    required this.divider,
    required this.sky,
    required this.skyFg,
    required this.indigo,
    required this.indigoFg,
    required this.mist,
    required this.mistFg,
    required this.mapBase,
    required this.mapPark,
    required this.mapWater,
    required this.mapRoad,
    required this.shadow,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color primary;
  final Color primarySoft;
  final Color onPrimary;
  final Color text;
  final Color muted;
  final Color divider;
  final Color sky;
  final Color skyFg;
  final Color indigo;
  final Color indigoFg;
  final Color mist;
  final Color mistFg;
  final Color mapBase;
  final Color mapPark;
  final Color mapWater;
  final Color mapRoad;
  final Color shadow;

  static const light = LangkahPalette(
    bg: Color(0xFFF6F9FD),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEEF4FB),
    primary: Color(0xFF2563EB),
    primarySoft: Color(0xFFE7F0FE),
    onPrimary: Color(0xFFFFFFFF),
    text: Color(0xFF152238),
    muted: Color(0xFF6C7E96),
    divider: Color(0xFFE4ECF6),
    sky: Color(0xFFE5F4FC),
    skyFg: Color(0xFF0E78AD),
    indigo: Color(0xFFEBEDFD),
    indigoFg: Color(0xFF525FD1),
    mist: Color(0xFFECF1F8),
    mistFg: Color(0xFF4B6587),
    mapBase: Color(0xFFF1F6FC),
    mapPark: Color(0xFFE1EEF9),
    mapWater: Color(0xFFD2E7F8),
    mapRoad: Color(0xFFFFFFFF),
    shadow: Color(0x0A18345C),
  );

  static const dark = LangkahPalette(
    bg: Color(0xFF0E1523),
    surface: Color(0xFF162034),
    surfaceAlt: Color(0xFF1E2B43),
    primary: Color(0xFF66A6FF),
    primarySoft: Color(0xFF1D3457),
    onPrimary: Color(0xFF0B1526),
    text: Color(0xFFEAF2FC),
    muted: Color(0xFF8EA2BD),
    divider: Color(0xFF26364F),
    sky: Color(0xFF133149),
    skyFg: Color(0xFF7ED2FA),
    indigo: Color(0xFF232B50),
    indigoFg: Color(0xFFA8B4FA),
    mist: Color(0xFF1D2B40),
    mistFg: Color(0xFF9EB6D6),
    mapBase: Color(0xFF131D2F),
    mapPark: Color(0xFF1C2E46),
    mapWater: Color(0xFF173148),
    mapRoad: Color(0xFF28384F),
    shadow: Color(0x33000000),
  );

  @override
  LangkahPalette copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? primary,
    Color? primarySoft,
    Color? onPrimary,
    Color? text,
    Color? muted,
    Color? divider,
    Color? sky,
    Color? skyFg,
    Color? indigo,
    Color? indigoFg,
    Color? mist,
    Color? mistFg,
    Color? mapBase,
    Color? mapPark,
    Color? mapWater,
    Color? mapRoad,
    Color? shadow,
  }) {
    return LangkahPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimary: onPrimary ?? this.onPrimary,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      divider: divider ?? this.divider,
      sky: sky ?? this.sky,
      skyFg: skyFg ?? this.skyFg,
      indigo: indigo ?? this.indigo,
      indigoFg: indigoFg ?? this.indigoFg,
      mist: mist ?? this.mist,
      mistFg: mistFg ?? this.mistFg,
      mapBase: mapBase ?? this.mapBase,
      mapPark: mapPark ?? this.mapPark,
      mapWater: mapWater ?? this.mapWater,
      mapRoad: mapRoad ?? this.mapRoad,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  ThemeExtension<LangkahPalette> lerp(
    covariant ThemeExtension<LangkahPalette>? other,
    double t,
  ) {
    if (other is! LangkahPalette) return this;
    return LangkahPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      skyFg: Color.lerp(skyFg, other.skyFg, t)!,
      indigo: Color.lerp(indigo, other.indigo, t)!,
      indigoFg: Color.lerp(indigoFg, other.indigoFg, t)!,
      mist: Color.lerp(mist, other.mist, t)!,
      mistFg: Color.lerp(mistFg, other.mistFg, t)!,
      mapBase: Color.lerp(mapBase, other.mapBase, t)!,
      mapPark: Color.lerp(mapPark, other.mapPark, t)!,
      mapWater: Color.lerp(mapWater, other.mapWater, t)!,
      mapRoad: Color.lerp(mapRoad, other.mapRoad, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension LangkahTheme on BuildContext {
  LangkahPalette get palette =>
      Theme.of(this).extension<LangkahPalette>() ?? LangkahPalette.light;
}

ThemeData buildLangkahTheme({required bool dark}) {
  final palette = dark ? LangkahPalette.dark : LangkahPalette.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: palette.bg,
    fontFamily: 'Inter',
    colorScheme: ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      secondary: palette.primarySoft,
      onSecondary: palette.text,
      surface: palette.surface,
      onSurface: palette.text,
      error: const Color(0xFFD16868),
      onError: Colors.white,
    ),
    extensions: [palette],
    splashFactory: NoSplash.splashFactory,
    dividerTheme: DividerThemeData(color: palette.divider, space: 1),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: palette.text,
      displayColor: palette.text,
    ),
  );
}
