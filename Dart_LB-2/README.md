# shop_stock_oop — ЛР 2 «Об'єктно-орієнтована модель»

Варіант 5: складські залишки крамниці. Запуск: `dart run`.
Перевірка: `dart analyze`, `dart format .`, `dart fix --dry-run`.
SDK: Dart 3.3 (`sdk: ^3.3.0`).

## Експерименти для звіту

1. **hashCode (п. 4).** Запустіть `dart run`, розділ 4: розмір множини для
   `EqualsOnlyPoint` (лише `==`) має відрізнятися від `ValuePoint`.
2. **Четвертий підтип (п. 6).** У `lib/stock_status.dart` додайте
   `final class Overstock extends StockStatus { ... }` (код у звіті, лістинг 8),
   виконайте `dart analyze`, скопіюйте текст помилки у звіт, потім видаліть підтип.
3. **Обмеження T (п. 9).** Спробуйте `Repository<String>()` — компілятор відхилить.
4. **Первинний конструктор (п. 3).** Фрагмент у `docs/primary_constructor.dart.txt`
   потребує Dart 3.13+ і в збірку не входить.
