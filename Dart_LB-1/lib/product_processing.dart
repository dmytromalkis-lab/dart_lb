/// Функції розбору, перевірки та агрегації складських залишків.
///
/// Класи в цій роботі не використовуються: товар подається записом
/// ([Product]), а вся обробка виконується функціями.
library;

import 'product_data.dart';

/// Максимально допустима кількість одиниць товару на складі.
const int maxQuantity = 100000;

/// Максимально допустима ціна за одиницю.
const double maxPrice = 1000000;

/// Кількість товарів у рейтингу за замовчуванням.
const int defaultTopCount = 5;

/// Поріг «закінчується»: товару залишилось не більше цієї кількості.
const int lowStockThreshold = 10;

/// Товар складу.
typedef Product = ({
  String sku,
  String name,
  String category,
  int quantity,
  double price,
  DateTime lastSupply,
});

/// Результат розбору набору рядків: коректні товари та опис помилок.
typedef ParseResult = ({List<Product> products, List<String> errors});

final RegExp _isoDate = RegExp(
  r'^(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})$',
);

final RegExp _skuFormat = RegExp(r'^(?<prefix>[A-Z]{3})-(?<number>\d{4})$');

/// Створює лічильник-замикання, що починається з нуля.
///
/// Кожен виклик повертає наступне число. Замикання захоплює змінну
/// `count`, яка живе, доки існує посилання на повернену функцію.
int Function() makeCounter() {
  var count = 0;
  return () => ++count;
}

/// Створює предикат, що пропускає товари категорії [category].
///
/// Замикання захоплює параметр [category].
bool Function(Product) makeCategoryPredicate(String category) {
  return (product) => product.category == category;
}

/// Створює предикат, що пропускає товари, кількість яких не перевищує
/// [limit].
bool Function(Product) makeQuantityAtMost(int limit) {
  return (product) => product.quantity <= limit;
}

/// Розбирає дату формату `РРРР-ММ-ДД`.
///
/// Повертає `null`, якщо формат хибний або дати не існує
/// (наприклад, `2026-13-45` чи `2026-02-30`).
DateTime? parseIsoDate(String text) {
  final match = _isoDate.firstMatch(text);
  if (match == null) {
    return null;
  }
  final parsed = DateTime.tryParse(text);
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

/// Розбирає рядок [line] у товар.
///
/// Повертає запис із двох полів: `product` (або `null`) та `error`
/// (опис помилки або `null`). Виняток для очікуваних помилок не кидається.
({Product? product, String? error}) parseLine(String line) {
  final parts = line.split(fieldSeparator);
  if (parts.length != fieldCount) {
    return (
      product: null,
      error: 'очікувалось $fieldCount полів, отримано ${parts.length}',
    );
  }
  final sku = parts[0].trim();
  final name = parts[1].trim();
  final category = parts[2].trim();
  if (sku.isEmpty || name.isEmpty || category.isEmpty) {
    return (product: null, error: 'порожнє текстове поле');
  }
  final quantity = int.tryParse(parts[3].trim());
  if (quantity == null) {
    return (
      product: null,
      error: 'кількість "${parts[3].trim()}" не є числом',
    );
  }
  final price = double.tryParse(parts[4].trim());
  if (price == null) {
    return (product: null, error: 'ціна "${parts[4].trim()}" не є числом');
  }
  final dateText = parts[5].trim();
  final lastSupply = parseIsoDate(dateText);
  if (lastSupply == null) {
    return (product: null, error: 'некоректна дата "$dateText"');
  }
  return (
    product: (
      sku: sku,
      name: name,
      category: category,
      quantity: quantity,
      price: price,
      lastSupply: lastSupply,
    ),
    error: null,
  );
}

/// Розбирає всі рядки [lines], збираючи коректні товари й помилки.
///
/// Номер рядка в повідомленнях формується замиканням [makeCounter].
ParseResult parseAll(Iterable<String> lines) {
  final products = <Product>[];
  final errors = <String>[];
  final nextLine = makeCounter();
  for (final line in lines) {
    final lineNumber = nextLine();
    final result = parseLine(line);
    final product = result.product;
    if (product != null) {
      products.add(product);
    } else {
      errors.add('Рядок $lineNumber: ${result.error}');
    }
  }
  return (products: products, errors: errors);
}

/// Перевіряє діапазони значень [product] і повертає перелік порушень.
///
/// Параметр [now] дозволяє підставити довільну поточну дату; за
/// замовчуванням береться `DateTime.now()`.
List<String> validateProduct(Product product, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final violations = <String>[];
  if (!_skuFormat.hasMatch(product.sku)) {
    violations.add('артикул "${product.sku}" не відповідає формату ААА-0000');
  }
  if (product.quantity < 0 || product.quantity > maxQuantity) {
    violations.add(
      'кількість ${product.quantity} поза діапазоном 0–$maxQuantity',
    );
  }
  if (product.price <= 0 || product.price > maxPrice) {
    violations.add('ціна ${product.price} поза діапазоном (0, $maxPrice]');
  }
  if (product.lastSupply.isAfter(current)) {
    violations.add('дата постачання в майбутньому');
  }
  return violations;
}

/// Повертає вартість залишку одного товару (кількість × ціна).
double stockValue(Product product) => product.quantity * product.price;

/// Повертає загальну кількість одиниць у [products] (згортання `fold`).
int totalUnits(Iterable<Product> products) {
  return products.fold(0, (sum, product) => sum + product.quantity);
}

/// Повертає загальну вартість залишків у [products].
double totalValue(Iterable<Product> products) {
  return products.fold(0.0, (sum, product) => sum + stockValue(product));
}

/// Повертає середню ціну або `0`, якщо [products] порожній.
double averagePrice(Iterable<Product> products) {
  final count = products.length;
  if (count == 0) {
    return 0;
  }
  final sum = products.fold(0.0, (acc, product) => acc + product.price);
  return sum / count;
}

/// Знаходить товар із найбільшою (або найменшою, якщо [largest] дорівнює
/// `false`) ціною. Для порожнього набору повертає `null`.
Product? findExtremeByPrice(Iterable<Product> products, {bool largest = true}) {
  return products.fold<Product?>(null, (best, product) {
    if (best == null) {
      return product;
    }
    final better =
        largest ? product.price > best.price : product.price < best.price;
    return better ? product : best;
  });
}

/// Перетворює товари на рядки вигляду `Назва (АРТИКУЛ): N шт.`.
List<String> toNameLines(Iterable<Product> products) {
  return products
      .map((p) => '${p.name} (${p.sku}): ${p.quantity} шт.')
      .toList();
}

/// Шукає перший товар з артикулом [sku].
Product? findBySku(Iterable<Product> products, String sku) {
  return products.where((product) => product.sku == sku).firstOrNull;
}

/// Групує [products] за категорією.
Map<String, List<Product>> groupByCategory(Iterable<Product> products) {
  final groups = <String, List<Product>>{};
  for (final product in products) {
    groups.putIfAbsent(product.category, () => <Product>[]).add(product);
  }
  return groups;
}

/// Повертає загальну вартість залишків для кожної групи.
Map<String, double> valueByGroup(Map<String, List<Product>> groups) {
  return groups.map((category, list) => MapEntry(category, totalValue(list)));
}

/// Повертає нову відсортовану копію [products] за ключем [key].
///
/// Напрям задається іменованим параметром [ascending].
List<Product> sortProductsBy<K extends Comparable<Object>>(
  Iterable<Product> products,
  K Function(Product) key, {
  bool ascending = true,
}) {
  final sorted = products.toList();
  sorted.sort((a, b) {
    final result = key(a).compareTo(key(b));
    return ascending ? result : -result;
  });
  return sorted;
}

/// Повертає час, що минув від останнього постачання [product] до [now].
Duration timeSinceSupply(Product product, DateTime now) {
  return now.difference(product.lastSupply);
}

/// Форматує [date] як `РРРР-ММ-ДД`.
String formatDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Маскує останні дві цифри в усіх артикулах тексту [text]:
/// `MLK-0001` → `MLK-00**`.
String maskSkus(String text) {
  return text.replaceAllMapped(
    RegExp(r'(?<prefix>[A-Z]{3})-(?<number>\d{4})'),
    (match) {
      // До Dart 3.4 namedGroup є лише в RegExpMatch, а не в Match.
      final named = match as RegExpMatch;
      final number = named.namedGroup('number') ?? '';
      return '${named.namedGroup('prefix')}-${number.substring(0, 2)}**';
    },
  );
}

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
    ..writeln('Одиниць товару: ${totalUnits(products)}')
    ..writeln('Вартість залишків: ${totalValue(products).toStringAsFixed(2)}')
    ..writeln('Середня ціна: ${averagePrice(products).toStringAsFixed(2)}')
    ..writeln()
    ..writeln('Рейтинг за вартістю залишку (топ $topCount):');
  final ranking = sortProductsBy<double>(
    products,
    stockValue,
    ascending: ascending,
  ).take(topCount);
  var place = 0;
  for (final product in ranking) {
    place++;
    final days = timeSinceSupply(product, current).inDays;
    buffer.writeln(
      [
        '$place.',
        product.name,
        maskSkus(product.sku),
        '${stockValue(product).toStringAsFixed(2)} грн',
        '$days дн. тому',
      ].join(separator),
    );
  }
  return buffer.toString();
}
