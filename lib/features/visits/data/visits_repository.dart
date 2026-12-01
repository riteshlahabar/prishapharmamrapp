import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/constants.dart';
import '../../../core/location/location_service.dart';
import '../../products/domain/product.dart';
import '../domain/visit.dart';
import '../domain/visit_purpose.dart';
import '../domain/visit_photo.dart';

class VisitsRepository {
  const VisitsRepository(this._api);

  final ApiClient _api;

  /// This rep's filed visits, newest first.
  ///
  /// [dateFrom] and [dateTo] are inclusive `yyyy-MM-dd` days, filtered on the
  /// server against `visit_date` — the day the visit happened, not the day it
  /// was uploaded. Filtering there rather than here means "today" is one
  /// short page instead of the whole history paged through on the handset.
  Future<Paginated<Visit>> history({
    int page = 1,
    String? dateFrom,
    String? dateTo,
  }) async {
    final envelope = await _api.get(
      AppConstants.visits,
      query: {
        'page': page,
        'per_page': AppConstants.pageSize,
        // Left out when absent: the server reads a missing key as "no
        // bound", and an empty string would be a malformed date.
        'date_from': ?dateFrom,
        'date_to': ?dateTo,
      },
    );

    return Paginated.from(envelope, Visit.fromJson);
  }

  /// Corrects a visit this rep filed.
  ///
  /// Only what the rep can still change: the purpose, the two clocks, the
  /// notes and the product lines. The person, the coordinates and the photo
  /// are fixed once filed — the first would rewrite history, the other two
  /// are the evidence the rep was standing there (docs/api/v1-mr.md).
  ///
  /// Every field goes on every call, so "cleared" is sent as explicitly as
  /// "changed": a PATCH that omitted the notes would leave the old ones in
  /// place, and the rep who deleted them would not know.
  Future<Visit> update({
    required int id,
    required VisitPurpose purpose,
    String? inTime,
    String? outTime,
    String? notes,
    List<ProductLineInput> products = const [],
  }) async {
    final envelope = await _api.patch(
      AppConstants.visit(id),
      body: {
        'purpose': purpose.value,
        // The pair moves together, as on the panel: the server rejects an
        // out time with no in time rather than guess at the missing half.
        'in_time': inTime,
        'out_time': outTime,
        'notes': (notes ?? '').isEmpty ? null : notes,
        'products': [for (final line in products) line.toJson()],
      },
    );

    return Visit.fromJson(envelope.dataMap);
  }

  /// Files a visit. `mr_id` is never sent: the server takes it from the
  /// token, so a tampered build cannot file under another rep's name.
  ///
  /// With a [photo] the whole thing goes as **one** multipart request rather
  /// than a visit followed by an upload: a second call that failed would
  /// leave a saved visit with no picture, and no obvious way for the rep to
  /// tell. One request means the visit and its photo arrive together or not
  /// at all.
  Future<Visit> create({
    required int personId,
    required VisitPurpose purpose,
    String? inTime,
    String? outTime,
    String? notes,
    GeoFix? fix,
    VisitPhoto? photo,
    List<ProductLineInput> products = const [],
  }) async {
    final fields = <String, dynamic>{
      'person_id': personId,
      'purpose': purpose.value,
      'in_time': ?inTime,
      'out_time': ?outTime,
      if ((notes ?? '').isNotEmpty) 'notes': notes,
      // Left out entirely when empty: the server reads an absent key as
      // "no products", and sending [] would say the same thing louder.
      if (products.isNotEmpty)
        'products': [for (final line in products) line.toJson()],
      // Both coordinates or neither; the timestamp says when the device
      // read them, which the server keeps beside its own receive time.
      if (fix != null) ...{
        'latitude': fix.latitude,
        'longitude': fix.longitude,
        'location_fetched_at': fix.takenAt.toUtc().toIso8601String(),
      },
      if (photo != null)
        'photo_taken_at': photo.takenAt.toUtc().toIso8601String(),
    };

    final envelope = await _api.post(
      AppConstants.visits,
      body: photo == null
          ? fields
          // FormData flattens the nested product rows to
          // `products[0][product_id]`, which Laravel reads back as the same
          // array it gets from JSON.
          : FormData.fromMap({
              ...fields,
              'photo': MultipartFile.fromBytes(
                photo.bytes,
                filename: photo.filename,
              ),
            }),
    );

    return Visit.fromJson(envelope.dataMap);
  }
}
