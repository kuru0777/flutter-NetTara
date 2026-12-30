import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../providers/providers.dart';
import '../../providers/watch_provider.dart';
import '../../services/settings_service.dart';
import '../../utils/ip_utils.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_logo.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/device_detail.dart' show openInBrowser;
import '../widgets/network_picker.dart';

/// Uygulamanın sürümü; `pubspec.yaml` ile birlikte değiştirilir
/// (`test/app_version_test.dart` ikisini karşılaştırır).
const kAppVersion = '2.0.0';

const _supportEmail = 'mehmetkuru0777@gmail.com';
const _websiteUrl = 'https://mehmetkuru.org.tr';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsServiceProvider).value;
    return NtPage(
      header: NtHeader(title: AppLocalizations.of(context).navSettings),
      children: [
        const SizedBox(height: 10),
        if (settings != null) ...[
          _NetworkSection(settings: settings),
          const _WatchSection(),
          _IdentifySection(settings: settings),
          _SpeedSection(settings: settings),
        ],
        const _LookSection(),
        const _DataSection(),
        const _AboutSection(),
      ],
    );
  }
}

/// Ayar gruplarındaki küçük başlık ve açıklaması.
class _SettingTitle extends StatelessWidget {
  const _SettingTitle({required this.title, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: NtText.strong.copyWith(color: c.text)),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Text(hint!, style: NtText.small.copyWith(color: c.textSoft)),
        ],
      ],
    );
  }
}

class _NetworkSection extends ConsumerStatefulWidget {
  const _NetworkSection({required this.settings});

  final SettingsService settings;

  @override
  ConsumerState<_NetworkSection> createState() => _NetworkSectionState();
}

class _NetworkSectionState extends ConsumerState<_NetworkSection> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(List<String> ranges) async {
    await widget.settings.setCustomRanges(ranges);
    ref.invalidate(scanConfigProvider);
    if (mounted) setState(() {});
  }

  void _add() {
    final t = AppLocalizations.of(context);
    final input = _controller.text.trim();
    if (input.isEmpty) return;
    final ranges = widget.settings.getCustomRanges();
    final error = !input.contains('/')
        ? t.rangeNeedsCidr
        : IpUtils.tryParseCidr(input) == null
        ? t.rangeInvalid
        : ranges.contains(input)
        ? t.rangeExists
        : null;
    setState(() => _error = error);
    if (error != null) return;
    _controller.clear();
    _save([...ranges, input]);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    // Aralıklar kılavuzdan da eklenebilir; liste onunla birlikte yenilensin.
    ref.watch(scanConfigProvider);
    final ranges = widget.settings.getCustomRanges();
    final interfaces = ref.watch(networkInterfacesProvider);
    final active = ref.watch(activeInterfaceProvider);

    return NtBand(
      title: t.settingsNetwork,
      children: [
        _SettingTitle(
          title: t.settingsInterface,
          hint: t.settingsInterfaceHint,
        ),
        const SizedBox(height: 6),
        ...interfaces.when(
          loading: () => const [LinearProgressIndicator()],
          error: (e, _) => [Text(t.settingsInterfaceFailed('$e'))],
          data: (list) => list.isEmpty
              ? [
                  NtNotice(
                    icon: NtIcons.plugOff,
                    body: t.settingsInterfaceNone,
                    tone: NtTone.warning,
                  ),
                ]
              : [
                  for (final iface in list)
                    NetworkOption(
                      iface: iface,
                      selected: iface == active,
                      onTap: () => selectInterface(ref, iface),
                    ),
                ],
        ),
        const SizedBox(height: 18),
        _SettingTitle(title: t.settingsRanges, hint: t.settingsRangesHint),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  hintText: '192.168.50.0/24',
                  errorText: _error,
                  errorMaxLines: 3,
                ),
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(onPressed: _add, child: Text(t.add)),
          ],
        ),
        for (final range in ranges)
          Row(
            children: [
              Expanded(
                child: Text(
                  range,
                  style: NtText.number.copyWith(fontSize: 21, color: c.text),
                ),
              ),
              IconButton(
                tooltip: '${t.remove}: $range',
                icon: const Icon(NtIcons.trash),
                onPressed: () =>
                    _save(ranges.where((r) => r != range).toList()),
              ),
            ],
          ),
      ],
    );
  }
}

class _WatchSection extends ConsumerWidget {
  const _WatchSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final watch = ref.watch(watchProvider);
    return NtBand(
      title: t.settingsWatch,
      children: [
        Text(
          t.settingsWatchHint,
          style: NtText.small.copyWith(color: c.textSoft),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final minutes in WatchController.choices)
              NtChip(
                label: minutes == 0 ? t.watchOff : t.watchMinutes(minutes),
                selected: watch.minutes == minutes,
                onTap: () =>
                    ref.read(watchProvider.notifier).setMinutes(minutes),
              ),
          ],
        ),
        if (watch.nextRun case final next?) ...[
          const SizedBox(height: 12),
          Text(
            t.watchNext(DateFormat('HH:mm').format(next)),
            style: NtText.body.copyWith(color: c.text),
          ),
        ],
      ],
    );
  }
}

class _IdentifySection extends ConsumerStatefulWidget {
  const _IdentifySection({required this.settings});

  final SettingsService settings;

  @override
  ConsumerState<_IdentifySection> createState() => _IdentifySectionState();
}

class _IdentifySectionState extends ConsumerState<_IdentifySection> {
  Future<void> _set(Future<void> Function(bool) save, bool value) async {
    await save(value);
    ref.invalidate(scanConfigProvider);
    if (mounted) setState(() {});
  }

  /// SNMP açılmadan önce ne yapacağı anlatılır; kapatmak sorulmaz.
  Future<void> _setSnmp(bool value) async {
    if (value) {
      final t = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t.snmpDialogTitle),
          content: Text(t.snmpDialogBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.snmpDialogConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await _set(widget.settings.setQuerySnmp, value);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final s = widget.settings;
    final isDesktop = ref.watch(platformCapabilitiesProvider).isDesktop;
    // Tanıma kapalıyken alt seçeneklerin etkisi yoktur.
    final on = s.getIdentifyDevices();

    return NtBand(
      title: t.settingsIdentify,
      children: [
        NtSwitchRow(
          title: t.settingsIdentifyToggle,
          hint: t.settingsIdentifyHint,
          value: on,
          onChanged: (v) => _set(s.setIdentifyDevices, v),
        ),
        NtSwitchRow(
          title: t.settingsOnvif,
          hint: t.settingsOnvifHint,
          value: s.getDiscoverOnvif(),
          onChanged: on ? (v) => _set(s.setDiscoverOnvif, v) : null,
        ),
        NtSwitchRow(
          title: t.settingsMdns,
          hint: t.settingsMdnsHint,
          value: s.getDiscoverMdns(),
          onChanged: on ? (v) => _set(s.setDiscoverMdns, v) : null,
        ),
        NtSwitchRow(
          title: t.settingsLldp,
          hint: t.settingsLldpHint,
          badge: isDesktop ? null : t.settingsDesktopOnly,
          value: s.getDiscoverLldp() && isDesktop,
          onChanged: on && isDesktop ? (v) => _set(s.setDiscoverLldp, v) : null,
        ),
        NtSwitchRow(
          title: t.settingsSnmp,
          hint: t.settingsSnmpHint,
          value: s.getQuerySnmp(),
          onChanged: on ? _setSnmp : null,
        ),
      ],
    );
  }
}

class _SpeedSection extends ConsumerStatefulWidget {
  const _SpeedSection({required this.settings});

  final SettingsService settings;

  @override
  ConsumerState<_SpeedSection> createState() => _SpeedSectionState();
}

class _SpeedSectionState extends ConsumerState<_SpeedSection> {
  late var _probe = widget.settings.getProbeTimeout();
  late var _port = widget.settings.getPortTimeout();
  late var _concurrency = widget.settings.getConcurrency();

  Future<void> _apply(Future<void> save) async {
    await save;
    ref.invalidate(scanConfigProvider);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final s = widget.settings;
    return NtBand(
      title: t.settingsSpeed,
      children: [
        NtSwitchRow(
          title: t.settingsHostnames,
          hint: t.settingsHostnamesHint,
          value: s.getResolveHostnames(),
          onChanged: (v) => _apply(s.setResolveHostnames(v)),
        ),
        NtSwitchRow(
          title: t.settingsCommon,
          hint: t.settingsCommonHint,
          value: s.getScanCommonSubnets(),
          onChanged: (v) => _apply(s.setScanCommonSubnets(v)),
        ),
        const SizedBox(height: 12),
        _SliderRow(
          title: t.settingsProbe,
          hint: t.settingsProbeHint,
          unit: 'ms',
          value: _probe,
          min: SettingsService.minProbeTimeout,
          max: SettingsService.maxProbeTimeout,
          step: 100,
          onChanged: (v) => setState(() => _probe = v),
          onDone: (v) => _apply(s.setProbeTimeout(v)),
        ),
        _SliderRow(
          title: t.settingsPort,
          hint: t.settingsPortHint,
          unit: 'ms',
          value: _port,
          min: SettingsService.minPortTimeout,
          max: SettingsService.maxPortTimeout,
          step: 100,
          onChanged: (v) => setState(() => _port = v),
          onDone: (v) => _apply(s.setPortTimeout(v)),
        ),
        _SliderRow(
          title: t.settingsConcurrency,
          hint: t.settingsConcurrencyHint,
          value: _concurrency,
          min: SettingsService.minConcurrency,
          max: SettingsService.maxConcurrency,
          step: 16,
          onChanged: (v) => setState(() => _concurrency = v),
          onDone: (v) => _apply(s.setConcurrency(v)),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.title,
    required this.hint,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    required this.onDone,
    this.unit,
  });

  final String title;
  final String hint;
  final String? unit;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onDone;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final text = unit == null ? '$value' : '$value $unit';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SettingTitle(title: title, hint: hint),
              ),
              const SizedBox(width: 12),
              Text(
                text,
                style: NtText.number.copyWith(fontSize: 22, color: c.text),
              ),
            ],
          ),
          Slider(
            value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: (max - min) ~/ step,
            label: text,
            semanticFormatterCallback: (_) => '$title: $text',
            onChanged: (v) => onChanged(v.round()),
            onChangeEnd: (v) => onDone(v.round()),
          ),
        ],
      ),
    );
  }
}

class _LookSection extends ConsumerWidget {
  const _LookSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme =
        ref.watch(themeModeControllerProvider).value ?? ThemeMode.system;
    final language = ref.watch(localeProvider).value?.languageCode;

    return NtBand(
      title: t.settingsLook,
      children: [
        _SettingTitle(title: t.settingsTheme),
        const SizedBox(height: 8),
        NtSegments<ThemeMode>(
          values: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
          selected: theme,
          labelOf: (mode) => switch (mode) {
            ThemeMode.system => t.themeSystem,
            ThemeMode.light => t.themeLight,
            ThemeMode.dark => t.themeDark,
          },
          onSelected: ref
              .read(themeModeControllerProvider.notifier)
              .setThemeMode,
        ),
        const SizedBox(height: 18),
        _SettingTitle(title: t.settingsLanguage),
        const SizedBox(height: 8),
        NtSegments<String?>(
          values: const [null, 'tr', 'en'],
          selected: language,
          // Dil adları kendi dilinde yazılır; yanlış dilde kalan geri dönebilsin.
          labelOf: (code) => switch (code) {
            'tr' => 'Türkçe',
            'en' => 'English',
            _ => t.languageSystem,
          },
          onSelected: (code) => ref
              .read(localeProvider.notifier)
              .set(code == null ? null : Locale(code)),
        ),
      ],
    );
  }
}

class _DataSection extends ConsumerWidget {
  const _DataSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final stats = ref.watch(historyStatsProvider);

    return NtBand(
      title: t.settingsData,
      children: [
        stats.when(
          skipLoadingOnReload: true,
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text(t.dataReadFailed('$e')),
          data: (data) => Text(
            [
              t.dataSummary(data.scanCount, data.trackedDeviceCount),
              if (data.oldestScan case final oldest?)
                t.dataOldest(DateFormat('dd.MM.yyyy').format(oldest)),
            ].join('. '),
            style: NtText.body.copyWith(color: c.text),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              icon: const Icon(NtIcons.clock),
              label: Text(t.dataDeleteOld),
              onPressed: () => _deleteOld(context, ref),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: c.danger),
              icon: const Icon(NtIcons.trash),
              label: Text(t.dataDeleteAll),
              onPressed: () => _deleteAll(context, ref),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _deleteOld(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    const age = Duration(days: 90);
    if (!await confirmDelete(context, title: t.dataDeleteOld)) return;

    final service = ref.read(historyServiceProvider);
    final deleted = await service.deleteScansBefore(
      DateTime.now().subtract(age),
    );
    await service.pruneIpHistory(retention: age);
    ref
      ..invalidate(scanHistoryProvider)
      ..invalidate(ipHistoryProvider);
    messenger.showSnackBar(SnackBar(content: Text(t.dataDeletedOld(deleted))));
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      title: t.dataDeleteAllTitle,
      body: t.dataDeleteAllBody,
    );
    if (!confirmed) return;

    await ref.read(historyServiceProvider).clearAllHistory();
    ref
      ..invalidate(scanHistoryProvider)
      ..invalidate(ipHistoryProvider);
    messenger.showSnackBar(SnackBar(content: Text(t.dataDeletedAll)));
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return NtBand(
      title: t.settingsAbout,
      children: [
        Row(
          children: [
            const NtLogo(size: 44, onSurface: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NetTara',
                    style: NtText.section.copyWith(color: c.text),
                  ),
                  Text(
                    t.aboutVersion(kAppVersion),
                    style: NtText.small.copyWith(color: c.textSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _LinkRow(
          icon: NtIcons.mail,
          title: t.aboutEmail,
          value: _supportEmail,
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(const ClipboardData(text: _supportEmail));
            messenger.showSnackBar(SnackBar(content: Text(t.emailCopied)));
          },
        ),
        _LinkRow(
          icon: NtIcons.world,
          title: t.aboutWebsite,
          value: 'mehmetkuru.org.tr',
          onTap: () => openInBrowser(context, Uri.parse(_websiteUrl)),
        ),
        _LinkRow(
          icon: NtIcons.license,
          title: t.aboutLicenses,
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'NetTara',
            applicationVersion: kAppVersion,
          ),
        ),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: c.text),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NtText.strong.copyWith(color: c.text)),
                  if (value != null)
                    Text(
                      value!,
                      style: NtText.small.copyWith(color: c.textSoft),
                    ),
                ],
              ),
            ),
            Icon(NtIcons.chevronRight, color: c.textSoft),
          ],
        ),
      ),
    );
  }
}
