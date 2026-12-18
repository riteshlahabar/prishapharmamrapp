import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/paged_list_view.dart';
import '../domain/visit.dart';
import '../state/visits_controller.dart';
import '../state/visits_filter.dart';

class VisitsScreen extends ConsumerWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsControllerProvider);
    final filter = ref.watch(visitsFilterProvider);

    return Scaffold(
      appBar: const BrandAppBar(
        title: 'My visits',
        subtitle: 'Everything you have filed',
      ),
      // Tagged for the same reason as My clients' FAB: the shell keeps both
      // branches alive, and default hero tags would clash.
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-visit-fab',
        onPressed: () => context.push('/visits/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add visit'),
      ),
      body: Column(
        children: [
          const _FilterBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(visitsControllerProvider.notifier).reload(),
              child: visits.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * 0.2),
                    ErrorPanel(
                      error: error,
                      onRetry: () =>
                          ref.read(visitsControllerProvider.notifier).reload(),
                    ),
                  ],
                ),
                data: (page) {
                  if (page.items.isEmpty) {
                    return ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.sizeOf(context).height * 0.18,
                        ),
                        // The empty state has to say *why* it is empty: a rep
                        // who has filed plenty but picked a quiet week should
                        // not be told they have never filed a visit.
                        EmptyPanel(
                          icon: Icons.map_outlined,
                          title: filter.isFiltered
                              ? 'No visits in that window'
                              : 'No visits yet',
                          message: filter.isFiltered
                              ? 'Nothing was filed for the dates you picked. '
                                    'Try a wider range, or tap All.'
                              : 'Visits you file will appear here.',
                        ),
                      ],
                    );
                  }

                  return PagedListView<Visit>(
                    list: page,
                    onLoadMore: ref
                        .read(visitsControllerProvider.notifier)
                        .loadMore,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, visit) => _VisitTile(visit: visit),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// All / Today / a picked span, with the span printed under the chips once
/// there is one.
///
/// The chips only move [visitsFilterProvider]; the list controller watches
/// that and reloads itself, so nothing here knows how to fetch anything.
class _FilterBar extends ConsumerWidget {
  const _FilterBar();

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final filter = ref.read(visitsFilterProvider);
    final today = DateTime.now();

    final picked = await showDateRangePicker(
      context: context,
      // A visit is reported, never scheduled, so there is nothing to find
      // after today. Two years back covers any history worth paging to.
      firstDate: DateTime(today.year - 2),
      lastDate: today,
      initialDateRange: switch ((filter.from, filter.to)) {
        (final DateTime from, final DateTime to) => DateTimeRange(
          start: from,
          end: to,
        ),
        _ => null,
      },
      helpText: 'Visits between',
    );

    if (picked == null) return;

    ref.read(visitsFilterProvider.notifier).showRange(picked.start, picked.end);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(visitsFilterProvider);
    final notifier = ref.read(visitsFilterProvider.notifier);
    final label = filter.rangeLabel;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FilterChip(
                label: VisitDateFilter.all.label,
                selected: filter.mode == VisitDateFilter.all,
                onTap: notifier.showAll,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: VisitDateFilter.today.label,
                selected: filter.mode == VisitDateFilter.today,
                onTap: notifier.showToday,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: VisitDateFilter.range.label,
                icon: Icons.date_range,
                selected: filter.mode == VisitDateFilter.range,
                onTap: () => _pickRange(context, ref),
              ),
            ],
          ),
          if (label != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.filter_alt_outlined,
                    size: 14,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  // A way out that is not "guess which chip was the default".
                  TextButton(
                    onPressed: notifier.showAll,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A chip in the brand's own palette rather than Material's [FilterChip],
/// which tints from the colour scheme and reads grey beside the teal cards.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colour = selected ? AppTheme.teal : AppTheme.textSecondary;

    return Material(
      color: selected ? AppTheme.tint(AppTheme.teal) : AppTheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.tint(AppTheme.teal) : AppTheme.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: colour),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: colour,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({required this.visit});

  final Visit visit;

  /// The visit itself rides along as `extra` — it is already here, with its
  /// person and product lines, so neither screen has to fetch it again.
  void _openDetails(BuildContext context) =>
      context.push('/visits/${visit.id}', extra: visit);

  /// Over the tabs, like the add form: an amendment is a full screen, not
  /// something to do with the bottom bar still in reach.
  void _openEdit(BuildContext context) =>
      context.push('/visits/${visit.id}/edit', extra: visit);

  @override
  Widget build(BuildContext context) {
    return Card(
      // The whole card opens the details; the two icons are for the rep who
      // aims, and the card is for the one who taps anywhere on the row.
      child: InkWell(
        onTap: () => _openDetails(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconPad(
                    icon: Icons.person_outline,
                    colour: AppTheme.tileTeal,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visit.personName ?? 'Unknown client',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          visit.purposeLabel,
                          style: const TextStyle(
                            color: AppTheme.teal,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Whether the punch carried coordinates is the one thing the
                  // office checks, so it is a chip rather than a bare icon.
                  StatusChip(
                    label: visit.isGeotagged ? 'Geotagged' : 'No location',
                    colour: visit.isGeotagged
                        ? AppTheme.success
                        : AppTheme.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // A Wrap, not a Row: a long date beside a full in–out range
              // overflows a narrow handset, and these two facts are better
              // stacked than clipped.
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _Fact(
                    icon: Icons.event,
                    text: visit.visitDate == null
                        ? '—'
                        : AppTime.pickedDate(visit.visitDate!),
                  ),
                  _Fact(icon: Icons.schedule, text: visit.timeLabel),
                  // Only when there is one: a "no photo" fact on every older
                  // visit would be noise, since none of them could have had one.
                  if (visit.hasPhoto)
                    const _Fact(icon: Icons.photo_camera, text: 'Photo'),
                  if (visit.products.isNotEmpty)
                    _Fact(
                      icon: Icons.inventory_2_outlined,
                      text:
                          '${visit.products.length} product'
                          '${visit.products.length == 1 ? '' : 's'}',
                    ),
                ],
              ),
              if ((visit.notes ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  visit.notes!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
              const Divider(height: 18),
              // Right-aligned and labelled: two bare icons in a corner are a
              // guess, and the wrong guess here rewrites a filed visit.
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _CardAction(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    onTap: () => _openEdit(context),
                  ),
                  const SizedBox(width: 4),
                  _CardAction(
                    icon: Icons.visibility_outlined,
                    label: 'View details',
                    onTap: () => _openDetails(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the two actions at the foot of a visit card.
class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.teal,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 34),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
