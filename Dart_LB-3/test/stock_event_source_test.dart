import 'package:shop_stock_async/shop_stock_async.dart';
import 'package:test/test.dart';

void main() {
  group('StockEventSource', () {
    late StockEventSource source;

    setUp(() {
      source = StockEventSource();
    });

    test('події, додані до підписки, не губляться', () async {
      source
        ..emit(const Delivery('MLK-0001', 24))
        ..emit(const Sale('MLK-0001', 5))
        ..emit(const PriceChange('MLK-0001', 44.5));
      await expectLater(
        source.stream.map((e) => e.toString()),
        emitsInOrder([
          'Delivery(MLK-0001, +24)',
          'Sale(MLK-0001, -5)',
          'PriceChange(MLK-0001, 44.50)',
        ]),
      );
    });

    test('помилка в середині потоку не заважає наступним подіям', () async {
      source
        ..emit(const Delivery('GRC-0020', 10))
        ..emitError(StateError('збій'))
        ..emit(const Sale('GRC-0020', 3));
      await expectLater(
        source.stream.map((e) => e.toString()),
        emitsInOrder([
          'Delivery(GRC-0020, +10)',
          emitsError(isA<StateError>()),
          'Sale(GRC-0020, -3)',
        ]),
      );
    });

    test('друга підписка на одноразовий потік кидає StateError', () async {
      final subscription = source.stream.listen((_) {});
      expect(() => source.stream.listen((_) {}), throwsStateError);
      await subscription.cancel();
    });

    test('широкомовний потік губить події до підписки', () async {
      final broadcast = StockEventSource(broadcast: true)
        ..emit(const Delivery('DRK-0030', 5));
      final received = <String>[];
      final subscription = broadcast.stream.listen(
        (e) => received.add(e.toString()),
      );
      broadcast.emit(const Sale('DRK-0030', 1));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(received, ['Sale(DRK-0030, -1)']);
      await subscription.cancel();
    });

    test('конвеєр where → map → take зберігає порядок подій', () async {
      source
        ..emit(const Delivery('A', 1))
        ..emit(const PriceChange('A', 2))
        ..emit(const Sale('A', 3))
        ..emit(const Delivery('B', 4));
      final result = await source.stream
          .where((e) => e is! PriceChange)
          .map((e) => e.toString())
          .take(2)
          .toList();
      expect(result, ['Delivery(A, +1)', 'Sale(A, -3)']);
    });
  });
}
