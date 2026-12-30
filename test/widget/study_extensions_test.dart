import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/data/study_repository.dart';
import 'package:biblia/ui/study/practice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_support.dart';

void main() {
  const ref = BibleReference(bookId: 'GEN', chapter: 1, verse: 1);
  const verse = 'Versículo de prueba con amor y esperanza para la interfaz.';
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets(
    'Conserva referencias mutuas, etiquetas, tarjetas y colores al editar',
    (tester) async {
      final app = await pumpBibleApp(tester);
      final study = app.study;
      final other = ref.withVerse(2);
      await study.nameColor(UnderlineColor.green, 'Creación');
      await study.setTags(ref, {'Fe', 'Gracia'});
      await study.saveGroup('', [ref, ref, other]);
      await study.setMemory([ref], true);
      await study.setNote(ref, 'Estudio');
      await study.setUnderline([ref], UnderlineColor.green);
      await study.saveWord('Luz', 'Claridad');
      final data = StudyRepository(app.preferences).load();
      expect(data.meanings[UnderlineColor.green], 'Creación');
      final a = data.annotations[ref]!;
      expect(a.links, {other});
      expect(a.tags, {'Fe', 'Gracia'});
      expect(a.memorize, isTrue);
      expect(a.underline, UnderlineColor.green);
      expect(data.annotations[other]!.links, {ref});
      await study.deleteGroup(study.data.groups.single);
      expect(study.annotationFor(ref).links, isEmpty);
      expect(study.data.annotations.containsKey(other), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeHarness(app);
    },
  );
  testWidgets(
    'Diccionario guarda la cita y permite buscar por significado desde el menú',
    (t) async {
      final app = await pumpBibleApp(t);
      await tap(t, find.text(verse));
      await tap(t, find.text('Acciones'));
      await tap(t, find.text('Diccionario'));
      await tap(t, find.widgetWithText(ActionChip, 'esperanza'));
      await t.enterText(
        find.byType(TextFormField).last,
        'Confianza en el porvenir',
      );
      await tap(t, find.text('Guardar').last);
      expect(app.study.data.wordPassages['esperanza'], [ref]);
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      await tap(t, find.byTooltip('Abrir menú'));
      await tap(t, find.text('Diccionario'));
      await tap(t, find.byTooltip('Buscar en el diccionario'));
      await t.enterText(find.byType(TextField).last, 'PORVENIR');
      await t.pumpAndSettle();
      expect(find.text('esperanza'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, 'vacío');
      await t.pumpAndSettle();
      expect(find.text('esperanza'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      await disposeHarness(app);
    },
  );
  testWidgets('Repaso desde el menú oculta y revela el versículo', (t) async {
    final app = await pumpBibleApp(t);
    await app.study.setMemory([ref], true);
    await tap(t, find.byTooltip('Abrir menú'));
    await tap(t, find.text('Memorizar'));
    for (int level = 1; level <= 4; level++) {
      await tap(t, find.text('Ocultar más palabras'));
      expect(find.text(maskedVerse(verse, level)), findsOneWidget);
    }
    await tap(t, find.text('Ver respuesta'));
    expect(find.text(verse), findsOneWidget);
    await tap(t, find.text('Quitar del repaso'));
    expect(app.study.annotationFor(ref).memorize, isFalse);
    await t.pumpWidget(const SizedBox.shrink());
    await disposeHarness(app);
  });

  testWidgets(
    'Personaliza subrayados, etiqueta y abre un vínculo desde Acciones',
    (t) async {
      final app = await pumpBibleApp(t);
      Future<void> press(String label) => tap(t, find.text(label).last);
      await press(verse);
      await press('Acciones');
      await press('Subrayar');
      await press('Añadir color');
      await press('Verde');
      await t.enterText(find.byType(TextFormField).last, 'Promesas');
      await press('Guardar');
      await press('Verde');
      expect(app.study.data.meanings[UnderlineColor.green], 'Promesas');
      expect(app.study.annotationFor(ref).underline, UnderlineColor.green);
      await press('Etiquetas');
      await t.enterText(find.byType(TextField).last, 'Paz, Fe, paz');
      await press('Guardar');
      expect(app.study.annotationFor(ref).tags, {'Paz', 'Fe'});
      await press('Memorizar');
      expect(app.study.annotationFor(ref).memorize, isTrue);
      await press('Referencias cruzadas');
      await press('Vincular pasaje');
      for (final label in ['Génesis', '1', '2', 'Confirmar']) {
        await tap(
          t,
          find
              .descendant(
                of: find.byType(PassagePickerSheet),
                matching: find.text(label),
              )
              .last,
        );
      }
      await press('Guardar vínculo');
      await press('Génesis 1:2');
      expect(app.reading.highlightedVerse, 2);
      await openTab(t, 'Cuaderno');
      await press('Anotaciones');
      await press('#Fe');
      expect(find.text('Subrayado · Verde · Promesas'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await disposeHarness(app);
    },
  );

  testWidgets(
    'Vínculos abre ambas citas sin duplicarlas y convive con la nota',
    (t) async {
      final app = await pumpBibleApp(t);
      final other = ref.withVerse(2);
      await app.study.setNote(ref, 'Mi nota');
      await app.study.saveGroup('', [ref, other]);
      await t.pumpAndSettle();
      expect(find.byTooltip('Nota de Génesis 1:1'), findsOneWidget);
      await tap(t, find.byTooltip('Vínculos de Génesis 1:1'));
      await tap(t, find.text('Génesis 1:2').last);
      expect(app.reading.highlightedVerse, 2);
      await tap(t, find.byTooltip('Abrir menú'));
      await tap(t, find.text('Vínculos'));
      expect(find.text('Génesis 1:1'), findsOneWidget);
      expect(find.text('Génesis 1:2'), findsOneWidget);
      await tap(t, find.text('Génesis 1:1'));
      expect(app.reading.highlightedVerse, 1);
      await t.pumpWidget(const SizedBox.shrink());
      await disposeHarness(app);
    },
  );
  testWidgets('Busca por libro y texto en ambas pestañas sin tildes', (
    t,
  ) async {
    final app = await pumpBibleApp(t);
    await app.study.setNote(ref, 'Oración escrita');
    await app.study.saveEntry(
      title: 'Estudio personal',
      text: 'Meditación',
      passages: [ref],
    );
    await app.study.saveEntry(
      title: 'Otro estudio',
      text: 'Sin cita',
      passages: [],
    );
    await openTab(t, 'Cuaderno');
    await tap(t, find.byTooltip('Buscar en el cuaderno'));
    Future<void> search(String s) async {
      await t.enterText(find.byType(TextField), s);
      await t.pumpAndSettle();
    }

    await search('meditacion');
    expect(find.text('Estudio personal'), findsOneWidget);
    expect(find.text('Otro estudio'), findsNothing);
    await search('GENESIS');
    expect(find.text('Estudio personal'), findsOneWidget);
    await tap(t, find.text('Anotaciones'));
    expect(find.text('Oración escrita'), findsOneWidget);
    await search('salmos');
    expect(find.text('Oración escrita'), findsNothing);
    await search('oracion');
    expect(find.text('Oración escrita'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await disposeHarness(app);
  });
  testWidgets('Diez colores incluidos los tres originales', (t) async {
    final app = await pumpBibleApp(t);
    for (final c in UnderlineColor.values.skip(3).take(7)) {
      await app.study.nameColor(c, '');
    }
    expect(app.study.data.activeColors, hasLength(10));
    await expectLater(
      app.study.nameColor(UnderlineColor.coral, 'Nuevo'),
      throwsStateError,
    );
    await app.study.nameColor(UnderlineColor.green, null);
    await app.study.nameColor(UnderlineColor.coral, 'Nuevo');
    expect(app.study.data.activeColors, hasLength(10));
    await t.pumpWidget(const SizedBox.shrink());
    await disposeHarness(app);
  });

  test('Recupera pares antiguos sin duplicar el vínculo', () {
    final b = ref.withVerse(2);
    final legacy = StudyData.fromJson(<String, dynamic>{
      'entries': [],
      'annotations': [
        <String, dynamic>{
          'reference': ref.toJson(),
          'links': [b.toJson()],
          'note': 'Anterior',
        },
        <String, dynamic>{
          'reference': b.toJson(),
          'links': [ref.toJson()],
        },
      ],
    });
    expect(legacy.groups.single.verses, {ref, b});
    expect(legacy.annotations[ref]!.note, 'Anterior');
    expect(StudyData.fromJson(legacy.toJson()).groups.single.verses, {ref, b});
  });
  testWidgets('Nombra, amplía y busca grupos sin afectar a los demás', (
    t,
  ) async {
    final app = await pumpBibleApp(t);
    final study = app.study;
    final b = ref.withVerse(2);
    final c = ref.withVerse(3);
    await study.setTags(ref, {'Fe'});
    await study.saveGroup('Fe', [ref, b]);
    await study.saveGroup('Otro tema', [b, c]);
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('Etiquetas de Génesis 1:1'));
    expect(find.text('Fe'), findsOneWidget);
    await tap(t, find.text('Cancelar').last);
    await tap(t, find.byTooltip('Abrir menú'));
    await tap(t, find.text('Vínculos'));
    await tap(t, find.byTooltip('Editar Fe'));
    await t.enterText(find.byType(TextFormField).last, 'Oración');
    await tap(t, find.text('Añadir pasaje'));
    for (final label in ['Génesis', '1', '3', 'Confirmar']) {
      await tap(
        t,
        find
            .descendant(
              of: find.byType(PassagePickerSheet),
              matching: find.text(label),
            )
            .last,
      );
    }
    await tap(t, find.text('Guardar vínculo'));
    final saved = StudyRepository(app.preferences).load();
    expect(saved.groups.singleWhere((g) => g.name == 'Oración').verses, {
      ref,
      b,
      c,
    });
    expect(saved.annotations[c]!.groups, hasLength(2));
    await t.enterText(find.byType(TextField).last, 'ORACION');
    await t.pumpAndSettle();
    expect(find.text('Oración'), findsOneWidget);
    expect(find.text('Otro tema'), findsNothing);
    await study.deleteGroup(
      study.data.groups.firstWhere((g) => g.name == 'Oración'),
    );
    expect(study.annotationFor(b).links, {c});
    expect(study.annotationFor(ref).tags, {'Fe'});
    await t.pumpWidget(const SizedBox.shrink());
    await disposeHarness(app);
  });
}
