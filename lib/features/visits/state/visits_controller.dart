import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../domain/visit.dart';
import 'visits_filter.dart';

/// This rep's own visit history. Scoped server-side to the token, so the only
/// thing to filter by here is the date window — which is read, not held:
/// [visitsFilterProvider] is watched, so picking "Today" rebuilds this and
/// the list reloads by itself. Paged in as the rep scrolls.
class VisitsController extends PagedNotifier<Visit> {
  @override
  Future<PagedList<Visit>> build() {
    // Watched here and only here — `ref.watch` is a build-time call. A page
    // fetched later reads the window instead.
    ref.watch(visitsFilterProvider);
    ref.watch(visitsRepositoryProvider);

    return loadFirst();
  }

  @override
  Future<Paginated<Visit>> fetchPage(int page) {
    final filter = ref.read(visitsFilterProvider);

    return ref
        .read(visitsRepositoryProvider)
        .history(page: page, dateFrom: filter.dateFrom, dateTo: filter.dateTo);
  }

  @override
  Object keyOf(Visit item) => item.id;
}

final visitsControllerProvider =
    AsyncNotifierProvider<VisitsController, PagedList<Visit>>(
      VisitsController.new,
    );
