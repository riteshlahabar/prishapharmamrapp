import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mr_app/core/api/token_store.dart';
import 'package:mr_app/core/app_theme.dart';
import 'package:mr_app/core/state/providers.dart';
import 'package:mr_app/features/visits/domain/visit.dart';
import 'package:mr_app/features/visits/domain/visit_purpose.dart';
import 'package:mr_app/features/visits/ui/visit_details_screen.dart';
import 'package:mr_app/features/visits/ui/visit_photo_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The shopfront photo on the visit detail screen.
///
/// The bytes cannot be fetched in a widget test — the binding fails every
/// request — so what is checked here is the half this screen owns: a visit
/// with a photo gets the picture and the shutter time, a visit without one
/// gets the card saying so rather than no card at all, and the request
/// carries the rep's bearer token (a photo route with no token is a 401 and
/// an empty box on a real handset).
void main() {
  const base = Visit(
    id: 3,
    purpose: VisitPurpose.productDetailing,
    purposeLabel: 'Product detailing',
    personName: 'Dr Meera Joshi',
  );

  Future<void> pump(WidgetTester tester, Visit visit) async {
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({'auth_token': 'a-real-token'});
    final tokens = await TokenStore.open();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [tokenStoreProvider.overrideWithValue(tokens)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: VisitDetailsScreen(visit: visit),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('a filed photo is shown, with when the shutter went', (
    tester,
  ) async {
    await pump(
      tester,
      Visit(
        id: base.id,
        purposeLabel: base.purposeLabel,
        purpose: base.purpose,
        personName: base.personName,
        hasPhoto: true,
        photoUrl: 'https://crm.example.test/api/v1/visits/3/photo',
        photoTakenAt: DateTime(2026, 11, 22, 10, 16),
      ),
    );

    expect(find.text('Shopfront photo'), findsOneWidget);
    expect(find.byType(VisitPhotoView), findsOneWidget);
    // The caption carries the 12-hour clock the rest of the app shows.
    expect(find.textContaining('Taken 22 Nov 2026, 10:16'), findsOneWidget);
    expect(find.text('Captured'), findsOneWidget);
  });

  testWidgets('the token goes up with the image request', (tester) async {
    await pump(
      tester,
      const Visit(
        id: 3,
        purposeLabel: 'Product detailing',
        hasPhoto: true,
        photoUrl: 'https://crm.example.test/api/v1/visits/3/photo',
      ),
    );

    final image = tester.widget<Image>(
      find.descendant(
        of: find.byType(VisitPhotoView),
        matching: find.byType(Image),
      ),
    );

    expect(
      (image.image as NetworkImage).headers,
      containsPair('Authorization', 'Bearer a-real-token'),
    );
  });

  testWidgets('a visit with no photo still gets the card', (tester) async {
    await pump(tester, base);

    expect(find.text('Shopfront photo'), findsOneWidget);
    expect(
      find.text('The app did not send one with this visit.'),
      findsOneWidget,
    );
    expect(find.byType(VisitPhotoView), findsNothing);
    expect(find.text('Captured'), findsNothing);
  });
}
