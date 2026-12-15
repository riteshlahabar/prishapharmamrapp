import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/widgets/brand.dart';
import '../domain/visit.dart';
import 'visit_photo_view.dart';

/// The shopfront photo, when one was filed. Tapping it opens the picture
/// full size, which is the same affordance the panel's visit page gives.
///
/// A visit with no photo still gets the card, saying so: on a visit the
/// office is querying, "the app did not send one" is an answer, and an
/// absent card would read as the screen having forgotten to ask.
class VisitPhotoCard extends StatelessWidget {
  const VisitPhotoCard({required this.visit, super.key});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final url = visit.photoUrl;
    final takenAt = visit.photoTakenAt;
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
                  builder: (_) =>
                      VisitPhotoScreen(url: url, takenAtLabel: takenAtLabel),
                ),
              ),
              child: VisitPhotoView(url: url),
            ),
        ],
      ),
    );
  }
}
