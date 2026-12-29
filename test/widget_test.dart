import 'package:arcopapers_app/main.dart';
import 'package:arcopapers_app/models/quote_list_item.dart';
import 'package:arcopapers_app/providers/quote_list_provider.dart';
import 'package:arcopapers_app/shell/app_section.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('public site opens without login and hides owner pages', (
    tester,
  ) async {
    await tester.pumpWidget(const ArcoPapersApp());
    await tester.pump();

    expect(find.text('Catalogue'), findsWidgets);
    expect(find.text('Log in'), findsOneWidget);
    for (final s in AppSection.values) {
      if (s.access == SectionAccess.owner) {
        expect(find.text(s.label), findsNothing);
      }
    }

    await tester.tap(find.text('My orders'));
    await tester.pump();
    expect(find.text('Log in to see your quotes and orders.'), findsOneWidget);
    // Lets the catalogue request made at start-up finish.
    await tester.pump(const Duration(seconds: 1));
  });

  test('quote list merges same product and spec', () {
    final list = QuoteListProvider();
    const a = QuoteListItem(
      productId: 'p1',
      productName: 'C4 Envelope',
      unit: 'per envelope',
      quantity: 1000,
    );
    list
      ..add(a)
      ..add(a)
      ..add(a.copyWith(spec: 'printed'));
    expect(list.items.map((i) => i.quantity), [2000, 1000]);
  });
}
