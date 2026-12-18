import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/constants.dart';
import '../domain/assignee.dart';
import '../domain/client_type.dart';
import '../domain/person.dart';

class PersonsRepository {
  const PersonsRepository(this._api);

  final ApiClient _api;

  /// The reps' own assignments in their territory, active only — the scoping
  /// is the server's, so there is no region parameter to send. This is the
  /// visit form's picker.
  Future<Paginated<Person>> list({int page = 1, String? search}) async {
    final envelope = await _api.get(
      AppConstants.persons,
      query: {
        'page': page,
        'per_page': AppConstants.pageSize,
        if ((search ?? '').trim().isNotEmpty) 'search': search!.trim(),
      },
    );

    return Paginated.from(envelope, Person.fromJson);
  }

  /// My Clients: the clients this rep is the assigned MR of.
  ///
  /// `mine=1` swaps the server's clamp from territory to ownership, which is
  /// what makes a client a telecaller added and handed to this rep show up
  /// here even when it sits in a region the rep does not cover.
  Future<Paginated<Person>> mine({int page = 1, String? search}) async {
    final envelope = await _api.get(
      AppConstants.persons,
      query: {
        'mine': 1,
        'page': page,
        'per_page': AppConstants.pageSize,
        if ((search ?? '').trim().isNotEmpty) 'search': search!.trim(),
      },
    );

    return Paginated.from(envelope, Person.fromJson);
  }

  /// Adds a client. This rep becomes its MR; the telecaller is optional and
  /// left unassigned when none is picked, for an admin to fill in later.
  ///
  /// `assigned_mr_id` is never sent — the server takes it from the token, the
  /// same rule as `mr_id` on a visit — and neither is the region, which the
  /// server reads off this rep's territory. Sending either is a 422, so this
  /// method is the contract as much as the convenience.
  Future<Person> create({
    required String name,
    required String type,
    required String mobile,
    List<String>? otherMobiles,
    int? telecallerId,
    String? email,
    String? city,
    String? address,
    String? specialization,
  }) async {
    final envelope = await _api.post(
      AppConstants.persons,
      body: {
        'name': name.trim(),
        'type': type,
        'mobile': mobile.trim(),
        // Left out when the form did not change them: an absent key is
        // "leave the extra numbers as they are".
        'other_mobiles': ?otherMobiles,
        // Dropped from the body rather than sent as null when nobody is
        // picked: the field is optional, and leaving it out says so plainest.
        'assigned_telecaller_id': ?telecallerId,
        if ((email ?? '').trim().isNotEmpty) 'email': email!.trim(),
        if ((city ?? '').trim().isNotEmpty) 'city': city!.trim(),
        if ((address ?? '').trim().isNotEmpty) 'address': address!.trim(),
        if ((specialization ?? '').trim().isNotEmpty)
          'specialization': specialization!.trim(),
      },
    );

    return Person.fromJson(envelope.dataMap);
  }

  /// Edits a client this rep is the MR of.
  ///
  /// A PATCH, and deliberately a full one: the edit form opens on the client
  /// and saves every field it showed, so "cleared the email" and "did not
  /// touch the email" are both sent — as null and as the old value. An
  /// optional field that is empty goes as null rather than being dropped,
  /// which is how the server is told to clear the column; the add call does
  /// the opposite, because there is nothing there to clear.
  ///
  /// `assigned_mr_id`, `region_id` and `is_active` are never sent, the same
  /// contract as [create]: the first is this rep by definition, and sending
  /// any of the three is a 422 naming the field.
  Future<Person> update({
    required int id,
    required String name,
    required String type,
    required String mobile,
    List<String>? otherMobiles,
    int? telecallerId,
    String? email,
    String? city,
    String? address,
    String? specialization,
  }) async {
    final envelope = await _api.patch(
      AppConstants.person(id),
      body: {
        'name': name.trim(),
        'type': type,
        'mobile': mobile.trim(),
        // Left out when the form did not change them: an absent key is
        // "leave the extra numbers as they are".
        'other_mobiles': ?otherMobiles,
        // Null, not absent: unassigning the telecaller is a change the form
        // can make, and an absent key would read as "leave them on it".
        'assigned_telecaller_id': telecallerId,
        'email': _orNull(email),
        'city': _orNull(city),
        'address': _orNull(address),
        // Only for a kind that keeps one. The server nulls it on the others
        // anyway, and on an edit that matters: changing a doctor to a
        // medical store has to take the specialization with it.
        'specialization': _orNull(specialization),
      },
    );

    return Person.fromJson(envelope.dataMap);
  }

  /// An optional field as the server reads it: trimmed text, or null for
  /// "there is nothing in this box".
  static String? _orNull(String? value) =>
      (value ?? '').trim().isEmpty ? null : value!.trim();

  /// The kinds of client the form may offer, straight from the panel's
  /// master. A plain array, not a page.
  Future<List<ClientType>> clientTypes() async {
    final envelope = await _api.get(AppConstants.clientTypes);

    return envelope.dataList.map(ClientType.fromJson).toList();
  }

  /// Every active telecaller, for the Add Client dropdown. Also a plain
  /// array — it is a picker, not a list to page through.
  Future<List<Assignee>> telecallers() async {
    final envelope = await _api.get(AppConstants.telecallers);

    return envelope.dataList.map(Assignee.fromJson).toList();
  }
}
