import 'package:biblia/data/history_repository.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/state/history_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';

void main() {
  const gen = BibleReference(bookId: 'GEN', chapter: 1);
  const ps = BibleReference(bookId: 'PSA', chapter: 23);
  const mat = BibleReference(bookId: 'MAT', chapter: 1);

  testWidgets(
    'El menú separa las marcas de las consultas y abre el capítulo elegido',
    (t) async {
      final app = await pumpBibleApp(t);
      expect(app.history.recentChapters, isEmpty);
      await app.history.toggleCompleted(gen);
      app.reading.openReference(mat.withVerse(2));
      app.reading.openReference(ps);
      await app.history.toggleCompleted(ps);
      app.reading.openReference(mat);
      await t.pumpAndSettle();
      final saved = HistoryController(HistoryRepository(app.preferences));
      expect(saved.recentChapters, [mat, ps]);
      expect(saved.recentlyCompleted, [ps, gen]);
      saved.dispose();
      await t.tap(find.byTooltip('Abrir menú'));
      await t.pumpAndSettle();
      final drawer = find.byType(Drawer);
      final opened = find.byKey(const ValueKey('Abiertos'));
      final read = find.byKey(const ValueKey('Leídos'));
      await t.scrollUntilVisible(
        opened,
        200,
        scrollable: find
            .descendant(of: drawer, matching: find.byType(Scrollable))
            .first,
      );
      await t.pumpAndSettle();
      Finder row(Finder list, BibleReference r) =>
          find.descendant(of: list, matching: find.text(r.chapterLabel));
      expect(row(read, mat), findsNothing);
      expect(row(read, gen), findsOneWidget);
      expect(row(opened, gen), findsNothing);
      expect(row(opened, mat), findsOneWidget);
      expect(row(opened, ps), findsOneWidget);
      await t.ensureVisible(row(opened, ps));
      await t.pumpAndSettle();
      await t.tap(row(opened, ps));
      await t.pumpAndSettle();
      expect(app.reading.reference, ps);
      expect(app.history.recentChapters, [ps, mat]);
      await app.history.toggleCompleted(ps);
      expect(app.history.recentlyCompleted, [gen]);
      await app.history.clear();
      expect(app.history.recentChapters, isEmpty);
      expect(app.history.recentlyCompleted, [gen]);
      await t.pumpWidget(const SizedBox.shrink());
      await disposeHarness(app);
    },
  );
}
