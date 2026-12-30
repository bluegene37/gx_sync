// Gene - Dec, 30, 2026: native TCP/IP port 9100 raw ESC/POS printer transport
import 'dart:io';
import 'dart:typed_data';

import 'package:genexync/core/services/printer/printer_profile.dart';

class ThermalPrinterTransport {
  const ThermalPrinterTransport();

  Future<void> send({
    required PrinterProfile profile,
    required Uint8List bytes,
    Duration timeout = const Duration(seconds: 5),
  }) => sendBytes(profile: profile, bytes: bytes, timeout: timeout);

  static Future<void> sendBytes({
    required PrinterProfile profile,
    required Uint8List bytes,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (profile.mode == PrinterTransportMode.spooler) {
      throw const PrinterTransportException(
        'OS Spooler mode uses PDF printing instead of raw thermal transport.',
      );
    }
    if (profile.mode == PrinterTransportMode.webSerial) {
      throw const PrinterTransportException(
        'Web Serial printing is only available in supported web browsers.',
      );
    }
    final host = profile.host.trim();
    if (host.isEmpty) {
      throw const PrinterTransportException(
        'Printer IP address or host is required for TCP/IP Port 9100 printing.',
      );
    }
    if (profile.port <= 0 || profile.port > 65535) {
      throw const PrinterTransportException(
        'Printer port must be between 1 and 65535.',
      );
    }

    try {
      final socket = await Socket.connect(host, profile.port, timeout: timeout);
      try {
        socket.add(bytes);
        await socket.flush();
      } finally {
        await socket.close();
      }
    } on PrinterTransportException {
      rethrow;
    } catch (err) {
      throw PrinterTransportException(
        'Failed to print to $host:${profile.port}: $err',
      );
    }
  }
}
