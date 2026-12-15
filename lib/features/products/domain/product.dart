/// A medical product, as `ProductResource` sends it.
///
/// `cost` arrives as a string because it is a decimal server-side: a price
/// that round-trips through a double is a price that can come back as
/// 119.99999. It is parsed once here, for arithmetic and display only.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.cost,
    required this.boxQty,
  });

  final int id;
  final String name;
  final double cost;

  /// Stock on hand. Shown so a rep knows what is available; nothing the app
  /// does changes it — that number is the admin's (docs/modules/products.md).
  final int boxQty;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: (json['id'] as num?)?.toInt() ?? 0,
    name: json['name'] as String? ?? '',
    cost: double.tryParse('${json['cost'] ?? ''}') ?? 0,
    boxQty: (json['box_qty'] as num?)?.toInt() ?? 0,
  );

  String get costLabel => '₹${cost.toStringAsFixed(2)}';

  /// What the dropdown shows: the name and what a box costs.
  String get label => '$name · $costLabel';

  bool get isOutOfStock => boxQty <= 0;
}

/// One filled-in row, in the shape the API takes.
///
/// Two kinds, because a rep meets two kinds of thing:
///
/// - [ProductLineInput.catalogue] — something the admin has added, chosen
///   from the dropdown and priced by the server;
/// - [ProductLineInput.custom] — a one-off order that is not in the
///   catalogue yet, where the rep types the name and the amount themselves.
///   The quantity is optional there and defaults to a single box.
///
/// One class and not two, so the form, the repository and the visit all pass
/// around *a line* without caring which kind it is. [toJson] is the only
/// place the difference shows.
class ProductLineInput {
  /// Both kinds funnel through one private constructor, so the fields that
  /// are null on each are set in exactly one place.
  const ProductLineInput._({
    this.productId,
    this.name,
    this.amount,
    required this.boxQty,
  });

  const ProductLineInput.catalogue({
    required int productId,
    required int boxQty,
  }) : this._(productId: productId, boxQty: boxQty);

  const ProductLineInput.custom({
    required String name,
    required double amount,
    int boxQty = 1,
  }) : this._(name: name, amount: amount, boxQty: boxQty);

  /// The catalogue product, or null on a line the rep typed in.
  final int? productId;

  /// What the rep called it. Null on a catalogue line — the server already
  /// knows the product's name, and sending a stale one would fight it.
  final String? name;

  /// What a box of it costs, on a custom line only.
  final double? amount;

  final int boxQty;

  bool get isCustom => productId == null;

  Map<String, Object?> toJson() => isCustom
      ? {'name': name, 'amount': amount, 'box_qty': boxQty}
      : {'product_id': productId, 'box_qty': boxQty};
}
