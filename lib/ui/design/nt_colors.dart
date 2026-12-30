import 'package:material_ui/material_ui.dart';

/// Uygulamanın marka rengi ve ondan türeyen tonlar.
///
/// Rengin tek yeri burasıdır: [current] değişince ekranlar, logo ve PDF
/// raporu birlikte değişir. Uygulama simgesi ayrı üretilir
/// (`brand/make_icons.py`, aynı adlı seçenekle).
@immutable
class NtBrand {
  const NtBrand({
    required this.color,
    required this.soft,
    required this.cellSilent,
    required this.cellPending,
    required this.tint,
    required this.tintDark,
  });

  final Color color;

  /// Marka zemininde ikinci derecedeki yazı.
  final Color soft;
  final Color cellSilent;
  final Color cellPending;

  /// Seçili satır ve ipucu dolgusu (açık / koyu tema).
  final Color tint;
  final Color tintDark;

  /// Etiket makinesi bandı.
  static const yellow = NtBrand(
    color: Color(0xFFFFC400),
    soft: Color(0xFF453A00),
    cellSilent: Color(0xFFE3AE00),
    cellPending: Color(0xFFF1B900),
    tint: Color(0xFFFFF0BF),
    tintDark: Color(0xFF453A12),
  );

  /// Ağ kablosunun açık mavisi.
  static const sky = NtBrand(
    color: Color(0xFF7CCBFF),
    soft: Color(0xFF0B3B59),
    cellSilent: Color(0xFF5BB3EE),
    cellPending: Color(0xFF6CC0F8),
    tint: Color(0xFFD9EFFF),
    tintDark: Color(0xFF17394F),
  );

  static const current = yellow;
}

/// NetTara'nın renkleri.
///
/// Zemin etiket bandı gibi parlak, üstündeki yazı siyah baskıdır: merdiven
/// üstünde, güneşte bile okunur. Koyu temada zemin söner, rack dolabının
/// grisi gelir; marka rengi yalnızca başlıkta ve ana düğmede kalır. Cihaz
/// türlerinin renkleri `DeviceClass.argb` içindedir.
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

  /// Üst alan: açık temada marka rengi, koyu temada rack grisi.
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

  final Color page;
  final Color surface;
  final Color line;
  final Color text;
  final Color textSoft;

  /// Sayfadaki ana düğme ve seçili öğe.
  final Color accent;
  final Color onAccent;

  /// Marka renginin soluk hali: seçili satır, ipucu.
  final Color tint;

  final Color danger;
  final Color dangerFill;
  final Color warningFill;
  final Color good;
  final Color goodFill;

  static const ink = Color(0xFF16191B);
  factory NtColors.light([NtBrand brand = NtBrand.current]) => NtColors(
    field: brand.color,
    onField: ink,
    onFieldSoft: brand.soft,
    fieldHeadline: ink,
    fieldAction: ink,
    onFieldAction: const Color(0xFFFFFFFF),
    cellSilent: brand.cellSilent,
    cellPending: brand.cellPending,
    page: const Color(0xFFEFF1F2),
    surface: const Color(0xFFFFFFFF),
    line: const Color(0xFFD3D9DC),
    text: ink,
    textSoft: const Color(0xFF4C575D),
    accent: brand.color,
    onAccent: ink,
    danger: const Color(0xFFB91C1C),
    dangerFill: const Color(0xFFFCE4E2),
    tint: brand.tint,
    warningFill: const Color(0xFFFFE8CC),
    good: const Color(0xFF0A7A43),
    goodFill: const Color(0xFFDDF3E6),
  );

  factory NtColors.dark([NtBrand brand = NtBrand.current]) => NtColors(
    field: const Color(0xFF27313A),
    onField: const Color(0xFFF3F6F7),
    onFieldSoft: const Color(0xFFBCC7CD),
    fieldHeadline: brand.color,
    fieldAction: brand.color,
    onFieldAction: ink,
    cellSilent: const Color(0xFF3B4853),
    cellPending: const Color(0xFF2E3942),
    page: const Color(0xFF151B20),
    surface: const Color(0xFF1D252B),
    line: const Color(0xFF36424B),
    text: const Color(0xFFF1F4F5),
    textSoft: const Color(0xFFAEBAC1),
    accent: brand.color,
    onAccent: ink,
    danger: const Color(0xFFFF9A93),
    dangerFill: const Color(0xFF4A2424),
    tint: brand.tintDark,
    warningFill: const Color(0xFF4B3315),
    good: const Color(0xFF7ADBA3),
    goodFill: const Color(0xFF1D3F2D),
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
