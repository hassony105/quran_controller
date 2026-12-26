import 'package:material_ui/material_ui.dart';
import 'package:quran_controller/models/models.dart';
import 'package:quran_controller/quran_controller.dart';
import 'package:quran_controller/services/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await QuranController.instance.initializing();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      // Other views to try:
      // home: QuranSearchView(),
      // home: QuranVersesView.byJuz(juzNumber: 1),
      home: QuranVersesView.bySurah(surahNumber: 18),
    ),
  );
}

/// Shows the verses of one surah or one juz in the Uthmani script.
class QuranVersesView extends StatelessWidget {
  final int? surahNumber;
  final int? juzNumber;

  const QuranVersesView.bySurah({required int this.surahNumber, super.key})
    : juzNumber = null;

  const QuranVersesView.byJuz({required int this.juzNumber, super.key})
    : surahNumber = null;

  @override
  Widget build(BuildContext context) {
    final quran = QuranController.instance;
    final surah = surahNumber;
    // Basmala rows come from the package, which knows that At-Tawbah has none.
    final verses = surah != null
        ? quran.gettingVersesBySurahNumber(surah, includeBasmala: true).verses!
        : quran
              .gettingVersesByJuzNumber(juzNumber!, includeBasmala: true)
              .verses!;
    final headerStyle = TextStyle(
      color: Colors.white,
      fontFamily: quran.basmalaAndSurahsNameFontsFamily,
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.blue,
          centerTitle: true,
          title: surah == null
              ? Text('$juzNumber', style: const TextStyle(color: Colors.white))
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      quran.borderText,
                      style: headerStyle.copyWith(fontSize: 35),
                    ),
                    Text(
                      quran.surahText + quran.getSurahName(surah),
                      style: headerStyle,
                    ),
                  ],
                ),
        ),
        body: ListView.builder(
          itemCount: verses.length,
          itemBuilder: (context, index) => VerseTile(verse: verses[index]),
        ),
      ),
    );
  }
}

/// Shows one verse, loading the font of its page on demand.
class VerseTile extends StatefulWidget {
  final Verse verse;

  const VerseTile({required this.verse, super.key});

  @override
  State<VerseTile> createState() => _VerseTileState();
}

class _VerseTileState extends State<VerseTile> {
  // The Basmala font is already loaded by QuranController.initializing().
  late final Future<void> _font = widget.verse.verseNumber == 0
      ? Future.value()
      : FontLoaderService.ensurePageFontLoaded(widget.verse.pageNumber!);

  @override
  Widget build(BuildContext context) {
    final verse = widget.verse;
    return Card(
      margin: const EdgeInsets.all(10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FutureBuilder<void>(
          future: _font,
          builder: (context, snapshot) {
            final ready =
                snapshot.connectionState == ConnectionState.done &&
                !snapshot.hasError;
            return Text(
              ready ? verse.fullVerse! : verse.textImlaeiSimple!,
              textAlign: verse.verseNumber == 0
                  ? TextAlign.center
                  : TextAlign.start,
              style: TextStyle(
                fontSize: 25,
                fontFamily: ready ? verse.font : null,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Searches the verses as the user types.
class QuranSearchView extends StatefulWidget {
  const QuranSearchView({super.key});

  @override
  State<QuranSearchView> createState() => _QuranSearchViewState();
}

class _QuranSearchViewState extends State<QuranSearchView> {
  List<Verse> _verses = const [];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TextField(
                onChanged: (value) => setState(
                  () => _verses = QuranController.instance.searchInstant(value),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _verses.length,
                  itemBuilder: (context, index) =>
                      Text(_verses[index].textImlaeiSimple!),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
