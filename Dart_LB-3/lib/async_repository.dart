import 'entity.dart';

/// Виняток: сутності з потрібним ідентифікатором не знайдено.
class NotFoundException implements Exception {
  /// Створює виняток для ідентифікатора [id].
  const NotFoundException(this.id);

  /// Ідентифікатор, якого не знайдено.
  final String id;

  @override
  String toString() => 'NotFoundException: сутність "$id" не знайдено';
}

/// Асинхронне сховище сутностей предметної області.
///
/// Джерело даних імітується затримками [Future.delayed]: справжні файли
/// та мережа з'являться в лабораторній роботі 4.
class AsyncRepository<T extends Identifiable> {
  /// Створює сховище із затримкою операції [latency] та інтервалом
  /// між елементами потоку [streamInterval].
  AsyncRepository({
    this.latency = const Duration(milliseconds: 300),
    this.streamInterval = const Duration(milliseconds: 100),
  });

  /// Затримка однієї операції.
  final Duration latency;

  /// Інтервал між елементами потоку [watchAll].
  final Duration streamInterval;

  final Map<String, T> _items = {};

  /// Поточна кількість елементів (синхронно, без затримки).
  int get length => _items.length;

  /// Одразу заповнює сховище [items] без затримок (для початкових даних
  /// і тестів).
  void seed(Iterable<T> items) {
    for (final item in items) {
      _items[item.id] = item;
    }
  }

  /// Повертає сутність за ідентифікатором [id] або `null`.
  Future<T?> load(String id) async {
    await Future<void>.delayed(latency);
    return _items[id];
  }

  /// Повертає сутність за [id]; якщо її немає — кидає [NotFoundException].
  Future<T> loadOrThrow(String id) async {
    final item = await load(id);
    if (item == null) {
      throw NotFoundException(id);
    }
    return item;
  }

  /// Зберігає (додає або замінює) сутність.
  Future<void> save(T item) async {
    await Future<void>.delayed(latency);
    _items[item.id] = item;
  }

  /// Видаляє сутність; повертає `true`, якщо вона існувала.
  Future<bool> delete(String id) async {
    await Future<void>.delayed(latency);
    return _items.remove(id) != null;
  }

  /// Видає сутності по одній у міру «надходження».
  Stream<T> watchAll() async* {
    for (final item in _items.values.toList()) {
      await Future<void>.delayed(streamInterval);
      yield item;
    }
  }
}
