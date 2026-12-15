import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/brand.dart';
import '../domain/product.dart';
import '../state/products_controller.dart';
import 'product_line_draft.dart';
import 'product_line_rows.dart';

/// The repeatable product rows on the visit form: what was detailed and how
/// much of it, with a **+** to add another and a bin to drop one.
///
/// Rows come in two kinds (see [ProductLineDraft]): a product from the
/// admin's catalogue, or a one-off the rep types in because it is not in the
/// catalogue yet. Both land on the same visit, in the order they were added.
///
/// Nothing here is required: a visit with no products is the normal case, and
/// the field starts empty rather than with a blank row asking to be filled.
class ProductLinesField extends ConsumerStatefulWidget {
  const ProductLinesField({
    required this.onChanged,
    this.initial = const [],
    this.title = 'Products',
    this.subtitle = 'Optional — what you discussed, and how many boxes',
    super.key,
  });

  /// Called with the complete lines whenever a row changes. A row still
  /// missing a product, a name or an amount is left out.
  final ValueChanged<List<ProductLineInput>> onChanged;

  /// Rows to open with, for a form that is amending something already filed.
  /// Empty on a new entry. Read once, at first build: the rep owns the rows
  /// after that.
  final List<ProductLineInput> initial;

  final String title;
  final String subtitle;

  @override
  ConsumerState<ProductLinesField> createState() => _ProductLinesFieldState();
}

class _ProductLinesFieldState extends ConsumerState<ProductLinesField> {
  final List<ProductLineDraft> _rows = [];

  /// Whether [ProductLinesField.initial] has been put on screen yet. It
  /// cannot happen in `initState`: a catalogue row holds a [Product] object,
  /// and until the catalogue has loaded there is nothing to point one at.
  bool _seeded = false;

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  /// Incomplete rows are left out rather than reported: a rep who added a row
  /// and changed their mind should not have to find the bin to save.
  void _publish() {
    widget.onChanged([for (final row in _rows) ?row.toInput()]);
  }

  void _add(ProductLineDraft row) {
    setState(() => _rows.add(row));
    _publish();
  }

  void _remove(int index) {
    setState(() => _rows.removeAt(index).dispose());
    _publish();
  }

  /// Opens the rows an amendment came in with. Called from build, the first
  /// time the catalogue is there — so no `setState`, and the parent is told
  /// on the next frame instead of mid-build.
  ///
  /// A catalogue line whose product has since left the catalogue is dropped:
  /// the server would refuse it anyway, and a row the rep cannot see is worse
  /// than one they can re-add. A custom line has nothing to go missing.
  void _seed(List<Product> products) {
    _seeded = true;

    final byId = {for (final product in products) product.id: product};

    for (final line in widget.initial) {
      if (line.isCustom) {
        _rows.add(
          ProductLineDraft.custom(
            name: line.name ?? '',
            amount: line.amount,
            boxQty: line.boxQty,
          ),
        );
        continue;
      }

      final product = byId[line.productId];

      if (product != null) {
        _rows.add(
          ProductLineDraft.catalogue(product: product, boxQty: line.boxQty),
        );
      }
    }

    if (_rows.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _publish();
    });
  }

  /// The products a catalogue row may choose: everything except what the
  /// other rows already took, so the same product cannot be entered twice.
  List<Product> _choicesFor(int index, List<Product> all) {
    final taken = <int>{
      for (var i = 0; i < _rows.length; i++)
        if (i != index && _rows[i].product != null) _rows[i].product!.id,
    };

    return all.where((p) => !taken.contains(p.id)).toList();
  }

  /// Catalogue rows on screen, which is what caps **Add product** — custom
  /// rows are not drawn from a finite list, so they never run out.
  int get _catalogueRows => _rows.where((row) => !row.isCustom).length;

  double get _total => _rows.fold(0, (sum, row) => sum + row.lineTotal);

  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(productsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(context),
            catalogue.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (error, _) => _catalogueError(error),
              data: (products) => _rowsFor(products),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        const IconPad(
          icon: Icons.inventory_2_outlined,
          colour: AppTheme.tileGreen,
          size: 36,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                widget.subtitle,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        if (_total > 0)
          StatusChip(
            label: '₹${_total.toStringAsFixed(2)}',
            colour: AppTheme.tileGreen,
          ),
      ],
    );
  }

  /// A catalogue that would not load still leaves the custom rows usable: the
  /// rep can record a one-off order without the admin's list.
  Widget _catalogueError(Object error) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  describeError(error),
                  style: const TextStyle(color: AppTheme.danger, fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(productsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
          _rowsFor(const [], catalogueAvailable: false),
        ],
      ),
    );
  }

  Widget _rowsFor(List<Product> products, {bool catalogueAvailable = true}) {
    if (!_seeded && products.isNotEmpty) _seed(products);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (catalogueAvailable && products.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'No products in the catalogue yet — add a custom item instead.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
            ),
          ),
        for (var index = 0; index < _rows.length; index++)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _rows[index].isCustom
                ? CustomLineRow(
                    draft: _rows[index],
                    onChanged: _onRowChanged,
                    onRemove: () => _remove(index),
                  )
                : CatalogueLineRow(
                    draft: _rows[index],
                    choices: _choicesFor(index, products),
                    onChanged: _onRowChanged,
                    onRemove: () => _remove(index),
                  ),
          ),
        _addButtons(products),
      ],
    );
  }

  void _onRowChanged() {
    setState(() {});
    _publish();
  }

  Widget _addButtons(List<Product> products) {
    final noneLeft = _catalogueRows >= products.length;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: [
          TextButton.icon(
            onPressed: noneLeft
                ? null
                : () => _add(ProductLineDraft.catalogue()),
            icon: const Icon(Icons.add, size: 18),
            label: Text(_rows.isEmpty ? 'Add product' : 'Add another'),
          ),
          // The way in for an order the admin has not catalogued yet: a name
          // and an amount, nothing else to fill in.
          TextButton.icon(
            onPressed: () => _add(ProductLineDraft.custom()),
            icon: const Icon(Icons.playlist_add, size: 18),
            label: const Text('Add custom item'),
          ),
        ],
      ),
    );
  }
}
