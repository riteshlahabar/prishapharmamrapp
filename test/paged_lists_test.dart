import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_app/core/api/api_envelope.dart';
import 'package:mr_app/core/state/providers.dart';
import 'package:mr_app/features/messages/data/messages_repository.dart';
import 'package:mr_app/features/messages/domain/message.dart';
import 'package:mr_app/features/messages/state/messages_controller.dart';
import 'package:mr_app/features/visits/data/visits_repository.dart';
import 'package:mr_app/features/visits/domain/visit.dart';
import 'package:mr_app/features/visits/state/visits_controller.dart';

/// 45 rows served 20 at a time, as the server does.
Paginated<T> _serve<T>(int page, T Function(int id) row) => Paginated<T>(
  items: [
    for (var i = (page - 1) * 20 + 1; i <= 45 && i <= page * 20; i++) row(i),
  ],
  page: page,
  lastPage: 3,
  total: 45,
  hasMore: page < 3,
);

class _Visits implements VisitsRepository {
  @override
  Future<Paginated<Visit>> history({
    int page = 1,
    String? dateFrom,
    String? dateTo,
  }) async => _serve(page, (id) => Visit.fromJson({'id': id}));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Messages implements MessagesRepository {
  @override
  Future<Paginated<Message>> inbox({
    int page = 1,
    bool unreadOnly = false,
  }) async => _serve(page, (id) => Message.fromJson({'id': id}));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('visits load past the first 20', () async {
    final c = ProviderContainer(
      overrides: [visitsRepositoryProvider.overrideWithValue(_Visits())],
    );
    addTearDown(c.dispose);
    c.listen(visitsControllerProvider, (_, _) {});

    expect(
      (await c.read(visitsControllerProvider.future)).items,
      hasLength(20),
    );
    await c.read(visitsControllerProvider.notifier).loadMore();
    await c.read(visitsControllerProvider.notifier).loadMore();

    final list = c.read(visitsControllerProvider).requireValue;
    expect(list.items, hasLength(45));
    expect(list.hasMore, isFalse);
  });

  test('the inbox loads past the first 20', () async {
    final c = ProviderContainer(
      overrides: [messagesRepositoryProvider.overrideWithValue(_Messages())],
    );
    addTearDown(c.dispose);
    c.listen(inboxControllerProvider, (_, _) {});

    await c.read(inboxControllerProvider.future);
    await c.read(inboxControllerProvider.notifier).loadMore();

    expect(c.read(inboxControllerProvider).requireValue.items, hasLength(40));
  });
}
