/// Категорія товару.
enum ProductCategory {
  /// Молочні продукти.
  dairy('Молочні продукти', 'MLK', 10),

  /// Хлібобулочні вироби.
  bakery('Хлібобулочні', 'BKR', 3),

  /// Бакалія.
  grocery('Бакалія', 'GRC', 365),

  /// Напої.
  drinks('Напої', 'DRK', 180),

  /// Побутова хімія (термін придатності не обмежується).
  household('Побутова хімія', 'HSE', null);

  /// Створює категорію з підписом, префіксом артикулу та терміном
  /// придатності в днях (`null` — не обмежений).
  const ProductCategory(this.label, this.skuPrefix, this.shelfLifeDays);

  /// Підпис категорії у вхідних даних.
  final String label;

  /// Префікс артикулів цієї категорії.
  final String skuPrefix;

  /// Термін придатності в днях або `null`.
  final int? shelfLifeDays;

  /// Чи швидко псується товар (термін не більший за 14 днів).
  bool get isPerishable {
    final days = shelfLifeDays;
    return days != null && days <= 14;
  }

  /// Чи належить артикул [sku] цій категорії.
  bool ownsSku(String sku) => sku.startsWith('$skuPrefix-');

  /// Повертає категорію за підписом або `null`.
  static ProductCategory? tryFromLabel(String label) {
    return values.where((category) => category.label == label).firstOrNull;
  }
}
