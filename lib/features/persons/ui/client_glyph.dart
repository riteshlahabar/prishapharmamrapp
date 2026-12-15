import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/brand.dart';
import '../domain/person.dart';

/// The tinted icon that stands for a client's kind, so a long list is
/// scannable before it is read.
///
/// One widget rather than a switch in every list that shows clients: My
/// Clients and the visit form's picker are the same client either way, and a
/// hospital that looked blue in one place and teal in the other would read as
/// two different things.
class ClientGlyph extends StatelessWidget {
  const ClientGlyph({required this.client, this.size = 38, super.key});

  final Person client;
  final double size;

  /// The client's colour, chosen by meaning and never by position in a list.
  /// Public because a card tints its chip and its buttons with the same hue
  /// as the glyph on it.
  static Color hueOf(Person client) => switch (client.type) {
    'hospital' => AppTheme.tileBlue,
    'medical' => AppTheme.tileGreen,
    _ => AppTheme.tileTeal,
  };

  static IconData iconOf(Person client) => switch (client.type) {
    'hospital' => Icons.local_hospital_outlined,
    'medical' => Icons.storefront_outlined,
    _ => Icons.person_outline,
  };

  @override
  Widget build(BuildContext context) =>
      IconPad(icon: iconOf(client), colour: hueOf(client), size: size);
}
