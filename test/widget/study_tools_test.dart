import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/data/study_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';

void main() {
  const firstVerse = BibleReference(bookId: 'GEN', chapter: 1, verse: 1);
  testWidgets('ordena las anotaciones y filtra por nota o color', (
    tester,
  ) async {
    final app = await pumpBibleApp(tester);
    final second = firstVerse.withVerse(2);
    await app.study.setUnderline([second], UnderlineColor.rose);
    await app.study.setNote(firstVerse, 'Mi nota');
    await openTab(tester, 'Cuaderno');
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Anotaciones');
    expect(
      tester.getTopLeft(find.text('Génesis 1:1')).dy,
      lessThan(tester.getTopLeft(find.text('Génesis 1:2')).dy),
    );
    await tap('Con nota');
    expect(find.text('Mi nota'), findsOneWidget);
    expect(find.text('Génesis 1:2'), findsNothing);
    await tap('Rosa');
    expect(find.text('Mi nota'), findsNothing);
    expect(find.text('Subrayado · Rosa'), findsOneWidget);
    await tap('Azul');
    await tap('Sin resultados. Ver todas');
    expect(find.text('Mi nota'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(app);
  });

  const verseText =
      'Versículo de prueba con amor y esperanza para la interfaz.';

  testWidgets('subraya un versículo y lo reúne con su nota en el cuaderno', (
    tester,
  ) async {
    final harness = await pumpBibleApp(tester);
    await tester.tap(find.text(verseText));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subrayar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Azul'));
    await tester.pumpAndSettle();
    expect(
      harness.study.annotationFor(firstVerse).underline,
      UnderlineColor.blue,
    );

    await tester.tap(find.text('Nota personal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Recordar este pasaje.');
    await tester.tap(find.text('Guardar nota'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    final renderedVerse = tester.widget<Text>(find.text(verseText));
    expect(renderedVerse.style?.decoration, TextDecoration.underline);
    expect(find.byTooltip('Nota de Génesis 1:1'), findsOneWidget);

    await openTab(tester, 'Cuaderno');
    await tester.tap(find.text('Anotaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Recordar este pasaje.'), findsOneWidget);
    expect(
      StudyRepository(harness.preferences).load().annotations[firstVerse]?.note,
      'Recordar este pasaje.',
    );
    await tester.tap(find.text('Génesis 1:1'));
    await tester.pumpAndSettle();
    expect(harness.reading.highlightedVerse, 1);
    await disposeHarness(harness);
  });

  testWidgets(
    'crea un estudio con el pasaje seleccionado y permite volver a él',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      await tester.tap(find.text(verseText));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Acciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Añadir al cuaderno'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Estudio sobre la esperanza');
      await tester.enterText(fields.at(1), 'Preparar una reflexión.');
      expect(find.widgetWithText(InputChip, 'Génesis 1:1'), findsOneWidget);
      await tester.ensureVisible(find.text('Guardar estudio'));
      await tester.tap(find.text('Guardar estudio'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();

      await openTab(tester, 'Cuaderno');
      expect(find.text('Estudio sobre la esperanza'), findsOneWidget);
      expect(find.text('Preparar una reflexión.'), findsOneWidget);
      await tester.tap(find.widgetWithText(ActionChip, 'Génesis 1:1'));
      await tester.pumpAndSettle();
      expect(harness.reading.reference, firstVerse.chapterReference());
      expect(harness.reading.highlightedVerse, 1);
      await disposeHarness(harness);
    },
  );

  testWidgets(
    'el modo sin distracciones recupera los controles al tocar el texto',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      await tester.tap(find.byTooltip('Modo sin distracciones'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byTooltip('Elegir capítulo'), findsNothing);
      await tester.tap(find.text(verseText));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byTooltip('Elegir capítulo'), findsOneWidget);
      expect(find.text('Acciones'), findsNothing);
      await disposeHarness(harness);
    },
  );

  testWidgets(
    'busca favoritos por referencia, texto o categoría y cambia el orden',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      const laterVerse = BibleReference(bookId: 'MAT', chapter: 1, verse: 1);
      await harness.favorites.toggle(
        reference: firstVerse,
        text: 'Texto con canción',
      );
      await harness.favorites.toggle(
        reference: laterVerse,
        text: 'Segundo texto',
      );
      await harness.favorites.moveToCategory(firstVerse, 'Oración');
      await openTab(tester, 'Favoritos');
      await tester.tap(find.byTooltip('Buscar favoritos'));
      await tester.pumpAndSettle();
      for (final query in ['genesis 1:1', 'cancion', 'oracion']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(find.text('Génesis 1:1'), findsOneWidget);
        expect(find.text('Mateo 1:1'), findsNothing);
      }
      await tester.tap(find.byTooltip('Cerrar búsqueda de favoritos'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Mateo 1:1')).dy,
        lessThan(tester.getTopLeft(find.text('Génesis 1:1')).dy),
      );
      await tester.tap(find.byTooltip('Más acciones'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(
          of: find.text('Orden bíblico'),
          matching: find.byWidgetPredicate(
            (widget) => widget is CheckedPopupMenuItem,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Génesis 1:1')).dy,
        lessThan(tester.getTopLeft(find.text('Mateo 1:1')).dy),
      );
      await disposeHarness(harness);
    },
  );
}
