import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/widgets/brand.dart';
import '../domain/visit.dart';
import 'visit_photo_view.dart';

/// Everything on one filed visit — the same facts, in the same order, as the
/// panel's visit page (`visits::show`), so an MR and the office are reading
/// one record and not two summaries of it.
///
/// Both clocks are here on purpose: what the rep *stated* about the meeting,
/// when the device read the GPS, and when the server received the entry. A
/// late entry should look like one.
///
/// The shopfront photo is fetched, not just reported: the file is still on
/// the server's private disk, but the app asks for it on a token-scoped
/// route — see [VisitPhotoView].
class VisitDetailsScreen extends StatefulWidget {
  const VisitDetailsScreen({required this.visit, super.key});

  final Visit visit;

  @override
  State<VisitDetailsScreen> createState() => _VisitDetailsScreenState();
}

class _VisitDetailsScreenState extends State<VisitDetailsScreen> {

  Visit get _visit => widget.visit;

  /// Opens the amendment form. This screen holds one visit, handed to it with
  /// the list — once it has been edited that copy is stale, so the screen
  /// closes rather than show figures the server has already replaced. The
  /// list behind it has reloaded itself by then.
  Future<void> _edit() async {
    final saved = await context.push<bool>(
      '/visits/${_visit.id}/edit',
      extra: _visit,
    );

    if ((saved ?? false) && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandAppBar(
        title: 'Visit details',
        subtitle: _visit.personName ?? 'Unknown client',
        actions: [
          IconButton(
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit visit',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _header(),
          const SizedBox(height: 12),
          _Section(
            title: 'The visit',
            rows: [
              _Row('Client', _visit.personName ?? '—'),
              _Row('Client type', _visit.personTypeLabel ?? '—'),
              _Row('Mobile', _visit.personMobile ?? '—'),
              _Row('City', _visit.personCity ?? '—'),
              _Row('Purpose', _visit.purposeLabel.isEmpty ? '—' : _visit.purposeLabel),
              _Row(
                'Visit date',
                _visit.visitDate == null
                    ? '—'
                    : AppTime.pickedDate(_visit.visitDate!),
              ),
              _Row('Stated times', _visit.timeLabel),
              _Row('Duration', _visit.durationLabel),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Evidence',
            // Why the office cares about these four, in one line each.
            subtitle: 'What the device recorded, and when',
            rows: [
              _Row('Location', _visit.coordinatesLabel),
              _Row(
                'Location read at',
                _visit.locationFetchedAt == null
                    ? '—'
                    : AppTime.stamp(_visit.locationFetchedAt!),
              ),
              // No photo row: the picture has its own card below, which
              // already carries the shutter time and says when there is none.
              _Row(
                'Received by server',
                _visit.recordedAt == null
                    ? '—'
                    : AppTime.stamp(_visit.recordedAt!),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _photo(),
          const SizedBox(height: 12),
          _notes(),
          const SizedBox(height: 12),
          _products(),
        ],
      ),
    );
  }

  /// Who, what for, and whether the punch carried coordinates — the three
  /// things the office checks first, so they lead rather than sit in a table.
  Widget _header() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const IconPad(
              icon: Icons.person_outline,
              colour: AppTheme.tileTeal,
              size: 42,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _visit.personName ?? 'Unknown client',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _visit.purposeLabel,
                    style: const TextStyle(
                      color: AppTheme.teal,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            StatusChip(
              label: _visit.isGeotagged ? 'Geotagged' : 'No location',
              colour: _visit.isGeotagged
                  ? AppTheme.success
                  : AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  /// The shopfront photo, when one was filed. Tapping it opens the picture
  /// full size, which is the same affordance the panel's visit page gives.
  ///
  /// A visit with no photo still gets the card, saying so: on a visit the
  /// office is querying, "the app did not send one" is an answer, and an
  /// absent card would read as the screen having forgotten to ask.
  Widget _photo() {
    final url = _visit.photoUrl;
    final takenAt = _visit.photoTakenAt;
    final takenAtLabel = takenAt == null ? null : AppTime.stamp(takenAt);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shopfront photo',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        switch ((url, takenAtLabel)) {
                          (null, _) =>
                            'The app did not send one with this visit.',
                          (_, final String at) => 'Taken $at — tap to enlarge',
                          _ => 'Tap to enlarge',
                        },
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (url != null)
                  StatusChip(label: 'Captured', colour: AppTheme.success),
              ],
            ),
          ),
          if (url != null)
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => VisitPhotoScreen(
                    url: url,
                    takenAtLabel: takenAtLabel,
                  ),
                ),
              ),
              child: VisitPhotoView(url: url),
            ),
        ],
      ),
    );
  }

  Widget _notes() {
    final notes = _visit.notes ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notes', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              notes.isEmpty ? 'Nothing was noted on this visit.' : notes,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: notes.isEmpty
                    ? AppTheme.textSecondary
                    : AppTheme.textPrimary,
                fontStyle: notes.isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What was detailed, with the prices the visit was filed at — not today's.
  Widget _products() {
    final lines = _visit.products;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Products',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (lines.isNotEmpty)
                  StatusChip(
                    label: '₹${_visit.productsTotal.toStringAsFixed(2)}',
                    colour: AppTheme.tileGreen,
                  ),
              ],
            ),
            if (lines.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Nothing was detailed on this visit.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ] else
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${line.boxQty} × ${line.unitCostLabel}',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        line.totalLabel,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// One titled card of label-and-value rows, as the panel's detail table does
/// it — the label in a fixed column so a long value wraps under itself and
/// not around the label.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows, this.subtitle});

  final String title;
  final String? subtitle;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null)
              Text(
                subtitle!,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            const SizedBox(height: 4),
            for (final row in rows) row,
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }
}
