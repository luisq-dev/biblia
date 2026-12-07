import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Color underlinePaint(UnderlineColor color, Brightness brightness) =>
    switch ((color, brightness)) {
      (UnderlineColor.gold, Brightness.light) => const Color(0xFF936100),
      (UnderlineColor.gold, Brightness.dark) => const Color(0xFFFFC862),
      (UnderlineColor.blue, Brightness.light) => const Color(0xFF245EB0),
      (UnderlineColor.blue, Brightness.dark) => const Color(0xFF91C4FF),
      (UnderlineColor.rose, Brightness.light) => const Color(0xFFA23266),
      (UnderlineColor.rose, Brightness.dark) => const Color(0xFFFFA1C9),
    };

Future<void> chooseUnderline(
  BuildContext context,
  List<BibleReference> references,
) async {
  final study = context.read<StudyController>();
  final selection = await showDialog<({UnderlineColor? color})>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: const Text('Subrayado'),
      children: [
        for (final (color, label) in [
          (UnderlineColor.gold, 'Dorado'),
          (UnderlineColor.blue, 'Azul'),
          (UnderlineColor.rose, 'Rosa'),
        ])
          ListTile(
            leading: Icon(
              Icons.format_underlined_rounded,
              color: underlinePaint(color, Theme.of(dialogContext).brightness),
            ),
            title: Text(label),
            onTap: () => Navigator.of(dialogContext).pop((color: color)),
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
    ),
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
