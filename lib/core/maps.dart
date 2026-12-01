import 'package:url_launcher/url_launcher.dart';

/// Hands a client's address to whatever map app the phone has.
///
/// Two attempts, in this order:
///
///  1. `geo:0,0?q=<address>` — Android's own "show me this place" intent, so
///     the rep lands in Google Maps (or whatever they have set) with the
///     search already run, and can start navigation from there;
///  2. a `https://www.google.com/maps/search/` link, which every platform
///     can open: the Maps app when it is installed, the browser when it is
///     not. This is also the whole of what iOS gets.
///
/// Nothing is geocoded here and no coordinates are stored on a client — the
/// address is text an admin or a rep typed, so the map app does the matching.
/// That is also why this cannot promise a pin on the right building; it
/// promises the search a rep would otherwise type by hand.
///
/// Returns false when neither attempt found anything to open, so the caller
/// can say so rather than leaving a tap that does nothing.
class MapLauncher {
  const MapLauncher();

  Future<bool> openPlace(String query) async {
    final place = query.trim();

    if (place.isEmpty) return false;

    final encoded = Uri.encodeComponent(place);

    // `Uri.parse`, not `Uri(scheme: 'geo', ...)`: the query has to stay
    // percent-encoded as written, and the Uri constructor would re-encode
    // the escapes.
    final geo = Uri.parse('geo:0,0?q=$encoded');

    try {
      if (await canLaunchUrl(geo) &&
          await launchUrl(geo, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } on Object {
      // No geo handler — an emulator without Maps, or iOS. Fall through to
      // the web link, which is the point of having two.
    }

    final web = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$encoded',
    );

    try {
      return await launchUrl(web, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }
}
