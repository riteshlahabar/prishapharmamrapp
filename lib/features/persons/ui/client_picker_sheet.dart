import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/paged_list_view.dart';
import '../domain/person.dart';
import '../state/persons_controller.dart';
import 'client_glyph.dart';

/// Opens the searchable client list and resolves to the client the rep
/// picked, or null when they backed out without choosing.
///
/// A sheet rather than a dropdown menu because the list is a server page, not
/// a fixed set: a rep with a few hundred clients in their territory cannot
/// scroll to the one they just visited, so the search box is the picker.
Future<Person?> showClientPickerSheet(
  BuildContext context, {
  Person? selected,
}) {
  return showModalBottomSheet<Person>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _ClientPickerSheet(selected: selected),
  );
}

class _ClientPickerSheet extends ConsumerStatefulWidget {
  const _ClientPickerSheet({this.selected});

  /// What the field already holds, ticked in the list so the rep can see
  /// which one they are replacing.
  final Person? selected;

  @override
  ConsumerState<_ClientPickerSheet> createState() => _ClientPickerSheetState();
}

class _ClientPickerSheetState extends ConsumerState<_ClientPickerSheet> {
  final _controller = TextEditingController();

  /// What is actually being asked of the server. Trails the text field by
  /// [_debounce] so a typed word is one request, not one per letter.
  String _query = '';
  Timer? _typing;

  static const _debounce = Duration(milliseconds: 400);

  @override
  void dispose() {
    _typing?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onTyped(String value) {
    setState(() {});

    _typing?.cancel();
    _typing = Timer(_debounce, () {
      if (!mounted || value.trim() == _query) return;
      setState(() => _query = value.trim());
    });
  }

  void _clear() {
    _typing?.cancel();
    _controller.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final clients = ref.watch(personsSearchProvider(_query));
    final insets = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Clients',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (clients.isLoading)
                    const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onTyped,
                // Submitting skips the wait rather than firing a second
                // request for the same text.
                onSubmitted: (value) {
                  _typing?.cancel();
                  setState(() => _query = value.trim());
                },
                decoration: InputDecoration(
                  hintText: 'Search name, mobile or city',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Clear',
                          onPressed: _clear,
                        ),
                ),
              ),
            ),
            const Divider(height: 1, color: AppTheme.line),
            Expanded(
              child: clients.when(
                // `skipLoadingOnRefresh` is not used: the old list stays on
                // screen while the next search loads, with the spinner in the
                // header saying a newer answer is coming.
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ErrorPanel(
                  error: error,
                  onRetry: () => ref.invalidate(personsSearchProvider(_query)),
                ),
                data: (list) => _results(list),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _results(PagedList<Person> list) {
    if (list.items.isEmpty) {
      return EmptyPanel(
        icon: Icons.person_search_outlined,
        title: _query.isEmpty ? 'No clients yet' : 'No match',
        message: _query.isEmpty
            ? 'Clients assigned to your territory show up here.'
            : 'Nothing matches "$_query". Try a shorter search.',
      );
    }

    return PagedListView<Person>(
      list: list,
      onLoadMore: ref.read(personsSearchProvider(_query).notifier).loadMore,
      padding: const EdgeInsets.symmetric(vertical: 4),
      separatorBuilder: (_, _) => const Divider(
        height: 1,
        indent: 16,
        endIndent: 16,
        color: AppTheme.line,
      ),
      itemBuilder: (context, client) {
        final isPicked = client.id == widget.selected?.id;

        return ListTile(
          leading: ClientGlyph(client: client),
          title: Text(client.name, overflow: TextOverflow.ellipsis),
          subtitle: Text(client.subtitle, overflow: TextOverflow.ellipsis),
          trailing: isPicked
              ? const Icon(Icons.check_circle, color: AppTheme.success)
              : null,
          onTap: () => Navigator.of(context).pop(client),
        );
      },
    );
  }
}
