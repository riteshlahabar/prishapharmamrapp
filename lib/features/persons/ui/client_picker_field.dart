import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../domain/person.dart';
import 'client_glyph.dart';
import 'client_picker_sheet.dart';

/// The visit form's client field: reads like a dropdown, opens the searchable
/// list in [showClientPickerSheet].
///
/// A [FormField] rather than a plain tappable row so it validates with the
/// rest of the form and shows the server's `person_id` error in the same
/// place as its own.
class ClientPickerField extends StatelessWidget {
  const ClientPickerField({
    required this.value,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  /// The client already chosen, or null while the field is empty.
  final Person? value;

  final ValueChanged<Person> onChanged;

  /// What the server said about `person_id`, if anything. It wins over the
  /// local "pick one" message, because it is the newer fact.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return FormField<Person>(
      // Keyed on the selection so the field rebuilds its own validation state
      // when the sheet hands a client back.
      initialValue: value,
      validator: (_) => value == null ? 'Pick who you visited' : null,
      builder: (state) => InkWell(
        onTap: () => _pick(context, state),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Clients',
            prefixIcon: const Icon(Icons.person_search_outlined),
            suffixIcon: const Icon(Icons.arrow_drop_down),
            errorText: errorText ?? state.errorText,
            // The label floats even when empty, so the hint below it reads as
            // a prompt rather than as a chosen client.
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
          child: _selection(context),
        ),
      ),
    );
  }

  Widget _selection(BuildContext context) {
    final client = value;

    if (client == null) {
      return const Text(
        'Tap to search and pick a client',
        style: TextStyle(color: AppTheme.textSecondary),
      );
    }

    return Row(
      children: [
        ClientGlyph(client: client, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(client.name, overflow: TextOverflow.ellipsis),
              if (client.subtitle.isNotEmpty)
                Text(
                  client.subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pick(BuildContext context, FormFieldState<Person> state) async {
    final picked = await showClientPickerSheet(context, selected: value);
    if (picked == null) return;

    state.didChange(picked);
    onChanged(picked);
  }
}
