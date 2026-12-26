library;

import 'dart:async';

import 'package:flutter/widgets.dart' show Text, TextStyle;

import 'models/models.dart';
import 'services/services.dart';

/// [_quranController] is a global object from [QuranController] to be used as an instance.
QuranController _quranController = QuranController();

/// [QuranController] the main class for this package, it's contains all properties and methods the user want.
class QuranController {
  /// [instance] an instance of [QuranController] that used to access all properties and methods of this class.
  static QuranController instance = _quranController;

  /// [allVerses] is the unmodifiable List of [Verse] that contains the 6,236 verses after [initializing] completes.
  static List<Verse> get allVerses => VersesService.allVerses;

  /// [surahsDetails] is a List of [Surah] that contains the data that will loaded with [initializing] method.
  List<Surah> get surahsDetails => VersesService.surahsDetails;

  /// [juzsDetails] is a List of [Juz] that contains the data that will loaded with [initializing] method.
  List<Juz> get juzsDetails => VersesService.juzsDetails;

  /// [basmalaText] is string that contains the unicode of Basmala word text.
  ///
  /// Display it above a surah only if [hasBasmalaHeader] is true for it.
  final String basmalaText = '\u00F3';

  /// [surahText] is string that contains the unicode of "Surah" word text.
  final String surahText = '\u005C';

  /// [borderText] is string that contains the unicode of "Border" text (which is the border around the surah name).
  final String borderText = '\u00F2';

  /// [_searchService] is an object from [SearchService] which is used to make searching in the verses.
  static final SearchService _searchService = SearchService();

  /// [basmalaAndSurahsNameFontsFamily] is string that contains the font family for using it in [TextStyle] of [Text].
  final String basmalaAndSurahsNameFontsFamily =
      FontLoaderService.basmalaAndSurahsNameFontsFamily;

  /// [initializing] must complete before anything else in the package is used.
  ///
  /// It loads the verses, the surah and juz details and the small Basmala
  /// font. It does not load page fonts: call
  /// [FontLoaderService.ensurePageFontLoaded] before displaying a page's
  /// verses. Calling it again is free, or retries if it failed.
  Future<void> initializing() => Future.wait([
        FontLoaderService.loadBasmalaAndSurahsNameFonts(),
        VersesService.loadVerses(),
      ]);

  /// Whether a Basmala header belongs above [surahNumber]: every surah except Al-Fatihah (1) and At-Tawbah (9).
  bool hasBasmalaHeader(int surahNumber) =>
      VersesService.hasBasmalaHeader(surahNumber);

  /// [gettingVersesByPageNumber] is a method that getting a List of [Verse] from the [VersesService] class.
  ///
  /// With [includeBasmala], a row with verse number 0 precedes each surah start that has a Basmala header.
  List<Verse> gettingVersesByPageNumber(int pageNumber,
          {bool includeBasmala = false}) =>
      VersesService.gettingVersesByPageNumber(pageNumber,
          includeBasmala: includeBasmala);

  /// [gettingVersesBySurahNumber] is a method that getting [Surah] from the [VersesService] class.
  Surah gettingVersesBySurahNumber(int surahNumber,
          {bool includeBasmala = false}) =>
      VersesService.gettingVersesBySurahNumber(surahNumber,
          includeBasmala: includeBasmala);

  /// [gettingVersesByJuzNumber] is a method that getting [Juz] from the [VersesService] class.
  Juz gettingVersesByJuzNumber(int juzNumber, {bool includeBasmala = false}) =>
      VersesService.gettingVersesByJuzNumber(juzNumber,
          includeBasmala: includeBasmala);

  /// [gettingVerseByVerseKey] is a method that getting specific [Verse] from the [VersesService] class.
  Verse gettingVerseByVerseKey(String key) =>
      VersesService.gettingVerseByVerseKey(key);

  /// Same as [gettingVerseByVerseKey], but returns null if there is no such verse.
  Verse? gettingVerseByVerseKeyOrNull(String key) =>
      VersesService.gettingVerseByVerseKeyOrNull(key);

  /// [searchInstant] returns the verses that contain [text], ignoring tashkeel and spelling variants.
  List<Verse> searchInstant(String text) => _searchService.searchInstant(text);

  /// [search] is the asynchronous form of [searchInstant].
  Future<List<Verse>> search(String text) => _searchService.search(text);

  /// [getSurahName] is a method that returns a unicode string for a specific [Surah] by it's [surahNumber].
  ///
  /// Display it in right-to-left text. There, brackets are drawn mirrored, and
  /// the font has the names of five surahs in the places of brackets.
  String getSurahName(int surahNumber) =>
      String.fromCharCode(_getFontRangeForSurahNumber(surahNumber));

  /// [_getFontRangeForSurahNumber] is a method that returns an integer depends on [surahNumber] which will convert into hex.
  int _getFontRangeForSurahNumber(int surahNumber) {
    // Each of these is the mirror image of the bracket that has the name.
    switch (surahNumber) {
      case 1:
        return 0x5B; // [ is drawn as ]
      case 31:
        return 0x7D; // } is drawn as {
      case 33:
        return 0x7B; // { is drawn as }
      case 46:
        return 0xBB; // » is drawn as «
      case 60:
        return 0xAB; // « is drawn as »
    }
    if (surahNumber >= 2 && surahNumber <= 35) return surahNumber + 92;
    if (surahNumber >= 36 && surahNumber <= 47) return surahNumber + 125;
    if (surahNumber >= 48 && surahNumber <= 56) return surahNumber + 126;
    return surahNumber + 127;
  }
}
