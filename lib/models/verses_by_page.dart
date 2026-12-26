import '../services/services.dart';
import 'models.dart';

/// [VersesByPage] which is the model class that responsible on all details of Quran Surahs of exact page.
class VersesByPage {
  List<Verse> _verses;

  /// [font] is the variable that holding the value of font family of all page's verses.
  String? font;

  /// The verses of the page, each with the font family that renders it.
  ///
  /// These are copies: the verses given to this object are never changed.
  List<Verse> get verses => [
        for (final verse in _verses)
          verse.copyWith(
            font: verse.verseNumber == 0
                ? FontLoaderService.basmalaAndSurahsNameFontsFamily
                : font,
          ),
      ];

  /// [verses] the setter that settings the verses of exact page number.
  set verses(List<Verse> value) {
    _verses = value;
  }

  /// the main constructor of [VersesByPage] class.
  VersesByPage({List<Verse>? verses, this.font}) : _verses = verses ?? [];

  /// [VersesByPage.fromJson] is a named constructor that convert a [Map] into [VersesByPage] class object.
  VersesByPage.fromJson(Map<String, dynamic> data)
      : _verses = [
          for (final item in data['verses'] ?? const []) Verse.fromJson(item)
        ],
        font = data['font'];

  /// [toJson] is a method that convert all variables of [VersesByPage] class into a [Map].
  Map<String, dynamic> toJson() => {
        'verses': [for (final verse in _verses) verse.toJson()],
        'font': font,
      };
}
