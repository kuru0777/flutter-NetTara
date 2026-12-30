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

/// Cihazın etiketi: türün renginde, son hanesi büyük yazılı.
///
/// Teknisyen sahada "64'teki kamera" der; ayırt eden hane büyük yazılınca
/// liste merdiven üstünden de okunur. Yanıt vermeyen cihazın etiketi dolu
/// değil çerçevelidir, yani durum yalnız renkle anlatılmaz.
class DeviceTag extends StatelessWidget {
  const DeviceTag({
    super.key,
    required this.device,
    this.width = 100,
    this.height = 56,
    this.numberSize = 36,
  });

  /// Kablo şemasındaki küçük boy.
  const DeviceTag.small({super.key, required this.device})
    : width = 74,
      height = 40,
      numberSize = 25;

  final Device device;
  final double width;
  final double height;
  final double numberSize;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final deviceClass = device.classification.isUnknown
        ? DeviceClass.unknown
        : device.classification.deviceClass;
    final filled = device.isOnline;
    final foreground = filled ? Colors.white : c.text;

    return Semantics(
      label:
          '${device.ip}, ${deviceClass.labelOf(AppLocalizations.of(context))}',
      excludeSemantics: true,
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.symmetric(horizontal: height * 0.16),
        decoration: BoxDecoration(
          color: filled ? deviceClass.color : null,
          border: filled ? null : Border.all(color: c.textSoft, width: 1.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(deviceClass.icon, size: height * 0.42, color: foreground),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  splitAddress(device.ip).$2,
                  textScaler: TextScaler.noScaling,
                  style: NtText.number.copyWith(
                    fontSize: numberSize,
                    color: foreground,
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
