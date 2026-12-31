import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../providers/providers.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';

/// Cihaza iliştirilen montaj fotoğrafı.
class DevicePhotoBand extends ConsumerStatefulWidget {
  const DevicePhotoBand({super.key, required this.mac});

  final String mac;

  @override
  ConsumerState<DevicePhotoBand> createState() => _DevicePhotoBandState();
}

class _DevicePhotoBandState extends ConsumerState<DevicePhotoBand> {
  File? _photo;
  var _busy = false;

  /// Yol MAC'ten türediği için yeni fotoğraf aynı yola yazılır; değişen
  /// anahtar görüntünün yeniden çözülmesini zorlar.
  var _version = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    File? photo;
    try {
      photo = await ref.read(devicePhotoServiceProvider).photoFor(widget.mac);
    } catch (_) {
      // Okunamayan fotoğraf yok sayılır; "ekle" düğmesi görünmeye devam eder.
    }
    if (mounted && photo != null) setState(() => _photo = photo);
  }

  Future<void> _run(
    Future<void> Function() action,
    String Function(String error) message,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(message('$e'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() {
    final t = AppLocalizations.of(context);
    return _run(() async {
      // HEIC listede yok: Flutter onu masaüstünde ve iOS'ta çözemez, dosya
      // kaydolur ama hiç görüntülenemezdi.
      final picked = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: t.imageGroup,
            extensions: const ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'],
            mimeTypes: const [
              'image/jpeg',
              'image/png',
              'image/webp',
              'image/gif',
              'image/bmp',
            ],
          ),
        ],
      );
      if (picked == null) return;
      final saved = await ref
          .read(devicePhotoServiceProvider)
          .savePhoto(widget.mac, await picked.readAsBytes());
      await FileImage(saved).evict();
      if (!mounted) return;
      setState(() {
        _photo = saved;
        _version++;
      });
    }, t.photoAddFailed);
  }

  Future<void> _remove() {
    final previous = _photo;
    return _run(() async {
      await ref.read(devicePhotoServiceProvider).deletePhoto(widget.mac);
      if (previous != null) await FileImage(previous).evict();
      if (mounted) setState(() => _photo = null);
    }, AppLocalizations.of(context).photoRemoveFailed);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final photo = _photo;

    if (photo == null) {
      return NtBand(
        title: t.sectionPhoto,
        children: [
          Text(t.photoHint, style: NtText.body.copyWith(color: c.textSoft)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(NtIcons.cameraPlus),
            label: Text(t.photoAdd),
          ),
        ],
      );
    }

    Widget failed(BuildContext _, Object _, StackTrace? _) => Container(
      height: 120,
      alignment: Alignment.center,
      color: c.page,
      child: Text(
        t.photoOpenFailed,
        style: NtText.body.copyWith(color: c.textSoft),
      ),
    );

    return NtBand(
      title: t.sectionPhoto,
      children: [
        Semantics(
          button: true,
          image: true,
          label: t.sectionPhoto,
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => _FullPhoto(photo: photo)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.file(
                photo,
                key: ValueKey(_version),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                // 24 MP'lik fotoğraf tam açılırsa ~96 MB yer tutar.
                cacheWidth: 1000,
                errorBuilder: failed,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(NtIcons.swap),
              label: Text(t.change),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: c.danger),
              onPressed: _busy ? null : _remove,
              icon: const Icon(NtIcons.trash),
              label: Text(t.remove),
            ),
          ],
        ),
      ],
    );
  }
}

class _FullPhoto extends StatelessWidget {
  const _FullPhoto({required this.photo});

  final File photo;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        Center(child: InteractiveViewer(maxScale: 5, child: Image.file(photo))),
        SafeArea(
          child: IconButton(
            tooltip: AppLocalizations.of(context).back,
            color: Colors.white,
            icon: const Icon(NtIcons.back),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    ),
  );
}
