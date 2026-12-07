import 'package:flutter/material.dart';

/// Returns null on dismissal and an empty string for an uncategorized favorite.
Future<String?> showFavoriteCategoryPicker(
  BuildContext context, {
  required String title,
  required List<String> categories,
  String? current,
}) => showDialog<String>(
  context: context,
  builder: (dialogContext) => SimpleDialog(
    title: Text(title),
    children: [
      for (final category in [...categories, ''])
        ListTile(
          title: Text(category.isEmpty ? 'Sin categoría' : category),
          selected: current == category,
          trailing: current == category ? const Icon(Icons.check) : null,
          onTap: () => Navigator.of(dialogContext).pop(category),
        ),
    ],
  ),
);
