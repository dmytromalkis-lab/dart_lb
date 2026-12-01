/// Подія зміни складського стану.
sealed class StockEvent {
  /// Створює подію для товару з артикулом [sku].
  const StockEvent(this.sku);

  /// Артикул товару.
  final String sku;
}

/// Надходження товару.
final class Delivery extends StockEvent {
  /// Створює подію надходження [quantity] одиниць.
  const Delivery(super.sku, this.quantity);

  /// Кількість одиниць.
  final int quantity;

  @override
  String toString() => 'Delivery($sku, +$quantity)';
}

/// Продаж товару.
final class Sale extends StockEvent {
  /// Створює подію продажу [quantity] одиниць.
  const Sale(super.sku, this.quantity);

  /// Кількість одиниць.
  final int quantity;

  @override
  String toString() => 'Sale($sku, -$quantity)';
}

/// Зміна ціни.
final class PriceChange extends StockEvent {
  /// Створює подію зміни ціни на [newPrice].
  const PriceChange(super.sku, this.newPrice);

  /// Нова ціна.
  final double newPrice;

  @override
  String toString() => 'PriceChange($sku, ${newPrice.toStringAsFixed(2)})';
}
