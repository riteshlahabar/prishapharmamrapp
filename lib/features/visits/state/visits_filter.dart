import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_time.dart';

/// Which slice of the history the rep is looking at.
enum VisitDateFilter {
  /// Everything, newest first — what the screen opens on.
  all('All'),

  /// Just today's calls, which is what a rep checks at the end of a round.
  today('Today'),

  /// A chosen span, for "what did I do last week".
  range('From – To');

  const VisitDateFilter(this.label);

  final String label;
}

/// The date window the visits list is asking the server for.
///
/// Dates, not a `DateTimeRange`, so the two bounds can be compared and
/// printed without pulling Material into the state layer.
class VisitsFilter {
  const VisitsFilter({this.mode = VisitDateFilter.all, this.from, this.to});

  final VisitDateFilter mode;
  final DateTime? from;
  final DateTime? to;


  /// Inclusive `yyyy-MM-dd` bounds, or null for "no bound". A `range` with a
  /// half-filled span still filters on the half it has.
  String? get dateFrom => switch (mode) {
    VisitDateFilter.all => null,
    VisitDateFilter.today => AppTime.wireDate(DateTime.now()),
    VisitDateFilter.range => from == null ? null : AppTime.wireDate(from!),
  };

  String? get dateTo => switch (mode) {
    VisitDateFilter.all => null,
    VisitDateFilter.today => AppTime.wireDate(DateTime.now()),
    VisitDateFilter.range => to == null ? null : AppTime.wireDate(to!),
  };

  bool get isFiltered => mode != VisitDateFilter.all;

  /// What the bar under the chips says, so the rep can see what they are
  /// looking at without reopening the picker. Null when there is nothing
  /// worth saying — the chip itself already says "All" or "Today".
  String? get rangeLabel {
    if (mode != VisitDateFilter.range) return null;

    return switch ((from, to)) {
      (final DateTime a, final DateTime b) =>
        '${AppTime.pickedDate(a)} – ${AppTime.pickedDate(b)}',
      (final DateTime a, null) => 'From ${AppTime.pickedDate(a)}',
      (null, final DateTime b) => 'Until ${AppTime.pickedDate(b)}',
      _ => null,
    };
  }
}

/// The visits list's date window. The list controller watches this, so
/// changing it reloads the list — the screen never calls `reload` itself.
class VisitsFilterController extends Notifier<VisitsFilter> {
  @override
  VisitsFilter build() => const VisitsFilter();

  void showAll() => state = const VisitsFilter();

  void showToday() => state = const VisitsFilter(mode: VisitDateFilter.today);

  /// A span the rep picked. Ends are swapped if they came in backwards, so
  /// the server is never asked for a window that cannot contain anything.
  void showRange(DateTime from, DateTime to) {
    final backwards = to.isBefore(from);

    state = VisitsFilter(
      mode: VisitDateFilter.range,
      from: backwards ? to : from,
      to: backwards ? from : to,
    );
  }
}

final visitsFilterProvider =
    NotifierProvider<VisitsFilterController, VisitsFilter>(
      VisitsFilterController.new,
    );
