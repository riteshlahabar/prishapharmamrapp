import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../domain/product.dart';
import 'product_line_draft.dart';

/// A catalogue row: pick the product, say how many boxes.
///
/// [choices] is already narrowed to what the other rows have not taken, so
/// the same product cannot be entered twice on one visit.
class CatalogueLineRow extends StatelessWidget {
  const CatalogueLineRow({
    required this.draft,
    required this.choices,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final ProductLineDraft draft;
  final List<Product> choices;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: DropdownButtonFormField<Product>(
            isExpanded: true,
            initialValue: draft.product,
            decoration: const InputDecoration(
              labelText: 'Product *',
              isDense: true,
            ),
            items: [
              for (final product in choices)
                DropdownMenuItem(
                  value: product,
                  child: Text(product.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            // A row is only sent once it has a product, so an empty one is
            // dropped rather than flagged — but a quantity typed against no
            // product is a half-finished row the rep should see.
            validator: (value) =>
                value == null && draft.qty.text.trim().isNotEmpty
                ? 'Choose a product'
                : null,
            onChanged: (value) {
              draft.product = value;
              onChanged();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: draft.qty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Boxes *',
              isDense: true,
            ),
            validator: (value) {
              if (draft.product == null) return null;

              return (int.tryParse((value ?? '').trim()) ?? 0) > 0
                  ? null
                  : 'Min 1';
            },
            onChanged: (_) => onChanged(),
          ),
        ),
        _RemoveButton(onPressed: onRemove),
      ],
    );
  }
}

/// A one-off row: something not in the catalogue, so the rep types the name
/// and the amount. Quantity is optional and reads as one box when left blank.
class CustomLineRow extends StatelessWidget {
  const CustomLineRow({
    required this.draft,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final ProductLineDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: draft.name,
                textCapitalization: TextCapitalization.words,
                maxLength: 150,
                decoration: const InputDecoration(
                  labelText: 'Item name *',
                  hintText: 'Not in the product list',
                  isDense: true,
                  counterText: '',
                  prefixIcon: Icon(Icons.edit_note, size: 20),
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Enter the item name' : null,
                onChanged: (_) => onChanged(),
              ),
            ),
            _RemoveButton(onPressed: onRemove),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: draft.amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount *',
                  prefixText: '₹ ',
                  isDense: true,
                ),
                validator: (value) {
                  final amount = double.tryParse((value ?? '').trim());

                  if (amount == null) return 'Enter the amount';

                  return amount > 0 ? null : 'More than zero';
                },
                onChanged: (_) => onChanged(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: draft.qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Qty',
                  hintText: '1',
                  isDense: true,
                ),
                // Optional: blank is one box. Only a typed-in nonsense
                // quantity is worth stopping the rep for.
                validator: (value) {
                  final typed = (value ?? '').trim();

                  if (typed.isEmpty) return null;

                  return (int.tryParse(typed) ?? 0) > 0 ? null : 'Min 1';
                },
                onChanged: (_) => onChanged(),
              ),
            ),
            // Where the bin sits on the catalogue row, so the two line up.
            const SizedBox(width: 48),
          ],
        ),
      ],
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Remove',
      onPressed: onPressed,
      icon: const Icon(Icons.delete_outline, color: AppTheme.textSecondary),
    );
  }
}
