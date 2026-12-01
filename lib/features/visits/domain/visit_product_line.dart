import '../../products/domain/product.dart';

/// One product line as it came back on a filed visit.
///
/// Not a [Product]: the server sends what the line *was* — the name and the
/// unit cost at the time it was filed, with the line total already worked
/// out — so a price changed in the panel since does not silently restate an
/// old visit. The figures arrive as strings for the same reason prices do
/// on [Product], and are parsed once here for display.
class VisitProductLine {
  const VisitProductLine({
    required this.productId,
    required this.name,
    required this.boxQty,
    required this.unitCost,
    required this.lineTotal,
  });

  final int productId;
  final String name;
  final int boxQty;
  final double unitCost;
  final double lineTotal;

  factory VisitProductLine.fromJson(Map<String, dynamic> json) =>
      VisitProductLine(
        productId: (json['product_id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        boxQty: (json['box_qty'] as num?)?.toInt() ?? 0,
        unitCost: _toDouble(json['unit_cost']),
        lineTotal: _toDouble(json['line_total']),
      );

  String get unitCostLabel => '₹${unitCost.toStringAsFixed(2)}';
  String get totalLabel => '₹${lineTotal.toStringAsFixed(2)}';

  /// What the edit form needs to put this line back on screen.
  ProductLineInput get input =>
      ProductLineInput(productId: productId, boxQty: boxQty);

  static double _toDouble(dynamic value) => switch (value) {
    num n => n.toDouble(),
    String s => double.tryParse(s) ?? 0,
    _ => 0,
  };
}
