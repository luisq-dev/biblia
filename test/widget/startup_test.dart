import 'dart:async';

import 'package:biblia/data/bible_repository.dart';
import 'package:biblia/main.dart' as entrypoint;
import 'package:biblia/state/bible_library.dart';
import 'package:biblia/ui/home/home_shell.dart';
import 'package:biblia/ui/search/search_screen.dart';
import 'package:biblia/ui/favorites/favorites_screen.dart';
import 'package:biblia/ui/startup/app_startup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_support.dart';

class _PendingBibleRepository extends FakeBibleRepository {
  _PendingBibleRepository() : super(result: const BibleLoadResult.empty());

  final ready = Completer<BibleLoadResult>();

  @override
  Future<BibleLoadResult> load() => ready.future;
}

void main() {
  testWidgets('permite usar la app mientras se abre el texto local', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _PendingBibleRepository();
    await tester.pumpWidget(
      AppStartup(
        loadApplication: () => entrypoint.prepareApplication(repository),
      ),
    );
    await tester.pump();
    expect(find.byType(HomeShell), findsOneWidget);
    final loading = find.byWidgetPredicate(
      (widget) =>
          widget is LinearProgressIndicator &&
          widget.semanticsLabel == 'Abriendo el texto bíblico',
    );
    expect(loading, findsOneWidget);
    expect(find.text('Génesis 1'), findsNothing);

    await tester.tap(navigationTab('Favoritos'));
    await tester.pump();
    expect(find.text('Aún no tienes favoritos'), findsOneWidget);
    await tester.tap(navigationTab('Lectura'));
    await tester.pump();

    repository.ready.complete(
      BibleLoadResult(source: BibleSource.bundled, dataset: testDataset()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Génesis 1'), findsOneWidget);
    expect(loading, findsNothing);
  });

  testWidgets(
    'el inicio muestra la lectura sin animación ni cargar otras pestañas',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      // runApp dibuja un warm-up frame: establece primero el reloj de esta prueba.
      await tester.pumpWidget(const SizedBox.shrink());
      entrypoint.main();
      await tester.pump();
      expect(find.textContaining('Cargando'), findsNothing);
      for (
        var attempt = 0;
        attempt < 100 && find.text('Génesis 1').evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      expect(find.byType(HomeShell), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Omitir'), findsNothing);
      final context = tester.element(find.byType(HomeShell));
      final library = context.read<BibleLibrary>();
      expect(library.isReady, isTrue);
      expect(library.dataset!.availableVerseCount, greaterThan(30000));
      expect(library.isSearchPrepared, isFalse);
      expect(find.text('Génesis 1'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('Preparando'), findsNothing);
      expect(find.byType(SearchScreen, skipOffstage: false), findsNothing);
      expect(find.byType(FavoritesScreen, skipOffstage: false), findsNothing);

      await tester.runAsync(() async {
        final engine = await library.prepareSearch();
        expect(engine!.verseCount, library.dataset!.availableVerseCount);
        expect(engine.search('principio').results, isNotEmpty);
      });
      expect(library.isSearchPrepared, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
