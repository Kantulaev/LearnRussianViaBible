import 'bolls_api_client.dart';
import 'models/bible_models.dart';

/// Default translation catalog metadata (BSB + BTI).
/// No hardcoded starter Bible verses exist here — all Bible text loads directly
/// from bundled/downloaded Bolls JSON translations.
abstract final class StarterSeed {
  static const String defaultBridgeId = 'BSB';
  static const String defaultTargetId = 'BTI';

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
      totalNumberOfVerses: 31086,
      simpleCompleteTranslationApiLink:
          'https://bolls.life/static/translations/BSB.zip',
    ),
    BibleTranslation(
      id: 'BTI',
      name: 'Новый перевод (BTI)',
      englishName: 'Russian New Translation (BTI)',
      shortName: 'BTI',
      language: 'rus',
      languageName: 'Русский',
      languageEnglishName: 'Russian',
      numberOfBooks: 66,
      totalNumberOfChapters: 1189,
      totalNumberOfVerses: 31102,
      simpleCompleteTranslationApiLink:
          'https://bolls.life/static/translations/BTI.zip',
    ),
  ];

  /// Returns all 66 canonical books with exact chapter counts for any translation.
  static List<BibleBook> defaultBooksFor(String translationId) {
    final upper = translationId.toUpperCase();
    final isRus = upper == 'BTI' ||
        upper == 'BTK' ||
        upper == 'SYNOD' ||
        upper == 'NRT' ||
        upper == 'CARS' ||
        translationId.toLowerCase().startsWith('rus');
    return [
      for (var i = 0; i < BollsApiClient.canonicalBooks.length; i++)
        BibleBook(
          id: BollsApiClient.canonicalBooks[i].id,
          translationId: translationId,
          name: isRus
              ? BollsApiClient.canonicalBooks[i].ru
              : BollsApiClient.canonicalBooks[i].en,
          commonName: isRus
              ? BollsApiClient.canonicalBooks[i].ru
              : BollsApiClient.canonicalBooks[i].en,
          shortName: BollsApiClient.canonicalBooks[i].id,
          order: i + 1,
          numberOfChapters: BollsApiClient.canonicalBooks[i].chapters,
        ),
    ];
  }
}
