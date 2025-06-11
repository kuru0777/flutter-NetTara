/// A utility class to map common port numbers to their service names.
class PortServiceMapper {
  // Private constructor to prevent instantiation.
  PortServiceMapper._();

  static const Map<int, String> _portMap = {
    21: 'FTP',
    22: 'SSH',
    23: 'Telnet',
    80: 'HTTP',
    443: 'HTTPS',
    554: 'RTSP',
    631: 'IPP',
    3389: 'RDP',
    5000: 'UPnP',
    8000: 'HTTP-Alt',
    8080: 'HTTP-Alt',
    8899: 'ONVIF',
    9100: 'JetDirect',
  };

  /// Formats a list of open ports into a human-readable string with service names.
  ///
  /// Example: [80, 554] -> "\nAçık Portlar: 80 (HTTP), 554 (RTSP)"
  static String getPortsAsText(List<int> ports) {
    if (ports.isEmpty) {
      return '';
    }

    final portDescriptions = ports
        .map((port) {
          final serviceName = _portMap[port];
          return serviceName != null ? '$port ($serviceName)' : port.toString();
        })
        .join(', ');

    return '\nAçık Portlar: $portDescriptions';
  }
}
