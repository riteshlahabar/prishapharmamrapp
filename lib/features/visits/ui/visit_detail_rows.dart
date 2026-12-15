import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';

/// One titled card of label-and-value rows, as the panel's detail table does
/// it — the label in a fixed column so a long value wraps under itself and
/// not around the label.
///
/// Lifted out of [VisitDetailsScreen] when the address rows arrived: the
/// screen was past the 300-line ceiling, and these two widgets were the part
/// of it that knew nothing about visits.
class VisitSection extends StatelessWidget {
  const VisitSection({
    required this.title,
    required this.rows,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> rows;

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

/// A label and its value. [emphasis] bumps the value a shade for the one row
/// on a card that is the answer rather than a detail — the address, where
/// everything around it is a timestamp.
class VisitRow extends StatelessWidget {
  const VisitRow(this.label, this.value, {this.emphasis = false, super.key});

  final String label;
  final String value;
  final bool emphasis;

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
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                height: emphasis ? 1.35 : null,
                fontWeight: emphasis ? FontWeight.w500 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
