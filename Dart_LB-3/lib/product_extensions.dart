import 'product.dart';
import 'product_category.dart';
import 'stock_status.dart';

/// Агрегація й обробка колекцій товарів.
extension ProductCollection on Iterable<Product> {
  /// Загальна кількість одиниць.
  int get totalUnits => fold(0, (sum, p) => sum + p.quantity);

  /// Загальна вартість залишків.
  double get totalValue => fold(0.0, (sum, p) => sum + p.stockValue);

  /// Середня ціна або `0` для порожньої колекції.
  double get averagePrice {
    if (isEmpty) {
      return 0;
    }
    return fold(0.0, (sum, p) => sum + p.price) / length;
  }

  /// Товари, які закінчуються або відсутні.
  Iterable<Product> get lowStock {
    return where((p) => restockPriority(p.status) > 0);
  }

  /// Товари, термін придатності яких спливає протягом [days] днів від [now].
  Iterable<Product> expiringWithin(DateTime now, int days) {
    return where((p) {
      final expiry = p.expiryDate;
      return expiry != null &&
          !expiry.isBefore(now) &&
          expiry.difference(now).inDays <= days;
    });
  }

  /// Групує товари за категорією.
  Map<ProductCategory, List<Product>> groupByCategory() {
    final groups = <ProductCategory, List<Product>>{};
    for (final product in this) {
      groups.putIfAbsent(product.category, () => <Product>[]).add(product);
    }
    return groups;
  }

  /// Повертає відсортовану копію за ключем [key].
  List<Product> sortedBy<K extends Comparable<Object>>(
    K Function(Product) key, {
    bool ascending = true,
  }) {
    final result = toList();
    result.sort((a, b) {
      final order = key(a).compareTo(key(b));
      return ascending ? order : -order;
    });
    return result;
  }
}
