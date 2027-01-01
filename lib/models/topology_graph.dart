import 'package:flutter/foundation.dart';

import 'device_class.dart';
import 'device_model.dart';
import 'l2_neighbor.dart';

/// Topoloji düğümünün türü — görsel biçim ve yerleşim için.
enum TopoNodeKind { gateway, networkSwitch, accessPoint, host, device }

/// Ağ haritasındaki bir düğüm.
@immutable
class TopoNode {
  const TopoNode({
    required this.id,
    required this.label,
    required this.kind,
    this.sublabel,
    this.device,
  });

  /// Benzersiz kimlik (IP ya da sentetik).
  final String id;

  /// Ham ad; boşsa arayüz türe göre bir ad yazar ("Bu bilgisayar").
  final String label;
  final String? sublabel;
  final TopoNodeKind kind;

  /// Bu düğüm taranmış bir cihazsa; dokununca detay açmak için.
  final Device? device;

  bool get isInfrastructure =>
      kind == TopoNodeKind.gateway ||
      kind == TopoNodeKind.networkSwitch ||
      kind == TopoNodeKind.accessPoint;
}

/// İki düğüm arası bağlantı.
@immutable
class TopoEdge {
  const TopoEdge({
    required this.fromId,
    required this.toId,
    this.confirmed = false,
    this.label,
  });

  final String fromId;
  final String toId;

  /// LLDP/CDP ile doğrulanmış (düz çizgi) mı, yoksa tahminî (kesikli) mi.
  final bool confirmed;

  /// Kenar etiketi (ör. bağlantı portu "Gi0/1").
  final String? label;
}

/// Ağ topolojisi grafiği: düğümler + kenarlar + kök (ağ geçidi).
@immutable
class TopologyGraph {
  const TopologyGraph({
    required this.nodes,
    required this.edges,
    required this.rootId,
  });

  final List<TopoNode> nodes;
  final List<TopoEdge> edges;
  final String rootId;

  bool get isEmpty => nodes.isEmpty;
}

/// Taranan cihazlardan ve LLDP/CDP komşularından bir topoloji grafiği kurar.
///
/// **Dürüstlük ilkesi:** Yalnızca LLDP/CDP ile *ölçülen* bağlantılar
/// "confirmed" (düz çizgi) işaretlenir. Cihaz-switch-port eşlemesi ancak
/// switch'in SNMP köprü tablosuyla bilinebildiğinden, geri kalan kenarlar
/// *tahminîdir* (kesikli): her cihaz, bilinen tek uplink switch'e (varsa) ya
/// da ağ geçidine bağlanır.
class TopologyBuilder {
  const TopologyBuilder._();

  static TopologyGraph build({
    required List<Device> devices,
    required List<L2Neighbor> neighbors,
    String? localIp,
    String? gatewayIp,
  }) {
    final nodes = <String, TopoNode>{};

    // Komşuları yönetim IP'sine göre indeksle.
    final neighborByIp = <String, L2Neighbor>{};
    for (final n in neighbors) {
      for (final ip in n.managementIps) {
        neighborByIp.putIfAbsent(ip, () => n);
      }
    }

    // --- Cihaz düğümleri -------------------------------------------------
    for (final d in devices) {
      var kind = _kindForDevice(d, gatewayIp);
      final nb = neighborByIp[d.ip];
      if (nb != null) kind = _upgradeWithNeighbor(kind, nb);
      if (d.ip == localIp) kind = TopoNodeKind.host;
      // Aynı adresi kullanan ikinci cihaz birincinin yerine geçmesin.
      final id = nodes.containsKey(d.ip) ? '${d.ip}|${d.mac}' : d.ip;
      nodes[id] = TopoNode(
        id: id,
        label: d.label ?? d.hostname ?? d.vendor,
        sublabel: d.ip,
        kind: kind,
        device: d,
      );
    }

    // --- Yerel host taranmadıysa sentetik düğüm --------------------------
    if (localIp != null && !nodes.containsKey(localIp)) {
      nodes[localIp] = TopoNode(
        id: localIp,
        label: '',
        sublabel: localIp,
        kind: TopoNodeKind.host,
      );
    }

    // --- Taranmayan komşular için sentetik düğüm -------------------------
    for (final n in neighbors) {
      final ip = n.primaryIp;
      if (ip == null || nodes.containsKey(ip)) continue;
      nodes[ip] = TopoNode(
        id: ip,
        label: n.displayName ?? '',
        sublabel: ip,
        kind: _upgradeWithNeighbor(TopoNodeKind.device, n),
      );
    }

    // --- Kök (ağ geçidi) -------------------------------------------------
    final rootId = _resolveRoot(nodes, gatewayIp);

    // --- Uplink switch (LLDP ile bulunan ilk switch) ---------------------
    L2Neighbor? uplink;
    for (final n in neighbors) {
      if (n.isSwitch && n.primaryIp != null && nodes.containsKey(n.primaryIp)) {
        uplink = n;
        break;
      }
    }
    final uplinkId = uplink?.primaryIp;
    final leafParent = uplinkId ?? rootId;

    // --- Kenarlar --------------------------------------------------------
    final edges = <TopoEdge>[];

    // Host: uplink switch'e (kesin, portlu) ya da ağ geçidine (tahminî).
    if (localIp != null && nodes.containsKey(localIp) && localIp != rootId) {
      if (uplinkId != null && uplinkId != localIp) {
        edges.add(
          TopoEdge(
            fromId: localIp,
            toId: uplinkId,
            confirmed: true,
            label: uplink!.portId,
          ),
        );
      } else {
        edges.add(TopoEdge(fromId: localIp, toId: rootId));
      }
    }

    // Diğer düğümler.
    for (final node in nodes.values) {
      final id = node.id;
      if (id == rootId || id == localIp) continue;
      if (id == uplinkId) {
        // Uplink switch → ağ geçidi.
        if (uplinkId != rootId) {
          edges.add(TopoEdge(fromId: uplinkId!, toId: rootId));
        }
        continue;
      }
      if (node.isInfrastructure) {
        // Diğer switch/AP/geçit → ağ geçidi.
        edges.add(TopoEdge(fromId: id, toId: rootId));
      } else {
        // Uç cihaz → uplink switch (varsa) ya da ağ geçidi (tahminî).
        edges.add(TopoEdge(fromId: id, toId: leafParent));
      }
    }

    return TopologyGraph(
      nodes: nodes.values.toList(),
      edges: edges,
      rootId: rootId,
    );
  }

  static TopoNodeKind _kindForDevice(Device d, String? gatewayIp) {
    if (d.ip == gatewayIp) return TopoNodeKind.gateway;
    switch (d.classification.shownClass) {
      case DeviceClass.router:
        return TopoNodeKind.gateway;
      case DeviceClass.managedSwitch:
        return TopoNodeKind.networkSwitch;
      case DeviceClass.accessPoint:
        return TopoNodeKind.accessPoint;
      default:
        return TopoNodeKind.device;
    }
  }

  static TopoNodeKind _upgradeWithNeighbor(TopoNodeKind current, L2Neighbor n) {
    if (n.isSwitch) return TopoNodeKind.networkSwitch;
    if (n.isRouter) return TopoNodeKind.gateway;
    if (n.isAccessPoint) return TopoNodeKind.accessPoint;
    return current;
  }

  /// Kök düğüm: gatewayIp'deki cihaz > herhangi bir geçit düğümü > sentetik.
  static String _resolveRoot(Map<String, TopoNode> nodes, String? gatewayIp) {
    if (gatewayIp != null && nodes.containsKey(gatewayIp)) return gatewayIp;
    for (final node in nodes.values) {
      if (node.kind == TopoNodeKind.gateway) return node.id;
    }
    const syntheticId = '_gateway';
    nodes[syntheticId] = TopoNode(
      id: syntheticId,
      label: '',
      sublabel: gatewayIp,
      kind: TopoNodeKind.gateway,
    );
    return syntheticId;
  }
}
