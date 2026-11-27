import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum ThemeKind { night, sepia, day }

const themeKindLabels = {
  ThemeKind.night: 'Gece',
  ThemeKind.sepia: 'Sepya',
  ThemeKind.day: 'Gündüz',
};

/// Göz yormayan palet: saf siyah/beyaz yok, düşük doygunluk, tek yumuşak vurgu.
@immutable
class Palette extends ThemeExtension<Palette> {
  final Color bg;
  final Color surface;
  final Color surfaceHi;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color accent;
  final Color accentSoft;
  final Color onAccent;
  final Map<String, Color> tags;

  const Palette({
    required this.bg,
    required this.surface,
    required this.surfaceHi,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.tags,
  });

  Color tag(String id) => tags[id] ?? textMuted;

  static const night = Palette(
    bg: Color(0xFF0F1115),
    surface: Color(0xFF161920),
    surfaceHi: Color(0xFF1D2129),
    border: Color(0xFF252A34),
    text: Color(0xFFE6E1D9),
    textMuted: Color(0xFFA4A29C),
    textFaint: Color(0xFF6C6E73),
    accent: Color(0xFF8CC7B0),
    accentSoft: Color(0xFF1C2B27),
    onAccent: Color(0xFF0F1115),
    tags: {
      'cv': Color(0xFF8CC7B0),
      'ai': Color(0xFFA9B4E8),
      'chip': Color(0xFFE3B47C),
      'hw': Color(0xFFD99A8B),
      'robot': Color(0xFFC3A6DE),
      'research': Color(0xFF9CC3DA),
      'industry': Color(0xFFB8B39A),
    },
  );

  static const sepia = Palette(
    bg: Color(0xFFF3EBDD),
    surface: Color(0xFFEDE3D1),
    surfaceHi: Color(0xFFE6DAC5),
    border: Color(0xFFDCCFB7),
    text: Color(0xFF3A3128),
    textMuted: Color(0xFF6E6152),
    textFaint: Color(0xFF9C8E7C),
    accent: Color(0xFF3F7A66),
    accentSoft: Color(0xFFDCE3D3),
    onAccent: Color(0xFFF3EBDD),
    tags: {
      'cv': Color(0xFF3F7A66),
      'ai': Color(0xFF4F5E9E),
      'chip': Color(0xFF9A6424),
      'hw': Color(0xFF9E4E3E),
      'robot': Color(0xFF7A5598),
      'research': Color(0xFF3C6E8A),
      'industry': Color(0xFF6E6640),
    },
  );

  static const day = Palette(
    bg: Color(0xFFF6F5F2),
    surface: Color(0xFFFFFFFF),
    surfaceHi: Color(0xFFEFEDE8),
    border: Color(0xFFE3E0D9),
    text: Color(0xFF1F2328),
    textMuted: Color(0xFF5B6068),
    textFaint: Color(0xFF959AA1),
    accent: Color(0xFF2F7D66),
    accentSoft: Color(0xFFE0EEE8),
    onAccent: Color(0xFFFFFFFF),
    tags: {
      'cv': Color(0xFF2F7D66),
      'ai': Color(0xFF4458B0),
      'chip': Color(0xFFA2651C),
      'hw': Color(0xFFA6483A),
      'robot': Color(0xFF7B4FA3),
      'research': Color(0xFF2D6C90),
      'industry': Color(0xFF6B6338),
    },
  );

  static Palette of(ThemeKind k) => switch (k) {
        ThemeKind.night => night,
        ThemeKind.sepia => sepia,
        ThemeKind.day => day,
      };

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceHi: l(surfaceHi, other.surfaceHi),
      border: l(border, other.border),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      textFaint: l(textFaint, other.textFaint),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      onAccent: l(onAccent, other.onAccent),
      tags: {for (final k in tags.keys) k: l(tags[k]!, other.tags[k] ?? tags[k]!)},
    );
  }
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
  TextTheme get tt => Theme.of(this).textTheme;
}

/// Tipografi: Inter (gövde, Türkçe tam destek), Space Grotesk (başlık), JetBrains Mono (terim).
TextStyle display(double size, Color c, {FontWeight w = FontWeight.w600}) =>
    GoogleFonts.spaceGrotesk(fontSize: size, color: c, fontWeight: w, height: 1.15, letterSpacing: -0.4);

TextStyle mono(double size, Color c, {FontWeight w = FontWeight.w500}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, color: c, fontWeight: w, letterSpacing: 0);

ThemeData buildTheme(ThemeKind kind) {
  final p = Palette.of(kind);
  final dark = kind == ThemeKind.night;
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: p.bg,
      primary: p.accent,
      onPrimary: p.onAccent,
    ),
    splashFactory: InkSparkle.splashFactory,
    extensions: [p],
  );
  final inter = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: p.text, displayColor: p.text);
  return base.copyWith(
    textTheme: inter.copyWith(
      bodyLarge: inter.bodyLarge?.copyWith(fontSize: 16.5, height: 1.62, color: p.text),
      bodyMedium: inter.bodyMedium?.copyWith(fontSize: 14.5, height: 1.5, color: p.textMuted),
      bodySmall: inter.bodySmall?.copyWith(fontSize: 12.5, height: 1.4, color: p.textFaint),
      titleMedium: inter.titleMedium?.copyWith(fontSize: 16.5, height: 1.35, fontWeight: FontWeight.w600),
      labelMedium: inter.labelMedium?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w500, color: p.textMuted),
    ),
    dividerColor: p.border,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.surfaceHi,
      contentTextStyle: TextStyle(color: p.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      showDragHandle: true,
      dragHandleColor: p.border,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}
