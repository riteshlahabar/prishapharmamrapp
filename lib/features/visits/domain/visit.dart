import '../../../core/app_time.dart';
import 'visit_product_line.dart';
import 'visit_purpose.dart';

/// A filed visit, as `VisitResource` sends it.
class Visit {
  const Visit({
    required this.id,
    required this.purposeLabel,
    this.visitDate,
    this.purpose,
    this.inTime,
    this.outTime,
    this.durationMinutes,
    this.notes,
    this.personId,
    this.personName,
    this.personTypeLabel,
    this.personMobile,
    this.personCity,
    this.latitude,
    this.longitude,
    this.locationAddress,
    this.locationFetchedAt,
    this.hasPhoto = false,
    this.photoUrl,
    this.photoTakenAt,
    this.recordedAt,
    this.products = const [],
  });

  final int id;
  final DateTime? visitDate;
  final VisitPurpose? purpose;
  final String purposeLabel;
  final String? inTime;
  final String? outTime;
  final int? durationMinutes;
  final String? notes;
  final int? personId;
  final String? personName;
  final String? personTypeLabel;
  final String? personMobile;
  final String? personCity;
  final double? latitude;
  final double? longitude;

  /// The street address behind those coordinates, resolved on the server
  /// from OpenStreetMap and stored with the visit.
  ///
  /// Null for a few seconds after a visit is filed — the server answers the
  /// phone first and looks the address up afterwards — and null for good
  /// where OSM has nothing mapped. [locationLabel] falls back to the
  /// coordinates in both cases, so the screen is never blank.
  final String? locationAddress;

  /// When the *device* read the GPS, which is not when the server received
  /// the visit — the panel shows both clocks, and so does the detail sheet.
  final DateTime? locationFetchedAt;

  /// Whether a shopfront photo went up with it.
  final bool hasPhoto;

  /// Where to fetch that photo, or null when there is none.
  ///
  /// A URL and not bytes: a page of twenty visits would otherwise carry
  /// twenty photos nobody has opened. The file is still on the server's
  /// private disk — this route wants the app's bearer token like any other,
  /// and inherits the visit's own scope, so the URL alone opens nothing.
  final String? photoUrl;

  /// The device clock at the shutter, when the app sent it.
  final DateTime? photoTakenAt;

  /// When the server received it, which is not when the visit happened —
  /// a late entry is visible as one.
  final DateTime? recordedAt;

  /// What was detailed. Empty on most visits, and empty rather than absent
  /// when the endpoint did not load the lines.
  final List<VisitProductLine> products;

  bool get isGeotagged => latitude != null && longitude != null;

  String get timeLabel {
    final from = AppTime.clockLabel(inTime);
    final to = AppTime.clockLabel(outTime);

    if (from == null && to == null) return '—';
    if (to == null) return 'from $from';
    if (from == null) return 'until $to';

    return '$from – $to';
  }

  /// `1h 05m`, or a dash unless both ends were given — an unfinished entry
  /// stays honest, exactly as `Visit::durationLabel()` does in the panel.
  String get durationLabel {
    final minutes = durationMinutes;

    return minutes == null
        ? '—'
        : '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m';
  }

  String get coordinatesLabel =>
      isGeotagged ? '$latitude, $longitude' : 'Not captured';

  bool get hasAddress => locationAddress != null && locationAddress!.isNotEmpty;

  /// What the screen prints for "where": the address when the server has
  /// one, the raw reading when it does not. Never blank — a visit that
  /// carried a GPS fix did record *something* about where it happened.
  ///
  /// The same order of preference as `Visit::locationLabel()` in the panel,
  /// so the rep and the office read one answer and not two.
  String get locationLabel => hasAddress ? locationAddress! : coordinatesLabel;

  /// What the whole visit was worth, summed from the lines rather than asked
  /// of the server: the figures are already on each line.
  double get productsTotal =>
      products.fold(0, (sum, line) => sum + line.lineTotal);

  factory Visit.fromJson(Map<String, dynamic> json) {
    final person = (json['person'] as Map?)?.cast<String, dynamic>();

    return Visit(
      id: (json['id'] as num?)?.toInt() ?? 0,
      visitDate: DateTime.tryParse(json['visit_date'] as String? ?? ''),
      purpose: VisitPurpose.fromValue(json['purpose'] as String?),
      purposeLabel: json['purpose_label'] as String? ?? '',
      inTime: json['in_time'] as String?,
      outTime: json['out_time'] as String?,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      personId: (person?['id'] as num?)?.toInt(),
      personName: person?['name'] as String?,
      // The master's wording when the server sent it; the raw slug is the
      // fallback for a build talking to an older API.
      personTypeLabel:
          person?['type_label'] as String? ?? person?['type'] as String?,
      personMobile: person?['mobile'] as String?,
      personCity: person?['city'] as String?,
      // decimal(10,7) arrives as a string, so parse rather than cast.
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      locationAddress: json['location_address'] as String?,
      locationFetchedAt: DateTime.tryParse(
        json['location_fetched_at'] as String? ?? '',
      ),
      hasPhoto: json['has_photo'] == true,
      photoUrl: json['photo_url'] as String?,
      photoTakenAt: DateTime.tryParse(json['photo_taken_at'] as String? ?? ''),
      recordedAt: DateTime.tryParse(json['recorded_at'] as String? ?? ''),
      // `whenLoaded` server-side, so the key is absent on an endpoint that
      // did not eager load the lines. Absent reads the same as none here.
      products: [
        for (final line in (json['products'] as List?) ?? const [])
          if (line is Map)
            VisitProductLine.fromJson(line.cast<String, dynamic>()),
      ],
    );
  }

  static double? _toDouble(dynamic value) => switch (value) {
    num n => n.toDouble(),
    String s => double.tryParse(s),
    _ => null,
  };
}
