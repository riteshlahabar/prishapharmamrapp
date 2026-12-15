import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mr_app/core/api/api_envelope.dart';
import 'package:mr_app/core/app_theme.dart';
import 'package:mr_app/core/location/location_service.dart';
import 'package:mr_app/core/state/paged_list.dart';
import 'package:mr_app/core/state/providers.dart';
import 'package:mr_app/features/persons/domain/person.dart';
import 'package:mr_app/features/persons/state/persons_controller.dart';
import 'package:mr_app/features/products/state/products_controller.dart';
import 'package:mr_app/features/visits/ui/visit_form_screen.dart';

/// The Add visit form's client picker.
///
/// The field is called Clients and it is not a dropdown: the list is a server
/// page, so the search box inside the sheet is what finds a client in a
/// territory with hundreds of them. What is checked here is that the typed
/// search reaches the server keyed as the query, and that picking a result
/// puts it back on the form.
void main() {
  const meera = Person(
    id: 7,
    name: 'Dr Meera Joshi',
    type: 'doctor',
    typeLabel: 'Doctor',
    specialization: 'Cardiology',
    city: 'Pune',
  );

  const sunrise = Person(
    id: 9,
    name: 'Sunrise Hospital',
    type: 'hospital',
    typeLabel: 'Hospital',
    city: 'Nashik',
  );

  /// What the fake server answers, keyed the way the provider asks: the empty
  /// query is the first page, anything else is a search.
  const answers = <String, List<Person>>{
    '': [meera, sunrise],
    'sun': [sunrise],
    'zzz': [],
  };

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productsProvider.overrideWith((ref) async => const []),
          personsSearchProvider.overrideWith2(
            (query) => _Search(query, answers[query] ?? const []),
          ),
          // No GPS in a test: the form opens with a note instead of waiting
          // on a platform channel that is not there.
          locationServiceProvider.overrideWithValue(const _NoLocation()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const VisitFormScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Tap to search and pick a client'));
    await tester.pumpAndSettle();
  }

  /// Types into the sheet's search box and waits out the debounce, which is
  /// what turns a typed word into one request.
  Future<void> search(WidgetTester tester, String query) async {
    // The sheet's own box: the form behind it has a notes field, which is
    // also a TextField.
    await tester.enterText(
      find.widgetWithIcon(TextField, Icons.search),
      query,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  testWidgets('the field is called Clients, not Person', (tester) async {
    await pump(tester);

    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('Person'), findsNothing);
  });

  testWidgets('the sheet searches on what is typed', (tester) async {
    await pump(tester);
    await openSheet(tester);

    // The unfiltered first page is there to begin with.
    expect(find.text('Dr Meera Joshi'), findsOneWidget);
    expect(find.text('Sunrise Hospital'), findsOneWidget);

    await search(tester, 'sun');

    expect(find.text('Dr Meera Joshi'), findsNothing);
    expect(find.text('Sunrise Hospital'), findsOneWidget);
  });

  testWidgets('a search that matches nothing says so', (tester) async {
    await pump(tester);
    await openSheet(tester);
    await search(tester, 'zzz');

    expect(find.text('No match'), findsOneWidget);
  });

  testWidgets('picking a client fills the field', (tester) async {
    await pump(tester);
    await openSheet(tester);
    await search(tester, 'sun');
    await tester.tap(find.text('Sunrise Hospital'));
    await tester.pumpAndSettle();

    // The sheet is gone and the client is on the form, with the line that
    // tells two clinics of the same name apart.
    expect(find.text('Tap to search and pick a client'), findsNothing);
    expect(find.text('Sunrise Hospital'), findsOneWidget);
    expect(find.text('Hospital · Nashik'), findsOneWidget);
  });
}

/// A phone with location switched off, so the form's early fix fails fast.
/// One search's answer as a single, complete page — no server behind it.
class _Search extends PersonsSearch {
  _Search(super.query, this.rows);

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

class _NoLocation extends LocationService {
  const _NoLocation();

  @override
  Future<GeoFix> current() async => throw const LocationException(
    LocationProblem.serviceDisabled,
    'Location is switched off on this phone. Turn it on to continue.',
  );
}
