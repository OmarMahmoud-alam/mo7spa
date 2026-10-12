import 'package:mo7spa/core/utils/arabic_text.dart';

/// What the user meant by a stash chat message.
sealed class StashIntent {
  const StashIntent();
}

/// "خزنت التابلت في الدولاب" → item: التابلت, location: في الدولاب.
class StoreIntent extends StashIntent {
  final String item;
  final String location;
  const StoreIntent(this.item, this.location);

  @override
  String toString() => 'Store($item @ $location)';
}

/// "فين التابلت" / "بدور على التابلت".
class FindIntent extends StashIntent {
  final String query;
  const FindIntent(this.query);

  @override
  String toString() => 'Find($query)';
}

/// "ايه اللي في الدولاب".
class ListLocationIntent extends StashIntent {
  final String location;
  const ListLocationIntent(this.location);

  @override
  String toString() => 'ListLocation($location)';
}

/// "كل حاجاتي".
class ListAllIntent extends StashIntent {
  const ListAllIntent();
}

/// "خدت التابلت" / "امسح التابلت".
class RemoveIntent extends StashIntent {
  final String item;
  const RemoveIntent(this.item);

  @override
  String toString() => 'Remove($item)';
}

class UnknownIntent extends StashIntent {
  const UnknownIntent();
}

/// Rule-based, offline parser for Egyptian Arabic stash commands.
///
/// Matching runs on normalized words (see [ArabicText.normalize]) while the
/// returned item/location keep the user's original spelling.
class StashCommandParser {
  const StashCommandParser();

  // All keyword lists are in normalized form (أ→ا, ة→ه, ى→ي).
  static const _storeVerbs = {
    'خزنت', 'خزنته', 'خزنتها', 'مخزن', 'مخزنه', 'مخزنها', 'مخزنين', //
    'حطيت', 'حطيته', 'حطيتها', 'حاطط', 'حاططه', 'حاططها', 'حط', //
    'شلت', 'شلته', 'شلتها', 'شايل', 'شايله', 'شايلها', //
    'ركنت', 'ركنته', 'ركنتها', 'مركن', 'مركنه', //
    'وديت', 'وديته', 'وديتها', 'سبت', 'سبته', 'سبتها', 'سايب', 'سايبه', //
    'خبيت', 'خبيته', 'خبيتها', 'مخبي', 'مخبيه', 'رصيت', 'علقت', 'دخلت', //
    'خزن', 'سجل', 'افتكر', 'فكرني',
  };

  static const _removeVerbs = {
    'خدت', 'اخدت', 'خدته', 'خدتها', 'اخدته', 'اخدتها', 'استخدمت', //
    'امسح', 'احذف', 'شيل', 'مسحت', 'ضاع', 'ضاعت', 'رميت', 'اديت', //
  };

  static const _findWords = {'فين', 'مكان', 'لاقي', 'الاقي', 'القي'};

  static const _seekVerbs = {'بدور', 'دور', 'ادور', 'بادور', 'دورلي'};

  static const _prepositions = {
    'في', 'ف', 'جوه', 'جوا', 'جو', 'تحت', 'فوق', 'علي', 'ع', //
    'ورا', 'جنب', 'عند', 'بين', 'قدام', 'جمب', 'بجوار',
  };

  static const _fillers = {
    'انا', 'يا', 'خلاص', 'دلوقتي', 'النهارده', 'امبارح', 'بقي', 'كده', //
    'هو', 'هي', 'هم', 'كنت', 'ترى', 'تري', 'عارف', 'فاكر', 'انت', 'لو', //
    'سمحت', 'ممكن', 'تقولي', 'قولي', 'بتاعي', 'بتاعتي', 'بتاعه', //
    'بتاعها', 'بتوعي', 'اني', 'ان', 'اللي', 'الي', 'حاجه', 'اسمها', 'اسمه',
  };

  static const _whatWords = {'ايه', 'اي', 'ايش', 'شو'};

  StashIntent parse(String input) {
    final raw = ArabicText.westernDigits(input)
        .replaceAll(RegExp(r'[،؟?!.,:;"«»()\[\]]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (raw.isEmpty) return const UnknownIntent();
    final norm = raw.map(ArabicText.normalize).toList();
    final all = norm.join(' ');

    // "كل حاجاتي" / "وريني حاجاتي"
    if (RegExp(r'(كل|وريني|اعرض) (حاجاتي|الحاجات|حاجه)').hasMatch(all) ||
        all == 'حاجاتي') {
      return const ListAllIntent();
    }

    // "ايه اللي في الدولاب" / "الدولاب فيه ايه"
    final hasWhat = norm.any(_whatWords.contains);
    if (hasWhat) {
      final p = _firstPreposition(norm, 0);
      if (p != null) {
        final loc = _join(raw, norm, p, raw.length, keepPreposition: true);
        if (loc.isNotEmpty) return ListLocationIntent(_dropTrailingWhat(loc));
      }
      final fiih = norm.indexWhere((w) => w == 'فيه' || w == 'فيها');
      if (fiih > 0) {
        final loc = _join(raw, norm, 0, fiih);
        if (loc.isNotEmpty) return ListLocationIntent(loc);
      }
    }

    // Questions: "فين التابلت", "بدور على التابلت"
    final isQuestion =
        norm.any(_findWords.contains) ||
        norm.any(_seekVerbs.contains) ||
        input.contains('؟') ||
        input.contains('?');
    if (isQuestion) {
      final query = _join(
        raw,
        norm,
        0,
        raw.length,
        skip: {
          ..._findWords,
          ..._seekVerbs,
          ..._storeVerbs,
          ..._fillers,
          'علي',
          'ع',
        },
      );
      return query.isEmpty ? const UnknownIntent() : FindIntent(query);
    }

    // Removal: "خدت التابلت", "شلت التابلت من الدولاب", "امسح التابلت"
    final removeAt = norm.indexWhere(_removeVerbs.contains);
    final shiltFrom =
        norm.any((w) => w.startsWith('شلت') || w == 'شيلت') &&
        norm.contains('من');
    if (removeAt != -1 || shiltFrom) {
      final fromAt = norm.indexOf('من');
      final end = fromAt == -1 ? raw.length : fromAt;
      final item = _join(
        raw,
        norm,
        0,
        end,
        skip: {..._removeVerbs, ..._fillers, 'شلت', 'شيلت', 'شلته', 'شلتها'},
      );
      if (item.isNotEmpty) return RemoveIntent(item);
    }

    // Storing: "خزنت التابلت في الدولاب", "التابلت حطيته جوه الدرج"
    final verbAt = norm.indexWhere(_storeVerbs.contains);
    final searchFrom = verbAt == -1 ? 1 : verbAt + 1;
    var prep = _firstPreposition(norm, searchFrom);
    // Item may come before the verb: "التابلت حطيته في الدرج".
    prep ??= verbAt > 0 ? _firstPreposition(norm, 1) : null;
    if (prep != null) {
      final item = _join(
        raw,
        norm,
        0,
        prep,
        skip: {..._storeVerbs, ..._fillers},
      );
      final location = _join(
        raw,
        norm,
        prep,
        raw.length,
        keepPreposition: true,
      );
      if (item.isNotEmpty && _hasContent(location)) {
        return StoreIntent(item, location);
      }
    }

    return const UnknownIntent();
  }

  /// Index of the first location preposition at or after [from] that has
  /// something after it.
  int? _firstPreposition(List<String> norm, int from) {
    for (var i = from; i < norm.length - 1; i++) {
      if (_prepositions.contains(norm[i])) return i;
    }
    return null;
  }

  bool _hasContent(String location) => location.trim().split(' ').length > 1;

  /// Joins raw words in [start, end), skipping filler/keyword words.
  /// With [keepPreposition], the word at [start] is kept as-is (the
  /// preposition) and nothing is skipped after it except trailing fillers.
  String _join(
    List<String> raw,
    List<String> norm,
    int start,
    int end, {
    Set<String> skip = const {},
    bool keepPreposition = false,
  }) {
    final words = <String>[];
    for (var i = start; i < end; i++) {
      if (!keepPreposition && skip.contains(norm[i])) continue;
      words.add(raw[i]);
    }
    if (keepPreposition) {
      while (words.length > 1 &&
          (_fillers.contains(ArabicText.normalize(words.last)) ||
              _findWords.contains(ArabicText.normalize(words.last)))) {
        words.removeLast();
      }
    }
    return words.join(' ').trim();
  }

  String _dropTrailingWhat(String loc) {
    final words = loc.split(' ');
    while (words.length > 1 &&
        (_whatWords.contains(ArabicText.normalize(words.last)) ||
            ArabicText.normalize(words.last) == 'فيه')) {
      words.removeLast();
    }
    return words.join(' ');
  }
}
