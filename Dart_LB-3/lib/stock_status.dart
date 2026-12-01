/// Поріг «закінчується»: залишилось не більше цієї кількості одиниць.
const int lowStockThreshold = 10;

/// Стан запасу товару. Ієрархія запечатана: компілятор перевіряє, що
/// кожен `switch` розглядає всі підтипи.
sealed class StockStatus {
  /// Базовий конструктор.
  const StockStatus();

  /// Текстовий опис стану (поліморфний метод).
  String get description;
}

/// Товару немає в наявності.
final class OutOfStock extends StockStatus {
  /// Створює стан «немає в наявності».
  const OutOfStock();

  @override
  String get description => 'немає в наявності';
}

/// Товар закінчується.
final class LowStock extends StockStatus {
  /// Створює стан «закінчується» із залишком [quantity].
  const LowStock(this.quantity);

  /// Залишок, шт.
  final int quantity;

  @override
  String get description => 'закінчується ($quantity шт.)';
}

/// Товару достатньо.
final class InStock extends StockStatus {
  /// Створює стан «достатньо» із залишком [quantity].
  const InStock(this.quantity);

  /// Залишок, шт.
  final int quantity;

  @override
  String get description => 'у наявності ($quantity шт.)';
}

/// Визначає стан запасу за кількістю [quantity].
StockStatus statusFor(int quantity, {int lowLimit = lowStockThreshold}) {
  if (quantity <= 0) {
    return const OutOfStock();
  }
  if (quantity <= lowLimit) {
    return LowStock(quantity);
  }
  return InStock(quantity);
}

/// Пріоритет поповнення: чим більше число, тим терміновіше.
///
/// `switch`-вираз без гілки `default` перевіряється компілятором на
/// вичерпність.
int restockPriority(StockStatus status) {
  return switch (status) {
    OutOfStock() => 3,
    LowStock() => 2,
    InStock() => 0,
  };
}
