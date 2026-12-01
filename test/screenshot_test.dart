@Tags(['screenshot'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mr_app/core/api/api_envelope.dart';
import 'package:mr_app/core/api/token_store.dart';
import 'package:mr_app/core/app_theme.dart';
import 'package:mr_app/core/state/providers.dart';
import 'package:mr_app/features/attendance/domain/attendance.dart';
import 'package:mr_app/features/attendance/state/attendance_controller.dart';
import 'package:mr_app/features/attendance/ui/home_screen.dart';
import 'package:mr_app/features/auth/domain/app_user.dart';
import 'package:mr_app/features/auth/state/auth_controller.dart';
import 'package:mr_app/features/auth/ui/login_screen.dart';
import 'package:mr_app/features/messages/domain/message.dart';
import 'package:mr_app/features/messages/state/messages_controller.dart';
import 'package:mr_app/features/messages/ui/inbox_screen.dart';
import 'package:mr_app/features/visits/domain/visit.dart';
import 'package:mr_app/features/visits/domain/visit_product_line.dart';
import 'package:mr_app/features/visits/domain/visit_purpose.dart';
import 'package:mr_app/features/visits/state/visits_controller.dart';
import 'package:mr_app/features/visits/ui/visit_details_screen.dart';
import 'package:mr_app/features/visits/ui/visits_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders each screen to a PNG so the design can actually be looked at.
/// Not golden assertions — these are for human review of the ProKit styling.
/// Run with: flutter test test/screenshot_test.dart
class _Att extends AttendanceController {
  _Att(this.v);
  final Attendance v;
  @override
  Future<Attendance> build() async => v;
}

class _Auth extends AuthController {
  @override
  AppUser? build() => const AppUser(
        id: 1,
        name: 'Asha Patel',
        email: 'asha.patel@prishapharma.in',
        role: 'mr',
        mobile: '98200 11223',
        regions: [Region(id: 1, name: 'Pune West', code: 'PW')],
      );
}

class _Visits extends VisitsController {
  @override
  Future<Paginated<Visit>> build() async => Paginated(
        items: [
          Visit(
            id: 3,
            purpose: VisitPurpose.productDetailing,
            purposeLabel: 'Product detailing',
            personName: 'Dr Meera Joshi',
            visitDate: DateTime(2026, 11, 22),
            inTime: '10:15',
            outTime: '10:45',
            latitude: 18.52,
            longitude: 73.85,
            notes: 'Discussed the new cardio line. Asked for samples.',
          ),
          Visit(
            id: 2,
            purpose: VisitPurpose.sampleDrop,
            purposeLabel: 'Sample drop',
            personName: 'Sunrise Medical Store',
            visitDate: DateTime(2026, 11, 21),
            inTime: '16:00',
            outTime: '16:10',
          ),
        ],
        page: 1,
        lastPage: 1,
        total: 2,
        hasMore: false,
      );
}

/// A fake HTTP stack answering every request with `test/fixtures/shopfront.png`.
///
/// The test binding fails real requests with a 400, which would put the photo
/// card's "could not load" state in the golden instead of the design. These
/// shots exist to be looked at, so the photo has to actually arrive. Installed
/// with `HttpOverrides.runZoned` — see the visit-details shot.
class _FakeHttpClient implements HttpClient {
  // A field, not noSuchMethod: `NetworkImage` builds its shared client as
  // `HttpClient()..autoUncompress = false`, and `super.noSuchMethod` throws
  // on a setter.
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpRequest();

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  // Settable fields rather than noSuchMethod: `super.noSuchMethod` throws on
  // a setter, and callers do assign these before closing the request.
  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  int contentLength = -1;

  @override
  bool bufferOutput = true;

  @override
  Future<HttpClientResponse> close() async => _FakeHttpResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpResponse implements HttpClientResponse {
  static final _bytes = File('test/fixtures/shopfront.png').readAsBytesSync();

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A fully-filled visit for the detail screen: every row on it has something
/// to show, which is the point of looking at this one.
final _detailedVisit = Visit(
  id: 3,
  purpose: VisitPurpose.productDetailing,
  purposeLabel: 'Product detailing',
  personName: 'Dr Meera Joshi',
  personTypeLabel: 'doctor',
  personMobile: '98220 44556',
  personCity: 'Pune',
  visitDate: DateTime(2026, 11, 22),
  inTime: '10:15',
  outTime: '10:45',
  durationMinutes: 30,
  latitude: 18.5204,
  longitude: 73.8567,
  locationFetchedAt: DateTime(2026, 11, 22, 10, 14),
  hasPhoto: true,
  photoUrl: 'https://crm.example.test/api/v1/visits/3/photo',
  photoTakenAt: DateTime(2026, 11, 22, 10, 16),
  recordedAt: DateTime(2026, 11, 22, 10, 47),
  notes: 'Discussed the new cardio line. Asked for samples on the next round.',
  products: const [
    VisitProductLine(
      productId: 1,
      name: 'Cardiozen 10mg',
      boxQty: 3,
      unitCost: 120.50,
      lineTotal: 361.50,
    ),
    VisitProductLine(
      productId: 2,
      name: 'Pharmavit D3',
      boxQty: 2,
      unitCost: 86,
      lineTotal: 172,
    ),
  ],
);

class _Inbox extends InboxController {
  @override
  Future<Paginated<Message>> build() async => Paginated(
        items: [
          Message(
            id: 18,
            subject: 'Dr Phase3 wants a sample',
            body: 'Spoke to the doctor this morning. They asked for a sample '
                'pack of the new line on your next round.',
            isRead: false,
            fromName: 'Ravi (telecaller)',
            personName: 'Dr Meera Joshi',
            sentAt: DateTime(2026, 11, 22, 9, 12),
          ),
          Message(
            id: 17,
            subject: 'Pharmacy asked about delivery',
            body: 'Sunrise Medical want to know the next delivery date.',
            isRead: true,
            fromName: 'Ravi (telecaller)',
            sentAt: DateTime(2026, 11, 20, 15, 40),
          ),
        ],
        page: 1,
        lastPage: 1,
        total: 2,
        hasMore: false,
      );
}

class _Unread extends UnreadCount {
  @override
  Future<int> build() async => 1;
}

/// Loads real fonts so the PNGs show text instead of the test font's boxes.
///
/// `flutter test` ships a placeholder font and google_fonts cannot fetch
/// anything offline, so without this the goldens prove layout but are
/// useless for looking at the design. Roboto and the Material icon font both
/// come with the SDK.
Future<void> loadFonts() async {
  // flutter_tester lives at <cache>/artifacts/engine/<platform>/, so three
  // levels up is the artifacts directory the fonts sit in.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent.path;
  final dir = Directory('$artifacts/material_fonts');

  if (!dir.existsSync()) return;

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    var found = false;

    for (final name in files) {
      final file = File('${dir.path}/$name');
      if (file.existsSync()) {
        loader.addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
        found = true;
      }
    }

    if (found) await loader.load();
  }

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// The app theme with Roboto substituted for Poppins.
///
/// google_fonts fetches Poppins at runtime and cannot do so offline in a
/// test, so it falls back to the placeholder font and every glyph renders
/// as a box. Swapping in the SDK's Roboto makes these PNGs readable. Colour,
/// spacing and layout are the app's own; only the typeface differs.
ThemeData get reviewTheme {
  final base = AppTheme.light;

  const label = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
    // The button themes carry their own Poppins TextStyle, so replacing the
    // text theme alone would still leave every button label as boxes.
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(
        textStyle: WidgetStateProperty.all(label),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(
        textStyle: WidgetStateProperty.all(label),
      ),
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: 'Roboto', fontSize: 12),
      ),
    ),
  );
}

/// Pumps a ready-made widget tree and writes a PNG of it.
///
/// Takes the whole tree rather than a list of overrides because Riverpod 3
/// does not export the `Override` type, so a helper cannot name it.
Future<void> shoot(
  WidgetTester tester,
  String name,
  Widget tree, {
  double physicalHeight = 2160,
}) async {
  // A typical mid-range Android handset, which is what reps carry. A screen
  // that scrolls well past one of those is shot taller instead: the point of
  // these is to look at the whole design, not to prove it scrolls.
  tester.view.physicalSize = Size(1080, physicalHeight);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await loadFonts();
  await tester.pumpWidget(tree);

  // Real async time, for a screen with a network image on it: the fetch and
  // the decode are genuinely asynchronous, and `pumpAndSettle` alone only
  // advances the fake clock. (`pump` is illegal inside `runAsync`, which is
  // why this is a bare delay between two pumps.)
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );

  await tester.pumpAndSettle();

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('golden/$name.png'),
  );
}

/// The common scope: a signed-in rep and one unread message.
Widget scoped(Widget screen, {List<Object?> extra = const []}) => ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_Auth.new),
        unreadCountProvider.overrideWith(_Unread.new),
      ],
      child: MaterialApp(theme: reviewTheme, home: screen),
    );

void main() {
  testWidgets('login', (t) async {
    await shoot(
      t,
      'login',
      ProviderScope(
        child: MaterialApp(theme: reviewTheme, home: const LoginScreen()),
      ),
    );
  });

  testWidgets('home fresh day', (t) async {
    await shoot(
      t,
      'home_fresh',
      ProviderScope(
        overrides: [
          // Hold the clock: the header prints the date, and a golden taken
          // against the real one is stale by tomorrow.
          todayProvider.overrideWithValue(DateTime(2026, 11, 23)),
          authControllerProvider.overrideWith(_Auth.new),
          unreadCountProvider.overrideWith(_Unread.new),
          attendanceControllerProvider.overrideWith(
            () => _Att(const Attendance(
                canCheckIn: true, canCheckOut: false, status: 'Absent')),
          ),
        ],
        child: MaterialApp(theme: reviewTheme, home: const HomeScreen()),
      ),
    );
  });

  testWidgets('home on duty', (t) async {
    await shoot(
      t,
      'home_on_duty',
      ProviderScope(
        overrides: [
          // Hold the clock: the header prints the date, and a golden taken
          // against the real one is stale by tomorrow.
          todayProvider.overrideWithValue(DateTime(2026, 11, 23)),
          authControllerProvider.overrideWith(_Auth.new),
          unreadCountProvider.overrideWith(_Unread.new),
          attendanceControllerProvider.overrideWith(
            () => _Att(Attendance(
              id: 9,
              canCheckIn: false,
              canCheckOut: true,
              status: 'On duty',
              checkInAt: DateTime(2026, 11, 22, 9, 12),
              workedMinutes: 215,
            )),
          ),
        ],
        child: MaterialApp(theme: reviewTheme, home: const HomeScreen()),
      ),
    );
  });

  testWidgets('visits', (t) async {
    await shoot(
      t,
      'visits',
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_Auth.new),
          unreadCountProvider.overrideWith(_Unread.new),
          visitsControllerProvider.overrideWith(_Visits.new),
        ],
        child: MaterialApp(theme: reviewTheme, home: const VisitsScreen()),
      ),
    );
  });

  testWidgets('visit details', (t) async {
    // The photo goes up with the app's bearer token, so this screen needs a
    // token store and something on the other end of the request.
    SharedPreferences.setMockInitialValues({'auth_token': 'screenshot'});
    final tokens = await TokenStore.open();

    // `HttpOverrides.runZoned`, not `HttpOverrides.global`: the test binding
    // already runs the body inside a zone whose override fails every request
    // with a 400, and a zone-scoped override beats the global one. Nesting a
    // zone inside it is the only way to be heard.
    await HttpOverrides.runZoned(
      () => shoot(
        t,
        'visit_details',
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_Auth.new),
            unreadCountProvider.overrideWith(_Unread.new),
            tokenStoreProvider.overrideWithValue(tokens),
          ],
          child: MaterialApp(
            theme: reviewTheme,
            home: VisitDetailsScreen(visit: _detailedVisit),
          ),
        ),
        // Two handsets tall: this screen runs from the header to the product
        // lines, and a one-screen shot would cut it at the photo.
        physicalHeight: 4200,
      ),
      createHttpClient: (_) => _FakeHttpClient(),
    );
  });

  testWidgets('inbox', (t) async {
    await shoot(
      t,
      'inbox',
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_Auth.new),
          unreadCountProvider.overrideWith(_Unread.new),
          inboxControllerProvider.overrideWith(_Inbox.new),
        ],
        child: MaterialApp(theme: reviewTheme, home: const InboxScreen()),
      ),
    );
  });
}
