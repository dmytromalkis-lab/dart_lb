import 'product.dart';

/// Результат розбору набору рядків: коректні товари та опис помилок.
typedef ParseResult = ({List<Product> products, List<String> errors});

/// Розбирає всі рядки [lines] конструктором `Product.fromCsv`.
///
/// Виняток [FormatException] перехоплюється, а його опис додається до
/// списку помилок разом з номером рядка.
ParseResult parseAll(Iterable<String> lines) {
  final products = <Product>[];
  final errors = <String>[];
  var lineNumber = 0;
  for (final line in lines) {
    lineNumber++;
    try {
      products.add(Product.fromCsv(line));
    } on FormatException catch (e) {
      errors.add('Рядок $lineNumber: ${e.message}');
    }
  }
  return (products: products, errors: errors);
}
