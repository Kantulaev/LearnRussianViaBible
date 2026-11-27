import 'models/bible_models.dart';

/// Tiny embedded offline starter seed (~2 KB) containing Genesis 1:1–5
/// in English (BSB) and Russian (rus_syn) so first launch works immediately
/// even with zero internet connectivity.
abstract final class StarterSeed {
  static const String defaultBridgeId = 'BSB';
  static const String defaultTargetId = 'rus_syn';

  static const List<BibleTranslation> defaultTranslations = [
    BibleTranslation(
      id: 'BSB',
      name: 'Berean Standard Bible',
      englishName: 'Berean Standard Bible',
      shortName: 'BSB',
      language: 'eng',
      languageName: 'English',
      languageEnglishName: 'English',
      numberOfBooks: 66,
      totalNumberOfChapters: 1189,
      totalNumberOfVerses: 31102,
      licenseUrl: 'https://berean.bible/',
      simpleCompleteTranslationApiLink: '/api/BSB/complete.simple.json',
      listOfBooksApiLink: '/api/BSB/books.json',
    ),
    BibleTranslation(
      id: 'rus_syn',
      name: 'Синодальный перевод',
      englishName: 'Russian Synodal Bible',
      shortName: 'SYN',
      language: 'rus',
      languageName: 'Русский',
      languageEnglishName: 'Russian',
      numberOfBooks: 66,
      totalNumberOfChapters: 1189,
      totalNumberOfVerses: 31102,
      licenseUrl: 'https://ebible.org/Scriptures/details.php?id=russyn',
      simpleCompleteTranslationApiLink: '/api/rus_syn/complete.simple.json',
      listOfBooksApiLink: '/api/rus_syn/books.json',
    ),
  ];

  static List<BibleBook> defaultBooksFor(String translationId) {
    final isRus = translationId.startsWith('rus');
    return [
      BibleBook(
        id: 'GEN',
        translationId: translationId,
        name: isRus ? 'Бытие' : 'Genesis',
        commonName: isRus ? 'Бытие' : 'Genesis',
        shortName: isRus ? 'Быт' : 'Gen',
        order: 1,
        numberOfChapters: 50,
      ),
      BibleBook(
        id: 'PSA',
        translationId: translationId,
        name: isRus ? 'Псалтирь' : 'Psalms',
        commonName: isRus ? 'Псалтирь' : 'Psalms',
        shortName: isRus ? 'Пс' : 'Psa',
        order: 19,
        numberOfChapters: 150,
      ),
      BibleBook(
        id: 'MAT',
        translationId: translationId,
        name: isRus ? 'От Матфея' : 'Matthew',
        commonName: isRus ? 'Матфей' : 'Matthew',
        shortName: isRus ? 'Мф' : 'Mat',
        order: 40,
        numberOfChapters: 28,
      ),
      BibleBook(
        id: 'JHN',
        translationId: translationId,
        name: isRus ? 'От Иоанна' : 'John',
        commonName: isRus ? 'Иоанн' : 'John',
        shortName: isRus ? 'Ин' : 'Jhn',
        order: 43,
        numberOfChapters: 21,
      ),
    ];
  }

  static BibleChapter? getGenesisStarterChapter(String translationId) {
    if (translationId == 'rus_syn' || translationId.startsWith('rus')) {
      return const BibleChapter(
        translationId: 'rus_syn',
        bookId: 'GEN',
        bookName: 'Бытие',
        chapterNumber: 1,
        source: BibleDataSource.starterSeed,
        verses: [
          BibleVerse(
            bookId: 'GEN',
            chapterNumber: 1,
            number: 1,
            text: 'В начале сотворил Бог небо и землю.',
          ),
          BibleVerse(
            bookId: 'GEN',
            chapterNumber: 1,
            number: 2,
            text:
                'Земля же была безвидна и пуста, и тьма над бездною, и Дух Божий носился над водою.',
          ),
          BibleVerse(
            bookId: 'GEN',
            chapterNumber: 1,
            number: 3,
            text: 'И сказал Бог: да будет свет. И стал свет.',
          ),
          BibleVerse(
            bookId: 'GEN',
            chapterNumber: 1,
            number: 4,
            text:
                'И увидел Бог свет, что он хорош, и отделил Бог свет от тьмы.',
          ),
          BibleVerse(
            bookId: 'GEN',
            chapterNumber: 1,
            number: 5,
            text:
                'И назвал Бог свет днем, а тьму ночью. И был вечер, и было утро: день один.',
          ),
        ],
      );
    }

    return BibleChapter(
      translationId: translationId,
      bookId: 'GEN',
      bookName: 'Genesis',
      chapterNumber: 1,
      source: BibleDataSource.starterSeed,
      verses: const [
        BibleVerse(
          bookId: 'GEN',
          chapterNumber: 1,
          number: 1,
          text: 'In the beginning God created the heavens and the earth.',
        ),
        BibleVerse(
          bookId: 'GEN',
          chapterNumber: 1,
          number: 2,
          text:
              'Now the earth was formless and void, and darkness was over the surface of the deep. And the Spirit of God was hovering over the surface of the waters.',
        ),
        BibleVerse(
          bookId: 'GEN',
          chapterNumber: 1,
          number: 3,
          text: 'And God said, "Let there be light," and there was light.',
        ),
        BibleVerse(
          bookId: 'GEN',
          chapterNumber: 1,
          number: 4,
          text:
              'And God saw that the light was good, and He separated the light from the darkness.',
        ),
        BibleVerse(
          bookId: 'GEN',
          chapterNumber: 1,
          number: 5,
          text:
              'God called the light "day," and the darkness He called "night." And there was evening, and there was morning—the first day.',
        ),
      ],
    );
  }
}
