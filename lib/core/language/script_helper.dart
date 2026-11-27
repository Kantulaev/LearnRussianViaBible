import 'package:flutter/foundation.dart';

/// Represents a token from a verse so UI can display punctuation faithfully
/// while making words interactive.
@immutable
class ScriptToken {
  const ScriptToken({
    required this.raw,
    required this.cleanWord,
    required this.isWord,
  });

  final String raw;
  final String cleanWord;
  final bool isWord;
}

/// Pluggable learner aid interface for any target language script
/// (Russian transliteration & stress marks now; extensible to Greek, Pinyin, etc.).
abstract class ScriptHelper {
  bool supportsLanguage(String languageCode);

  /// Extracts clean word tokens (without surrounding punctuation).
  List<String> tokenizeWords(String text);

  /// Splits text into alternating word and punctuation/whitespace tokens.
  List<ScriptToken> tokenizePreservingLayout(String text);

  /// Converts target script text into Latin-alphabet transliteration.
  String transliterate(String text);

  /// Inserts Unicode combining acute stress marks (`\u0301`) on known words.
  String applyStressMarks(String text);

  /// Optional quick learner gloss for high-frequency starter vocabulary.
  String? quickGloss(String word);
}

/// Russian Cyrillic learner helper providing transliteration, curated stress
/// marks (`\u0301`), and starter Biblical vocabulary glosses.
class RussianScriptHelper implements ScriptHelper {
  static final RegExp _wordPattern = RegExp(r"[\p{L}\p{M}'’-]+", unicode: true);

  @override
  bool supportsLanguage(String languageCode) {
    final code = languageCode.trim().toLowerCase();
    return code == 'rus' || code == 'ru' || code.startsWith('rus');
  }

  @override
  List<String> tokenizeWords(String text) {
    return _wordPattern
        .allMatches(text)
        .map((m) => m.group(0)!)
        .where((w) => w.isNotEmpty)
        .toList();
  }

  @override
  List<ScriptToken> tokenizePreservingLayout(String text) {
    final tokens = <ScriptToken>[];
    var cursor = 0;
    for (final match in _wordPattern.allMatches(text)) {
      if (match.start > cursor) {
        tokens.add(
          ScriptToken(
            raw: text.substring(cursor, match.start),
            cleanWord: '',
            isWord: false,
          ),
        );
      }
      final word = match.group(0)!;
      tokens.add(ScriptToken(raw: word, cleanWord: word, isWord: true));
      cursor = match.end;
    }
    if (cursor < text.length) {
      tokens.add(
        ScriptToken(
          raw: text.substring(cursor),
          cleanWord: '',
          isWord: false,
        ),
      );
    }
    return tokens;
  }

  @override
  String transliterate(String text) {
    final cleaned = text.replaceAll('\u0301', '');
    final sb = StringBuffer();
    final runes = cleaned.runes.toList();

    for (var i = 0; i < runes.length; i++) {
      final ch = String.fromCharCode(runes[i]);
      final lower = ch.toLowerCase();
      final isUpper = ch != lower;

      final mapped = _charMap[lower];
      if (mapped == null) {
        sb.write(ch);
        continue;
      }

      // Context-aware 'е' -> 'ye' at word start or after vowel / ь / ъ.
      var piece = mapped;
      if (lower == 'е') {
        final prev = i > 0 ? String.fromCharCode(runes[i - 1]).toLowerCase() : '';
        if (i == 0 ||
            !_cyrillicLetters.contains(prev) ||
            _yeTriggers.contains(prev)) {
          piece = 'ye';
        }
      }

      if (isUpper && piece.isNotEmpty) {
        final nextIsUpper = i + 1 < runes.length &&
            String.fromCharCode(runes[i + 1]) !=
                String.fromCharCode(runes[i + 1]).toLowerCase() &&
            String.fromCharCode(runes[i + 1]).toUpperCase() ==
                String.fromCharCode(runes[i + 1]);
        if (nextIsUpper) {
          sb.write(piece.toUpperCase());
        } else {
          sb.write(piece[0].toUpperCase() + piece.substring(1));
        }
      } else {
        sb.write(piece);
      }
    }
    return sb.toString();
  }

  @override
  String applyStressMarks(String text) {
    final tokens = tokenizePreservingLayout(text);
    final sb = StringBuffer();
    for (final token in tokens) {
      if (!token.isWord) {
        sb.write(token.raw);
        continue;
      }
      final lower = token.cleanWord.replaceAll('\u0301', '').toLowerCase();
      final stressed = _stressedWords[lower];
      if (stressed == null) {
        sb.write(token.raw);
      } else {
        sb.write(_preserveCase(token.cleanWord, stressed));
      }
    }
    return sb.toString();
  }

  @override
  String? quickGloss(String word) {
    final lower = word.replaceAll('\u0301', '').toLowerCase();
    return _starterGlosses[lower];
  }

  String _preserveCase(String original, String stressedLower) {
    if (original.isEmpty) return stressedLower;
    final first = original[0];
    if (first == first.toUpperCase() && first != first.toLowerCase()) {
      return stressedLower[0].toUpperCase() + stressedLower.substring(1);
    }
    return stressedLower;
  }

  static const Set<String> _yeTriggers = {
    'а', 'е', 'ё', 'и', 'о', 'у', 'ы', 'э', 'ю', 'я', 'ь', 'ъ',
  };

  static const Set<String> _cyrillicLetters = {
    'а', 'б', 'в', 'г', 'д', 'е', 'ё', 'ж', 'з', 'и', 'й', 'к', 'л', 'м',
    'н', 'о', 'п', 'р', 'с', 'т', 'у', 'ф', 'х', 'ц', 'ч', 'ш', 'щ', 'ъ',
    'ы', 'ь', 'э', 'ю', 'я',
  };

  static const Map<String, String> _charMap = {
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'g',
    'д': 'd',
    'е': 'e',
    'ё': 'yo',
    'ж': 'zh',
    'з': 'z',
    'и': 'i',
    'й': 'y',
    'к': 'k',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'kh',
    'ц': 'ts',
    'ч': 'ch',
    'ш': 'sh',
    'щ': 'shch',
    'ъ': '',
    'ы': 'y',
    'ь': "'",
    'э': 'e',
    'ю': 'yu',
    'я': 'ya',
  };

  static const Map<String, String> _stressedWords = {
    'начале': 'нача\u0301ле',
    'сотворил': 'сотвори\u0301л',
    'небо': 'не\u0301бо',
    'небеса': 'небеса\u0301',
    'землю': 'зе\u0301млю',
    'земля': 'земля\u0301',
    'земли': 'земли\u0301',
    'была': 'была\u0301',
    'безвидна': 'безви\u0301дна',
    'пуста': 'пуста\u0301',
    'бездною': 'бе\u0301здною',
    'божий': 'Бо\u0301жий',
    'бог': 'Бо\u0301г',
    'бога': 'Бо\u0301га',
    'богу': 'Бо\u0301гу',
    'носился': 'носи\u0301лся',
    'водою': 'водо\u0301ю',
    'воды': 'во\u0301ды',
    'сказал': 'сказа\u0301л',
    'будет': 'бу\u0301дет',
    'увидел': 'уви\u0301дел',
    'хорош': 'хоро\u0301ш',
    'отделил': 'отдели\u0301л',
    'тьмы': 'тьмы\u0301',
    'назвал': 'назва\u0301л',
    'ночью': 'но\u0301чью',
    'вечер': 'ве\u0301чер',
    'утро': 'у\u0301тро',
    'один': 'оди\u0301н',
    'слово': 'Сло\u0301во',
    'было': 'бы\u0301ло',
    'жизнь': 'жи\u0301знь',
    'человеков': 'челове\u0301ков',
    'светит': 'све\u0301тит',
    'объяла': 'объя\u0301ла',
    'блаженны': 'блаже\u0301нны',
    'нищие': 'ни\u0301щие',
    'духом': 'ду\u0301хом',
    'царство': 'ца\u0301рство',
    'небесное': 'небе\u0301сное',
    'утешатся': 'уте\u0301шатся',
    'кроткие': 'кро\u0301ткие',
    'наследуют': 'насле\u0301дуют',
    'чистые': 'чи\u0301стые',
    'сердцем': 'се\u0301рдцем',
    'узрят': 'узря\u0301т',
    'миротворцы': 'миротво\u0301рцы',
    'сынами': 'сына\u0301ми',
    'господь': 'Госпо\u0301дь',
    'пастырь': 'Па\u0301стырь',
    'ничем': 'ниче\u0301м',
    'нуждаться': 'нужда\u0301ться',
    'покоит': 'поко\u0301ит',
    'злачных': 'зла\u0301чных',
    'пажитях': 'па\u0301житях',
    'водит': 'во\u0301дит',
    'тихим': 'ти\u0301хим',
    'подкрепляет': 'подкрепля\u0301ет',
    'душу': 'ду\u0301шу',
    'направляет': 'направля\u0301ет',
    'путь': 'пу\u0301ть',
    'правды': 'пра\u0301вды',
    'ради': 'ра\u0301ди',
    'имени': 'и\u0301мени',
    'долиною': 'доли\u0301ною',
    'смертной': 'сме\u0301ртной',
    'тени': 'те\u0301ни',
    'убоюсь': 'убою\u0301сь',
    'благость': 'бла\u0301гость',
    'милость': 'ми\u0301лость',
    'сопровождают': 'сопровожда\u0301ют',
    'пребуду': 'пребу\u0301ду',
    'доме': 'до\u0301ме',
    'истина': 'и\u0301стина',
    'любовь': 'любо\u0301вь',
  };

  static const Map<String, String> _starterGlosses = {
    'в': 'in / at',
    'и': 'and',
    'начале': 'beginning',
    'сотворил': 'created',
    'бог': 'God',
    'бога': 'God (gen./acc.)',
    'небо': 'heaven / sky',
    'небеса': 'heavens',
    'землю': 'earth / land (acc.)',
    'земля': 'earth / land',
    'земли': 'of the earth',
    'же': 'and / now',
    'была': 'was (fem.)',
    'было': 'was (neut.)',
    'был': 'was (masc.)',
    'безвидна': 'formless',
    'пуста': 'empty / void',
    'тьма': 'darkness',
    'тьму': 'darkness (acc.)',
    'тьмы': 'of darkness',
    'над': 'over / above',
    'бездною': 'the deep / abyss',
    'дух': 'Spirit',
    'духом': 'by spirit',
    'божий': 'of God / divine',
    'носился': 'hovered / moved',
    'водою': 'the waters',
    'воды': 'waters',
    'водам': 'waters (dat.)',
    'сказал': 'said / spoke',
    'да': 'let / may',
    'будет': 'there be / will be',
    'свет': 'light',
    'стал': 'became / came to be',
    'увидел': 'saw',
    'что': 'that / what',
    'он': 'it / he',
    'хорош': 'good',
    'отделил': 'separated',
    'от': 'from',
    'назвал': 'called / named',
    'днем': 'day (instr.)',
    'день': 'day',
    'ночью': 'night (instr.)',
    'ночь': 'night',
    'вечер': 'evening',
    'утро': 'morning',
    'один': 'one / first',
    'слово': 'Word',
    'у': 'with / by',
    'все': 'all things',
    'жизнь': 'life',
    'человеков': 'of people / mankind',
    'светит': 'shines',
    'не': 'not',
    'блаженны': 'blessed',
    'царство': 'kingdom',
    'небесное': 'of heaven',
    'сердцем': 'in heart',
    'господь': 'the Lord',
    'пастырь': 'shepherd',
    'мой': 'my',
    'я': 'I',
    'душу': 'soul',
    'мою': 'my (fem. acc.)',
    'путь': 'path / way',
    'правды': 'of righteousness',
    'имени': 'name',
    'доме': 'house',
    'мир': 'world / peace',
    'любовь': 'love',
    'истина': 'truth',
  };
}

/// Generic script helper for any target Bible language (Spanish, Greek, French, etc.).
class GenericScriptHelper implements ScriptHelper {
  static final RegExp _wordPattern = RegExp(r"[\p{L}\p{M}'’-]+", unicode: true);

  @override
  bool supportsLanguage(String languageCode) => true;

  @override
  List<String> tokenizeWords(String text) {
    return _wordPattern
        .allMatches(text)
        .map((m) => m.group(0)!)
        .where((w) => w.isNotEmpty)
        .toList();
  }

  @override
  List<ScriptToken> tokenizePreservingLayout(String text) {
    final tokens = <ScriptToken>[];
    var cursor = 0;
    for (final match in _wordPattern.allMatches(text)) {
      if (match.start > cursor) {
        tokens.add(
          ScriptToken(
            raw: text.substring(cursor, match.start),
            cleanWord: '',
            isWord: false,
          ),
        );
      }
      final word = match.group(0)!;
      tokens.add(ScriptToken(raw: word, cleanWord: word, isWord: true));
      cursor = match.end;
    }
    if (cursor < text.length) {
      tokens.add(
        ScriptToken(
          raw: text.substring(cursor),
          cleanWord: '',
          isWord: false,
        ),
      );
    }
    return tokens;
  }

  @override
  String transliterate(String text) => text;

  @override
  String applyStressMarks(String text) => text;

  @override
  String? quickGloss(String word) => null;
}

/// Resolves the active [ScriptHelper] for any ISO language code.
abstract final class ScriptHelperRegistry {
  static final RussianScriptHelper _russian = RussianScriptHelper();
  static final GenericScriptHelper _generic = GenericScriptHelper();

  static ScriptHelper forLanguage(String languageCode) {
    if (_russian.supportsLanguage(languageCode)) return _russian;
    return _generic;
  }
}
