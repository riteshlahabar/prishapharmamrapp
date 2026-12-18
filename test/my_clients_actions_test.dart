import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mr_app/core/api/api_envelope.dart';
import 'package:mr_app/core/app_theme.dart';
import 'package:mr_app/core/dialer.dart';
import 'package:mr_app/core/maps.dart';
import 'package:mr_app/core/state/paged_list.dart';
import 'package:mr_app/core/state/providers.dart';
import 'package:mr_app/features/persons/domain/person.dart';
import 'package:mr_app/features/persons/state/persons_controller.dart';
import 'package:mr_app/features/persons/ui/my_clients_screen.dart';

/// The two buttons on a client row: correct the client, or go there.
///
/// Saving cannot be driven here without a server, so what is checked is this
/// screen's own half — that both buttons are on every row, that the map one
/// is dead on a client with no address rather than opening a search for a
/// name, and that what it hands the phone is the address a rep would have
/// typed.
void main() {
  const withAddress = Person(
    id: 7,
    name: 'Dr Meera Joshi',
    type: 'doctor',
    typeLabel: 'Doctor',
    mobile: '9876543210',
    address: '12 Clinic Road',
    city: 'Pune',
  );

  const withoutAddress = Person(
    id: 8,
    name: 'Shree Medical',
    type: 'medical',
    typeLabel: 'Medical store',
    mobile: '9876500000',
  );

  /// Records what the screen asked the phone to open instead of leaving.
  late List<String> opened;

  /// The same for the dialler.
  late List<String?> dialled;

  Future<void> pump(WidgetTester tester, List<Person> clients) async {
    opened = [];
    dialled = [];

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myClientsProvider.overrideWith(() => _MyClients(clients)),
          mapLauncherProvider.overrideWithValue(_RecordingLauncher(opened)),
          dialerProvider.overrideWithValue(_RecordingDialer(dialled)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          // A router, because the edit button pushes a route. The edit
          // screen itself is not what is under test, so the location only
          // has to exist.
          routerConfig: GoRouter(
            initialLocation: '/clients',
            routes: [
              GoRoute(
                path: '/clients',
                builder: (context, state) => const MyClientsScreen(),
                routes: [
                  GoRoute(
                    path: ':id/edit',
                    builder: (context, state) =>
                        const Scaffold(body: Text('edit screen')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('every row offers both actions', (tester) async {
    await pump(tester, [withAddress, withoutAddress]);

    expect(find.byTooltip('Edit client'), findsNWidgets(2));
    expect(find.byTooltip('Open address in maps'), findsOneWidget);
    // The one with nothing to look up keeps its button, disabled, and says
    // why — so the row does not change shape from client to client.
    expect(find.byTooltip('No address on this client yet'), findsOneWidget);
  });

  testWidgets('the map button hands over the name and the address', (
    tester,
  ) async {
    await pump(tester, [withAddress]);

    await tester.tap(find.byTooltip('Open address in maps'));
    await tester.pumpAndSettle();

    expect(opened, ['Dr Meera Joshi, 12 Clinic Road, Pune']);
  });

  testWidgets('a client with no address opens nothing', (tester) async {
    await pump(tester, [withoutAddress]);

    await tester.tap(
      find.byTooltip('No address on this client yet'),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
  });

  testWidgets('the edit button opens the form on that client', (tester) async {
    await pump(tester, [withAddress]);

    await tester.tap(find.byTooltip('Edit client'));
    await tester.pumpAndSettle();

    expect(find.text('edit screen'), findsOneWidget);
  });

  testWidgets('several numbers: pick one, and that one is dialled', (
    tester,
  ) async {
    await pump(tester, [
      const Person(
        id: 9,
        name: 'Dr Asha Rao',
        type: 'doctor',
        typeLabel: 'Doctor',
        mobile: '9000000001',
        otherMobiles: ['9000000002', '9000000003', '9000000004', '9000000005'],
      ),
    ]);

    await tester.tap(find.byTooltip('Call'));
    await tester.pumpAndSettle();

    final tiles = tester.widgetList<ListTile>(find.byType(ListTile));
    expect(
      [for (final tile in tiles) (tile.title! as Text).data],
      [for (var i = 1; i <= 5; i++) '900000000$i'],
    );
    expect((tiles.first.subtitle! as Text).data, 'Main number');
    expect(dialled, isEmpty);

    await tester.tap(find.widgetWithText(ListTile, '9000000003'));
    await tester.pumpAndSettle();

    expect(dialled, ['9000000003']);
  });

  testWidgets('one number is dialled straight away', (tester) async {
    await pump(tester, [withAddress]);

    await tester.tap(find.byTooltip('Call'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(dialled, ['9876543210']);
  });

  testWidgets('a client with no number has a dead call button', (tester) async {
    await pump(tester, [
      const Person(id: 9, name: 'Dr None', type: 'doctor', typeLabel: 'Doctor'),
    ]);

    expect(find.byTooltip('Call'), findsNothing);
    await tester.tap(find.byTooltip('No number'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(dialled, isEmpty);
  });
}

class _RecordingDialer extends Dialer {
  const _RecordingDialer(this.dialled);

  final List<String?> dialled;

  @override
  Future<bool> call(String? number) async {
    dialled.add(number);

    return true;
  }
}

/// A [MapLauncher] that writes down the query instead of leaving the app.
/// My Clients as a single, complete page — no server behind it.
class _MyClients extends MyClients {
  _MyClients(this.rows);

  final List<Person> rows;

  @override
  Future<PagedList<Person>> build() async => PagedList.of([
    Paginated<Person>(
      items: rows,
      page: 1,
      lastPage: 1,
      total: rows.length,
      hasMore: false,
    ),
  ], keyOf);
}

class _RecordingLauncher extends MapLauncher {
  const _RecordingLauncher(this.opened);

  final List<String> opened;

  @override
  Future<bool> openPlace(String query) async {
    opened.add(query);

    return true;
  }
}
