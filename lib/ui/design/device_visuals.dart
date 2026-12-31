import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import 'nt_colors.dart';
import 'nt_icons.dart';
import 'nt_text.dart';

extension DeviceClassVisuals on DeviceClass {
  Color get color => Color(argb);

  IconData get icon => switch (this) {
    DeviceClass.ipCamera => NtIcons.camera,
    DeviceClass.nvr => NtIcons.recorder,
    DeviceClass.managedSwitch => NtIcons.networkSwitch,
    DeviceClass.router => NtIcons.router,
    DeviceClass.accessPoint => NtIcons.accessPoint,
    DeviceClass.printer => NtIcons.printer,
    DeviceClass.nas => NtIcons.storage,
    DeviceClass.voipPhone => NtIcons.voipPhone,
    DeviceClass.computer => NtIcons.computer,
    DeviceClass.mobileDevice => NtIcons.mobile,
    DeviceClass.mediaDevice => NtIcons.media,
    DeviceClass.smartHome => NtIcons.smartHome,
    DeviceClass.ups => NtIcons.ups,
    DeviceClass.industrial => NtIcons.industrial,
    DeviceClass.virtualMachine => NtIcons.virtualMachine,
    DeviceClass.unknown => NtIcons.unknownDevice,
  };
}

/// `192.168.1.64` -> (`192.168.1.`, `64`).
(String, String) splitAddress(String ip) {
  final dot = ip.lastIndexOf('.');
  return dot < 0 ? ('', ip) : (ip.substring(0, dot + 1), ip.substring(dot + 1));
}

/// Cihazın yuvarlağı: haritadaki noktasıyla aynı renk ve simge.
///
/// Yanıt vermeyen cihaz dolu değil çerçevelidir, yani durum yalnız renkle
/// anlatılmaz.
class DeviceDot extends StatelessWidget {
  const DeviceDot({super.key, required this.device, this.size = 44});

  final Device device;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final deviceClass = device.classification.shownClass;
    return Semantics(
      label: deviceClass.labelOf(AppLocalizations.of(context)),
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: device.isOnline ? deviceClass.color : null,
          border: device.isOnline
              ? null
              : Border.all(color: c.textSoft, width: 1.5),
        ),
        child: Icon(
          deviceClass.icon,
          size: size * 0.54,
          color: device.isOnline ? NtColors.ink : c.text,
        ),
      ),
    );
  }
}

/// Bağlantı ağacındaki küçük etiket: simge ve adresin son hanesi.
class DeviceTag extends StatelessWidget {
  const DeviceTag({super.key, required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final deviceClass = device.classification.shownClass;
    final filled = device.isOnline;
    final foreground = filled ? NtColors.ink : c.text;
    return Semantics(
      label:
          '${device.ip}, ${deviceClass.labelOf(AppLocalizations.of(context))}',
      excludeSemantics: true,
      child: Container(
        height: 38,
        constraints: const BoxConstraints(minWidth: 74),
        padding: const EdgeInsets.fromLTRB(11, 0, 13, 0),
        decoration: ShapeDecoration(
          color: filled ? deviceClass.color : null,
          shape: StadiumBorder(
            side: filled
                ? BorderSide.none
                : BorderSide(color: c.textSoft, width: 1.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(deviceClass.icon, size: 19, color: foreground),
            const SizedBox(width: 6),
            Text(
              splitAddress(device.ip).$2,
              textScaler: TextScaler.noScaling,
              style: NtText.number.copyWith(fontSize: 16, color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
