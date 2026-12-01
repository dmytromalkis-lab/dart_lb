import 'dart:async';

import 'stock_event.dart';

/// Джерело подій складу на основі [StreamController].
class StockEventSource {
  /// Створює джерело. Якщо [broadcast] дорівнює `true`, потік можна
  /// слухати кількома підписниками, але події без слухача втрачаються.
  StockEventSource({bool broadcast = false})
      : _controller = broadcast
            ? StreamController<StockEvent>.broadcast()
            : StreamController<StockEvent>();

  final StreamController<StockEvent> _controller;

  /// Потік подій.
  Stream<StockEvent> get stream => _controller.stream;

  /// Додає подію до потоку.
  void emit(StockEvent event) => _controller.add(event);

  /// Додає до потоку помилку.
  void emitError(Object error) => _controller.addError(error);

  /// Закриває джерело.
  Future<void> close() => _controller.close();
}
