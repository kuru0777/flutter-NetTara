import 'package:material_ui/material_ui.dart';

/// NetTara'nın renkleri.
///
/// Zemin, etiket makinesi bandının sarısı ve üstündeki siyah baskıdır: merdiven
/// üstünde, güneşte bile okunur. Koyu temada sarı alan söner, rack dolabının
/// grisi gelir; sarı yalnızca başlıkta ve ana düğmede kalır. Cihaz türlerinin
/// renkleri `DeviceClass.argb` içindedir.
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
    required this.warningFill,
    required this.good,
    required this.goodFill,
  });

  /// Üst alan: açık temada etiket sarısı, koyu temada rack grisi.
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

  final Color danger;
  final Color dangerFill;
  final Color warningFill;
  final Color good;
  final Color goodFill;

  static const ink = Color(0xFF16191B);
  static const yellow = Color(0xFFFFC400);

  static const light = NtColors(
    field: yellow,
    onField: ink,
    onFieldSoft: Color(0xFF453A00),
    fieldHeadline: ink,
    fieldAction: ink,
    onFieldAction: Color(0xFFFFFFFF),
    cellSilent: Color(0xFFE3AE00),
    cellPending: Color(0xFFF1B900),
    page: Color(0xFFEFF1F2),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFD3D9DC),
    text: ink,
    textSoft: Color(0xFF4C575D),
    accent: yellow,
    onAccent: ink,
    danger: Color(0xFFB91C1C),
    dangerFill: Color(0xFFFCE4E2),
    warningFill: Color(0xFFFFF0BF),
    good: Color(0xFF0A7A43),
    goodFill: Color(0xFFDDF3E6),
  );

  static const dark = NtColors(
    field: Color(0xFF27313A),
    onField: Color(0xFFF3F6F7),
    onFieldSoft: Color(0xFFBCC7CD),
    fieldHeadline: yellow,
    fieldAction: yellow,
    onFieldAction: ink,
    cellSilent: Color(0xFF3B4853),
    cellPending: Color(0xFF2E3942),
    page: Color(0xFF151B20),
    surface: Color(0xFF1D252B),
    line: Color(0xFF36424B),
    text: Color(0xFFF1F4F5),
    textSoft: Color(0xFFAEBAC1),
    accent: yellow,
    onAccent: ink,
    danger: Color(0xFFFF9A93),
    dangerFill: Color(0xFF4A2424),
    warningFill: Color(0xFF453A12),
    good: Color(0xFF7ADBA3),
    goodFill: Color(0xFF1D3F2D),
  );

  static NtColors of(BuildContext context) =>
      Theme.of(context).extension<NtColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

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
      warningFill: mix(warningFill, other.warningFill),
      good: mix(good, other.good),
      goodFill: mix(goodFill, other.goodFill),
    );
  }
}
