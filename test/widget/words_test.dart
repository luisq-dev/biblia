import 'package:biblia/data/study_repository.dart';
import 'package:flutter/material.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';

void main() {
  testWidgets(
    'vincula versículos, los abre y quita la cita sin borrar la palabra',
    (tester) async {
      final app = await pumpBibleApp(tester);
      final repository = StudyRepository(app.preferences);
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await openTab(tester, 'Palabras');
      await tap(find.text('Añadir palabra'));
      await tester.enterText(find.byType(EditableText).first, 'Haz');
      await tester.enterText(find.byType(EditableText).last, 'Superficie');
      await tap(find.text('Añadir pasaje'));
      Finder inside(String text) => find
          .descendant(
            of: find.byType(PassagePickerSheet),
            matching: find.text(text),
          )
          .last;
      for (final label in ['Génesis', '1', '1', '2', 'Confirmar']) {
        await tap(inside(label));
      }
      await tap(find.text('Guardar'));
      expect(repository.load().wordPassages['Haz'], hasLength(2));
      await tap(find.widgetWithText(ActionChip, 'Génesis 1:1,2'));
      expect(selectedNavigationIndex(tester), 0);
      expect(app.reading.highlightedVerses, {1, 2});
      await openTab(tester, 'Palabras');
      await tap(find.text('Haz'));
      await tap(find.byTooltip('Quitar Génesis 1:1,2'));
      await tap(find.text('Guardar'));
      expect(repository.load().wordPassages, isEmpty);
      expect(repository.load().words, {'Haz': 'Superficie'});
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(app);
    },
  );

  testWidgets('guarda una palabra, completa su significado y la elimina', (
    tester,
  ) async {
    final app = await pumpBibleApp(tester);
    final repository = StudyRepository(app.preferences);
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await openTab(tester, 'Palabras');
    await tap('Añadir palabra');
    await tester.enterText(find.byType(EditableText).first, '  Efod ');
    await tap('Guardar');
    expect(repository.load().words, {'Efod': ''});
    await tap('Efod');
    await tester.enterText(
      find.byType(EditableText).last,
      'Vestidura sacerdotal',
    );
    await tap('Guardar');
    expect(repository.load().words, {'Efod': 'Vestidura sacerdotal'});
    await tap('Efod');
    await tester.tap(find.byTooltip('Eliminar palabra'));
    await tester.pumpAndSettle();
    await tap('Eliminar');
    expect(repository.load().words, isEmpty);
  });
}
