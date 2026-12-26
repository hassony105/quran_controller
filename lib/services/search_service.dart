import '../models/verse.dart';
import 'verses_service.dart';

/// [SearchService] A class that responsible on searching in Quran verses text.
class SearchService {
  static final RegExp _marks = RegExp('[\u064B-\u065F\u0670\u0640]');
  static final RegExp _alefs = RegExp('[أإآٱ]');
  static final RegExp _spaces = RegExp(r'\s+');

  static List<Verse>? _indexedVerses;
  static List<String> _indexedTexts = const [];

  /// Folds the spelling differences that should not affect a search: tashkeel,
  /// tatweel, the forms of alef, ta marbuta and alef maqsura.
  static String normalize(String text) => text
      .replaceAll(_marks, '')
      .replaceAll(_alefs, 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(_spaces, ' ')
      .trim();

  /// The verses whose text contains [query], in Mushaf order.
  ///
  /// Empty for a blank query, or before the verses are loaded.
  List<Verse> searchInstant(String query) {
    // The dataset spells the name with two waws; people usually type one.
    final needle = normalize(query).replaceAll('داود', 'داوود');
    if (needle.isEmpty) return const [];
    final verses = VersesService.allVerses;
    if (!identical(verses, _indexedVerses)) {
      _indexedTexts = [
        for (final verse in verses) normalize(verse.textImlaeiSimple ?? ''),
      ];
      _indexedVerses = verses;
    }
    return [
      for (var i = 0; i < verses.length; i++)
        if (_indexedTexts[i].contains(needle)) verses[i],
    ];
  }

  /// Same as [searchInstant], for callers that expect a [Future].
  Future<List<Verse>> search(String query) async => searchInstant(query);
}
