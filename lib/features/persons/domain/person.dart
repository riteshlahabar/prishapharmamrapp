/// A doctor, hospital or medical store, as `PersonResource` sends them.
///
/// Two lists are built from this, and they ask different questions. The visit
/// form's picker uses the territory-scoped list; My Clients uses
/// `?mine=1` — the clients this rep is the assigned MR of, wherever they sit.
/// Both are scoped server-side, so the app never sends a filter it could
/// tamper with (docs/api/v1-mr.md).
///
/// Carries every field the edit form reopens, not only the ones a list row
/// prints: My Clients is where editing starts, and the row it already has is
/// the form's initial value — there is no `GET /persons/{id}` to fetch one
/// back.
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.type,
    required this.typeLabel,
    this.mobile,
    this.otherMobiles = const [],
    this.email,
    this.address,
    this.city,
    this.specialization,
    this.regionName,
    this.telecallerId,
    this.telecallerName,
  });

  final int id;
  final String name;
  final String type;
  final String typeLabel;
  final String? mobile;

  /// Up to four numbers beside [mobile], the primary. Empty from a server
  /// that does not send them yet.
  final List<String> otherMobiles;

  /// Every number there is, the primary first.
  List<String> get numbers => [
    for (final number in [mobile ?? '', ...otherMobiles])
      if (number.trim().isNotEmpty) number,
  ];
  final String? email;
  final String? address;
  final String? city;
  final String? specialization;
  final String? regionName;

  /// The telecaller on the other side of this client — whoever added it.
  /// Null on a client an admin left one-sided; a client added from either app
  /// always has both. The id is what the edit form's dropdown reopens on.
  final int? telecallerId;
  final String? telecallerName;

  /// The line under the name in a list row: whatever of these exists.
  String get subtitle => [
    typeLabel,
    if ((specialization ?? '').isNotEmpty) specialization,
    if ((city ?? '').isNotEmpty) city,
  ].join(' · ');

  /// What to hand the phone's map app, or empty when there is nothing to
  /// look up.
  ///
  /// The address and the city are joined because either alone is often not
  /// a place: "12 Clinic Road" exists in every town, and a city on its own
  /// drops the map in the middle of it. The name leads so the pin reads as
  /// the client rather than as a street — maps match on it, and a clinic or
  /// a hospital is frequently a listing in its own right.
  String get mapQuery => [
    name,
    if ((address ?? '').isNotEmpty) address,
    if ((city ?? '').isNotEmpty) city,
  ].join(', ');

  /// Whether there is an address worth opening a map on. A client with
  /// neither a street nor a city would send the map app searching for a
  /// name, which lands anywhere.
  bool get hasPlace =>
      (address ?? '').isNotEmpty || (city ?? '').isNotEmpty;

  factory Person.fromJson(Map<String, dynamic> json) => Person(
    id: (json['id'] as num?)?.toInt() ?? 0,
    name: json['name'] as String? ?? '',
    type: json['type'] as String? ?? '',
    typeLabel: json['type_label'] as String? ?? '',
    mobile: json['mobile'] as String?,
    otherMobiles: [...?(json['other_mobiles'] as List?)?.whereType<String>()],
    email: json['email'] as String?,
    address: json['address'] as String?,
    city: json['city'] as String?,
    specialization: json['specialization'] as String?,
    regionName: (json['region'] as Map?)?['name'] as String?,
    telecallerId:
        ((json['assigned_telecaller'] as Map?)?['id'] as num?)?.toInt(),
    telecallerName: (json['assigned_telecaller'] as Map?)?['name'] as String?,
  );
}
