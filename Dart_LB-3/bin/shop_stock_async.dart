import 'dart:io';

import 'package:shop_stock_async/shop_stock_async.dart';

/// Опорна дата для відтворюваності результатів.
final DateTime referenceDate = DateTime(2026, 11, 29);

/// Довжина лінії-розділювача у виводі.
const int ruleWidth = 60;

void _section(String title) {
  stdout
    ..writeln()
    ..writeln('=' * ruleWidth)
    ..writeln(title)
    ..writeln('=' * ruleWidth);
}

void _print(Iterable<String> lines) {
  for (final line in lines) {
    stdout.writeln(line);
  }
}

Future<void> main() async {
  final valid = parseAll(rawProducts)
      .products
      .where((p) => p.validate(now: referenceDate).isEmpty)
      .toList();
  final repo = AsyncRepository<Product>()..seed(valid);
  final newProduct = Product.fromCsv(
    'MLK-0099;Сметана 15%;Молочні продукти;20;38.50;2026-11-28',
  );
  final secondProduct = Product.fromCsv(
    'MLK-0098;Масло вершкове;Молочні продукти;14;112.00;2026-11-28',
  );

  _section('1. Лінти unawaited_futures та discarded_futures');
  stdout.writeln('Увімкнено в analysis_options.yaml; див. dart analyze.');

  _section('2. Асинхронне сховище: save, load, delete');
  _print(await crudDemo(repo, newProduct));

  _section('3. Забутий await');
  _print(await forgottenAwaitDemo(repo, newProduct, secondProduct));

  _section('4. Послідовно та одночасно (3 операції по 500 мс)');
  final slowRepo = AsyncRepository<Product>(
    latency: const Duration(milliseconds: 500),
  )..seed(valid);
  final skus = valid.take(3).map((p) => p.sku).toList();
  final timing = await compareSequentialAndConcurrent(slowRepo, skus);
  stdout
    ..writeln('Послідовні await: ${timing.sequential.inMilliseconds} мс')
    ..writeln('Future.wait:      ${timing.concurrent.inMilliseconds} мс');

  _section('5. Помилка в одній з одночасних операцій');
  _print(await groupErrorDemo(repo));

  _section('6. Неспіймана асинхронна помилка');
  _print(await uncaughtErrorDemo(repo));

  _section('7. Генератор async*, спожитий через await for');
  _print(await generatorDemo(repo));

  _section('8. Лінивість генератора');
  await lazinessDemo(stdout.writeln);

  _section('9-10. StreamController, listen, скасування підписки');
  _print(await controllerDemo());

  _section('11. Помилка в потоці: await for проти listen');
  _print(await streamErrorDemo());

  _section('12. Одноразова та широкомовна підписки');
  _print(await subscriptionKindsDemo());

  _section('13. Конвеєр where → map → take');
  _print(await pipelineDemo());

  _section('14. Важке обчислення: без ізолята та з Isolate.run');
  _print(await isolateDemo());

  _section('15. Глобальна змінна всередині ізолята');
  _print(await globalVariableDemo());
}
