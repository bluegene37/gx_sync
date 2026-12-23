// Gene - Dec, 20, 2026: smoke tests for GenexyncLogo painter sizes, themes, and custom corner radius
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/genexync_logo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final entry in <String, ThemeData>{
    'light': AppTheme.lightTheme,
    'dark': AppTheme.darkTheme,
  }.entries) {
    testWidgets(
      'GenexyncLogo renders at standard sizes in ${entry.key} theme',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: entry.value,
            home: const Scaffold(
              body: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GenexyncLogo(size: 24),
                    GenexyncLogo(size: 32),
                    GenexyncLogo(size: 46),
                    GenexyncLogo(size: 128),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.byType(GenexyncLogo), findsNWidgets(4));
        for (final size in [24.0, 32.0, 46.0, 128.0]) {
          final box = tester.getSize(
            find.byWidgetPredicate((w) => w is GenexyncLogo && w.size == size),
          );
          expect(box, Size(size, size));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('GenexyncLogo supports custom borderRadius and paints pixels', (
    WidgetTester tester,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: const GenexyncLogo(size: 128, borderRadius: 12),
            ),
          ),
        ),
      ),
    );

    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image =
        await tester.runAsync(() => boundary.toImage()) as ui.Image;
    final byteData = await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    expect(image.width, 128);
    expect(image.height, 128);
    expect(byteData, isNotNull);

    final bytes = byteData!.buffer.asUint8List();
    // Center pixel should be opaque bright white/light-blue from the cube top face.
    final centerIdx = (64 * 128 + 58) * 4;
    expect(bytes[centerIdx + 3], 255);
    expect(bytes[centerIdx], greaterThan(200));

    // Emerald live-sync node center (783.38, 342.43) scaled to 128.
    final nx = (783.38 * 128 / 1024).round();
    final ny = (342.43 * 128 / 1024).round();
    final nodeIdx = (ny * 128 + nx) * 4;
    expect(bytes[nodeIdx + 3], 255);
    expect(bytes[nodeIdx + 1], greaterThan(bytes[nodeIdx]));
    expect(bytes[nodeIdx + 1], greaterThan(bytes[nodeIdx + 2]));

    image.dispose();
  });
}
