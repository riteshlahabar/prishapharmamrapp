import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/location/location_service.dart';
import '../../../core/state/providers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/brand.dart';
import '../../persons/domain/person.dart';
import '../../persons/state/persons_controller.dart';
import '../../products/domain/product.dart';
import '../../products/ui/product_lines_field.dart';
import '../domain/visit.dart';
import '../domain/visit_photo.dart';
import '../domain/visit_purpose.dart';
import '../state/visits_controller.dart';
import 'visit_photo_field.dart';

/// Files one visit — or corrects one already filed, when [visit] is given.
///
/// The person list is the rep's own assignments, fetched from the server —
/// there is no free-text name, because the server will only accept a
/// `person_id` that exists and is active.
///
/// Editing is the same form with three things taken away, because the server
/// will not amend them either (docs/api/v1-mr.md):
///
/// - the person, which would re-point the visit and rewrite history;
/// - the GPS fix and the photo, which are the evidence that the rep was
///   standing there — evidence that can be re-taken later is not evidence.
///
/// What is left is what a rep actually gets wrong in the field: the purpose,
/// the two clocks, the notes and the product lines.
class VisitFormScreen extends ConsumerStatefulWidget {
  const VisitFormScreen({this.visit, super.key});

  /// The visit being corrected, or null to file a new one.
  final Visit? visit;

  @override
  ConsumerState<VisitFormScreen> createState() => _VisitFormScreenState();
}

class _VisitFormScreenState extends ConsumerState<VisitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();

  Person? _person;
  VisitPurpose? _purpose;
  TimeOfDay? _inTime;
  TimeOfDay? _outTime;
  GeoFix? _fix;
  VisitPhoto? _photo;
  List<ProductLineInput> _products = const [];

  bool _busy = false;
  bool _locating = false;
  String? _locationNote;

  /// Field errors the server sent back, keyed as it named them.
  Map<String, List<String>> _serverErrors = const {};

  /// The visit being corrected, or null when filing a new one. Read often
  /// enough to be worth a name.
  Visit? get _editing => widget.visit;

  bool get _isEdit => _editing != null;

  @override
  void initState() {
    super.initState();

    final visit = _editing;

    if (visit != null) {
      // An amendment opens on what was filed, so the rep changes one thing
      // and leaves the rest alone.
      _purpose = visit.purpose;
      _inTime = _parse(visit.inTime);
      _outTime = _parse(visit.outTime);
      _notes.text = visit.notes ?? '';
      _products = [for (final line in visit.products) line.input];

      // No GPS and no camera on an amendment: the fix and the photo on the
      // record stay as they were filed, so there is nothing to read.
      return;
    }

    // Start the fix early: by the time the form is filled in it is usually
    // ready, so saving does not sit waiting on the GPS.
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  /// `"09:30"` or `"09:30:00"` back into a [TimeOfDay]. MySQL hands a TIME
  /// column back with seconds; the app only ever sends `H:i`.
  TimeOfDay? _parse(String? clock) {
    final parts = (clock ?? '').split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;

    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationNote = null;
    });

    try {
      final fix = await ref.read(locationServiceProvider).current();
      if (mounted) setState(() => _fix = fix);
    } on LocationException catch (problem) {
      if (mounted) setState(() => _locationNote = problem.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// The wire shape, `HH:mm`, which the visit endpoints validate as
  /// `date_format:H:i`. It stays 24-hour on purpose: what the rep *sees* goes
  /// through `AppTime.clockLabel` on the way to the field.
  String? _format(TimeOfDay? time) => time == null
      ? null
      : '${time.hour.toString().padLeft(2, '0')}:'
            '${time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime({required bool isIn}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked == null) return;
    setState(() => isIn ? _inTime = picked : _outTime = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_purpose == null || (!_isEdit && _person == null)) {
      showNotice(context, 'Pick a person and a purpose.', isError: true);

      return;
    }

    // Both clocks move together on an amendment, as the coordinates do on a
    // new visit: the server refuses an out time with no in time rather than
    // guess at the missing half, so say so here instead of round-tripping.
    if (_isEdit && _outTime != null && _inTime == null) {
      showNotice(
        context,
        'Set the in time too — the server needs both or neither.',
        isError: true,
      );

      return;
    }

    setState(() {
      _busy = true;
      _serverErrors = const {};
    });

    try {
      final visits = ref.read(visitsRepositoryProvider);
      final editing = _editing;

      if (editing == null) {
        await visits.create(
          personId: _person!.id,
          purpose: _purpose!,
          inTime: _format(_inTime),
          outTime: _format(_outTime),
          notes: _notes.text,
          fix: _fix,
          photo: _photo,
          products: _products,
        );
      } else {
        await visits.update(
          id: editing.id,
          purpose: _purpose!,
          inTime: _format(_inTime),
          outTime: _format(_outTime),
          notes: _notes.text,
          products: _products,
        );
      }

      // The history behind this screen is now stale.
      await ref.read(visitsControllerProvider.notifier).reload();

      if (mounted) {
        showNotice(context, _isEdit ? 'Visit updated.' : 'Visit recorded.');
        // `true` says it saved. The detail screen that opened an amendment
        // closes on it, because the visit it is holding is the version this
        // call just replaced.
        Navigator.of(context).pop(true);
      }
    } on ApiFailure catch (failure) {
      setState(() => _serverErrors = failure.fieldErrors);
      if (mounted) showNotice(context, failure.message, isError: true);
    } on Object catch (error) {
      if (mounted) showNotice(context, describeError(error), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = _editing;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit visit' : 'Add visit'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (editing == null) ...[
                _locationBanner(),
                const SizedBox(height: 16),
                _personField(),
              ] else
                _lockedFields(editing),
              const SizedBox(height: 14),
              DropdownButtonFormField<VisitPurpose>(
                initialValue: _purpose,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Purpose',
                  prefixIcon: const Icon(Icons.flag_outlined),
                  errorText: _serverErrors['purpose']?.first,
                ),
                items: [
                  for (final purpose in VisitPurpose.values)
                    DropdownMenuItem(
                      value: purpose,
                      child: Text(purpose.label),
                    ),
                ],
                onChanged: (value) => setState(() => _purpose = value),
                validator: (value) =>
                    value == null ? 'Pick why you went' : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _TimeField(
                      label: 'In time',
                      value: AppTime.clockLabel(_format(_inTime)),
                      error: _serverErrors['in_time']?.first,
                      onTap: () => _pickTime(isIn: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TimeField(
                      label: 'Out time',
                      value: AppTime.clockLabel(_format(_outTime)),
                      // The server rejects an out before an in; show that
                      // here rather than only in a snackbar.
                      error: _serverErrors['out_time']?.first,
                      onTap: () => _pickTime(isIn: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                maxLines: 4,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: 'Notes (optional)',
                  alignLabelWithHint: true,
                  errorText: _serverErrors['notes']?.first,
                ),
              ),
              const SizedBox(height: 14),
              // Above the products: the photo belongs with where the rep is
              // standing, not with what they detailed. Absent on an
              // amendment — the picture filed with the visit stays.
              if (editing == null) ...[
                VisitPhotoField(
                  error: _serverErrors['photo']?.first,
                  onChanged: (photo) => _photo = photo,
                ),
                const SizedBox(height: 14),
              ],
              // Below the notes, as on the telecaller's call sheet: the
              // same field in both apps.
              ProductLinesField(
                subtitle: 'Optional — what you detailed, and how many boxes',
                initial: [for (final line in editing?.products ?? const []) line.input],
                onChanged: (lines) => _products = lines,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEdit ? 'Save changes' : 'Save visit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Who the visit was on. New entries only: the list is the rep's own
  /// assignments, fetched from the server, because a `person_id` is the only
  /// thing the API will take.
  Widget _personField() {
    final persons = ref.watch(personsSearchProvider(''));

    return persons.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, _) => ErrorPanel(
        error: error,
        onRetry: () => ref.invalidate(personsSearchProvider('')),
      ),
      data: (list) => DropdownButtonFormField<Person>(
        initialValue: _person,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Person',
          prefixIcon: const Icon(Icons.person_outline),
          errorText: _serverErrors['person_id']?.first,
        ),
        items: [
          for (final person in list)
            DropdownMenuItem(
              value: person,
              child: Text(person.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => setState(() => _person = value),
        validator: (value) => value == null ? 'Pick who you visited' : null,
      ),
    );
  }

  /// What an amendment cannot touch, shown rather than hidden: the rep needs
  /// to know *which* visit they are editing, and that the person, the fix
  /// and the photo on it are staying as filed.
  Widget _lockedFields(Visit visit) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          const IconPad(
            icon: Icons.lock_outline,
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
                const SizedBox(height: 2),
                Text(
                  'The client, the location and the photo stay as filed. '
                  'You can change the purpose, the times, the notes and the '
                  'products.',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationBanner() {
    final (icon, colour, text) = switch ((_locating, _fix, _locationNote)) {
      (true, _, _) => (
        Icons.my_location,
        AppTheme.textSecondary,
        'Getting your location…',
      ),
      (_, final GeoFix fix, _) => (
        Icons.place,
        AppTheme.success,
        'Location captured (±${fix.accuracy?.round() ?? '?'} m)',
      ),
      (_, _, final String note) => (
        Icons.location_off_outlined,
        AppTheme.warning,
        note,
      ),
      _ => (
        Icons.location_off_outlined,
        AppTheme.warning,
        'No location yet. The visit will be saved without one.',
      ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colour.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colour),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
          if (!_locating && _fix == null)
            TextButton(onPressed: _locate, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final String label;
  final String? value;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.schedule),
          errorText: error,
        ),
        child: Text(value ?? '--:--'),
      ),
    );
  }
}
