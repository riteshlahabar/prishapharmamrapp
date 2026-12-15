import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mr_app/core/app_theme.dart';
import 'package:mr_app/features/products/domain/product.dart';
import 'package:mr_app/features/products/state/products_controller.dart';
import 'package:mr_app/features/products/ui/product_lines_field.dart';
import 'package:mr_app/features/visits/domain/visit_product_line.dart';

/// The custom item row on the products field: a one-off order that is not in
/// the admin's catalogue, entered as a name and an amount with the quantity
/// optional.
///
/// The field is driven directly rather than through the visit form: what is
/// being checked is which lines it publishes, and the form only passes those
/// on to the repository.
void main() {
  const catalogue = [
    Product(id: 1, name: 'Cardiozen 10mg', cost: 120.50, boxQty: 40),
  ];

  /// The last thing the field published, so a test can read what would have
  /// been sent to the server.
  late List<ProductLineInput> published;

  Future<void> pump(
    WidgetTester tester, {
    List<ProductLineInput> initial = const [],
  }) async {
    published = const [];

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [productsProvider.overrideWith((ref) => catalogue)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductLinesField(
                initial: initial,
                onChanged: (lines) => published = lines,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('a custom row asks for a name and an amount only', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Add custom item'));
    await tester.pumpAndSettle();

    expect(find.text('Item name *'), findsOneWidget);
    expect(find.text('Amount *'), findsOneWidget);
    // The quantity is there but unstarred: blank means one box.
    expect(find.text('Qty'), findsOneWidget);
    // No product dropdown on this row — that is the whole point of it.
    expect(find.text('Product *'), findsNothing);
  });

  testWidgets('a name and an amount are enough to publish a line', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Add custom item'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item name *'),
      'Zincovit syrup 200ml',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount *'),
      '85.50',
    );
    await tester.pumpAndSettle();

    expect(published, hasLength(1));
    expect(published.single.isCustom, isTrue);
    expect(published.single.name, 'Zincovit syrup 200ml');
    expect(published.single.amount, 85.50);
    // Left blank, so one box.
    expect(published.single.boxQty, 1);
    expect(published.single.toJson(), {
      'name': 'Zincovit syrup 200ml',
      'amount': 85.50,
      'box_qty': 1,
    });

    // And it counts towards the running total like any other line.
    expect(find.text('₹85.50'), findsOneWidget);
  });

  testWidgets('a quantity multiplies the amount', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Add custom item'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item name *'),
      'Sample kit',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount *'), '40');
    await tester.enterText(find.widgetWithText(TextFormField, 'Qty'), '3');
    await tester.pumpAndSettle();

    expect(published.single.boxQty, 3);
    expect(find.text('₹120.00'), findsOneWidget);
  });

  testWidgets('a half-filled custom row is not published', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Add custom item'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item name *'),
      'Mystery item',
    );
    await tester.pumpAndSettle();

    expect(published, isEmpty);
  });

  testWidgets('catalogue and custom rows live side by side', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add custom item'));
    await tester.pumpAndSettle();

    expect(find.text('Product *'), findsOneWidget);
    expect(find.text('Item name *'), findsOneWidget);
  });

  testWidgets('an amendment reopens a custom line as a custom row', (
    tester,
  ) async {
    await pump(
      tester,
      initial: [
        const VisitProductLine(
          productId: 0,
          isCustom: true,
          name: 'Courier charge',
          boxQty: 2,
          unitCost: 60,
          lineTotal: 120,
        ).input,
      ],
    );

    expect(find.text('Courier charge'), findsOneWidget);
    expect(find.text('60.00'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(published.single.isCustom, isTrue);
    expect(published.single.boxQty, 2);
  });
}
