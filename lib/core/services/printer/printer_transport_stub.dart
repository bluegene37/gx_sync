// Gene - Dec, 30, 2026: fallback stub for thermal printer byte transport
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
    throw const PrinterTransportException(
      'Direct thermal printing is not supported on this platform.',
    );
  }
}
