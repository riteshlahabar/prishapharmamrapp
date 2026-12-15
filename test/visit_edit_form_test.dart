import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mr_app/core/app_theme.dart';
import 'package:mr_app/features/products/domain/product.dart';
import 'package:mr_app/features/products/state/products_controller.dart';
import 'package:mr_app/features/visits/domain/visit.dart';
import 'package:mr_app/features/visits/domain/visit_product_line.dart';
import 'package:mr_app/features/visits/domain/visit_purpose.dart';
import 'package:mr_app/features/visits/ui/visit_form_screen.dart';

/// The visit form in amendment mode.
///
/// Saving cannot be driven here without a server, so what is checked is the
/// half that is this screen's own: it opens on what was filed — purpose,
/// both clocks, the notes and the product lines — and it does not offer the
/// three things the API refuses to amend (the person, the GPS fix and the
/// photo), so a rep is never invited to change something that will not take.
void main() {
  const visit = Visit(
    id: 3,
    purpose: VisitPurpose.productDetailing,
    purposeLabel: 'Product detailing',
    personName: 'Dr Meera Joshi',
    inTime: '10:15',
    outTime: '10:45',
    notes: 'Discussed the new cardio line.',
    products: [
      VisitProductLine(
        productId: 1,
        isCustom: false,
        name: 'Cardiozen 10mg',
        boxQty: 3,
        unitCost: 120.50,
        lineTotal: 361.50,
      ),
    ],
  );

  Future<void> pump(WidgetTester tester) async {
    // Tall enough for the whole form: a ListView does not build what is off
    // screen, and the save button is the last thing on it.
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productsProvider.overrideWith(
            (ref) => [
              const Product(
                id: 1,
                name: 'Cardiozen 10mg',
                cost: 120.50,
                boxQty: 40,
              ),
            ],
          ),
          // personsSearchProvider is deliberately left alone: an amendment
          // must not ask for the person list at all, so a real fetch here
          // would itself be the failure.
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const VisitFormScreen(visit: visit),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('opens on what was filed', (tester) async {
    await pump(tester);

    expect(find.text('Edit visit'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Product detailing'), findsOneWidget);
    // The field shows the 12-hour label, not the wire clock.
    expect(find.textContaining('10:15'), findsOneWidget);
    expect(find.textContaining('10:45'), findsOneWidget);
    expect(find.text('Discussed the new cardio line.'), findsOneWidget);
  });

  testWidgets('puts the product lines back on screen', (tester) async {
    await pump(tester);

    expect(find.text('Cardiozen 10mg · ₹120.50'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('does not offer what the API will not amend', (tester) async {
    await pump(tester);

    // The client is shown, but as a locked fact rather than a picker.
    expect(find.text('Dr Meera Joshi'), findsOneWidget);
    expect(find.text('Clients'), findsNothing);
    expect(find.textContaining('Shopfront'), findsNothing);
    // No GPS banner: an amendment reads no fix, so it has nothing to report
    // and nothing to retry. (The locked-fields note does say the word
    // "location", which is why this looks for the banner's own wording.)
    expect(find.textContaining('Getting your location'), findsNothing);
    expect(find.textContaining('saved without one'), findsNothing);
    expect(find.text('Retry'), findsNothing);
  });
}
