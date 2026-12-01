final RegExp _isoDate = RegExp(
  r'^(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})$',
);

final RegExp _skuExact = RegExp(r'^[A-Z]{3}-\d{4}$');

final RegExp _skuAnywhere = RegExp(r'(?<prefix>[A-Z]{3})-(?<number>\d{4})');

/// Розбір і маскування рядків предметної області.
extension StringParsing on String {
  /// Розбирає дату формату `РРРР-ММ-ДД`.
  ///
  /// Повертає `null`, якщо формат хибний або дати не існує
  /// (наприклад, `2026-13-45` чи `2026-02-30`).
  DateTime? toIsoDate() {
    final match = _isoDate.firstMatch(this);
    if (match == null) {
      return null;
    }
    final parsed = DateTime.tryParse(this);
    if (parsed == null) {
      return null;
    }
    final month = int.tryParse(match.namedGroup('month') ?? '');
    final day = int.tryParse(match.namedGroup('day') ?? '');
    // DateTime нормалізує неіснуючі дати, тому порівнюємо місяць і день.
    if (parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  /// Чи має рядок формат артикулу `ААА-0000`.
  bool get isSku => _skuExact.hasMatch(this);

  /// Маскує останні дві цифри артикулів: `MLK-0001` → `MLK-00**`.
  String get maskedSku {
    return replaceAllMapped(_skuAnywhere, (match) {
      // До Dart 3.4 namedGroup є лише в RegExpMatch, а не в Match.
      final named = match as RegExpMatch;
      final number = named.namedGroup('number') ?? '';
      return '${named.namedGroup('prefix')}-${number.substring(0, 2)}**';
    });
  }
}

/// Форматування дат.
extension DateFormatting on DateTime {
  /// Повертає дату як `РРРР-ММ-ДД`.
  String formatYmd() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
