import 'package:biblia/data/models/bible_reference.dart';
import 'package:flutter/foundation.dart';

@immutable
class FavoritePassage {
  const FavoritePassage({
    required this.bookId,
    required this.chapter,
    required this.verse,
    required this.text,
    required this.createdAt,
    this.category,
  });

  final String bookId;
  final int chapter;
  final int? verse;
  final String text;
  final DateTime createdAt;
  final String? category;

  FavoritePassage inCategory(String? category) => FavoritePassage(
    bookId: bookId,
    chapter: chapter,
    verse: verse,
    text: text,
    createdAt: createdAt,
    category: category,
  );

  BibleReference get reference =>
      BibleReference(bookId: bookId, chapter: chapter, verse: verse);

  String get label => reference.label;

  String get id => reference.key;

  Map<String, Object?> toJson() => <String, Object?>{
    'bookId': bookId,
    'chapter': chapter,
    if (verse != null) 'verse': verse,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
    if (category != null) 'category': category,
  };

  factory FavoritePassage.fromJson(Map<String, Object?> json) {
    final Object? bookId = json['bookId'];
    final Object? chapter = json['chapter'];
    final Object? verse = json['verse'];
    final Object? text = json['text'];
    final Object? createdAt = json['createdAt'];
    final Object? category = json['category'];

    if (bookId is! String ||
        bookId.trim().isEmpty ||
        chapter is! int ||
        chapter < 1 ||
        (verse != null && (verse is! int || verse < 1)) ||
        text is! String ||
        createdAt is! String) {
      throw const FormatException('Favorito no válido');
    }

    final DateTime? parsedDate = DateTime.tryParse(createdAt);
    if (parsedDate == null) {
      throw const FormatException('Fecha de favorito no válida');
    }

    return FavoritePassage(
      bookId: bookId.toUpperCase(),
      chapter: chapter,
      verse: verse as int?,
      text: text,
      createdAt: parsedDate,
      category: category is String && category.trim().isNotEmpty
          ? category.trim()
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FavoritePassage &&
          other.bookId == bookId &&
          other.chapter == chapter &&
          other.verse == verse;

  @override
  int get hashCode => Object.hash(bookId, chapter, verse);
}
