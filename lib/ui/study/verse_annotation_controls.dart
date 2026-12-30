import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

const underlineLabels = {
  UnderlineColor.gold: 'Dorado',
  UnderlineColor.blue: 'Azul',
  UnderlineColor.rose: 'Rosa',
  UnderlineColor.green: 'Verde',
  UnderlineColor.purple: 'Violeta',
  UnderlineColor.orange: 'Naranja',
  UnderlineColor.teal: 'Turquesa',
  UnderlineColor.red: 'Rojo',
  UnderlineColor.indigo: 'Índigo',
  UnderlineColor.brown: 'Café',
  UnderlineColor.lime: 'Lima',
  UnderlineColor.cyan: 'Celeste',
  UnderlineColor.coral: 'Coral',
  UnderlineColor.plum: 'Ciruela',
  UnderlineColor.graphite: 'Grafito',
};

Color underlinePaint(UnderlineColor color, Brightness brightness) =>
    switch ((color, brightness)) {
      (UnderlineColor.cyan, Brightness.light) => const Color(0xFF007CA4),
      (UnderlineColor.cyan, Brightness.dark) => const Color(0xFF68D4FF),
      (UnderlineColor.coral, Brightness.light) => const Color(0xFFB44636),
      (UnderlineColor.coral, Brightness.dark) => const Color(0xFFFF9A80),
      (UnderlineColor.plum, Brightness.light) => const Color(0xFF932587),
      (UnderlineColor.plum, Brightness.dark) => const Color(0xFFF994EB),
      (UnderlineColor.graphite, Brightness.light) => const Color(0xFF59606B),
      (UnderlineColor.graphite, Brightness.dark) => const Color(0xFFB9C2CF),
      (UnderlineColor.green, Brightness.light) => const Color(0xFF287444),
      (UnderlineColor.green, Brightness.dark) => const Color(0xFF85DC99),
      (UnderlineColor.purple, Brightness.light) => const Color(0xFF753DA6),
      (UnderlineColor.purple, Brightness.dark) => const Color(0xFFD4A1FF),
      (UnderlineColor.orange, Brightness.light) => const Color(0xFFA54500),
      (UnderlineColor.orange, Brightness.dark) => const Color(0xFFFFAF74),
      (UnderlineColor.teal, Brightness.light) => const Color(0xFF006C70),
      (UnderlineColor.teal, Brightness.dark) => const Color(0xFF73DEDC),
      (UnderlineColor.red, Brightness.light) => const Color(0xFFBD2828),
      (UnderlineColor.red, Brightness.dark) => const Color(0xFFFF908D),
      (UnderlineColor.indigo, Brightness.light) => const Color(0xFF4443A8),
      (UnderlineColor.indigo, Brightness.dark) => const Color(0xFFADB3FF),
      (UnderlineColor.brown, Brightness.light) => const Color(0xFF7A4832),
      (UnderlineColor.brown, Brightness.dark) => const Color(0xFFE3B49B),
      (UnderlineColor.lime, Brightness.light) => const Color(0xFF597100),
      (UnderlineColor.lime, Brightness.dark) => const Color(0xFFB8D865),
      (UnderlineColor.gold, Brightness.light) => const Color(0xFF936100),
      (UnderlineColor.gold, Brightness.dark) => const Color(0xFFFFC862),
      (UnderlineColor.blue, Brightness.light) => const Color(0xFF245EB0),
      (UnderlineColor.blue, Brightness.dark) => const Color(0xFF91C4FF),
      (UnderlineColor.rose, Brightness.light) => const Color(0xFFA23266),
      (UnderlineColor.rose, Brightness.dark) => const Color(0xFFFFA1C9),
    };

String colorLabel(StudyData data, UnderlineColor shade) {
  final meaning = data.meanings[shade] ?? '';
  return meaning.isEmpty
      ? underlineLabels[shade]!
      : '${underlineLabels[shade]} · $meaning';
}

Future<void> editColor(BuildContext context, UnderlineColor color) async {
  final study = context.read<StudyController>();
  final removable =
      study.data.meanings.containsKey(color) &&
      color.index >= 3 &&
      !study.data.annotations.values.any((a) => a.underline == color);
  var remove = false;
  var value = study.data.meanings[color] ?? '';
  final result = await showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(underlineLabels[color]!),
      scrollable: true,
      content: TextFormField(
        initialValue: value,
        autofocus: true,
        maxLength: 50,
        decoration: const InputDecoration(
          labelText: 'Significado',
          hintText: 'Ej. Promesas',
        ),
        onChanged: (v) => value = v,
      ),
      actions: [
        if (removable)
          TextButton(
            onPressed: () {
              remove = true;
              Navigator.pop(dialog, '');
            },
            child: const Text('Quitar color'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, value),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
  if (result != null && context.mounted) {
    await saveStudyChange(
      context,
      () => study.nameColor(color, remove ? null : result),
    );
  }
}

Future<bool> saveStudyChange(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron guardar los cambios.')),
      );
    }
    return false;
  }
}

Future<void> chooseUnderline(
  BuildContext context,
  List<BibleReference> references,
) async {
  final study = context.read<StudyController>();
  final selection = await showDialog<({UnderlineColor? color})>(
    context: context,
    builder: (dialogContext) {
      final data = dialogContext.watch<StudyController>().data;
      final colors = data.activeColors.take(StudyData.maxColors).toSet();
      return SimpleDialog(
        title: const Text('Subrayado'),
        children: [
          for (final color in colors)
            ListTile(
              leading: Icon(
                Icons.format_underlined_rounded,
                color: underlinePaint(
                  color,
                  Theme.of(dialogContext).brightness,
                ),
              ),
              title: Text(underlineLabels[color]!),
              subtitle: (data.meanings[color] ?? '').isEmpty
                  ? null
                  : Text(data.meanings[color]!),
              trailing: IconButton(
                tooltip: 'Personalizar ${underlineLabels[color]}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => editColor(dialogContext, color),
              ),
              onTap: () => Navigator.of(dialogContext).pop((color: color)),
            ),
          if (colors.length < StudyData.maxColors)
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Añadir color'),
              subtitle: Text('${colors.length} de 10 colores'),
              onTap: () async {
                final shade = await showDialog<UnderlineColor>(
                  context: dialogContext,
                  builder: (d) => SimpleDialog(
                    title: const Text('Añadir color'),
                    children: [
                      for (final c in UnderlineColor.values.where(
                        (c) => !colors.contains(c),
                      ))
                        ListTile(
                          leading: Icon(
                            Icons.circle,
                            color: underlinePaint(c, Theme.of(d).brightness),
                          ),
                          title: Text(underlineLabels[c]!),
                          onTap: () => Navigator.pop(d, c),
                        ),
                    ],
                  ),
                );
                if (shade != null && dialogContext.mounted) {
                  await editColor(dialogContext, shade);
                }
              },
            ),
          if (colors.length >= StudyData.maxColors)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(
                'Máximo de 10 colores. Para añadir otro, quita un color adicional sin uso desde el lápiz.',
              ),
            ),
          if (references.any(
            (reference) => study.annotationFor(reference).underline != null,
          ))
            ListTile(
              leading: const Icon(Icons.format_clear_rounded),
              title: const Text('Quitar subrayado'),
              onTap: () => Navigator.of(dialogContext).pop((color: null)),
            ),
        ],
      );
    },
  );
  if (selection == null || !context.mounted) return;
  try {
    await study.setUnderline(references, selection.color);
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cambiar el subrayado.')),
      );
    }
  }
}

Future<void> editVerseNote(BuildContext context, BibleReference reference) =>
    showDialog<void>(
      context: context,
      builder: (_) => _VerseNoteDialog(reference: reference),
    );

Future<void> chooseVerseNote(
  BuildContext context,
  List<BibleReference> references,
) async {
  final reference = references.length == 1
      ? references.single
      : await showDialog<BibleReference>(
          context: context,
          builder: (dialogContext) => SimpleDialog(
            title: const Text('Elige un versículo para la nota'),
            children: [
              for (final reference in references)
                ListTile(
                  title: Text(reference.label),
                  onTap: () => Navigator.of(dialogContext).pop(reference),
                ),
            ],
          ),
        );
  if (reference != null && context.mounted) {
    await editVerseNote(context, reference);
  }
}

class _VerseNoteDialog extends StatefulWidget {
  const _VerseNoteDialog({required this.reference});

  final BibleReference reference;

  @override
  State<_VerseNoteDialog> createState() => _VerseNoteDialogState();
}

class _VerseNoteDialogState extends State<_VerseNoteDialog> {
  late final StudyController _study;
  late final TextEditingController _text;
  late final bool _hasNote;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _study = context.read<StudyController>();
    final note = _study.annotationFor(widget.reference).note;
    _hasNote = note.isNotEmpty;
    _text = TextEditingController(text: note);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save(String text) async {
    if (text.length > VerseAnnotation.maxNoteLength) {
      setState(() => _error = 'La nota es demasiado larga.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _study.setNote(widget.reference, text);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar la nota.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Nota · ${widget.reference.label}'),
    scrollable: true,
    content: SizedBox(
      width: 360,
      child: TextField(
        controller: _text,
        enabled: !_saving,
        autofocus: true,
        minLines: 3,
        maxLines: 6,
        maxLength: VerseAnnotation.maxNoteLength,
        decoration: InputDecoration(
          labelText: 'Nota personal',
          errorText: _error,
        ),
      ),
    ),
    actions: [
      if (_hasNote)
        TextButton(
          onPressed: _saving ? null : () => _save(''),
          child: const Text('Borrar nota'),
        ),
      TextButton(
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _saving ? null : () => _save(_text.text),
        child: const Text('Guardar nota'),
      ),
    ],
  );
}
