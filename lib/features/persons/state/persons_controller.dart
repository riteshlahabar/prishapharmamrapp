import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../domain/assignee.dart';
import '../domain/client_type.dart';
import '../domain/person.dart';
import 'client_sync_controller.dart';
import 'local_client_list.dart';

/// The rep's clients for the visit form's picker, one list per query; an
/// empty string gives them all.
///
/// The same stored copy as [myClientsProvider]. The server answers the same
/// rows with and without `?mine=1` (PersonController::index), so one copy
/// serves both.
class PersonsSearch extends LocalClientList {
  PersonsSearch(this.query);

  final String query;

  @override
  String get search => query;

  @override
  Future<PagedList<Person>> build() => openList();
}

final personsSearchProvider =
    AsyncNotifierProvider.family<PersonsSearch, PagedList<Person>, String>(
      PersonsSearch.new,
      // Every open list follows the stored copy, so one is kept only while
      // the picker is showing that query.
      isAutoDispose: true,
      // The background check already tries again: show a failure at once.
      retry: (_, _) => null,
    );

/// What the rep is searching My Clients for. Empty means the whole list.
class MyClientsSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final myClientsSearchProvider = NotifierProvider<MyClientsSearch, String>(
  MyClientsSearch.new,
);

/// My Clients: the clients this rep is the assigned MR of, all of them,
/// from the copy on this phone.
class MyClients extends LocalClientList {
  @override
  String get search => ref.read(myClientsSearchProvider);

  @override
  Future<PagedList<Person>> build() {
    ref.listen(myClientsSearchProvider, (_, _) => searchChanged());

    return openList();
  }
}

final myClientsProvider = AsyncNotifierProvider<MyClients, PagedList<Person>>(
  MyClients.new,
  retry: (_, _) => null,
);

/// The kinds of client the Add Client form may offer. Loaded from the
/// panel's master rather than hard-coded, and cached for the session: the
/// table is tiny and changes about never.
final clientTypesProvider = FutureProvider<List<ClientType>>(
  (ref) => ref.watch(personsRepositoryProvider).clientTypes(),
);

/// Every active telecaller, for the Add Client dropdown.
final telecallersProvider = FutureProvider<List<Assignee>>(
  (ref) => ref.watch(personsRepositoryProvider).telecallers(),
);

/// Fetches what a saved client changed. My Clients and the visit form's
/// picker read the one stored copy and follow it, so a single sync refreshes
/// both.
///
/// The running app always has a syncer by the time a form can be saved; a
/// form shown on its own has no list to refresh.
void invalidateClientLists(WidgetRef ref) {
  if (!ref.read(clientSyncerProvider.exists)) return;

  ref.read(clientSyncerProvider)?.request().ignore();
}
