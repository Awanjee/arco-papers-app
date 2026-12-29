import 'dart:convert';
import 'dart:typed_data';

import 'package:arcopapers_app/models/quote_list_item.dart';
import 'package:arcopapers_app/providers/auth_provider.dart';
import 'package:arcopapers_app/providers/navigation_provider.dart';
import 'package:arcopapers_app/providers/quote_list_provider.dart';
import 'package:arcopapers_app/screens/account/orders_screen.dart';
import 'package:arcopapers_app/screens/admin/quote_inbox_screen.dart';
import 'package:arcopapers_app/services/sent_quotes_service.dart';
import 'package:arcopapers_app/shell/app_section.dart';
import 'package:arcopapers_app/theme/app_theme.dart';
import 'package:arcopapers_app/utils/formatters.dart';
import 'package:arcopapers_app/utils/price_input.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const pricedAt = '2026-02-01T10:00:00.123456+00:00';

/// Answers requests from [routes] ("GET /path") and records them.
class FakeApi implements HttpClientAdapter {
  FakeApi(this.routes);

  final Map<String, (int, Object?)> routes;
  final List<(String, Object?)> calls = [];

  Iterable<String> get paths => calls.map((c) => c.$1);
  Dio get dio =>
      Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = this;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final call = '${options.method} ${options.uri.toString().substring(10)}';
    calls.add((call, options.data));
    final (status, body) = routes[call] ?? (500, {'detail': 'no $call'});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> quote(
  String id,
  String status, {
  bool priced = false,
  bool? hasAccount,
}) => {
  'id': id,
  'reference': 'AP-$id',
  'status': status,
  'created_at': '2026-02-01T09:00:00+00:00',
  'notes': 'Deliver to gate 2',
  'owner_note': priced ? 'Valid for a week' : '',
  'priced_at': priced ? pricedAt : null,
  'total': priced ? 2503.75 : null,
  'items': [
    {
      'id': 'i1',
      'product_id': 'p1',
      'product_name': 'C4 Envelope',
      'unit': 'per envelope',
      'quantity': 1000,
      'spec': 'Printed logo',
      'unit_price': priced ? 2.5 : null,
      'line_total': priced ? 2500 : null,
    },
    {
      'id': 'i2',
      'product_id': null,
      'product_name': 'Old Paper',
      'unit': 'ream',
      'quantity': 3,
      'spec': '',
      'unit_price': priced ? 1.25 : null,
      'line_total': priced ? 3.75 : null,
    },
  ],
  if (hasAccount != null) ...{
    'name': 'Test Buyer',
    'company': 'Test Company',
    'phone': '000 000',
    'email': 'buyer@example.com',
    'has_account': hasAccount,
  },
};

void main() {
  late QuoteListProvider list;
  late NavigationProvider nav;

  setUp(() {
    list = QuoteListProvider();
    nav = NavigationProvider();
  });

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view
      ..physicalSize = const Size(375, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider.value(value: list),
          ChangeNotifierProvider.value(value: nav),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  group('My orders', () {
    const listPath = 'GET /my/quote-requests';
    const claimPath = 'POST /my/quote-requests/claim';

    Future<void> open(WidgetTester tester, FakeApi api) =>
        pump(tester, OrdersScreen(service: MyQuotesService(api.dio)));

    testWidgets('separates quotes from orders', (tester) async {
      await open(
        tester,
        FakeApi({
          listPath: (
            200,
            [quote('1', 'new'), quote('2', 'accepted', priced: true)],
          ),
        }),
      );
      expect(find.text('Waiting for prices'), findsOneWidget);
      expect(find.textContaining('PKR'), findsNothing);
      expect(find.text('Accept and order'), findsNothing);

      await tap(tester, 'Orders (1)');
      expect(find.text('Ordered'), findsOneWidget);
      expect(find.text('PKR 2,503.75'), findsOneWidget);
      expect(find.text('Quantity 3 at PKR 1.25 per ream'), findsOneWidget);
      expect(find.text('Valid for a week'), findsOneWidget);
    });

    testWidgets('accepting confirms the total and names the prices seen', (
      tester,
    ) async {
      const accept = 'POST /my/quote-requests/1/accept';
      final api = FakeApi({
        listPath: (200, [quote('1', 'priced', priced: true)]),
        accept: (200, {}),
      });
      await open(tester, api);

      await tap(tester, 'Accept and order');
      expect(find.text('PKR 2,503.75'), findsNWidgets(2));
      await tap(tester, 'Not yet');
      expect(api.paths, [listPath]);

      await tap(tester, 'Accept and order');
      api.routes[listPath] = (200, [quote('1', 'accepted', priced: true)]);
      await tap(tester, 'Place order');
      expect(api.calls[1].$1, accept);
      expect(api.calls[1].$2, {'priced_at': pricedAt});
      expect(find.text('Ordered'), findsOneWidget);
    });

    testWidgets('a conflict is explained and the list reloaded', (
      tester,
    ) async {
      final api = FakeApi({
        listPath: (200, [quote('1', 'priced', priced: true)]),
        'POST /my/quote-requests/1/decline': (
          409,
          {'detail': 'This quote has changed'},
        ),
      });
      await open(tester, api);
      await tap(tester, 'Decline');
      await tap(tester, 'Decline');
      expect(find.text('This quote has changed'), findsOneWidget);
      expect(api.paths.last, listPath);
    });

    testWidgets('claims guest requests before loading', (tester) async {
      list.guestClaimTokens.addAll(['a', 'b']);
      final api = FakeApi({
        listPath: (200, []),
        claimPath: (404, {'detail': 'x'}),
      });
      await open(tester, api);
      expect(api.paths, [claimPath, claimPath, listPath]);
      expect(list.guestClaimTokens, isEmpty);
    });

    testWidgets('keeps a token that could not be checked', (tester) async {
      list.guestClaimTokens.add('a');
      await open(
        tester,
        FakeApi({
          listPath: (200, []),
          claimPath: (500, {'detail': 'x'}),
        }),
      );
      expect(list.guestClaimTokens, ['a']);
      expect(find.text('No quotes waiting'), findsOneWidget);
      await tap(tester, 'Browse the catalogue');
      expect(nav.section, AppSection.catalogue);
    });

    testWidgets('error can be retried', (tester) async {
      final api = FakeApi({
        listPath: (500, {'detail': 'x'}),
      });
      await open(tester, api);
      expect(find.text('Could not load your quotes'), findsOneWidget);
      api.routes[listPath] = (200, [quote('1', 'new')]);
      await tap(tester, 'Try again');
      expect(find.text('AP-1'), findsOneWidget);
    });

    testWidgets('request again skips removed products and asks to replace', (
      tester,
    ) async {
      list.add(
        const QuoteListItem(
          productId: 'other',
          productName: 'Other',
          unit: 'unit',
          quantity: 1,
        ),
      );
      await open(
        tester,
        FakeApi({
          listPath: (200, [quote('1', 'new')]),
        }),
      );
      await tap(tester, 'Edit and request again');
      await tap(tester, 'Cancel');
      expect(list.items.single.productId, 'other');

      await tap(tester, 'Edit and request again');
      await tap(tester, 'Replace');
      expect(list.items.single.productId, 'p1');
      expect(list.items.single.spec, 'Printed logo');
      expect(list.notes, 'Deliver to gate 2');
      expect(list.sourceRequestId, '1');
      expect(nav.section, AppSection.quoteList);
      expect(
        find.text('No longer available, so left out: Old Paper'),
        findsOneWidget,
      );
    });
  });

  group('Quote inbox', () {
    const newPath = 'GET /admin/quote-requests?status=new';
    const pricesPath = 'PUT /admin/quote-requests/1/prices';

    Future<FakeApi> open(
      WidgetTester tester, {
      required bool hasAccount,
    }) async {
      final api = FakeApi({
        newPath: (200, [quote('1', 'new', hasAccount: hasAccount)]),
        pricesPath: (
          200,
          quote('1', 'priced', priced: true, hasAccount: hasAccount),
        ),
      });
      await pump(tester, QuoteInboxScreen(service: QuoteInboxService(api.dio)));
      await tap(tester, 'Test Company');
      return api;
    }

    Finder price(String id) => find.byKey(ValueKey('price-$id'));

    testWidgets('prices every line, then sends once confirmed', (tester) async {
      final api = await open(tester, hasAccount: true);
      expect(find.text('000 000'), findsOneWidget);
      expect(find.text('buyer@example.com'), findsOneWidget);
      expect(find.textContaining('has no account'), findsNothing);

      await tester.enterText(price('i1'), '2.50');
      await tap(tester, 'Send prices');
      expect(find.text('Enter a price like 12.50'), findsOneWidget);
      expect(api.calls, hasLength(1));

      await tester.enterText(price('i2'), '1.25');
      await tester.pumpAndSettle();
      expect(find.text('PKR 2,500'), findsOneWidget);
      expect(find.text('PKR 2,503.75'), findsOneWidget);
      await tap(tester, 'Send prices');
      expect(api.calls, hasLength(1));
      await tap(tester, 'Send prices');
      expect(api.calls.last.$1, pricesPath);
      expect(api.calls.last.$2, {
        'items': [
          {'item_id': 'i1', 'unit_price': '2.50'},
          {'item_id': 'i2', 'unit_price': '1.25'},
        ],
        'owner_note': '',
      });
      // Still open for changes, and the inbox reloads on the way back.
      expect(find.text('Send new prices'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(api.paths.last, newPath);
    });

    testWidgets('says when a guest must be contacted', (tester) async {
      await open(tester, hasAccount: false);
      expect(
        find.textContaining('will not see prices in the app'),
        findsOneWidget,
      );
      await tester.enterText(price('i1'), '2');
      await tester.enterText(price('i2'), '1');
      await tester.pumpAndSettle();
      await tap(tester, 'Save prices');
      expect(find.textContaining('email them yourself'), findsOneWidget);
    });
  });

  test('money is never rounded to whole rupees', () {
    expect(formatMoney(2000), 'PKR 2,000');
    expect(formatMoney(1234.5), 'PKR 1,234.50');
    expect(formatMoney(0.375), 'PKR 0.375');
    expect(formatMoney(100), 'PKR 100');
  });

  test('price input', () {
    expect(PriceInput.tryParse(' 1,250.50 ')!.apiText, '1250.50');
    expect(PriceInput.tryParse('1,25,000')!.apiText, '125000');
    // 1.255 x 7 = 8.785, and 0.1 x 3 = 0.30, as the API computes them.
    expect(PriceInput.tryParse('1.255')!.linePaisa(7), 879);
    expect(PriceInput.tryParse('0.1')!.linePaisa(3), 30);
    for (final bad in ['', '0', '-1', '1,5', '1.23456', 'abc', '1e3', '.5']) {
      expect(PriceInput.tryParse(bad), isNull, reason: bad);
    }
    expect(PriceInput.editText(100), '100');
    expect(PriceInput.editText(2.5), '2.5');
    expect(PriceInput.editText(null), '');
  });
}
