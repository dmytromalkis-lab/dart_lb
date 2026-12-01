import 'entity.dart';

/// Сховище сутностей, які вміють повідомляти власний ідентифікатор.
///
/// Обмеження `T extends Identifiable` дозволяє звертатися до `item.id`
/// всередині класу й не дає створити сховище для типів без `id`.
class Repository<T extends Identifiable> {
  final Map<String, T> _items = {};

  /// Додає або замінює елемент за його ідентифікатором.
  void add(T item) => _items[item.id] = item;

  /// Повертає елемент за [id] або `null`.
  T? findById(String id) => _items[id];

  /// Повертає елементи, що задовольняють [test].
  Iterable<T> where(bool Function(T) test) => _items.values.where(test);

  /// Усі елементи.
  Iterable<T> get all => _items.values;

  /// Кількість елементів.
  int get length => _items.length;

  /// Видаляє елемент; повертає `true`, якщо він був у сховищі.
  bool remove(String id) => _items.remove(id) != null;
}
