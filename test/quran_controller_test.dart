import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_controller/models/models.dart';
import 'package:quran_controller/quran_controller.dart';
import 'package:quran_controller/services/services.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final quran = QuranController.instance;
  final requested = <String>[];
  var assetsAvailable = true;

  // In the package's own tests the asset keys lack the `packages/` prefix, so
  // serve the real asset files from disk.
  setUp(() {
    requested.clear();
    assetsAvailable = true;
    binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets',
        (message) async {
      final key = Uri.decodeFull(const StringCodec().decodeMessage(message)!);
      requested.add(key);
      final file = File(key.replaceFirst('packages/quran_controller/', ''));
      if (!assetsAvailable || !file.existsSync()) return null;
      return ByteData.sublistView(file.readAsBytesSync());
    });
    FontLoaderService.resetForTesting();
    VersesService.resetForTesting();
  });

  group('data', () {
    setUp(() => quran.initializing());

    test('has every verse, surah and juz', () {
      expect(QuranController.allVerses, hasLength(6236));
      expect(quran.surahsDetails, hasLength(114));
      expect(quran.surahsDetails.where((s) => s.isMakki), hasLength(86));
      expect(quran.surahsDetails.where((s) => s.isMadani), hasLength(28));
      expect(quran.juzsDetails, hasLength(30));
    });

    test('indexes cover every verse exactly once', () {
      int total(Iterable<List<Verse>> groups) =>
          groups.fold(0, (sum, group) => sum + group.length);
      expect(
          total([
            for (var s = 1; s <= 114; s++)
              quran.gettingVersesBySurahNumber(s).verses!
          ]),
          6236);
      expect(
          total([
            for (var p = 1; p <= 604; p++) quran.gettingVersesByPageNumber(p)
          ]),
          6236);
      expect(
          total([
            for (var j = 1; j <= 30; j++)
              quran.gettingVersesByJuzNumber(j).verses!
          ]),
          6236);
      for (final surah in quran.surahsDetails) {
        expect(quran.gettingVersesBySurahNumber(surah.surahNumber!).verses,
            hasLength(surah.versesCount!));
      }
    });

    test('verses know their font before it is loaded', () {
      final verse = quran.gettingVerseByVerseKey('2:255');
      expect(verse.font, 'QCF_P${verse.pageNumber}');
    });

    test('lookup by key', () {
      expect(quran.gettingVerseByVerseKey('114:6').verseNumber, 6);
      expect(quran.gettingVerseByVerseKeyOrNull('1:8'), isNull);
      expect(() => quran.gettingVerseByVerseKey('1:8'), throwsStateError);
    });

    test('returned lists cannot corrupt the shared data', () {
      final surah = quran.gettingVersesBySurahNumber(1);
      expect(() => surah.verses!.clear(), throwsUnsupportedError);
      expect(() => QuranController.allVerses.clear(), throwsUnsupportedError);
      expect(quran.surahsDetails.first.verses, isEmpty);
    });
  });

  group('Basmala', () {
    setUp(() => quran.initializing());

    test('allVerses holds no synthetic rows', () {
      expect(
          QuranController.allVerses.where((v) => v.verseNumber == 0), isEmpty);
    });

    test('is never added to At-Tawbah', () {
      final surah = quran.gettingVersesBySurahNumber(9, includeBasmala: true);
      expect(surah.verses!.first.verseKey, '9:1');
      expect(surah.verses, hasLength(129));

      final page = quran.gettingVerseByVerseKey('9:1').pageNumber!;
      final onPage =
          quran.gettingVersesByPageNumber(page, includeBasmala: true);
      expect(onPage.map((v) => v.verseKey), isNot(contains('9:0')));
      expect(quran.hasBasmalaHeader(9), isFalse);
    });

    test('is added once to the other 112 surahs, on request only', () {
      for (var s = 1; s <= 114; s++) {
        final expected = s == 1 || s == 9 ? 0 : 1;
        int rows(bool include) => quran
            .gettingVersesBySurahNumber(s, includeBasmala: include)
            .verses!
            .where((v) => v.verseNumber == 0)
            .length;
        expect(rows(true), expected, reason: 'surah $s');
        expect(rows(false), 0, reason: 'surah $s');
      }
      final juzRows = [
        for (var j = 1; j <= 30; j++)
          ...quran.gettingVersesByJuzNumber(j, includeBasmala: true).verses!
      ].where((v) => v.verseNumber == 0);
      expect(juzRows, hasLength(112));
    });
  });

  test('surah names are not swapped by the mirroring of brackets', () {
    // The font has the names of surahs 31, 33, 46 and 60 at { } « and ».
    // Right-to-left text draws each bracket as its mirror image.
    const mirrored = {'{': '}', '}': '{', '«': '»', '»': '«', '[': ']'};
    String drawn(int surah) {
      final glyph = QuranController.instance.getSurahName(surah);
      return mirrored[glyph] ?? glyph;
    }

    expect([1, 31, 33, 46, 60].map(drawn), [']', '{', '}', '«', '»']);
    expect({for (var id = 1; id <= 114; id++) drawn(id)}, hasLength(114));
  });

  group('search', () {
    setUp(() => quran.initializing());

    test('ignores hamza forms and tashkeel', () {
      final plain = quran.searchInstant('ابراهيم');
      expect(plain, isNotEmpty);
      expect(quran.searchInstant('إبراهيم'), plain);
      expect(quran.searchInstant('إِبْرَاهِيم'), plain);
      expect(quran.searchInstant('  إبـراهيم '), plain);
    });

    test('finds Dawud with one or two waws', () {
      expect(quran.searchInstant('داود'), hasLength(16));
      expect(quran.searchInstant('داوود'), hasLength(16));
    });

    test('treats ta marbuta and alef maqsura as their variants', () {
      expect(quran.searchInstant('الصلاة'), isNotEmpty);
      expect(quran.searchInstant('الصلاه'), quran.searchInstant('الصلاة'));
      expect(quran.searchInstant('موسي'), quran.searchInstant('موسى'));
    });

    test('returns nothing for a blank query', () async {
      expect(quran.searchInstant('  '), isEmpty);
      expect(quran.searchInstant('\u064E'), isEmpty);
      expect(await quran.search('ابراهيم'), quran.searchInstant('ابراهيم'));
    });
  });

  group('loading', () {
    test('initializing loads no page font', () async {
      await quran.initializing();
      expect(FontLoaderService.isPageFontLoaded(1), isFalse);
      expect(requested.where((key) => key.contains('QCF_P')), isEmpty);
      expect(requested.where((key) => key.contains('QCF_BSML')), hasLength(1));
    });

    test('initializing twice loads once', () async {
      await Future.wait([quran.initializing(), quran.initializing()]);
      await quran.initializing();
      expect(
          requested.where((key) => key.contains('all_verses')), hasLength(1));
      expect(requested.where((key) => key.contains('QCF_BSML')), hasLength(1));
    });

    test('a failed initialization can be retried', () async {
      assetsAvailable = false;
      await expectLater(quran.initializing(), throwsA(anything));
      expect(QuranController.allVerses, isEmpty);
      assetsAvailable = true;
      await quran.initializing();
      expect(QuranController.allVerses, hasLength(6236));
    });

    test('concurrent requests for a page load its font once', () async {
      final families = await Future.wait([
        FontLoaderService.ensurePageFontLoaded(7),
        FontLoaderService.ensurePageFontLoaded(7),
      ]);
      await FontLoaderService.ensurePageFontsLoaded([7, 7]);
      expect(families, ['QCF_P7', 'QCF_P7']);
      expect(FontLoaderService.isPageFontLoaded(7), isTrue);
      expect(FontLoaderService.isPageFontLoaded(8), isFalse);
      expect(
          requested.where((key) => key.endsWith('QCF_P007.TTF')), hasLength(1));
    });

    test('a failed page font can be retried, with a custom loader', () async {
      await expectLater(
          FontLoaderService.ensurePageFontLoaded(3,
              customFontLoader: (_) async => throw StateError('offline')),
          throwsStateError);
      expect(FontLoaderService.isPageFontLoaded(3), isFalse);

      final pages = <int>[];
      await FontLoaderService.ensurePageFontLoaded(3,
          customFontLoader: (page) async {
        pages.add(page);
        return ByteData.sublistView(
            File('assets/fonts/QCF_P003.TTF').readAsBytesSync());
      });
      expect(pages, [3]);
      expect(FontLoaderService.isPageFontLoaded(3), isTrue);
    });

    test('rejects pages outside 1..604', () {
      expect(FontLoaderService.ensurePageFontLoaded(0), throwsRangeError);
      expect(FontLoaderService.ensurePageFontLoaded(605), throwsRangeError);
    });
  });

  test('VersesByPage survives a JSON round trip', () {
    final page = VersesByPage(font: 'QCF_P1', verses: [
      Verse(verseNumber: 1, verseKey: '1:1', words: ['a']),
    ]);
    final copy = VersesByPage.fromJson(page.toJson());
    expect(copy.font, 'QCF_P1');
    expect(copy.verses.single.verseKey, '1:1');
    expect(copy.verses.single.font, 'QCF_P1');
  });
}
