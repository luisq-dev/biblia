import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/reading_progress.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/settings/completed_chapters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';

void main() {
  testWidgets('Filtra, agrupa, edita y abre los versículos de una cita', (
    tester,
  ) async {
    final harness = await pumpBibleApp(tester);
    await openTab(tester, 'Cuaderno');
    await tester.tap(find.byTooltip('Nuevo estudio'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Estudio de prueba',
    );
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Añadir pasaje'));
    final sheet = find.byType(PassagePickerSheet);
    Finder inside(String text) =>
        find.descendant(of: sheet, matching: find.text(text)).last;
    await tap(inside('Génesis'));
    final field = find.descendant(of: sheet, matching: find.byType(TextField));
    await tester.enterText(field, '1');
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet, matching: find.text('2')), findsNothing);
    await tap(inside('1'));
    await tester.enterText(field, '2');
    await tester.pumpAndSettle();
    await tap(inside('2'));
    await tap(find.byTooltip('Borrar filtro'));
    await tap(inside('1'));
    await tap(inside('Confirmar'));
    await tap(find.widgetWithText(InputChip, 'Génesis 1:1,2'));
    await tap(inside('3'));
    await tap(inside('Confirmar'));
    expect(find.widgetWithText(InputChip, 'Génesis 1:1-3'), findsOneWidget);
    await tap(find.text('Guardar estudio'));
    await tap(find.widgetWithText(ActionChip, 'Génesis 1:1-3'));
    expect(harness.reading.highlightedVerses, {1, 2, 3});
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });
  testWidgets('150 salmos en orden inverso se agrupan y filtran por capítulo', (
    tester,
  ) async {
    final harness = await pumpBibleApp(tester);
    await harness.history.restore(
      recent: [],
      progress: ReadingProgress(
        completed: {
          for (int n = 150; n >= 1; n--)
            BibleReference(bookId: 'PSA', chapter: n),
          const BibleReference(bookId: 'GEN', chapter: 1),
        },
      ),
    );
    await tester.tap(find.byTooltip('Ajustes').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Capítulos leídos'), 350);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Capítulos leídos'));
    await tester.pumpAndSettle();
    final view = find.byType(CompletedChapters);
    expect(find.text('150/150'), findsOneWidget);
    expect(find.text('1-150'), findsOneWidget);
    await tester.tap(find.text('Salmos'));
    await tester.pumpAndSettle();
    final scroller = find.descendant(
      of: view,
      matching: find.byType(CustomScrollView),
    );
    final scrollable = find
        .descendant(of: scroller, matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.text('100'),
      280,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    final first = tester.getCenter(find.text('100'));
    final second = tester.getCenter(find.text('101'));
    expect(
      second.dy > first.dy || (second.dy == first.dy && second.dx > first.dx),
      isTrue,
    );
    await tester.enterText(
      find.descendant(of: view, matching: find.byType(TextField)),
      'Salmos 101',
    );
    await tester.pumpAndSettle();
    expect(find.text('100'), findsNothing);
    expect(find.byTooltip('Marcar como no leído'), findsOneWidget);
    await tester.tap(find.byTooltip('Marcar como no leído'));
    await tester.pumpAndSettle();
    expect(harness.history.completedChapters.length, 150);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });
}
