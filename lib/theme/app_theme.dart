import 'package:material_ui/material_ui.dart';

import '../ui/design/nt_colors.dart';
import '../ui/design/nt_text.dart';

abstract final class AppTheme {
  static ThemeData light([NtBrand brand = NtBrand.current]) =>
      _build(Brightness.light, NtColors.light(brand));

  static ThemeData dark([NtBrand brand = NtBrand.current]) =>
      _build(Brightness.dark, NtColors.dark(brand));

  static ThemeData _build(Brightness brightness, NtColors c) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: brightness,
        ).copyWith(
          primary: c.accent,
          onPrimary: c.onAccent,
          secondary: c.text,
          onSecondary: c.surface,
          surface: c.surface,
          onSurface: c.text,
          onSurfaceVariant: c.textSoft,
          outline: c.line,
          outlineVariant: c.line,
          error: c.danger,
        );

    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 12);
    const buttonSize = Size(48, 50);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [c],
      fontFamily: NtText.family,
      scaffoldBackgroundColor: c.page,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      textTheme: TextTheme(
        headlineLarge: NtText.headline,
        headlineMedium: NtText.title,
        titleLarge: NtText.section,
        titleMedium: NtText.strong,
        bodyLarge: NtText.body,
        bodyMedium: NtText.body,
        bodySmall: NtText.small,
        labelLarge: NtText.label,
      ).apply(bodyColor: c.text, displayColor: c.text),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.line,
          disabledForegroundColor: c.textSoft,
          textStyle: NtText.strong,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.text,
          side: BorderSide(color: c.textSoft, width: 1.5),
          textStyle: NtText.strong,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.text,
          textStyle: NtText.strong,
          minimumSize: const Size(48, 48),
          shape: shape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.text,
          minimumSize: const Size(48, 48),
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.page,
        hintStyle: NtText.body.copyWith(color: c.textSoft),
        labelStyle: NtText.body.copyWith(color: c.textSoft),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.text, width: 2),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onAccent : c.textSoft,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : c.page,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onAccent : c.textSoft,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.text,
        inactiveTrackColor: c.line,
        thumbColor: c.text,
        overlayColor: c.text.withValues(alpha: 0.12),
        valueIndicatorColor: c.text,
        valueIndicatorTextStyle: NtText.label.copyWith(color: c.surface),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brightness == Brightness.light
            ? NtColors.ink
            : const Color(0xFFF1F4F5),
        contentTextStyle: NtText.body.copyWith(
          color: brightness == Brightness.light
              ? const Color(0xFFFFFFFF)
              : NtColors.ink,
        ),
        shape: shape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        titleTextStyle: NtText.title.copyWith(fontSize: 26, color: c.text),
        contentTextStyle: NtText.body.copyWith(color: c.text),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        textStyle: NtText.body.copyWith(color: c.text),
        shape: shape,
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: NtText.small.copyWith(color: const Color(0xFFFFFFFF)),
        decoration: const BoxDecoration(
          color: NtColors.ink,
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.text),
    );
  }
}
