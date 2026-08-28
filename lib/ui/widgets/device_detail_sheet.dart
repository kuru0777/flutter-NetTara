import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/device_model.dart';
import '../../models/device_class.dart';
import '../../models/l2_neighbor.dart';
import '../../providers/providers.dart';
import '../screens/guide_screen.dart';
import '../../utils/port_service_mapper.dart';
import '../common/app_colors.dart';
import 'device_card.dart';

/// Cihaz detaylarını gösteren ve kullanıcı etiketi girmeye izin veren panel.
///
/// Kamera montajcıları için etiketleme kritik: "192.168.1.64" yerine
/// "Kamera 3 - Otopark Girişi" görebilmek gerekiyor.
class DeviceDetailView extends ConsumerStatefulWidget {
  const DeviceDetailView({
    super.key,
    required this.device,
    this.onLabelChanged,
    this.scrollController,
    this.onClose,
  });

  final Device device;
  final void Function(String? label, String? note)? onLabelChanged;

  /// Alttan açılan sayfanın sürüklenebilir kaydırıcısı; masaüstü panelinde
  /// null (panel kendi kaydırmasını kullanır).
  final ScrollController? scrollController;

  /// Kaydetme sonrası ve kılavuza geçişte çağrılır — telefonda sheet'i
  /// kapatır. Masaüstü panelinde null olur; panel açık kalır.
  final VoidCallback? onClose;

  @override
  ConsumerState<DeviceDetailView> createState() => _DeviceDetailViewState();
}

class _DeviceDetailViewState extends ConsumerState<DeviceDetailView> {
  late final TextEditingController _labelController;
  late final TextEditingController _noteController;
  var _dirty = false;

  /// Cihaza iliştirilmiş montaj fotoğrafı (varsa).
  File? _photo;
  var _photoLoading = true;
  var _photoBusy = false;

  /// Küçük resim widget'ının anahtarı. Fotoğraf değiştiğinde artar; yol
  /// deterministik (aynı) olduğu için `FileImage` eşitliği yeniden
  /// çözümlemeyi tetiklemez — değişen anahtar bunu zorlar.
  var _photoVersion = 0;

  static final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.device.label ?? '');
    _noteController = TextEditingController(text: widget.device.note ?? '');
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    if (widget.device.mac.isEmpty) {
      setState(() => _photoLoading = false);
      return;
    }
    // photoFor disk erişimidir; hata verirse yakalayıp yüklemeyi bitir —
    // aksi halde bölüm sonsuza dek spinner'da kalırdı.
    File? photo;
    try {
      photo = await ref
          .read(devicePhotoServiceProvider)
          .photoFor(widget.device.mac);
    } catch (_) {
      photo = null;
    }
    if (!mounted) return;
    setState(() {
      _photo = photo;
      _photoLoading = false;
    });
  }

  Future<void> _pickPhoto() async {
    // HEIC dahil edilmez: Flutter'ın görüntü codec'i HEIF/HEIC'i masaüstü ve
    // iOS'ta çözemez; seçilse dosya kaydolur ama asla görüntülenemez.
    const group = XTypeGroup(
      label: 'Görsel',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'],
    );
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _photoBusy = true);
    try {
      final picked = await openFile(acceptedTypeGroups: [group]);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final saved = await ref
          .read(devicePhotoServiceProvider)
          .savePhoto(widget.device.mac, bytes);
      // Deterministik yol aynı olduğu için önbellekteki eski görüntüyü at.
      await FileImage(saved).evict();
      if (!mounted) return;
      setState(() {
        _photo = saved;
        _photoVersion++;
      });
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Fotoğraf eklenemedi: $e')),
      );
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    final previous = _photo;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _photoBusy = true);
    try {
      await ref.read(devicePhotoServiceProvider).deletePhoto(widget.device.mac);
      if (previous != null) await FileImage(previous).evict();
      if (!mounted) return;
      setState(() => _photo = null);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Fotoğraf kaldırılamadı: $e')),
      );
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  void _viewPhotoFullScreen(File photo) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (context) => Scaffold(
              backgroundColor: Colors.black,
              appBar: AppBar(
                backgroundColor: Colors.black,
                iconTheme: const IconThemeData(color: Colors.white),
              ),
              body: Center(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 5,
                  child: Image.file(
                    photo,
                    errorBuilder:
                        (_, _, _) => const Text(
                          'Görüntü açılamadı',
                          style: TextStyle(color: Colors.white),
                        ),
                  ),
                ),
              ),
            ),
      ),
    );
  }

  @override
  void dispose() {
    _labelController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final device = widget.device;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final risk = PortServiceMapper.assessDevice(device.openPorts);
    final findings = PortServiceMapper.findingsFor(device.openPorts);
    // Bu cihazın IP'si bir LLDP/CDP komşusunun yönetim IP'siyle eşleşiyorsa,
    // cihaz doğrudan bağlı olduğumuz switch/router'dır.
    final l2Neighbor = ref.watch(l2NeighborsByIpProvider)[device.ip];

    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                device.displayName,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            RiskBadge(risk: risk, compact: false),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          device.ip,
          style: TextStyle(
            fontSize: 15,
            fontFamily: 'monospace',
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
        ),
        const SizedBox(height: 20),

        _Section(
          title: 'Cihaz Bilgileri',
          icon: Icons.info_outline_rounded,
          children: [
            _DetailRow(label: 'IP Adresi', value: device.ip, copyable: true),
            _DetailRow(
              label: 'MAC Adresi',
              value: device.mac.isEmpty ? '—' : device.mac,
              copyable: device.mac.isNotEmpty,
            ),
            _DetailRow(label: 'Üretici', value: device.vendor),
            if (device.hostname != null)
              _DetailRow(label: 'Ağ Adı', value: device.hostname!),
            _DetailRow(
              label: 'Durum',
              value:
                  device.isOnline
                      ? 'Çevrimiçi'
                      : 'ARP kaydı var, TCP yanıtı yok',
            ),
            if (device.responseTimeMs != null)
              _DetailRow(
                label: 'Yanıt Süresi',
                value: '${device.responseTimeMs} ms',
              ),
            _DetailRow(label: 'ARP Tipi', value: _arpLabel(device.arpType)),
            if (device.firstSeen != null)
              _DetailRow(
                label: 'İlk Görülme',
                value: _dateFormat.format(device.firstSeen!),
              ),
            if (device.lastSeen != null)
              _DetailRow(
                label: 'Son Görülme',
                value: _dateFormat.format(device.lastSeen!),
              ),
          ],
        ),

        if (!device.classification.isUnknown) ...[
          const SizedBox(height: 20),
          _Section(
            title: 'Cihaz Türü',
            icon: Icons.category_rounded,
            children: [
              _DetailRow(
                label: 'Tür',
                value: device.classification.deviceClass.label,
              ),
              _DetailRow(
                label: 'Güven',
                value:
                    '${device.classification.confidence.label} '
                    '(${device.classification.score}/100)',
              ),
              if (device.classification.model != null)
                _DetailRow(
                  label: 'Model',
                  value: device.classification.model!,
                  copyable: true,
                ),
              const SizedBox(height: 8),
              // Sınıflandırmanın neye dayandığı gösterilmezse kullanıcı
              // sonuca güvenip güvenmeyeceğini bilemez.
              Text(
                'Tespit gerekçeleri',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
              const SizedBox(height: 4),
              for (final item in device.classification.evidence)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  ', style: TextStyle(fontSize: 12)),
                      Expanded(
                        child: Text(
                          item.reason,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Text(
                        '+${item.score}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color:
                              isDark ? AppColors.slate400 : AppColors.slate600,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    widget.onClose?.call();
                    openGuideForDevice(context, ref, device);
                  },
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: const Text('Bu cihaz için kılavuzu aç'),
                ),
              ),
            ],
          ),
        ],

        if (l2Neighbor != null) ...[
          const SizedBox(height: 20),
          _Section(
            title: 'L2 Komşuluk (${l2Neighbor.protocol.name.toUpperCase()})',
            icon: Icons.hub_outlined,
            iconColor: AppColors.primary,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Bilgisayarının doğrudan bağlı olduğu switch/router. '
                  'LLDP/CDP ile doğrulandı.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
              ),
              if (l2Neighbor.systemName != null)
                _DetailRow(
                  label: 'Sistem Adı',
                  value: l2Neighbor.systemName!,
                  copyable: true,
                ),
              if (l2Neighbor.portId != null)
                _DetailRow(label: 'Bağlantı Portu', value: l2Neighbor.portId!),
              if (l2Neighbor.capabilities.isNotEmpty)
                _DetailRow(
                  label: 'Yetenekler',
                  value: l2Neighbor.capabilities.map((c) => c.label).join(', '),
                ),
              if (l2Neighbor.vlan != null)
                _DetailRow(label: 'VLAN', value: '${l2Neighbor.vlan}'),
              if (l2Neighbor.platform != null)
                _DetailRow(
                  label: 'Platform',
                  value: l2Neighbor.platform!,
                  copyable: true,
                ),
              if (l2Neighbor.chassisId != null)
                _DetailRow(
                  label: 'Şasi Kimliği',
                  value: l2Neighbor.chassisId!,
                  copyable: true,
                ),
              if (l2Neighbor.systemDescription != null)
                _DetailRow(
                  label: 'Yazılım',
                  value: l2Neighbor.systemDescription!,
                ),
            ],
          ),
        ],

        if (device.openPorts.isNotEmpty) ...[
          const SizedBox(height: 20),
          _Section(
            title: 'Açık Portlar (${device.openPorts.length})',
            icon: Icons.lan_rounded,
            children: [
              for (final port in device.openPorts)
                _PortRow(port: port, isDark: isDark),
            ],
          ),
        ],

        if (findings.isNotEmpty) ...[
          const SizedBox(height: 20),
          _Section(
            title: 'Güvenlik Bulguları',
            icon: Icons.shield_rounded,
            iconColor: AppColors.amber,
            children: [
              for (final finding in findings)
                _FindingCard(finding: finding, isDark: isDark),
            ],
          ),
        ],

        if (device.mac.isNotEmpty) ...[
          const SizedBox(height: 20),
          _Section(
            title: 'Montaj Fotoğrafı',
            icon: Icons.photo_camera_outlined,
            children: [_buildPhotoArea(isDark)],
          ),
        ],

        const SizedBox(height: 20),
        _Section(
          title: 'Etiket ve Not',
          icon: Icons.label_outline_rounded,
          children: [
            TextField(
              controller: _labelController,
              onChanged: (_) => setState(() => _dirty = true),
              decoration: const InputDecoration(
                labelText: 'Cihaz etiketi',
                hintText: 'Örn: Kamera 3 - Otopark Girişi',
                prefixIcon: Icon(Icons.bookmark_outline_rounded),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              onChanged: (_) => setState(() => _dirty = true),
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Not',
                hintText: 'Kurulum tarihi, kablo etiketi, konum...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _dirty ? _save : null,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Kaydet'),
              ),
            ),
            if (device.mac.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'MAC adresi okunamadığı için bu cihazın etiketi kalıcı '
                'olarak saklanamaz.',
                style: TextStyle(fontSize: 12, color: AppColors.amber),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildPhotoArea(bool isDark) {
    if (_photoLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final photo = _photo;
    if (photo != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _viewPhotoFullScreen(photo),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                photo,
                // Değişen anahtar, aynı yola yazılan yeni fotoğrafın yeniden
                // çözümlenmesini zorlar (bkz. _photoVersion).
                key: ValueKey(_photoVersion),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                // Küçük resim için tam çözünürlükte decode gereksiz; 24 MP bir
                // foto ~96 MB bitmap açardı. Görüntü genişliğiyle sınırla.
                cacheWidth: 1000,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _photoError(isDark),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Büyütmek için dokunun',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _photoBusy ? null : _pickPhoto,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('Değiştir'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _photoBusy ? null : _removePhoto,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.red,
                  ),
                  label: const Text(
                    'Kaldır',
                    style: TextStyle(color: AppColors.red),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _photoBusy ? null : _pickPhoto,
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: const Text('Fotoğraf Ekle'),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Kameranın montaj konumunu fotoğraflayın; müşteri teslimi ve '
          'bakım için cihaza iliştirilir.',
          style: TextStyle(
            fontSize: 11,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
        ),
      ],
    );
  }

  Widget _photoError(bool isDark) => Container(
    height: 180,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: (isDark ? AppColors.slate900 : AppColors.slate400).withValues(
        alpha: 0.2,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text('Görüntü açılamadı'),
  );

  void _save() {
    widget.onLabelChanged?.call(
      _labelController.text.trim(),
      _noteController.text.trim(),
    );
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose();
    } else {
      setState(() => _dirty = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kaydedildi'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  static String _arpLabel(ArpEntryType type) {
    switch (type) {
      case ArpEntryType.dynamic:
        return 'Dinamik (DHCP)';
      case ArpEntryType.static:
        return 'Statik';
      case ArpEntryType.unknown:
        return 'Bilinmiyor';
    }
  }
}

/// Cihaz detayını alttan açılan sürüklenebilir sayfa olarak gösterir
/// (telefon / dar ekran). Masaüstünde bunun yerine [DeviceDetailView]
/// kalıcı bir panel olarak doğrudan kullanılır.
class DeviceDetailSheet extends StatelessWidget {
  const DeviceDetailSheet({
    super.key,
    required this.device,
    this.onLabelChanged,
  });

  final Device device;
  final void Function(String? label, String? note)? onLabelChanged;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder:
          (context, scrollController) => DeviceDetailView(
            device: device,
            onLabelChanged: onLabelChanged,
            scrollController: scrollController,
            onClose: () => Navigator.of(context).pop(),
          ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
    this.iconColor,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: iconColor ?? AppColors.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          if (copyable)
            IconButton(
              iconSize: 16,
              visualDensity: VisualDensity.compact,
              tooltip: 'Kopyala',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$label kopyalandı'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.port, required this.isDark});

  final int port;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final info = PortServiceMapper.lookup(port);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 60,
            padding: const EdgeInsets.symmetric(vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              port.toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              info?.service ?? 'Bilinmeyen servis',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({required this.finding, required this.isDark});

  final PortInfo finding;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color =
        finding.risk == PortRisk.high ? AppColors.red : AppColors.amber;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  finding.label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: color,
                  ),
                ),
                if (finding.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    finding.description!,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
