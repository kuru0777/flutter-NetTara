import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import 'network_map.dart';

/// Ekranı dolduran canlı harita: iki parmakla ya da tekerlekle büyür.
class ZoomableMap extends StatefulWidget {
  const ZoomableMap({
    super.key,
    required this.devices,
    required this.onOpenDevice,
    required this.onOpenGroup,
    this.gatewayIp,
    this.progress,
  });

  final List<Device> devices;
  final String? gatewayIp;

  /// Süren taramanın oranı; tarama yoksa null.
  final double? progress;
  final ValueChanged<Device> onOpenDevice;
  final ValueChanged<DeviceClass> onOpenGroup;

  @override
  State<ZoomableMap> createState() => _ZoomableMapState();
}

class _ZoomableMapState extends State<ZoomableMap> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        InteractiveViewer(
          transformationController: _transform,
          minScale: 1,
          maxScale: 5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: NetworkMap(
              devices: widget.devices,
              gatewayIp: widget.gatewayIp,
              progress: widget.progress,
              onOpenDevice: widget.onOpenDevice,
              onOpenGroup: widget.onOpenGroup,
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: ListenableBuilder(
            listenable: _transform,
            builder: (context, _) => _transform.value.getMaxScaleOnAxis() > 1.01
                ? FilledButton(
                    onPressed: () => _transform.value = Matrix4.identity(),
                    child: Text(t.mapShowAll),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
