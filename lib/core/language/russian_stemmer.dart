import 'russian_tokenizer.dart';

/// Lightweight, zero-dependency offline Russian stemmer (Snowball-inspired
/// suffix-stripping rules for nouns, adjectives, verbs, and participles).
///
/// Used by Concordance, Biblical Terms Bridge, and Word Root Explorer.
abstract final class RussianStemmer {
  static const Set<String> _vowels = {
    'а', 'е', 'и', 'о', 'у', 'ы', 'э', 'ю', 'я',
  };

  static const List<String> _reflexiveSuffixes = ['ся', 'сь'];

  static const List<String> _verbEndings = [
    'ившись', 'ывшись', 'евшись', 'авшись', 'явшись',
    'ивши', 'ывши', 'евши', 'авши', 'явши',
    'иться', 'ыться', 'еться', 'аться', 'яться',
    'ете', 'ите', 'ешь', 'ишь', 'ут', 'ют', 'ат', 'ят',
    'ала', 'али', 'ало', 'ила', 'или', 'ило', 'ела', 'ели', 'ело',
    'ыла', 'ыли', 'ыло', 'ула', 'ули', 'уло',
    'ал', 'ил', 'ел', 'ыл', 'ул', 'ять', 'ить', 'еть', 'ать', 'уть', 'ыть',
    'ет', 'ит', 'ем', 'им', 'ти', 'ть',
  ];

  static const List<String> _adjectiveEndings = [
    'ейшего', 'ейшему', 'ейшим', 'ейшем', 'ейшая', 'ейшей', 'ейшую', 'ейшие',
    'ейших', 'ейшими',
    'ого', 'его', 'ому', 'ему', 'ыми', 'ими', 'ая', 'яя', 'ое', 'ее',
    'ой', 'ий', 'ый', 'ую', 'юю', 'ые', 'ие', 'ых', 'их', 'ым', 'им',
    'ом', 'ем', 'ей',
  ];

  static const List<String> _participleEndings = [
    'ующий', 'юющий', 'ующая', 'юющая', 'ующее', 'юющее', 'ующие', 'юющие',
    'ащий', 'ящий', 'ащая', 'ящая', 'ащее', 'ящее', 'ащие', 'ящие',
    'вший', 'вшая', 'вшее', 'вшие', 'вшего', 'вшему', 'вшим', 'вших',
    'нный', 'нная', 'нное', 'нные', 'нного', 'нному', 'нным', 'нных',
    'емый', 'емая', 'емое', 'емые', 'имый', 'имая', 'имое', 'имые',
  ];

  static const List<String> _nounEndings = [
    'иями', 'ями', 'ами', 'иям', 'иях', 'ием', 'ией', 'иев', 'ов', 'ев',
    'ей', 'ам', 'ям', 'ах', 'ях', 'ом', 'ем', 'ою', 'ею', 'ую', 'юю',
    'ия', 'ья', 'ье', 'ие', 'ии', 'ию', 'а', 'я', 'о', 'е', 'у', 'ю',
    'ы', 'и', 'ь',
  ];

  /// Extracts a normalized Russian stem from [word] (`ё -> е`, lowercase).
  /// Never strips below 3 characters to preserve short roots like `бог`, `мир`, `дух`.
  static String stem(String word) {
    var w = RussianTokenizer.normalizeWord(word);
    if (w.length <= 3) return w;

    // Find RV region (substring after first vowel).
    final rvStart = _findRvIndex(w);
    if (rvStart < 0 || rvStart >= w.length) return w;

    // 1. Strip reflexive -ся / -сь
    for (final ref in _reflexiveSuffixes) {
      if (w.endsWith(ref) && w.length - ref.length >= 3) {
        w = w.substring(0, w.length - ref.length);
        break;
      }
    }

    // 2. Try participle / adjective / verb / noun endings in priority order
    var stripped = _stripLongest(w, _participleEndings, minStem: 3);
    stripped ??= _stripLongest(w, _adjectiveEndings, minStem: 3);
    stripped ??= _stripLongest(w, _verbEndings, minStem: 3);
    stripped ??= _stripLongest(w, _nounEndings, minStem: 3);
    if (stripped != null) {
      w = stripped;
    }

    // 3. Trailing soft sign / 'и' cleanup when stem remains >= 4
    if (w.length >= 4 && (w.endsWith('ь') || w.endsWith('и') || w.endsWith('й'))) {
      w = w.substring(0, w.length - 1);
    }

    return w;
  }

  static int _findRvIndex(String word) {
    for (var i = 0; i < word.length; i++) {
      if (_vowels.contains(word[i])) {
        return i + 1;
      }
    }
    return -1;
  }

  static String? _stripLongest(
    String word,
    List<String> suffixes, {
    required int minStem,
  }) {
    String? best;
    var bestLen = 0;
    for (final suffix in suffixes) {
      if (suffix.length > bestLen &&
          word.endsWith(suffix) &&
          word.length - suffix.length >= minStem) {
        best = word.substring(0, word.length - suffix.length);
        bestLen = suffix.length;
      }
    }
    return best;
  }
}
