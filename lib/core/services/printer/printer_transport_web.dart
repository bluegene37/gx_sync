// Gene - Dec, 30, 2026: WASM-safe Web Serial thermal printer transport via pure dart:js_interop
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:genexync/core/services/printer/printer_profile.dart';

@JS('navigator')
external _NavigatorSerial? get _navigator;

extension type _NavigatorSerial(JSObject _) implements JSObject {
  external _SerialPortManager? get serial;
}

extension type _SerialPortManager(JSObject _) implements JSObject {
  external JSPromise<_SerialPort> requestPort();
}

extension type _SerialPort(JSObject _) implements JSObject {
  external JSPromise<JSAny?> open(_SerialOpenOptions options);
  external _WritableStream? get writable;
  external JSPromise<JSAny?> close();
}

extension type _SerialOpenOptions._(JSObject _) implements JSObject {
  external factory _SerialOpenOptions({int baudRate});
}

extension type _WritableStream(JSObject _) implements JSObject {
  external _WritableStreamDefaultWriter getWriter();
}

extension type _WritableStreamDefaultWriter(JSObject _) implements JSObject {
  external JSPromise<JSAny?> write(JSUint8Array data);
  external void releaseLock();
}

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
    if (profile.mode == PrinterTransportMode.tcpRaw) {
      throw const PrinterTransportException(
        'Direct TCP Port 9100 sockets are blocked in web browsers. Use OS Spooler or Web Serial.',
      );
    }

    final serial = _navigator?.serial;
    if (serial == null) {
      throw const PrinterTransportException(
        'Web Serial API is not exposed by this browser. Use a Chromium desktop browser over HTTPS or switch to OS Spooler.',
      );
    }

    try {
      final port = await serial.requestPort().toDart;
      await port.open(_SerialOpenOptions(baudRate: 9600)).toDart;
      try {
        final writable = port.writable;
        if (writable == null) {
          throw const PrinterTransportException(
            'Selected serial port does not provide a writable stream.',
          );
        }
        final writer = writable.getWriter();
        try {
          await writer.write(bytes.toJS).toDart.timeout(timeout);
        } finally {
          writer.releaseLock();
        }
      } finally {
        await port.close().toDart;
      }
    } on PrinterTransportException {
      rethrow;
    } catch (err) {
      throw PrinterTransportException('Web Serial print failed: $err');
    }
  }
}
