import 'product.dart';
import 'product_extensions.dart';
import 'string_extensions.dart';

/// Кількість товарів у рейтингу за замовчуванням.
const int defaultTopCount = 5;

/// Формує текстовий звіт за списком [products].
///
/// [topCount] — розмір рейтингу за вартістю залишку, [ascending] —
/// напрям сортування, [separator] — роздільник колонок, [now] —
/// опорна дата для обчислення давності постачання.
String buildReport(
  List<Product> products, {
  int topCount = defaultTopCount,
  bool ascending = false,
  String separator = ' | ',
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final buffer = StringBuffer()
    ..writeln('Позицій на складі: ${products.length}')
    ..writeln('Одиниць товару: ${products.totalUnits}')
    ..writeln('Вартість залишків: ${products.totalValue.toStringAsFixed(2)}')
    ..writeln('Середня ціна: ${products.averagePrice.toStringAsFixed(2)}')
    ..writeln()
    ..writeln('Рейтинг за вартістю залишку (топ $topCount):');
  final ranking = products
      .sortedBy<double>((p) => p.stockValue, ascending: ascending)
      .take(topCount);
  var place = 0;
  for (final product in ranking) {
    place++;
    buffer.writeln(
      [
        '$place.',
        product.name,
        product.sku.maskedSku,
        '${product.stockValue.toStringAsFixed(2)} грн',
        '${product.age(current).inDays} дн. тому',
      ].join(separator),
    );
  }
  return buffer.toString();
}
