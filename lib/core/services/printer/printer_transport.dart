// Gene - Dec, 30, 2026: conditional platform export for WASM-safe thermal printer transport
export 'printer_profile.dart';
export 'printer_transport_stub.dart'
    if (dart.library.io) 'printer_transport_io.dart'
    if (dart.library.js_interop) 'printer_transport_web.dart';
