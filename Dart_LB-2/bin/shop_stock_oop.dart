import 'dart:io';

import 'package:shop_stock_oop/shop_stock_oop.dart';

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
  _section('1. Розбір: Product.fromCsv');
  final (:products, :errors) = parseAll(rawProducts);
  stdout.writeln('Розібрано: ${products.length} із ${rawProducts.length}');
  errors.forEach(stdout.writeln);

  _section('2. Сховище Repository та валідація');
  final repository = Repository<Product>();
  final invalid = <String>[];
  for (final product in products) {
    final violations = product.validate(now: referenceDate);
    if (violations.isEmpty) {
      repository.add(product);
    } else {
      invalid.add('${product.name}: ${violations.join('; ')}');
    }
  }
  invalid.forEach(stdout.writeln);
  final valid = repository.all.toList();
  stdout
    ..writeln('У сховищі: ${repository.length}')
    ..writeln('Пошук GRC-0020: ${repository.findById('GRC-0020')}')
    ..writeln('Пошук XXX-0000: ${repository.findById('XXX-0000')}')
    ..writeln(
      'Молочні: ${repository.where((p) => p.category == ProductCategory.dairy).length}',
    );

  _section('3. Конструктори: fromCsv та фабрика cached');
  const sample =
      'MLK-0001;Молоко 2.5% 900 мл;Молочні продукти;48;42.90;2026-11-25';
  final first = Product.cached(sample);
  final second = Product.cached(sample);
  final third = Product.fromCsv(sample);
  stdout
    ..writeln('cached двічі: identical = ${identical(first, second)}')
    ..writeln(
      'fromCsv: identical = ${identical(first, third)}, '
      'рівність за значенням = ${first == third}',
    );

  _section('4. == та hashCode: експеримент із Set');
  final productSet = {first, third};
  final withoutHash = {EqualsOnlyPoint(1, 2), EqualsOnlyPoint(1, 2)};
  final withHash = {ValuePoint(1, 2), ValuePoint(1, 2)};
  stdout
    ..writeln('Set із двох рівних Product: ${productSet.length}')
    ..writeln('Set без hashCode (EqualsOnlyPoint): ${withoutHash.length}')
    ..writeln('Set з hashCode (ValuePoint): ${withHash.length}');

  _section('5. Запечатана ієрархія StockStatus');
  final soldOut = Product(
    sku: 'MLK-0099',
    name: 'Сметана 15%',
    category: ProductCategory.dairy,
    quantity: 0,
    price: 38.5,
    lastSupply: DateTime(2026, 11, 1),
  );
  for (final product in [soldOut, ...valid.lowStock]) {
    stdout.writeln(
      '${product.label}: ${product.status.description}, '
      'пріоритет ${restockPriority(product.status)}',
    );
  }

  _section('6. Домішка Labelled у двох класах');
  const supplier = Supplier(id: 'SUP-01', name: 'Агро-Захід', city: 'Львів');
  stdout
    ..writeln('Product:  ${first.label}')
    ..writeln('Supplier: ${supplier.label}');

  _section('7. Методи розширення');
  stdout
    ..writeln('Одиниць: ${valid.totalUnits}')
    ..writeln('Вартість: ${valid.totalValue.toStringAsFixed(2)} грн')
    ..writeln('Середня ціна: ${valid.averagePrice.toStringAsFixed(2)} грн');
  final expiring = valid.expiringWithin(referenceDate, 3);
  for (final product in expiring) {
    final expiry = product.expiryDate;
    stdout.writeln(
      'Спливає: ${product.name} — до ${expiry?.formatYmd()}',
    );
  }
  stdout
    ..writeln('2026-13-45 → ${'2026-13-45'.toIsoDate()}')
    ..writeln('MLK-0001 → ${'MLK-0001'.maskedSku}');

  _section('8. Перелічення ProductCategory');
  for (final category in ProductCategory.values) {
    stdout.writeln(
      '${category.label}: префікс ${category.skuPrefix}, '
      'термін ${category.shelfLifeDays ?? 'не обмежений'}, '
      'швидко псується: ${category.isPerishable}',
    );
  }
  stdout.writeln(
      'tryFromLabel("Напої") = ${ProductCategory.tryFromLabel('Напої')}');

  _section('9. Записи та деструктуризація');
  final (:units, :value) = stockTotals(valid);
  stdout.writeln('Одиниць: $units, вартість: ${value.toStringAsFixed(2)} грн');
  final range = priceRange(valid);
  if (range case (final cheapest, final priciest)) {
    stdout
      ..writeln('Найдешевший: ${cheapest.name} (${cheapest.price})')
      ..writeln('Найдорожчий: ${priciest.name} (${priciest.price})');
  }
  for (final entry in valid.groupByCategory().entries) {
    stdout.writeln(
      '${entry.key.label}: ${entry.value.length} поз., '
      '${entry.value.totalValue.toStringAsFixed(2)} грн',
    );
  }

  _section('10. Зіставлення зі зразком і охоронцями (when)');
  for (final product in [soldOut, ...valid.take(7)]) {
    stdout.writeln('${product.name}: ${classify(product)}');
  }

  _section('11. Звіт');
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
