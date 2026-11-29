import 'dart:io';

import 'package:shop_stock/product_data.dart';
import 'package:shop_stock/product_processing.dart';

/// Опорна дата для відтворюваності результатів.
final DateTime referenceDate = DateTime(2026, 11, 29);

/// Довжина лінії-розділювача у виводі.
const int ruleWidth = 60;

void _section(String title) {
  stdout
    ..writeln()
    ..writeln('=' * ruleWidth)
    ..writeln(title)
    ..writeln('=' * ruleWidth);
}

void main() {
  _section('1. Розбір вхідних даних');
  final parsed = parseAll(rawProducts);
  stdout.writeln(
    'Розібрано: ${parsed.products.length} із ${rawProducts.length}',
  );
  parsed.errors.forEach(stdout.writeln);

  _section('2. Перевірка діапазонів');
  final invalid = <String>[];
  final valid = <Product>[];
  for (final product in parsed.products) {
    final violations = validateProduct(product, now: referenceDate);
    if (violations.isEmpty) {
      valid.add(product);
    } else {
      invalid.add('${product.name}: ${violations.join('; ')}');
    }
  }
  invalid.forEach(stdout.writeln);
  stdout.writeln('Коректних товарів: ${valid.length}');

  _section('3. Конвеєри обробки');
  final lowStock = valid.where(makeQuantityAtMost(lowStockThreshold));
  stdout.writeln('Товар закінчується (≤ $lowStockThreshold шт.):');
  toNameLines(lowStock).forEach((line) => stdout.writeln('  $line'));
  final dairy = valid.where(makeCategoryPredicate('Молочні продукти'));
  final priciest = findExtremeByPrice(valid);
  final cheapest = findExtremeByPrice(valid, largest: false);
  stdout
    ..writeln('Вартість молочних: ${totalValue(dairy).toStringAsFixed(2)} грн')
    ..writeln('Усього одиниць: ${totalUnits(valid)}')
    ..writeln('Середня ціна: ${averagePrice(valid).toStringAsFixed(2)} грн')
    ..writeln('Найдорожчий: ${priciest?.name} (${priciest?.price} грн)')
    ..writeln('Найдешевший: ${cheapest?.name} (${cheapest?.price} грн)')
    ..writeln('Пошук GRC-0020: ${findBySku(valid, 'GRC-0020')?.name}')
    ..writeln('Пошук XXX-0000: ${findBySku(valid, 'XXX-0000')}');

  _section('4. Групування за категорією');
  final groups = groupByCategory(valid);
  final values = valueByGroup(groups);
  for (final category in groups.keys) {
    final count = groups[category]?.length;
    final value = values[category]?.toStringAsFixed(2);
    stdout.writeln('$category: позицій $count, вартість $value грн');
  }

  _section('5. Сортування');
  final byPrice = sortProductsBy<double>(valid, (p) => p.price).take(3);
  stdout.writeln('Найдешевші: ${toNameLines(byPrice).join('; ')}');
  final byName = sortProductsBy<String>(
    valid,
    (p) => p.name,
    ascending: false,
  ).take(3);
  stdout.writeln('Назви за спаданням: ${toNameLines(byName).join('; ')}');

  _section('6. Маскування артикулів і арифметика дат');
  for (final product in valid.take(3)) {
    final days = timeSinceSupply(product, referenceDate).inDays;
    stdout.writeln(
      '${maskSkus(product.sku)}: постачання '
      '${formatDate(product.lastSupply)}, минуло $days дн.',
    );
  }
  stdout
    ..writeln('Некоректна дата: ${parseIsoDate('2026-13-45')}')
    ..writeln('Коректна дата: ${parseIsoDate('2026-02-28')}')
    ..writeln('DateTime(2026, 13, 1) = ${DateTime(2026, 13, 1)}');

  _section('7. Звіт');
  stdout
    ..write(buildReport(valid, now: referenceDate))
    ..writeln()
    ..write(
      buildReport(
        valid,
        topCount: 3,
        ascending: true,
        separator: ' ; ',
        now: referenceDate,
      ),
    );
}
