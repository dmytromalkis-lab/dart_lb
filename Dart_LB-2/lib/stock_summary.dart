import 'product.dart';
import 'product_category.dart';
import 'product_extensions.dart';

/// Підсумок залишків: кількість одиниць і сумарна вартість.
typedef StockTotals = ({int units, double value});

/// Повертає кілька значень одразу — записом.
StockTotals stockTotals(Iterable<Product> products) {
  return (units: products.totalUnits, value: products.totalValue);
}

/// Повертає пару (найдешевший, найдорожчий) або `null` для порожньої
/// колекції.
(Product, Product)? priceRange(Iterable<Product> products) {
  if (products.isEmpty) {
    return null;
  }
  final sorted = products.sortedBy<double>((p) => p.price);
  return (sorted.first, sorted.last);
}

/// Класифікує товар зіставленням зі зразком; гілки з `when` — охоронці.
String classify(Product product) {
  return switch (product) {
    Product(quantity: 0) => 'відсутній на складі',
    Product(quantity: final q, price: final pr) when pr >= 200 && q > 0 =>
      'дорогий товар ($pr грн), наявно $q шт.',
    Product(category: ProductCategory.dairy, quantity: final q) when q < 10 =>
      'молочне закінчується: $q шт.',
    Product(price: final pr) when pr < 30 => 'бюджетний товар ($pr грн)',
    _ => 'звичайний товар',
  };
}
