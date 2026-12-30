import 'package:biblia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';

void main() {
  testWidgets('La barra conserva el orden y se adapta al ancho y a la fuente', (
    tester,
  ) async {
    final harness = await pumpBibleApp(tester);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    NavigationBar bar() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
      bar().destinations.cast<NavigationDestination>().map((d) => d.label),
      ['Lectura', 'Buscar', 'Favoritos', 'Palabras', 'Cuaderno'],
    );
    expect(bar().labelBehavior, NavigationDestinationLabelBehavior.alwaysShow);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    await tester.pumpAndSettle();
    expect(bar().labelBehavior, NavigationDestinationLabelBehavior.alwaysHide);

    await tester.tap(find.byIcon(Icons.abc_rounded));
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 3);
    expect(find.text('Mis palabras'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_note_outlined).last);
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 4);
    expect(find.text('Cuaderno de estudio'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });

  testWidgets(
    'La barra anima el icono y el menú avanza al capítulo pendiente',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      final icon = find
          .descendant(
            of: find.byType(NavigationBar),
            matching: find.byType(AnimatedScale),
          )
          .at(1);
      expect(tester.widget<AnimatedScale>(icon).scale, 1);
      await tester.tap(navigationTab('Buscar'));
      await tester.pump();
      expect(tester.widget<AnimatedScale>(icon).scale, greaterThan(1));
      expect(
        tester.widget<AnimatedScale>(icon).duration,
        greaterThan(Duration.zero),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Siguiente pendiente'));
      await tester.pumpAndSettle();
      expect(harness.reading.reference?.chapter, 2);
      expect(selectedNavigationIndex(tester), 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );

  testWidgets('El menú ofrece herramientas sin duplicar las pestañas', (
    tester,
  ) async {
    final harness = await pumpBibleApp(tester);
    await openTab(tester, 'Buscar');
    await tester.tap(find.byTooltip('Abrir menú'));
    await tester.pumpAndSettle();
    for (final label in [
      'Lectura',
      'Buscar',
      'Favoritos',
      'Palabras',
      'Cuaderno',
    ]) {
      expect(
        find.descendant(of: find.byType(Drawer), matching: find.text(label)),
        findsNothing,
      );
    }
    await tester.tap(find.text('Modo lectura'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(Drawer), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });

  testWidgets('AMOLED solo afecta al tema oscuro y se guarda', (tester) async {
    final harness = await pumpBibleApp(tester);
    expect(harness.settings.amoled, isFalse);
    await tester.tap(find.byTooltip('Ajustes').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo AMOLED'));
    await tester.pumpAndSettle();
    expect(harness.preferences.getBool('settings.amoled.v1'), isTrue);
    expect(
      Theme.of(tester.element(find.text('Modo AMOLED'))).colorScheme.surface,
      isNot(Colors.black),
    );
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Modo AMOLED'))).colorScheme.surface,
      Colors.black,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });

  testWidgets(
    'Ampliar con dos dedos entra en lectura y conserva el tamaño guardado',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      final size = harness.settings.readingFontSize;
      final center = tester.getCenter(find.byType(Scrollbar).first);
      final a = await tester.startGesture(
        center - const Offset(45, 0),
        pointer: 1,
      );
      final b = await tester.startGesture(
        center + const Offset(45, 0),
        pointer: 2,
      );
      await a.moveBy(const Offset(-28, 0));
      await b.moveBy(const Offset(28, 0));
      await tester.pump();
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      final verse = find.text(
        'Versículo de prueba con amor y esperanza para la interfaz.',
      );
      expect(tester.widget<Text>(verse).style!.fontSize, greaterThan(size));
      expect(harness.settings.readingFontSize, size);
      await tester.tap(verse);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tester.widget<Text>(verse).style!.fontSize, size);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );
  testWidgets('paleta y fuente se eligen en desplegables y se conservan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final harness = await pumpBibleApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();

    final palette = find.byKey(const ValueKey<String>('color-palette'));
    expect(
      find.byType(DropdownButtonFormField<AppColorPalette>),
      findsOneWidget,
    );
    await tester.ensureVisible(palette);
    await tester.tap(palette);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terracota').last);
    await tester.pumpAndSettle();
    expect(harness.settings.colorPalette, AppColorPalette.terracotta);

    final font = find.byKey(const ValueKey<String>('reading-font'));
    await tester.ensureVisible(font);
    await tester.pumpAndSettle();
    await tester.tap(font);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Moderna').last);
    await tester.pumpAndSettle();
    expect(harness.settings.readingFont, ReadingFont.modern);
    expect(harness.preferences.getString('settings.reading_font.v1'), 'modern');
    expect(
      harness.preferences.getString('settings.color_palette.v1'),
      'terracotta',
    );

    final preview = tester.widget<Text>(
      find.text('Un momento de calma para leer, comprender y reflexionar.'),
    );
    expect(preview.style?.fontFamily, ReadingFont.modern.family);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    final verse = tester.widget<Text>(
      find.text('Versículo de prueba con amor y esperanza para la interfaz.'),
    );
    expect(verse.style?.fontFamily, ReadingFont.modern.family);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });

  testWidgets(
    'el tamaño se previsualiza sin reconstruir la lectura durante el arrastre',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(Slider));
      await tester.pumpAndSettle();
      final Slider slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged!(27);
      await tester.pump();
      expect(harness.settings.readingFontSize, 19);
      expect(tester.widget<Slider>(find.byType(Slider)).value, 27);
      final preview = tester.widget<Text>(
        find.text('Un momento de calma para leer, comprender y reflexionar.'),
      );
      expect(preview.style?.fontSize, 27);
      slider.onChangeEnd!(27);
      await tester.pumpAndSettle();
      expect(harness.settings.readingFontSize, 27);
      expect(
        harness.preferences.getDouble('settings.reading_font_size.v1'),
        27,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );

  testWidgets(
    'el tamaño no reconstruye los temas y restaura la fuente guardada',
    (tester) async {
      final harness = await pumpBibleApp(
        tester,
        initialPreferences: <String, Object>{
          'settings.reading_font.v1': 'classic',
          'settings.color_palette.v1': 'sage_green',
        },
      );
      expect(harness.settings.readingFont, ReadingFont.classic);
      final ThemeData? theme = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme;
      await harness.settings.setReadingFontSize(25);
      await tester.pumpAndSettle();
      expect(
        identical(
          theme,
          tester.widget<MaterialApp>(find.byType(MaterialApp)).theme,
        ),
        isTrue,
      );
      expect(theme?.extension<ReadingFontTheme>()?.font, ReadingFont.classic);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );
}
