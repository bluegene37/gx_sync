// Gene - Dec, 30, 2026: local thermal printer profile and transport error types
import 'package:genexync/core/services/esc_pos_encoder.dart';

enum PrinterTransportMode {
  spooler('spooler', 'OS Spooler'),
  tcpRaw('tcp_raw', 'TCP/IP Port 9100'),
  webSerial('web_serial', 'Web Serial');

  const PrinterTransportMode(this.wire, this.label);

  final String wire;
  final String label;

  static PrinterTransportMode fromWire(String? value) {
    for (final m in PrinterTransportMode.values) {
      if (m.wire == value) return m;
    }
    return PrinterTransportMode.spooler;
  }
}

class PrinterProfile {
  const PrinterProfile({
    this.mode = PrinterTransportMode.spooler,
    this.host = '',
    this.port = 9100,
    this.paperWidth = ThermalPaperWidth.mm80,
    this.kickDrawerOnCash = false,
  });

  final PrinterTransportMode mode;
  final String host;
  final int port;
  final ThermalPaperWidth paperWidth;
  final bool kickDrawerOnCash;

  PrinterProfile copyWith({
    PrinterTransportMode? mode,
    String? host,
    int? port,
    ThermalPaperWidth? paperWidth,
    bool? kickDrawerOnCash,
  }) {
    return PrinterProfile(
      mode: mode ?? this.mode,
      host: host ?? this.host,
      port: port ?? this.port,
      paperWidth: paperWidth ?? this.paperWidth,
      kickDrawerOnCash: kickDrawerOnCash ?? this.kickDrawerOnCash,
    );
  }
}

class PrinterTransportException implements Exception {
  const PrinterTransportException(this.message);

  final String message;

  @override
  String toString() => message;
}
