import 'entity.dart';
import 'product_category.dart';
import 'product_data.dart';
import 'stock_status.dart';
import 'string_extensions.dart';

/// Максимально допустима кількість одиниць товару на складі.
const int maxQuantity = 100000;

/// Максимально допустима ціна за одиницю.
const double maxPrice = 1000000;

/// Незмінний товар складу.
class Product extends Entity with Labelled {
  /// Генеративний константний конструктор.
  const Product({
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.price,
    required this.lastSupply,
  });

  /// Створює товар із рядка `артикул;назва;категорія;кількість;ціна;дата`.
  ///
  /// Кидає [FormatException], якщо рядок некоректний.
  Product.fromCsv(String line) : this._fromParts(_splitLine(line));

  Product._fromParts(List<String> parts)
      : sku = _nonEmpty(parts[0], 'артикул'),
        name = _nonEmpty(parts[1], 'назва'),
        category = _parseCategory(parts[2]),
        quantity = _parseInt(parts[3], 'кількість'),
        price = _parseDouble(parts[4], 'ціна'),
        lastSupply = _parseDate(parts[5]);

  /// Фабричний конструктор із кешуванням: для однакового рядка
  /// повертає той самий екземпляр.
  factory Product.cached(String line) {
    return _cache.putIfAbsent(line, () => Product.fromCsv(line));
  }

  static final Map<String, Product> _cache = {};

  /// Артикул у форматі `ААА-0000`.
  final String sku;

  @override
  final String name;

  /// Категорія.
  final ProductCategory category;

  /// Кількість на складі, шт.
  final int quantity;

  /// Ціна за одиницю, грн.
  final double price;

  /// Дата останнього постачання.
  final DateTime lastSupply;

  @override
  String get id => sku;

  /// Вартість залишку (кількість × ціна).
  double get stockValue => quantity * price;

  /// Стан запасу.
  StockStatus get status => statusFor(quantity);

  /// Кінцева дата придатності або `null`, якщо вона не обмежена.
  DateTime? get expiryDate {
    final days = category.shelfLifeDays;
    return days == null ? null : lastSupply.add(Duration(days: days));
  }

  /// Час, що минув від останнього постачання до [now].
  Duration age(DateTime now) => now.difference(lastSupply);

  /// Перевіряє діапазони значень і повертає перелік порушень.
  ///
  /// За замовчуванням поточною датою вважається `DateTime.now()`.
  List<String> validate({DateTime? now}) {
    final current = now ?? DateTime.now();
    final violations = <String>[];
    if (!sku.isSku) {
      violations.add('артикул "$sku" не відповідає формату ААА-0000');
    } else if (!category.ownsSku(sku)) {
      violations.add(
        'артикул "$sku" не належить категорії "${category.label}"',
      );
    }
    if (quantity < 0 || quantity > maxQuantity) {
      violations.add('кількість $quantity поза діапазоном 0–$maxQuantity');
    }
    if (price <= 0 || price > maxPrice) {
      violations.add('ціна $price поза діапазоном (0, $maxPrice]');
    }
    if (lastSupply.isAfter(current)) {
      violations.add('дата постачання в майбутньому');
    }
    return violations;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Product &&
            sku == other.sku &&
            name == other.name &&
            category == other.category &&
            quantity == other.quantity &&
            price == other.price &&
            lastSupply == other.lastSupply;
  }

  @override
  int get hashCode =>
      Object.hash(sku, name, category, quantity, price, lastSupply);

  @override
  String toString() {
    return 'Product($sku, $name, $quantity шт. × ${price.toStringAsFixed(2)})';
  }

  static List<String> _splitLine(String line) {
    final parts = line.split(fieldSeparator);
    if (parts.length != fieldCount) {
      throw FormatException(
        'очікувалось $fieldCount полів, отримано ${parts.length}',
        line,
      );
    }
    return parts;
  }

  static String _nonEmpty(String text, String field) {
    final value = text.trim();
    if (value.isEmpty) {
      throw FormatException('порожнє поле: $field');
    }
    return value;
  }

  static ProductCategory _parseCategory(String text) {
    final label = text.trim();
    final category = ProductCategory.tryFromLabel(label);
    if (category == null) {
      throw FormatException('невідома категорія "$label"');
    }
    return category;
  }

  static int _parseInt(String text, String field) {
    final value = int.tryParse(text.trim());
    if (value == null) {
      throw FormatException('$field "${text.trim()}" не є числом');
    }
    return value;
  }

  static double _parseDouble(String text, String field) {
    final value = double.tryParse(text.trim());
    if (value == null) {
      throw FormatException('$field "${text.trim()}" не є числом');
    }
    return value;
  }

  static DateTime _parseDate(String text) {
    final date = text.trim().toIsoDate();
    if (date == null) {
      throw FormatException('некоректна дата "${text.trim()}"');
    }
    return date;
  }
}
