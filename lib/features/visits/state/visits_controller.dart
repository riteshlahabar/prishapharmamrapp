import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/state/providers.dart';
import '../domain/visit.dart';
import 'visits_filter.dart';

/// This rep's own visit history. Scoped server-side to the token, so the only
/// thing to filter by here is the date window — which is read, not held:
/// [visitsFilterProvider] is watched, so picking "Today" rebuilds this and
/// the list reloads by itself.
class VisitsController extends AsyncNotifier<Paginated<Visit>> {
  @override
  Future<Paginated<Visit>> build() {
    // Watched here and only here — `ref.watch` is a build-time call. A
    // manual reload reads the window instead.
    return _fetch(ref.watch(visitsFilterProvider));
  }

  Future<void> reload() async {
    final filter = ref.read(visitsFilterProvider);

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch(filter));
  }

  Future<Paginated<Visit>> _fetch(VisitsFilter filter) =>
      ref.read(visitsRepositoryProvider).history(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
      );
}

final visitsControllerProvider =
    AsyncNotifierProvider<VisitsController, Paginated<Visit>>(
      VisitsController.new,
    );
