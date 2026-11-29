import 'entity.dart';

/// Постачальник товарів.
///
/// Належить до іншої гілки предметної області, ніж `Product`, але теж
/// отримує домішку [Labelled].
class Supplier extends Entity with Labelled {
  /// Створює постачальника.
  const Supplier({required this.id, required this.name, required this.city});

  @override
  final String id;

  @override
  final String name;

  /// Місто постачальника.
  final String city;

  @override
  String toString() => 'Supplier($id, $name, $city)';
}
