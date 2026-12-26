import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;

import '../models/models.dart';
import 'font_loader_service.dart';

/// [basmalaVerse] is [Verse] global variable that is have constant value for holding Basmala value to use it whenever.
Verse basmalaVerse = Verse(
    verseNumber: 0,
    textImlaeiSimple: 'بسم الله الرحمن الرحيم',
    words: [
      '\u003B',
      '\u003E',
      '\u003D',
      '\u003C',
    ],
    font: FontLoaderService.basmalaAndSurahsNameFontsFamily);

/// [VersesService] is the most important part in the package.
/// it have many methods and properties
class VersesService {
  static const String _assets = 'packages/quran_controller/assets';

  static Future<void>? _initFuture;
  static List<Verse> _allVerses = const [];
  static List<Surah> _surahsDetails = const [];
  static List<Juz> _juzsDetails = const [];
  static Map<String, Verse> _byKey = const {};
  static Map<int, List<Verse>> _bySurah = const {};
  static Map<int, List<Verse>> _byPage = const {};
  static Map<int, List<Verse>> _byJuz = const {};

  /// The 6,236 verses in Mushaf order, or an empty list before [loadVerses]
  /// completes. The Basmala headers are not verses and are not in it.
  static List<Verse> get allVerses => _allVerses;

  /// The details of the 114 surahs, without their verses.
  static List<Surah> get surahsDetails => _surahsDetails;

  /// The details of the 30 juzs, without their verses.
  static List<Juz> get juzsDetails => _juzsDetails;

  /// Whether a Basmala header belongs above the first verse of [surahNumber].
  ///
  /// False for Al-Fatihah (its first verse is the Basmala) and for At-Tawbah
  /// (which has none).
  static bool hasBasmalaHeader(int surahNumber) =>
      surahNumber != 1 && surahNumber != 9;

  /// Loads the verses and the surah and juz details, once.
  ///
  /// Concurrent and repeated calls share the same load; a failed load is
  /// forgotten, so calling again retries it. No page font is loaded.
  static Future<void> loadVerses() =>
      _initFuture ??= _load().catchError((Object error, StackTrace stack) {
        _initFuture = null;
        Error.throwWithStackTrace(error, stack);
      });

  static Future<void> _load() async {
    final sources = await Future.wait([
      rootBundle.loadString('$_assets/verses/all_verses.json', cache: false),
      rootBundle.loadString('$_assets/surah/surahs.json', cache: false),
      rootBundle.loadString('$_assets/surah/juzs.json', cache: false),
    ]);
    final verses = await compute(_parseVerses, sources[0]);
    final surahs = [
      for (final item in json.decode(sources[1]) as List) Surah.fromJson(item)
    ];
    final juzs = [
      for (final item in json.decode(sources[2]) as List) Juz.fromJson(item)
    ];

    _byKey = Map.unmodifiable({for (final v in verses) v.verseKey!: v});
    _bySurah = _groupBy(verses, (v) => v.surahNumber);
    _byPage = _groupBy(verses, (v) => v.pageNumber!);
    _byJuz = _groupBy(verses, (v) => v.juzNumber!);
    _surahsDetails = List.unmodifiable(surahs);
    _juzsDetails = List.unmodifiable(juzs);
    _allVerses = List.unmodifiable(verses);
  }

  static List<Verse> _parseVerses(String source) => [
        for (final item in json.decode(source) as List)
          _withPageFont(Verse.fromJson(item)),
      ];

  static Verse _withPageFont(Verse verse) =>
      verse..font = FontLoaderService.pageFontFamily(verse.pageNumber!);

  static Map<int, List<Verse>> _groupBy(
      List<Verse> verses, int Function(Verse) keyOf) {
    final groups = <int, List<Verse>>{};
    for (final verse in verses) {
      (groups[keyOf(verse)] ??= []).add(verse);
    }
    return Map.unmodifiable({
      for (final entry in groups.entries)
        entry.key: List<Verse>.unmodifiable(entry.value),
    });
  }

  /// Returns [verses] as is, or with a [basmalaVerse] row (verse number 0)
  /// before each surah start that has a Basmala header.
  static List<Verse> _present(List<Verse>? verses, bool includeBasmala) {
    if (verses == null) return const [];
    if (!includeBasmala) return verses;
    return List.unmodifiable([
      for (final verse in verses) ...[
        if (verse.verseNumber == 1 && hasBasmalaHeader(verse.surahNumber))
          verse.copyWithBasmala(basmalaVerse),
        verse,
      ],
    ]);
  }

  /// The verses of [pageNumber], optionally with Basmala rows.
  static List<Verse> gettingVersesByPageNumber(int pageNumber,
          {bool includeBasmala = false}) =>
      _present(_byPage[pageNumber], includeBasmala);

  /// The verse with this [key], for example `2:255`. Throws a [StateError] if
  /// there is none.
  static Verse gettingVerseByVerseKey(String key) =>
      gettingVerseByVerseKeyOrNull(key) ??
      (throw StateError('No verse with key "$key"'));

  /// The verse with this [key], or null if there is none or the verses are not
  /// loaded yet.
  static Verse? gettingVerseByVerseKeyOrNull(String key) => _byKey[key];

  /// A copy of the details of [surahNumber] that also holds its verses,
  /// optionally with a Basmala row.
  static Surah gettingVersesBySurahNumber(int surahNumber,
      {bool includeBasmala = false}) {
    final details = _surahsDetails[surahNumber - 1];
    return Surah(
      surahNumber: details.surahNumber,
      surahName: details.surahName,
      startPage: details.startPage,
      endPage: details.endPage,
      versesCount: details.versesCount,
      revelationPlace: details.revelationPlace,
      verses: _present(_bySurah[surahNumber], includeBasmala),
    );
  }

  /// A copy of the details of [juzNumber] that also holds its verses,
  /// optionally with Basmala rows.
  static Juz gettingVersesByJuzNumber(int juzNumber,
      {bool includeBasmala = false}) {
    final details = _juzsDetails[juzNumber - 1];
    return Juz(
      juzNumber: details.juzNumber,
      startKey: details.startKey,
      endKey: details.endKey,
      startPage: details.startPage,
      endPage: details.endPage,
      verses: _present(_byJuz[juzNumber], includeBasmala),
    );
  }

  /// Forgets everything that was loaded.
  @visibleForTesting
  static void resetForTesting() {
    _initFuture = null;
    _allVerses = const [];
    _surahsDetails = const [];
    _juzsDetails = const [];
    _byKey = const {};
    _bySurah = const {};
    _byPage = const {};
    _byJuz = const {};
  }
}
