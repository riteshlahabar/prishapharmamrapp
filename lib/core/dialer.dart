import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Overridden in tests, so that a tap on Call can be checked without a phone.
final dialerProvider = Provider<Dialer>((ref) => const Dialer());

/// Hands a number to the phone's dialler.
///
/// Opens the dialler rather than placing the call: no telephony permission,
/// and the rep still sees the number before it rings. Returns false if
/// nothing on the device can handle it, so the caller can say so instead of
/// silently doing nothing. The telecaller app has the same class.
class Dialer {
  const Dialer();

  Future<bool> call(String? number) async {
    final digits = (number ?? '').replaceAll(RegExp(r'[^0-9+]'), '');

    if (digits.isEmpty) return false;

    return launchUrl(
      Uri(scheme: 'tel', path: digits),
      mode: LaunchMode.externalApplication,
    );
  }
}
