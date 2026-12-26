## 1.6.4
* This is the first released version for this package
* There are no changes log

## 1.6.5
* Add more detail to the `description` field of `pubspec.yaml`
* Makes the website is reachable via "HEAD" requests.
* Providing good documentation for library, classes, functions, and other API elements.
* Dart Formatting

## 1.6.6
* Makes the website is reachable via "HEAD" requests.
* Dart Formatting
* changes in README.md

## 1.6.7
* Changes the Example project
* Fix a bug with verses word.

## 1.6.8
* Added `versesCount` property to the Surah class model.

## 1.6.9
* Fix `basmalaVerse` word list sequence.
* Separate `QuranSurahView` in Example app to 3 named constructors [`bySurah`, `byJuz`, `byVerse`].
* Add full support for `QuranSurahView.byJuz` in Example App.

## 2.0.0
* **Fix:** no Basmala is ever added before Surah At-Tawbah (9).
* **Fix:** `getSurahName` returned the names of surahs 31 and 33, and of 46 and 60, in each other's place when displayed in right-to-left text.
* **Breaking:** page fonts are no longer loaded by `initializing()`. Call `FontLoaderService.ensurePageFontLoaded(pageNumber)` before displaying a page's verses. Added `ensurePageFontsLoaded`, `isPageFontLoaded` and an optional `customFontLoader`.
* **Breaking:** `allVerses` holds only the 6,236 verses, without Basmala rows (verse number 0). Pass `includeBasmala: true` to the page, surah and juz getters to get them.
* **Breaking:** the lists returned by the package are unmodifiable, and `allVerses`, `surahsDetails` and `juzsDetails` can no longer be assigned.
* **Breaking:** removed `SearchService.timer`.
* All verses load from one `all_verses.json` file; lookups by key, surah, page and juz are indexed. `initializing()` can be called again safely.
* Search is immediate (`searchInstant`) and ignores tashkeel, tatweel, hamza forms, `ة`/`ه` and `ى`/`ي`.
* Added `gettingVerseByVerseKeyOrNull`, `hasBasmalaHeader`, `Surah.revelationPlace`, `Surah.isMakki` and `Surah.isMadani`.
* Fix `VersesByPage.fromJson` and `VersesByPage.toJson`.
* Added unit tests.
