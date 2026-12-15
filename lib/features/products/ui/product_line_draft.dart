import 'package:material_ui/material_ui.dart';

import '../domain/product.dart';

/// One half-filled row on the products field, while the rep is still typing.
///
/// Mutable and controller-backed on purpose: a quantity held as an `int`
/// would throw away "1" on its way to becoming "12", and a row rebuilt from
/// scratch on every keystroke would lose the cursor.
///
/// A draft is one of two kinds, fixed when the rep chooses which button to
/// press. [ProductLineDraft.catalogue] picks from the admin's list;
/// [ProductLineDraft.custom] is a one-off the rep names and prices.
class ProductLineDraft {
  ProductLineDraft.catalogue({this.product, int boxQty = 1})
    : isCustom = false,
      qty = TextEditingController(text: '$boxQty'),
      name = TextEditingController(),
      amount = TextEditingController();

  /// An existing custom line, reopened for amendment. Quantity is left blank
  /// when it was the default single box, so the optional field stays looking
  /// optional.
  ProductLineDraft.custom({String name = '', double? amount, int boxQty = 1})
    : isCustom = true,
      product = null,
      qty = TextEditingController(text: boxQty > 1 ? '$boxQty' : ''),
      name = TextEditingController(text: name),
      amount = TextEditingController(
        text: amount == null ? '' : amount.toStringAsFixed(2),
      );

  final bool isCustom;

  /// Catalogue rows only.
  Product? product;

  final TextEditingController qty;

  /// Custom rows only.
  final TextEditingController name;
  final TextEditingController amount;

  /// Blank on a custom row means the single box such an item usually is.
  int get quantity {
    final typed = int.tryParse(qty.text.trim()) ?? 0;

    if (typed > 0) return typed;

    return isCustom ? 1 : 0;
  }

  String get typedName => name.text.trim();

  double get typedAmount => double.tryParse(amount.text.trim()) ?? 0;

  /// What this row is worth, for the running total. Zero until it holds
  /// enough to be worth anything.
  double get lineTotal =>
      isCustom ? typedAmount * quantity : (product?.cost ?? 0) * quantity;

  /// Whether there is enough here to send. An incomplete row is dropped
  /// rather than rejected: a rep who added a row and changed their mind
  /// should not have to find the bin to save the visit.
  bool get isComplete => isCustom
      ? typedName.isNotEmpty && typedAmount > 0
      : product != null && quantity > 0;

  /// This row in the shape the API takes, or null while it is incomplete.
  ProductLineInput? toInput() {
    if (!isComplete) return null;

    return isCustom
        ? ProductLineInput.custom(
            name: typedName,
            amount: typedAmount,
            boxQty: quantity,
          )
        : ProductLineInput.catalogue(productId: product!.id, boxQty: quantity);
  }

  void dispose() {
    qty.dispose();
    name.dispose();
    amount.dispose();
  }
}
