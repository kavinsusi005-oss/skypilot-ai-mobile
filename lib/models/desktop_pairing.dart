class DesktopPairing {
  final String host;
  final int port;
  final bool useTls;
  final String deviceLabel;
  final DateTime? lastPairedAt;

  const DesktopPairing({
    required this.host,
    this.port = 8765,
    this.useTls = false,
    this.deviceLabel = 'SKYPILOT Desktop',
    this.lastPairedAt,
  });

  String get httpBaseUrl => '${useTls ? 'https' : 'http'}://$host:$port';
  String get wsUrl => '${useTls ? 'wss' : 'ws'}://$host:$port/ws';

  DesktopPairing copyWith({
    String? host,
    int? port,
    bool? useTls,
    String? deviceLabel,
    DateTime? lastPairedAt,
  }) =>
      DesktopPairing(
        host: host ?? this.host,
        port: port ?? this.port,
        useTls: useTls ?? this.useTls,
        deviceLabel: deviceLabel ?? this.deviceLabel,
        lastPairedAt: lastPairedAt ?? this.lastPairedAt,
      );
}

class DesktopHealth {
  final bool ok;
  final String app;
  final String provider;
  final String model;
  final bool providerConfigured;
  final bool computerControlEnabled;
  final bool emergencyStop;
  final String error;

  const DesktopHealth({
    required this.ok,
    this.app = '',
    this.provider = '',
    this.model = '',
    this.providerConfigured = false,
    this.computerControlEnabled = false,
    this.emergencyStop = false,
    this.error = '',
  });

  factory DesktopHealth.fromJson(Map<String, dynamic> j) => DesktopHealth(
        ok: j['status'] == 'ok',
        app: (j['app'] as String?) ?? 'SKYPILOT AI',
        provider: (j['provider'] as String?) ?? '',
        model: (j['model'] as String?) ?? '',
        providerConfigured: j['provider_configured'] == true,
        computerControlEnabled: j['computer_control_enabled'] == true,
        emergencyStop: j['emergency_stop'] == true,
      );
}
