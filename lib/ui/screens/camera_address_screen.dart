import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/address_plan.dart';
import '../../models/camera_report.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../providers/providers.dart';
import '../../services/camera/camera_address_service.dart';
import '../../services/camera/camera_dialects.dart';
import '../../services/camera/camera_http.dart';
import '../../utils/ip_utils.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../home_screen.dart';

/// Adresi buradan değiştirilebilen cihaz. Kayıt cihazları dışarıda: kendi
/// kamera ağları için ikinci bir kartları olabilir.
bool canChangeAddress(Device device) =>
    device.classification.shownClass == DeviceClass.ipCamera;

void openChangeAddress(BuildContext context, Device device) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CameraAddressScreen(device: device),
      ),
    );

/// Kameraya yeni bir IP adresi yazar.
class CameraAddressScreen extends ConsumerStatefulWidget {
  const CameraAddressScreen({super.key, required this.device});

  final Device device;

  @override
  ConsumerState<CameraAddressScreen> createState() =>
      _CameraAddressScreenState();
}

class _CameraAddressScreenState extends ConsumerState<CameraAddressScreen> {
  late final int _prefix;
  late final List<Device> _others;
  late final String _example;
  late final String? _helper;
  final _ip = TextEditingController();
  final _gateway = TextEditingController();
  final _user = TextEditingController(text: 'admin');
  final _password = TextEditingController();
  late final Future<CameraRoute> _route;

  /// Aynı adreste başka bir cihaz daha var: kime yazılacağı bilinemez.
  late final bool _shared;

  var _showPassword = false;
  NewAddressProblem? _problem;
  CameraException? _error;
  AddressChangeStep? _step;

  /// Bitince: kamera yeni adresinde görüldü mü.
  bool? _found;

  @override
  void initState() {
    super.initState();
    final interface = ref.read(activeInterfaceProvider);
    final scan = ref.read(scanHistoryProvider).value?.firstOrNull;
    _others = {...?scan?.devices, ...ref.read(scannedDevicesProvider)}.toList();
    _shared = _others.any(
      (d) => d.ip == widget.device.ip && d.mac != widget.device.mac,
    );
    _prefix = interface?.prefixLength ?? 24;
    _gateway.text = interface?.probableGateway ?? '';
    final free = _freeAddress(interface?.range, _others);
    _ip.text = free ?? '';
    _example = free ?? '192.168.1.50';
    _helper = CameraReport.helperAddress(widget.device.ip, _others);
    _route = ref.read(cameraAddressServiceProvider).routeTo(widget.device);
  }

  /// En uzun boş aralığın ilk adresi; tarama yoksa önerilmez.
  static String? _freeAddress(CidrRange? range, List<Device> devices) {
    if (range == null || !devices.any((d) => range.contains(d.ip))) return null;
    final blocks = AddressPlan.build(ranges: [range], devices: devices).blocks;
    final block = blocks.where((b) => b.takenCount > 0).firstOrNull;
    final run = block?.longestFreeRun;
    return run == null ? null : block!.addressAt(run.first);
  }

  @override
  void dispose() {
    for (final c in [_ip, _gateway, _user, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final address = NewAddress(
      ip: _ip.text.trim(),
      prefixLength: _prefix,
      gateway: _gateway.text.trim(),
    );
    final problem = CameraAddressService.problemOf(
      address,
      device: widget.device,
      others: _others,
    );
    setState(() {
      _problem = problem;
      _error = null;
    });
    if (problem != null) return;

    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.changeAddressAskTitle(widget.device.ip, address.ip)),
        content: Text(t.changeAddressAskBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.changeAddressGo),
          ),
        ],
      ),
    );
    if (agreed != true || !mounted) return;

    setState(() => _step = AddressChangeStep.checking);
    try {
      final found = await ref
          .read(cameraAddressServiceProvider)
          .change(
            AddressChangeRequest(
              device: widget.device,
              address: address,
              user: _user.text.trim(),
              password: _password.text,
            ),
            helperAddress: _helper,
            onStep: (step) {
              if (mounted) setState(() => _step = step);
            },
          );
      if (mounted) setState(() => _found = found);
    } on CameraException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Kameranın adresi yazılamadı: $e');
      if (mounted) {
        setState(
          () => _error = const CameraException(CameraErrorKind.unreachable),
        );
      }
    } finally {
      if (mounted) setState(() => _step = null);
    }
  }

  void _rescan() {
    ref.read(navIndexProvider.notifier).set(NavTab.scan);
    Navigator.of(context).popUntil((route) => route.isFirst);
    ref.read(scanControllerProvider.notifier).start();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final running = _step != null;
    return PopScope(
      // Yazma yarıda bırakılamaz; sonucu görülmeden sayfa kapanmasın.
      canPop: !running,
      child: Scaffold(
        body: NtPage(
          header: NtHeader(
            title: t.changeAddressTitle,
            showBack: true,
            child: Text(
              '${widget.device.titleOf(t)}\n'
              '${t.changeAddressNow(widget.device.ip)}',
              style: NtText.body.copyWith(color: c.onFieldSoft),
            ),
          ),
          children: [
            if (_found case final found?)
              _Result(found: found, address: _ip.text.trim(), onScan: _rescan)
            else if (running)
              FutureBuilder(
                future: _route,
                builder: (context, route) => _Steps(
                  current: _step!,
                  borrows: route.data?.kind == CameraRouteKind.borrow,
                ),
              )
            else
              ..._form(t, c),
          ],
        ),
      ),
    );
  }

  List<Widget> _form(AppLocalizations t, NtColors c) {
    const margin = EdgeInsets.fromLTRB(16, 0, 16, 12);
    final error = _error;
    return [
      if (error != null)
        NtNotice(
          icon: NtIcons.warning,
          body: error.messageOf(t, newAddress: _ip.text.trim()),
          tone: NtTone.warning,
          margin: margin,
        ),
      if (_shared)
        NtNotice(
          icon: NtIcons.warning,
          body: t.changeAddressShared,
          tone: NtTone.warning,
          margin: margin,
        ),
      FutureBuilder(
        future: _route,
        builder: (context, route) => switch (route.data?.kind) {
          CameraRouteKind.borrow when error == null => NtNotice(
            icon: NtIcons.info,
            body: t.changeAddressBorrow(_helper ?? ''),
            margin: margin,
          ),
          CameraRouteKind.none => NtNotice(
            icon: NtIcons.plugOff,
            body: t.changeAddressNoRoute(_helper ?? ''),
            tone: NtTone.warning,
            margin: margin,
          ),
          _ => const SizedBox.shrink(),
        },
      ),
      NtBand(
        title: t.changeAddressNew,
        children: [
          TextField(
            controller: _ip,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_digitsAndDots],
            style: NtText.number.copyWith(fontSize: 22, color: c.text),
            decoration: InputDecoration(
              labelText: t.changeAddressNew,
              errorText: switch (_problem) {
                NewAddressProblem.invalid => t.problemInvalid(_example),
                NewAddressProblem.same => t.problemSame,
                NewAddressProblem.taken => t.problemTaken,
                NewAddressProblem.gateway || null => null,
              },
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.changeAddressNewHint,
            style: NtText.small.copyWith(color: c.textSoft),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gateway,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_digitsAndDots],
            decoration: InputDecoration(
              labelText: t.changeAddressGateway,
              errorText: _problem == NewAddressProblem.gateway
                  ? t.problemGateway
                  : null,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.changeAddressMask(IpUtils.prefixToMask(_prefix)),
            style: NtText.small.copyWith(color: c.textSoft),
          ),
        ],
      ),
      NtBand(
        title: t.changeAddressLogin,
        children: [
          TextField(
            controller: _user,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: t.changeAddressUser),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: !_showPassword,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: t.cameraCodeLabel,
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: TextButton(
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  child: Text(_showPassword ? t.hide : t.show),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.cameraCodeHint,
            style: NtText.small.copyWith(color: c.textSoft),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FutureBuilder(
              future: _route,
              builder: (context, route) => FilledButton(
                onPressed:
                    _shared ||
                        _password.text.isEmpty ||
                        route.data == null ||
                        route.data!.kind == CameraRouteKind.none
                    ? null
                    : _submit,
                child: Text(t.changeAddress),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  static final _digitsAndDots = FilteringTextInputFormatter.allow(
    RegExp('[0-9.]'),
  );
}

class _Steps extends StatelessWidget {
  const _Steps({required this.current, required this.borrows});

  final AddressChangeStep current;
  final bool borrows;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return NtBand(
      children: [
        for (final step in AddressChangeStep.values)
          if (borrows || step != AddressChangeStep.borrowing)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 24,
                    child: step.index < current.index
                        ? Icon(NtIcons.checkCircle, color: c.text)
                        : step == current
                        ? CircularProgressIndicator(
                            strokeWidth: 3,
                            color: c.accent,
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Semantics(
                      liveRegion: step == current,
                      child: Text(
                        step.labelOf(t),
                        style: NtText.body.copyWith(
                          color: step.index > current.index
                              ? c.textSoft
                              : c.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.found,
    required this.address,
    required this.onScan,
  });

  final bool found;
  final String address;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return NtEmpty(
      icon: found ? NtIcons.checkCircle : NtIcons.clock,
      title: found ? t.changeAddressDone(address) : t.changeAddressUnseen,
      body: found
          ? t.changeAddressDoneHint
          : t.changeAddressUnseenHint(address),
      action: FilledButton.icon(
        icon: const Icon(NtIcons.refresh, size: 22),
        label: Text(t.scanAgain),
        onPressed: onScan,
      ),
    );
  }
}
