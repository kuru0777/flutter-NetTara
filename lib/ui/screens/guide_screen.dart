import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_model.dart';
import '../../models/guide.dart';
import '../../providers/providers.dart';
import '../../services/guide_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/guide_step.dart';
import 'poe_calculator_screen.dart';

/// Saha kılavuzu: kamera ve switch için işaretlenen adımlar.
class GuideScreen extends ConsumerStatefulWidget {
  const GuideScreen({super.key, this.initialGuideId, this.showBack = false});

  /// Doğrudan bir kılavuzla açmak için (cihaz ayrıntısından atlanınca).
  final String? initialGuideId;
  final bool showBack;

  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends ConsumerState<GuideScreen> {
  final _search = TextEditingController();
  late String? _guideId = widget.initialGuideId;
  var _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final loaded = ref.watch(guidesProvider(t.localeName));
    final guides = loaded.value ?? const <Guide>[];
    final guide = guides.isEmpty
        ? null
        : guides.firstWhere(
            (g) => g.id == _guideId,
            orElse: () => guides.first,
          );

    return NtPage(
      header: NtHeader(
        title: t.guideTitle,
        showBack: widget.showBack,
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: c.onField),
            icon: const Icon(NtIcons.bolt),
            label: Text(t.poeTitle),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PoeCalculatorScreen(),
              ),
            ),
          ),
        ],
        child: guide == null
            ? null
            : ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: NtSegments<Guide>(
                  values: guides,
                  selected: guide,
                  labelOf: (g) => switch (g.id) {
                    'camera' => t.guideCamera,
                    'switch' => t.guideSwitch,
                    _ => g.title,
                  },
                  onSelected: (g) => setState(() => _guideId = g.id),
                  onField: true,
                ),
              ),
      ),
      children: [
        if (loaded.hasError)
          NtNotice(
            icon: NtIcons.warning,
            body: t.guideLoadFailed('${loaded.error}'),
            tone: NtTone.danger,
            margin: const EdgeInsets.all(16),
          )
        else if (guide != null)
          ..._body(context, guide),
      ],
    );
  }

  List<Widget> _body(BuildContext context, Guide guide) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final sections = guide.filteredSections(_query);
    final searching = _query.trim().isNotEmpty;

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: TextField(
          controller: _search,
          onChanged: (value) => setState(() => _query = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            fillColor: c.surface,
            hintText: t.guideSearchHint,
            prefixIcon: Icon(NtIcons.search, color: c.textSoft),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: t.clearFilters,
                    icon: const Icon(NtIcons.close, size: 20),
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
        ),
      ),
      if (!searching) ...[
        _Progress(guide: guide),
        if (guide.keyFact case final fact?)
          NtNotice(
            icon: NtIcons.bulb,
            title: t.guideKeyFact,
            body: fact,
            tone: NtTone.warning,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          ),
      ],
      if (sections.isEmpty)
        NtEmpty(icon: NtIcons.search, title: t.guideNoResult(_query.trim())),
      for (final section in sections)
        NtBand(
          title: section.title,
          children: [
            if (section.summary case final summary?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  summary,
                  style: NtText.small.copyWith(color: c.textSoft),
                ),
              ),
            for (final step in section.steps)
              GuideStepTile(
                key: ValueKey(step.id),
                step: step,
                // Arama sonucunda eşleşen yer kapalı kalırsa bulunmuş sayılmaz.
                forceOpen: searching,
              ),
          ],
        ),
    ];
  }
}

class _Progress extends ConsumerWidget {
  const _Progress({required this.guide});

  final Guide guide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final ids = [
      for (final section in guide.sections)
        for (final step in section.steps) step.id,
    ];
    final completed = ref.watch(completedStepsProvider);
    final done = ids.where(completed.contains).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  done == ids.length
                      ? t.guideAllDone
                      : t.guideProgress(done, ids.length),
                  style: NtText.strong.copyWith(color: c.text),
                ),
                const SizedBox(height: 8),
                // Her adım bir kare: adres panelinin dili.
                Row(
                  spacing: 4,
                  children: [
                    for (final id in ids)
                      Expanded(
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: completed.contains(id) ? c.good : c.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: done == 0
                ? null
                : () => ref.read(completedStepsProvider.notifier).reset(ids),
            child: Text(t.guideReset),
          ),
        ],
      ),
    );
  }
}

/// Cihaz sınıfına uygun kılavuzu açar; yoksa bunu söyler.
Future<void> openGuideForDevice(
  BuildContext context,
  WidgetRef ref,
  Device device,
) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final guide = GuideService.forDeviceClass(
    await ref.read(guidesProvider(t.localeName).future),
    device.classification.deviceClass,
  );
  if (guide == null) {
    messenger.showSnackBar(SnackBar(content: Text(t.noGuide)));
    return;
  }
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) =>
          Scaffold(body: GuideScreen(initialGuideId: guide.id, showBack: true)),
    ),
  );
}
