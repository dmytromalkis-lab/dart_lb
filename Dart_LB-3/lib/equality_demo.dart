// ignore_for_file: hash_and_equals

/// Демонстраційна точка: перевизначено лише `==`, без `hashCode`.
///
/// Потрібна для експерименту з `Set` (пункт 4 порядку виконання).
class EqualsOnlyPoint {
  /// Створює точку.
  EqualsOnlyPoint(this.x, this.y);

  /// Координата x.
  final int x;

  /// Координата y.
  final int y;

  @override
  bool operator ==(Object other) {
    return other is EqualsOnlyPoint && x == other.x && y == other.y;
  }
}

/// Та сама точка, але з узгодженими `==` та `hashCode`.
class ValuePoint {
  /// Створює точку.
  ValuePoint(this.x, this.y);

  /// Координата x.
  final int x;

  /// Координата y.
  final int y;

  @override
  bool operator ==(Object other) {
    return other is ValuePoint && x == other.x && y == other.y;
  }

  @override
  int get hashCode => Object.hash(x, y);
}
