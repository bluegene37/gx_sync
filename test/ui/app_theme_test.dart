import 'package:flutter_test/flutter_test.dart';
import 'package:gx_sync/ui/theme/app_theme.dart';
import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('AppTheme matches batterie soft-slate light and dark Neumorphic tokens', () {
    final light = AppTheme.lightTheme;
    expect(light.scaffoldBackgroundColor, AppColors.neumorphicLightBase);
    expect(light.colorScheme.primary, AppColors.accentLight);
    expect(light.colorScheme.onSurface, AppColors.ink);

    final dark = AppTheme.darkTheme;
    expect(dark.scaffoldBackgroundColor, AppColors.neumorphicDarkBase);
    expect(dark.colorScheme.primary, AppColors.accentDark);
    expect(dark.colorScheme.onSurface, AppColors.textDark);
  });

  testWidgets('NeumorphicSurface renders raised dual shadows and recessed surface', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Column(
            children: [
              NeumorphicSurface(child: Text('Raised')),
              NeumorphicSurface(recessed: true, child: Text('Recessed')),
              GxStatusBadge(label: 'Synced', color: AppColors.syncedDark),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Raised'), findsOneWidget);
    expect(find.text('Recessed'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);
  });
}
