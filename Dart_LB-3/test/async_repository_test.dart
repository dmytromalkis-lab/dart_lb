import 'dart:async';

import 'package:shop_stock_async/shop_stock_async.dart';
import 'package:test/test.dart';

Product _product(String sku) {
  return Product(
    sku: sku,
    name: 'Товар $sku',
    category: ProductCategory.grocery,
    quantity: 10,
    price: 25,
    lastSupply: DateTime(2026, 11, 1),
  );
}

void main() {
  group('AsyncRepository', () {
    late AsyncRepository<Product> repo;

    setUp(() {
      repo = AsyncRepository<Product>(
        latency: const Duration(milliseconds: 20),
        streamInterval: const Duration(milliseconds: 5),
      );
    });

    test('save, а потім load повертає збережений товар', () async {
      final item = _product('GRC-0001');
      await repo.save(item);
      expect(await repo.load('GRC-0001'), item);
    });

    test('load неіснуючого id повертає null', () async {
      expect(await repo.load('GRC-9999'), isNull);
    });

    test('delete видаляє елемент і повідомляє про це', () async {
      repo.seed([_product('GRC-0001')]);
      expect(await repo.delete('GRC-0001'), isTrue);
      expect(await repo.delete('GRC-0001'), isFalse);
      expect(repo.length, 0);
    });

    test('loadOrThrow кидає NotFoundException', () async {
      await expectLater(
        repo.loadOrThrow('GRC-9999'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('watchAll видає елементи в порядку додавання', () async {
      repo.seed([
        _product('GRC-0001'),
        _product('GRC-0002'),
        _product('GRC-0003'),
      ]);
      await expectLater(
        repo.watchAll().map((p) => p.sku),
        emitsInOrder(['GRC-0001', 'GRC-0002', 'GRC-0003', emitsDone]),
      );
    });

    test('Future.wait швидше за послідовні await', () async {
      const skus = ['GRC-0001', 'GRC-0002', 'GRC-0003'];
      repo.seed(skus.map(_product));
      final result = await compareSequentialAndConcurrent(repo, skus);
      expect(result.sequential.inMilliseconds, greaterThanOrEqualTo(55));
      expect(
        result.concurrent.inMilliseconds,
        lessThan(result.sequential.inMilliseconds),
      );
    });

    test('.wait повідомляє, які саме операції завершились помилкою', () async {
      repo.seed([_product('GRC-0001')]);
      final futures = [
        repo.loadOrThrow('GRC-0001'),
        repo.loadOrThrow('GRC-9999'),
      ];
      try {
        await futures.wait;
        fail('очікувався ParallelWaitError');
      } on ParallelWaitError<List<Product?>, List<AsyncError?>> catch (e) {
        expect(e.values[0]?.sku, 'GRC-0001');
        expect(e.values[1], isNull);
        expect(e.errors[0], isNull);
        expect(e.errors[1]?.error, isA<NotFoundException>());
      }
    });
  });

  group('Ізоляти', () {
    test('countPrimes рахує прості числа', () {
      expect(countPrimes(100), 25);
    });

    test('Isolate.run дає той самий результат', () async {
      expect(await countPrimesInIsolate(100), 25);
    });

    test('глобальна змінна головного ізолята не змінюється', () async {
      globalCounter = 7;
      final inside = await incrementGlobalInIsolate();
      expect(inside, 100);
      expect(globalCounter, 7);
    });
  });
}
