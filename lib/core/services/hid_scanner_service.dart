// Gene - Dec, 30, 2026: global HID keyboard-wedge barcode scanner listener with inter-key timing guard
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class HidScannerService {
  HidScannerService({
    this.maxInterKeyGap = const Duration(milliseconds: 45),
    this.minBarcodeLength = 4,
  });

  final Duration maxInterKeyGap;
  final int minBarcodeLength;

  final _scanController = StreamController<String>.broadcast();
  final _buffer = StringBuffer();
  DateTime? _lastKeyAt;
  bool _attached = false;

  Stream<String> get onScan => _scanController.stream;

  void attach() {
    if (_attached) return;
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
    _attached = true;
  }

  void detach() {
    if (!_attached) return;
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _attached = false;
    _buffer.clear();
    _lastKeyAt = null;
  }

  bool _onHardwareKey(KeyEvent event) {
    final focusCtx = FocusManager.instance.primaryFocus?.context;
    final editableFocused =
        focusCtx != null &&
        (focusCtx.widget is EditableText ||
            focusCtx.findAncestorWidgetOfExactType<EditableText>() != null);
    return handleKeyData(
      key: event.logicalKey,
      character: event.character,
      isKeyDown: event is KeyDownEvent,
      timestamp: DateTime.now(),
      editableTextFocused: editableFocused,
    );
  }

  static bool _isModifierKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.shiftLeft ||
        key == LogicalKeyboardKey.shiftRight ||
        key == LogicalKeyboardKey.controlLeft ||
        key == LogicalKeyboardKey.controlRight ||
        key == LogicalKeyboardKey.altLeft ||
        key == LogicalKeyboardKey.altRight ||
        key == LogicalKeyboardKey.metaLeft ||
        key == LogicalKeyboardKey.metaRight ||
        key == LogicalKeyboardKey.capsLock ||
        key == LogicalKeyboardKey.numLock ||
        key == LogicalKeyboardKey.scrollLock;
  }

  /// Processes a single key event; returns true when rapid-burst Enter is consumed.
  bool handleKeyData({
    required LogicalKeyboardKey key,
    String? character,
    required bool isKeyDown,
    required DateTime timestamp,
    bool editableTextFocused = false,
  }) {
    if (!isKeyDown) return false;
    if (_isModifierKey(key)) return false;

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final last = _lastKeyAt;
      final buffered = _buffer.toString().trim();
      _buffer.clear();
      _lastKeyAt = null;

      if (last != null &&
          timestamp.difference(last) <= maxInterKeyGap * 2 &&
          buffered.length >= minBarcodeLength) {
        if (!_scanController.isClosed) {
          _scanController.add(buffered);
        }
        return !editableTextFocused;
      }
      return false;
    }

    if (character != null && character.length == 1) {
      final code = character.codeUnitAt(0);
      if (code >= 0x20 && code <= 0x7E) {
        final last = _lastKeyAt;
        if (last != null && timestamp.difference(last) > maxInterKeyGap) {
          _buffer.clear();
        }
        _buffer.write(character);
        _lastKeyAt = timestamp;
        return false;
      }
    }

    _buffer.clear();
    _lastKeyAt = null;
    return false;
  }

  Future<void> dispose() async {
    detach();
    // Gene - Dec, 30, 2026: close broadcast controller without awaiting so FakeAsync teardown never hangs
    if (!_scanController.isClosed) {
      unawaited(_scanController.close());
    }
  }
}
