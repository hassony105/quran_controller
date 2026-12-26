import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show ByteData, FontLoader, rootBundle;

/// Supplies the bytes of a page font from somewhere other than the bundled
/// assets, for example a download cache in a slim mobile build.
typedef PageFontLoader = Future<ByteData> Function(int page);

/// [FontLoaderService] is responsible for the process of loading fonts from Assets.
///
/// The 604 page fonts weigh about 91 MB, so they are never loaded up front:
/// call [ensurePageFontLoaded] right before a page's verses are displayed.
class FontLoaderService {
  /// The number of Quran pages, and so of page fonts.
  static const int pageCount = 604;

  /// [basmalaAndSurahsNameFontsFamily] is a static const variable that contains the constant value of the Basmala, Border and "Surah" word font family.
  static const String basmalaAndSurahsNameFontsFamily = 'QCF_BSML.TTF';

  static const String _fontsPath = 'packages/quran_controller/assets/fonts';

  static final Set<int> _loadedPages = {};
  static final Map<int, Future<void>> _inFlight = {};
  static bool _bsmlLoaded = false;
  static Future<void>? _bsmlInFlight;

  final int _pageNumber;

  /// [fontFamily] is a final variable that contains the value of the Quran page number Font which loaded from assets.
  final String fontFamily;

  /// [FontLoaderService] Constructor which takes one required variable [pageNumber].
  FontLoaderService({required int pageNumber})
      : _pageNumber = pageNumber,
        fontFamily = pageFontFamily(pageNumber);

  /// [loadFonts] loads the font of this page, once.
  Future<void> loadFonts() => ensurePageFontLoaded(_pageNumber);

  /// The font family that renders the verses of [pageNumber].
  static String pageFontFamily(int pageNumber) => 'QCF_P$pageNumber';

  /// Whether the font of [pageNumber] is ready to use.
  static bool isPageFontLoaded(int pageNumber) =>
      _loadedPages.contains(pageNumber);

  /// Loads the font of [pageNumber] if needed and returns its font family.
  ///
  /// Concurrent calls for the same page share one load. A failed load is
  /// forgotten, so calling again retries it.
  static Future<String> ensurePageFontLoaded(
    int pageNumber, {
    PageFontLoader? customFontLoader,
  }) async {
    RangeError.checkValueInInterval(pageNumber, 1, pageCount, 'pageNumber');
    if (!_loadedPages.contains(pageNumber)) {
      await (_inFlight[pageNumber] ??=
          _loadPageFont(pageNumber, customFontLoader));
    }
    return pageFontFamily(pageNumber);
  }

  /// Loads the fonts of all [pageNumbers] that are not loaded yet.
  static Future<void> ensurePageFontsLoaded(
    Iterable<int> pageNumbers, {
    PageFontLoader? customFontLoader,
  }) =>
      Future.wait([
        for (final page in pageNumbers.toSet())
          ensurePageFontLoaded(page, customFontLoader: customFontLoader),
      ]);

  static Future<void> _loadPageFont(
      int pageNumber, PageFontLoader? customFontLoader) async {
    try {
      final number = '$pageNumber'.padLeft(3, '0');
      final bytes = customFontLoader != null
          ? customFontLoader(pageNumber)
          : rootBundle.load('$_fontsPath/QCF_P$number.TTF');
      await (FontLoader(pageFontFamily(pageNumber))..addFont(bytes)).load();
      _loadedPages.add(pageNumber);
    } finally {
      _inFlight.remove(pageNumber);
    }
  }

  /// [loadBasmalaAndSurahsNameFonts] loads the Basmala & Surahs names font (about 303 KB), once.
  static Future<void> loadBasmalaAndSurahsNameFonts() async {
    if (_bsmlLoaded) return;
    await (_bsmlInFlight ??= _loadBsml());
  }

  static Future<void> _loadBsml() async {
    try {
      final bytes =
          rootBundle.load('$_fontsPath/$basmalaAndSurahsNameFontsFamily');
      await (FontLoader(basmalaAndSurahsNameFontsFamily)..addFont(bytes))
          .load();
      _bsmlLoaded = true;
    } finally {
      _bsmlInFlight = null;
    }
  }

  /// Forgets which fonts were loaded.
  @visibleForTesting
  static void resetForTesting() {
    _loadedPages.clear();
    _inFlight.clear();
    _bsmlLoaded = false;
    _bsmlInFlight = null;
  }
}
