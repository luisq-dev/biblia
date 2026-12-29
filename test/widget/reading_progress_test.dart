import 'package:biblia/data/bible_data_parser.dart';
import 'package:biblia/data/bible_repository.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/reading_progress.dart';
import 'package:biblia/data/models/user_backup.dart';
import 'package:biblia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';
import '../state/backup_progress_test.dart' show backupService, firstChapter;

BibleLoadResult longChapter() {
  final data = testBibleMap();
  final book = (data['books'] as List).first as Map<String, Object?>;
  final chapter = (book['chapters'] as List).first as Map<String, Object?>;
  chapter['verses'] = List.generate(
    40,
    (index) =>
        'Texto del versículo ${index + 1} con varias palabras para verificar que se restaura la posición exacta al volver a abrir la aplicación.',
  );
  return BibleLoadResult(
    source: BibleSource.demo,
    dataset: BibleDataParser.parseMap(data),
  );
}

double scrollOffset(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

void main() {
  testWidgets(
    'ajusta la lectura a mitad del capítulo y conserva el versículo',
    (tester) async {
      final harness = await pumpBibleApp(tester, result: longChapter());
      expect(find.textContaining('Texto del versículo 40 '), findsNothing);
      final progress = find.byWidgetPredicate(
        (widget) =>
            widget is LinearProgressIndicator &&
            widget.semanticsLabel == 'Avance del capítulo',
      );
      expect(tester.widget<LinearProgressIndicator>(progress).value, 0);
      await tester.drag(find.byType(Scrollbar).first, const Offset(0, -900));
      await tester.pumpAndSettle();
      final anchor = harness.history.position!.reference;
      expect(anchor.verse, greaterThan(1));
      expect(
        tester.widget<LinearProgressIndicator>(progress).value,
        greaterThan(0),
      );

      await tester.tap(find.byTooltip('Ajustar lectura'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Amplio'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aumentar tamaño del texto'));
      await tester.pumpAndSettle();
      expect(harness.settings.readingSpacing, ReadingSpacing.wide);
      expect(harness.settings.readingFontSize, 20);
      expect(
        harness.preferences.getString('settings.reading_spacing.v1'),
        'wide',
      );
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(harness.history.position!.reference, anchor);
      final text = tester.widget<Text>(
        find.textContaining(
          'Texto del versículo ${anchor.verse} con varias palabras',
        ),
      );
      expect(text.style?.height, ReadingSpacing.wide.height);
      expect(text.style?.fontSize, 20);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );

  testWidgets(
    'marca capítulos desde lectura y permite desmarcarlos en ajustes',
    (tester) async {
      final harness = await pumpBibleApp(tester);
      await tester.tap(find.byTooltip('Marcar capítulo como leído'));
      await tester.pumpAndSettle();
      expect(harness.history.isCompleted(firstChapter), isTrue);
      expect(find.byTooltip('Marcar como no leído'), findsOneWidget);
      expect(find.text('Marcado como leído'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Capítulos leídos'), 350);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Capítulos leídos'));
      await tester.pumpAndSettle();
      expect(find.text('Génesis'), findsOneWidget);
      await tester.tap(find.byTooltip('Marcar como no leído'));
      await tester.pumpAndSettle();
      expect(harness.history.completedChapters, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );

  testWidgets('el pie permite navegar sin repetir el botón de capítulo leído', (
    tester,
  ) async {
    final harness = await pumpBibleApp(tester);
    final next = find.widgetWithText(FilledButton, 'Capítulo 2');
    await tester.scrollUntilVisible(
      next,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Marcar capítulo como leído'), findsNothing);
    expect(find.byTooltip('Marcar capítulo como leído'), findsOneWidget);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(harness.reading.reference?.chapter, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeHarness(harness);
  });

  testWidgets(
    'reabrir conserva el versículo y el desplazamiento exacto sin animación',
    (tester) async {
      final result = longChapter();
      var harness = await pumpBibleApp(tester, result: result);
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -950),
      );
      await tester.pumpAndSettle();
      final before = scrollOffset(tester);
      expect(before, greaterThan(500));
      final saved = harness.history.position!;
      expect(saved.reference.verse, greaterThan(1));
      final preferences = <String, Object>{
        for (final key in harness.preferences.getKeys())
          key: harness.preferences.get(key)!,
      };
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
      harness = await pumpBibleApp(
        tester,
        result: result,
        initialPreferences: preferences,
      );
      expect(scrollOffset(tester), closeTo(before, 0.5));
      expect(harness.history.position!.reference, saved.reference);
      expect(harness.history.position!.offset, closeTo(saved.offset, 0.5));
      expect(harness.reading.highlightedVerse, isNull);
      expect(harness.history.completedChapters, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );

  testWidgets(
    'importar una posición en el mismo capítulo también la restaura',
    (tester) async {
      final harness = await pumpBibleApp(tester, result: longChapter());
      final service = backupService(harness);
      final snapshot = service.snapshot();
      final backup = UserBackup(
        settings: snapshot.settings,
        favorites: snapshot.favorites,
        history: snapshot.history,
        progress: ReadingProgress(
          position: const ReadingPosition(
            reference: BibleReference(bookId: 'GEN', chapter: 1, verse: 12),
            offset: 13.5,
          ),
        ),
      );
      await service.restore(backup);
      await tester.pumpAndSettle();
      expect(scrollOffset(tester), greaterThan(500));
      expect(harness.history.position!.reference.verse, 12);
      expect(harness.history.position!.offset, closeTo(13.5, 0.5));
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(harness);
    },
  );
}
