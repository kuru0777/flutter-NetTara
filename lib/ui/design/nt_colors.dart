import 'package:material_ui/material_ui.dart';

/// NetTara'nın renkleri.
///
/// Harita her iki temada da gece mavisidir; açık temada yalnız altındaki
/// sayfa açılır. Mercan tek vurgudur: tara düğmesi, seçili cihaz, tarama
/// ışını. Cihaz türlerinin renkleri `DeviceClass.argb` içindedir ve
/// üstlerindeki yazı her zaman [ink] olur.
///
/// Renkler yalnız burada ve `brand/make_icons.py` içinde yazılıdır.
@immutable
class NtColors extends ThemeExtension<NtColors> {
  const NtColors({
    required this.field,
    required this.onField,
    required this.onFieldSoft,
    required this.fieldHeadline,
    required this.fieldAction,
    required this.onFieldAction,
    required this.cellSilent,
    required this.cellPending,
    required this.mapLine,
    required this.page,
    required this.surface,
    required this.line,
    required this.text,
    required this.textSoft,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.dangerFill,
    required this.tint,
    required this.warningFill,
    required this.good,
    required this.goodFill,
  });

  /// Haritanın ve başlıkların zemini.
  final Color field;
  final Color onField;
  final Color onFieldSoft;
  final Color fieldHeadline;

  /// Üst alandaki ana düğme.
  final Color fieldAction;
  final Color onFieldAction;

  /// Adres panelinde yanıt vermeyen ve henüz denenmemiş kareler.
  final Color cellSilent;
  final Color cellPending;

  /// Haritadaki halkalar ve bağlantı çizgileri.
  final Color mapLine;

  final Color page;
  final Color surface;
  final Color line;
  final Color text;
  final Color textSoft;

  /// Sayfadaki ana düğme ve seçili öğe.
  final Color accent;
  final Color onAccent;

  /// Seçili satır ve ipucu dolgusu.
  final Color tint;

  final Color danger;
  final Color dangerFill;
  final Color warningFill;
  final Color good;
  final Color goodFill;

  static const night = Color(0xFF12264A);
  static const ink = Color(0xFF0C1B38);
  static const coral = Color(0xFFFF7E5F);
  static const snow = Color(0xFFF3F7FF);

  factory NtColors.light() => const NtColors(
    field: night,
    onField: snow,
    onFieldSoft: Color(0xFFB4C6E6),
    fieldHeadline: snow,
    fieldAction: coral,
    onFieldAction: ink,
    cellSilent: Color(0xFF2F4F87),
    cellPending: Color(0xFF1D3664),
    mapLine: Color(0xFF45689F),
    page: Color(0xFFEAF0FA),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFCFDBEE),
    text: Color(0xFF0F2145),
    textSoft: Color(0xFF4B5F85),
    accent: coral,
    onAccent: ink,
    danger: Color(0xFFB3202C),
    dangerFill: Color(0xFFFFE1E1),
    tint: Color(0xFFDCE8FB),
    warningFill: Color(0xFFFFE6D9),
    good: Color(0xFF0A7350),
    goodFill: Color(0xFFD6F5E8),
  );

  factory NtColors.dark() => const NtColors(
    field: night,
    onField: snow,
    onFieldSoft: Color(0xFFB4C6E6),
    fieldHeadline: snow,
    fieldAction: coral,
    onFieldAction: ink,
    cellSilent: Color(0xFF2F4F87),
    cellPending: Color(0xFF1D3664),
    mapLine: Color(0xFF45689F),
    page: night,
    surface: Color(0xFF1D3664),
    line: Color(0xFF34568F),
    text: snow,
    textSoft: Color(0xFFB4C6E6),
    accent: coral,
    onAccent: ink,
    danger: Color(0xFFFFA9A6),
    dangerFill: Color(0xFF5B2C49),
    tint: Color(0xFF2F4F87),
    warningFill: Color(0xFF50404F),
    good: Color(0xFF7BE8C0),
    goodFill: Color(0xFF17505F),
  );

  static NtColors of(BuildContext context) =>
      Theme.of(context).extension<NtColors>() ??
      (Theme.of(context).brightness == Brightness.dark
          ? NtColors.dark()
          : NtColors.light());

  @override
  NtColors copyWith() => this;

  @override
  NtColors lerp(NtColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return NtColors(
      field: mix(field, other.field),
      onField: mix(onField, other.onField),
      onFieldSoft: mix(onFieldSoft, other.onFieldSoft),
      fieldHeadline: mix(fieldHeadline, other.fieldHeadline),
      fieldAction: mix(fieldAction, other.fieldAction),
      onFieldAction: mix(onFieldAction, other.onFieldAction),
      cellSilent: mix(cellSilent, other.cellSilent),
      cellPending: mix(cellPending, other.cellPending),
      mapLine: mix(mapLine, other.mapLine),
      page: mix(page, other.page),
      surface: mix(surface, other.surface),
      line: mix(line, other.line),
      text: mix(text, other.text),
      textSoft: mix(textSoft, other.textSoft),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      danger: mix(danger, other.danger),
      dangerFill: mix(dangerFill, other.dangerFill),
      tint: mix(tint, other.tint),
      warningFill: mix(warningFill, other.warningFill),
      good: mix(good, other.good),
      goodFill: mix(goodFill, other.goodFill),
    );
  }
}
