import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import 'nt_colors.dart';
import 'nt_icons.dart';
import 'nt_text.dart';

/// Masaüstünde satır uzunluğunu okunur tutan genişlik.
const double kReadingWidth = 760;

/// Başlıklı kart; sayfanın yapı taşı.
class NtBand extends StatelessWidget {
  const NtBand({
    super.key,
    this.title,
    this.trailing,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
  });

  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title!,
                      style: NtText.section.copyWith(color: c.text),
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
          ],
          ...children,
        ],
      ),
    );
  }
}

/// Dokunulan ya da açılan tek kart.
class NtCard extends StatelessWidget {
  const NtCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 12, 14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    child: Material(
      color: NtColors.of(context).surface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// Alt ekranların başlığı: haritanın zemini, geri düğmesi ve büyük ad.
class NtHeader extends StatelessWidget {
  const NtHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.child,
    this.showBack = false,
  });

  final String title;
  final List<Widget> actions;

  /// Başlığın altında, aynı zeminde duran içerik.
  final Widget? child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: fieldOverlayStyle,
      child: Container(
        width: double.infinity,
        color: c.field,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(showBack ? 8 : 20, 10, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (showBack)
                      IconButton(
                        tooltip: AppLocalizations.of(context).back,
                        icon: const Icon(NtIcons.back),
                        color: c.onField,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: showBack ? 4 : 0),
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: NtText.title.copyWith(
                              fontSize: showBack ? 21 : 28,
                              color: c.fieldHeadline,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final action in actions)
                      IconButtonTheme(
                        data: IconButtonThemeData(
                          style: IconButton.styleFrom(
                            foregroundColor: c.onField,
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                        child: action,
                      ),
                  ],
                ),
                if (child != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(showBack ? 12 : 0, 8, 12, 0),
                    child: child,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Başlık ve altında kaydırılan içerik; geniş ekranda satırlar uzamaz.
class NtPage extends StatelessWidget {
  const NtPage({super.key, required this.header, required this.children});

  final Widget header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return ColoredBox(
      color: c.page,
      child: Column(
        children: [
          header,
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => ListView(
                padding: EdgeInsets.only(
                  right: (constraints.maxWidth - kReadingWidth).clamp(
                    0.0,
                    double.infinity,
                  ),
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sil / vazgeç sorusu.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  String? body,
}) async {
  final t = AppLocalizations.of(context);
  final c = NtColors.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(t.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: c.danger,
            foregroundColor: isDark ? NtColors.ink : Colors.white,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(t.delete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Haritanın zemini iki temada da koyudur; durum çubuğu açık yazılır.
const fieldOverlayStyle = SystemUiOverlayStyle.light;

/// Yan yana seçenekler. Haritanın üstünde de sayfada da kullanılır.
class NtSegments<T> extends StatelessWidget {
  const NtSegments({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.onField = false,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T>? onSelected;
  final bool onField;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final fill = onField ? c.onField : c.text;
    final onFill = onField ? c.field : c.surface;
    final idle = onField ? c.onField : c.text;

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: onField ? c.cellPending : c.page,
        shape: const StadiumBorder(),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final value in values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  child: Material(
                    color: value == selected ? fill : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: onSelected == null
                          ? null
                          : () => onSelected!(value),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          child: Text(
                            labelOf(value),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NtText.label.copyWith(
                              color: value == selected ? onFill : idle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Seçilince dolan, yatay kaydırılan filtre düğmesi.
class NtChip extends StatelessWidget {
  const NtChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.fill,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Türün rengi; yazının önünde nokta olarak durur.
  final Color? fill;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final background = selected ? c.text : c.surface;
    final foreground = selected ? c.surface : c.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? background : c.line, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19, color: foreground),
                    const SizedBox(width: 7),
                  ] else if (fill != null) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fill,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(label, style: NtText.label.copyWith(color: foreground)),
                  if (count != null) ...[
                    const SizedBox(width: 7),
                    Text(
                      '$count',
                      style: NtText.label.copyWith(
                        color: selected ? foreground : c.textSoft,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum NtTone { plain, tip, warning, danger, good }

/// Tek bir şeyi anlatan bildirim şeridi.
class NtNotice extends StatelessWidget {
  const NtNotice({
    super.key,
    required this.icon,
    this.title,
    this.body,
    this.tone = NtTone.plain,
    this.onClose,
    this.margin = EdgeInsets.zero,
  });

  final IconData icon;
  final String? title;
  final String? body;
  final NtTone tone;
  final VoidCallback? onClose;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final (fill, accent) = switch (tone) {
      NtTone.plain => (c.tint, c.text),
      NtTone.tip => (c.tint, c.text),
      NtTone.warning => (c.warningFill, c.text),
      NtTone.danger => (c.dangerFill, c.danger),
      NtTone.good => (c.goodFill, c.good),
    };
    return Container(
      width: double.infinity,
      margin: margin,
      padding: EdgeInsets.fromLTRB(14, 12, onClose == null ? 14 : 2, 12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(title!, style: NtText.strong.copyWith(color: c.text)),
                if (title != null && body != null) const SizedBox(height: 3),
                if (body != null)
                  Text(body!, style: NtText.small.copyWith(color: c.text)),
              ],
            ),
          ),
          if (onClose != null)
            IconButton(
              tooltip: AppLocalizations.of(context).close,
              icon: const Icon(NtIcons.close, size: 20),
              onPressed: onClose,
            ),
        ],
      ),
    );
  }
}

/// Boş ekran: ne olmadığını ve ne yapılacağını söyler.
class NtEmpty extends StatelessWidget {
  const NtEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 44, color: c.text),
            const SizedBox(height: 14),
            Text(title, style: NtText.section.copyWith(color: c.text)),
            if (body != null) ...[
              const SizedBox(height: 6),
              Text(body!, style: NtText.body.copyWith(color: c.textSoft)),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

/// Ad ve değer satırı; dokununca kopyalanabilir.
class NtField extends StatelessWidget {
  const NtField({
    super.key,
    required this.name,
    required this.value,
    this.copyable = false,
  });

  final String name;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(name, style: NtText.small.copyWith(color: c.textSoft)),
          ),
          Expanded(
            child: Text(value, style: NtText.strong.copyWith(color: c.text)),
          ),
          if (copyable)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(NtIcons.copy, size: 20, color: c.textSoft),
            ),
        ],
      ),
    );
    if (!copyable) return row;
    return Semantics(
      button: true,
      label: '${AppLocalizations.of(context).copy}: $name',
      child: InkWell(
        onTap: () => copyToClipboard(context, name: name, value: value),
        child: row,
      ),
    );
  }
}

Future<void> copyToClipboard(
  BuildContext context, {
  required String name,
  required String value,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final t = AppLocalizations.of(context);
  await Clipboard.setData(ClipboardData(text: value));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(t.copied(name)),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Açma kapama satırı.
class NtSwitchRow extends StatelessWidget {
  const NtSwitchRow({
    super.key,
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.badge,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Opacity(
          opacity: onChanged == null ? 0.55 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: NtText.strong.copyWith(color: c.text)),
                      const SizedBox(height: 2),
                      Text(
                        badge == null ? hint : '$hint $badge.',
                        style: NtText.small.copyWith(color: c.textSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
