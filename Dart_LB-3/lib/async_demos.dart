import 'dart:async';

import 'async_repository.dart';
import 'heavy_compute.dart';
import 'product.dart';
import 'stock_event.dart';
import 'stock_event_source.dart';

const Duration _short = Duration(milliseconds: 50);

/// Пункт 2: збереження, завантаження, видалення.
Future<List<String>> crudDemo(
  AsyncRepository<Product> repo,
  Product product,
) async {
  final lines = <String>[];
  await repo.save(product);
  final loaded = await repo.load(product.sku);
  lines.add('save → load: ${loaded?.name}');
  final removed = await repo.delete(product.sku);
  final missing = await repo.load(product.sku);
  lines.add('delete → $removed; повторний load: $missing');
  return lines;
}

/// Пункт 3: «забутий await».
Future<List<String>> forgottenAwaitDemo(
  AsyncRepository<Product> repo,
  Product forgotten,
  Product awaited,
) async {
  final lines = <String>[];
  lines.add('До збереження: ${repo.length} товарів');
  // ignore: unawaited_futures
  repo.save(forgotten); // await забуто
  lines.add('Одразу після save() БЕЗ await: ${repo.length}');
  await Future<void>.delayed(repo.latency * 2);
  lines.add('Після очікування ${(repo.latency * 2).inMilliseconds} мс: '
      '${repo.length}');
  await repo.save(awaited);
  lines.add('Одразу після save() З await: ${repo.length}');
  return lines;
}

/// Пункт 4: порівняння послідовного та одночасного виконання.
Future<({Duration sequential, Duration concurrent})>
    compareSequentialAndConcurrent(
  AsyncRepository<Product> repo,
  List<String> skus,
) async {
  final watch = Stopwatch()..start();
  for (final sku in skus) {
    await repo.load(sku);
  }
  final sequential = watch.elapsed;
  watch.reset();
  await Future.wait([for (final sku in skus) repo.load(sku)]);
  final concurrent = watch.elapsed;
  return (sequential: sequential, concurrent: concurrent);
}

/// Пункт 5: помилка в одній з одночасних операцій.
Future<List<String>> groupErrorDemo(AsyncRepository<Product> repo) async {
  final lines = <String>[];
  const skus = ['GRC-0020', 'XXX-0000', 'DRK-0030'];

  final first = [for (final sku in skus) repo.loadOrThrow(sku)];
  try {
    await Future.wait(first);
  } on NotFoundException catch (e) {
    lines
      ..add('Future.wait: кинуто один виняток: $e')
      ..add('Future.wait: значень успішних операцій немає');
  }

  final second = [for (final sku in skus) repo.loadOrThrow(sku)];
  try {
    await second.wait;
  } on ParallelWaitError<List<Product?>, List<AsyncError?>> catch (e) {
    lines.add('.wait: ParallelWaitError');
    for (var i = 0; i < skus.length; i++) {
      final error = e.errors[i];
      final text = error == null
          ? 'успіх → ${e.values[i]?.name}'
          : 'помилка → ${error.error}';
      lines.add('  ${skus[i]}: $text');
    }
  }
  return lines;
}

/// Пункт 6: неспіймана асинхронна помилка.
Future<List<String>> uncaughtErrorDemo(AsyncRepository<Product> repo) async {
  final lines = <String>[];
  final zoneErrors = <Object>[];
  final result = runZonedGuarded(() async {
    try {
      // ignore: unawaited_futures
      repo.loadOrThrow('XXX-0000'); // await забуто
      lines.add('try завершився без винятку');
    } on NotFoundException catch (e) {
      lines.add('catch спіймав: $e');
    }
    await Future<void>.delayed(repo.latency * 2);
  }, (error, stack) => zoneErrors.add(error));
  if (result != null) {
    await result;
  }
  for (final error in zoneErrors) {
    lines.add('Необроблена помилка дійшла до зони: $error');
  }
  return lines;
}

/// Пункт 7: async*-генератор, спожитий через await for.
Future<List<String>> generatorDemo(AsyncRepository<Product> repo) async {
  final lines = <String>[];
  final watch = Stopwatch()..start();
  await for (final product in repo.watchAll().take(5)) {
    lines.add('${watch.elapsedMilliseconds} мс: ${product.name}');
  }
  return lines;
}

Stream<int> _numbers(void Function(String) log) async* {
  log('  [тіло генератора] виконання розпочато');
  for (var i = 1; i <= 3; i++) {
    yield i;
  }
}

/// Пункт 8: лінивість генератора. Повідомлення виводяться одразу через [log].
Future<void> lazinessDemo(void Function(String) log) async {
  log('1. Викликаю функцію-генератор');
  final stream = _numbers(log);
  log('2. Потік створено (тіло ще не виконувалось)');
  await Future<void>.delayed(const Duration(milliseconds: 200));
  log('3. Минуло 200 мс, підписки досі немає');
  final values = await stream.toList();
  log('4. Підписка (toList) завершена: $values');
}

/// Пункти 9 і 10: події до підписки, listen, скасування підписки.
Future<List<String>> controllerDemo() async {
  final lines = <String>[];
  final source = StockEventSource()
    ..emit(const Delivery('MLK-0001', 24))
    ..emit(const Sale('MLK-0001', 5))
    ..emit(const PriceChange('MLK-0001', 44.5));
  lines.add('Додано 3 події ДО підписки');
  final received = <StockEvent>[];
  final subscription = source.stream.listen(received.add);
  try {
    await Future<void>.delayed(_short);
    lines.add('Після підписки отримано подій: ${received.length}');
    source.emit(const Sale('MLK-0001', 2));
    await Future<void>.delayed(_short);
    lines.add('Після ще однієї події: ${received.length}');
    received.map((e) => '  $e').forEach(lines.add);
  } finally {
    await subscription.cancel();
    lines.add('Підписку скасовано');
    unawaited(source.close());
  }
  return lines;
}

void _emitScenario(StockEventSource source) {
  source
    ..emit(const Delivery('GRC-0020', 10))
    ..emitError(StateError('збій датчика'))
    ..emit(const Sale('GRC-0020', 3));
}

/// Пункт 11: помилка в середині потоку — await for проти listen.
Future<List<String>> streamErrorDemo() async {
  final lines = <String>[];

  final first = StockEventSource();
  _emitScenario(first);
  unawaited(first.close());
  try {
    await for (final event in first.stream) {
      lines.add('await for: $event');
    }
  } on StateError catch (e) {
    lines.add('await for: виняток "${e.message}" — цикл перервано');
  }

  final second = StockEventSource();
  _emitScenario(second);
  unawaited(second.close());
  final done = Completer<void>();
  final subscription = second.stream.listen(
    (event) => lines.add('listen: $event'),
    onError: (Object e) => lines.add('listen: помилка "$e" — потік триває'),
    onDone: done.complete,
    cancelOnError: false,
  );
  await done.future;
  await subscription.cancel();
  return lines;
}

/// Пункт 12: одноразова підписка проти широкомовної.
Future<List<String>> subscriptionKindsDemo() async {
  final lines = <String>[];

  final single = StockEventSource();
  final firstListener = single.stream.listen((_) {});
  StreamSubscription<StockEvent>? secondListener;
  try {
    secondListener = single.stream.listen((_) {});
    lines.add('Одноразовий: друга підписка вдалася');
  } on StateError catch (e) {
    lines.add('Одноразовий: друга підписка → ${e.toString()}');
  }
  await firstListener.cancel();
  await secondListener?.cancel();
  unawaited(single.close());

  final broadcast = StockEventSource(broadcast: true)
    ..emit(const Delivery('DRK-0030', 5));
  final gotA = <StockEvent>[];
  final gotB = <StockEvent>[];
  final subA = broadcast.stream.listen(gotA.add);
  final subB = broadcast.stream.listen(gotB.add);
  broadcast.emit(const Sale('DRK-0030', 1));
  await Future<void>.delayed(_short);
  lines.add('Широкомовний: A отримав ${gotA.length}, B отримав '
      '${gotB.length}; подію до підписки втрачено');
  await subA.cancel();
  await subB.cancel();
  unawaited(broadcast.close());
  return lines;
}

/// Пункт 13: конвеєр where → map → take над потоком подій.
Future<List<String>> pipelineDemo() async {
  final source = StockEventSource()
    ..emit(const Delivery('MLK-0001', 20))
    ..emit(const PriceChange('MLK-0001', 45))
    ..emit(const Sale('MLK-0001', 4))
    ..emit(const Delivery('GRC-0020', 30))
    ..emit(const Sale('GRC-0020', 7))
    ..emit(const Delivery('DRK-0030', 12));
  unawaited(source.close());
  return source.stream
      .where((event) => event is! PriceChange)
      .map((event) => '${event.sku}: $event')
      .take(3)
      .toList();
}

/// Пункт 14: важке обчислення без ізолята та з ізолятом.
Future<List<String>> isolateDemo({int limit = 2000000}) async {
  final lines = <String>[];
  var ticks = 0;
  final ticker = Timer.periodic(_short, (_) {
    ticks++;
  });

  final syncWatch = Stopwatch()..start();
  final syncResult = countPrimes(limit);
  syncWatch.stop();
  final ticksDuringSync = ticks;
  lines.add('Без ізолята: $syncResult простих, '
      '${syncWatch.elapsedMilliseconds} мс, '
      'тиків таймера за час обчислення: $ticksDuringSync');

  ticks = 0;
  final isolateWatch = Stopwatch()..start();
  final isolateResult = await countPrimesInIsolate(limit);
  isolateWatch.stop();
  lines.add('Isolate.run: $isolateResult простих, '
      '${isolateWatch.elapsedMilliseconds} мс, '
      'тиків таймера за час обчислення: $ticks');
  ticker.cancel();
  return lines;
}

/// Пункт 15: зміна глобальної змінної всередині ізолята.
Future<List<String>> globalVariableDemo() async {
  globalCounter = 5;
  final inside = await incrementGlobalInIsolate();
  return [
    'Головний ізолят до виклику: 5',
    'Усередині Isolate.run після += 100: $inside',
    'Головний ізолят після виклику: $globalCounter',
  ];
}
