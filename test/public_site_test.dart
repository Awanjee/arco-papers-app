import 'dart:async';
import 'dart:convert';

import 'package:arcopapers_app/models/product.dart';
import 'package:arcopapers_app/models/quote_list_item.dart';
import 'package:arcopapers_app/providers/auth_provider.dart';
import 'package:arcopapers_app/providers/catalogue_provider.dart';
import 'package:arcopapers_app/providers/navigation_provider.dart';
import 'package:arcopapers_app/providers/quote_form_draft.dart';
import 'package:arcopapers_app/providers/quote_list_provider.dart';
import 'package:arcopapers_app/screens/catalogue_screen.dart';
import 'package:arcopapers_app/screens/public/about_screen.dart';
import 'package:arcopapers_app/screens/public/landing_screen.dart';
import 'package:arcopapers_app/screens/public/quote_list_screen.dart';
import 'package:arcopapers_app/services/catalogue_service.dart';
import 'package:arcopapers_app/services/quote_request_service.dart';
import 'package:arcopapers_app/shell/app_section.dart';
import 'package:arcopapers_app/theme/app_theme.dart';
import 'package:arcopapers_app/theme/arco_components.dart';
import 'package:arcopapers_app/utils/product_format.dart';
import 'package:arcopapers_app/widgets/whatsapp_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const products = [
  Product(
    id: 'c4',
    name: 'C4 Envelope',
    category: 'Envelopes',
    unit: 'per envelope',
    minOrder: 1000,
    specs: {'size': 'C4'},
  ),
  Product(
    id: 'a70',
    name: 'A4 Paper 70gsm',
    category: 'Paper',
    unit: 'per ream',
    minOrder: 10,
    specs: {'size': 'A4', 'gsm': '70'},
  ),
  Product(
    id: 'a80',
    name: 'A4 Paper 80gsm',
    category: 'Paper',
    description: 'For laser printers',
    unit: 'per ream',
    minOrder: 10,
    specs: {'size': 'A4', 'gsm': '80'},
  ),
];

class FakeCatalogue implements CatalogueService {
  Object? productsError;
  Object? configError;
  String? number = '920000000000';
  Completer<void>? gate;

  @override
  Future<List<Product>> fetchProducts() async {
    await gate?.future;
    if (productsError != null) throw productsError!;
    return products;
  }

  @override
  Future<String?> fetchWhatsAppNumber() async {
    if (configError != null) throw configError!;
    return number;
  }
}

/// Answers every request with [status] and [body], and records what was sent.
class FakeHttp implements HttpClientAdapter {
  int status = 201;
  Object? body = {'id': 'r1', 'reference': 'AP-7K3QF2', 'claim_token': 'tok'};
  Completer<void>? gate;
  final sent = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.data is Map) {
      sent.add(Map<String, dynamic>.from(options.data as Map));
    }
    await gate?.future;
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

class Site {
  final catalogue = FakeCatalogue();
  final http = FakeHttp();
  final nav = NavigationProvider();
  final list = QuoteListProvider();
  late final draft = QuoteFormDraft();
  late final provider = CatalogueProvider(catalogue);

  Dio get dio =>
      Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = http;

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(375, 5000),
    bool load = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (load) unawaited(provider.load());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider.value(value: nav),
          ChangeNotifierProvider.value(value: list),
          ChangeNotifierProvider.value(value: provider),
          Provider.value(value: draft),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Widget get quoteScreen =>
      QuoteListScreen(service: QuoteRequestService(dio: dio));

  void addEnvelopes() => list.add(
    const QuoteListItem(
      productId: 'c4',
      productName: 'C4 Envelope',
      unit: 'per envelope',
      quantity: 5000,
    ),
  );
}

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> fillContact(WidgetTester tester) async {
  await tester.enterText(field('Your name'), ' Ali ');
  await tester.enterText(field('Company or organisation'), 'City Hospital');
  await tester.enterText(field('Phone number'), '0300 0000000');
  await tester.enterText(field('Email'), 'buyer@example.com');
}

Future<void> send(WidgetTester tester) async {
  await tester.tap(find.text('Send quote request'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  group('catalogue', () {
    testWidgets('filters by category, spec and search', (tester) async {
      final site = Site();
      await site.pump(tester, const CatalogueScreen());
      expect(find.text('Add to quote'), findsNWidgets(3));

      await tester.tap(find.text('Paper'));
      await tester.pump();
      expect(find.text('C4 Envelope'), findsNothing);
      // Only one size left, so no size filter.
      expect(site.provider.specOptions('size'), ['A4']);

      // The first match is the filter chip, the second a badge on the card.
      await tester.tap(find.text('80 gsm').first);
      await tester.pump();
      expect(find.text('Add to quote'), findsOneWidget);
      expect(find.text('A4 Paper 80gsm'), findsOneWidget);

      await tester.enterText(field('Search products'), 'nothing like this');
      await tester.pump();
      await tester.tap(find.text('Show all products'));
      await tester.pump();
      expect(find.text('Add to quote'), findsNWidgets(3));

      await tester.enterText(field('Search products'), 'LASER a4');
      await tester.pump();
      expect(find.text('Add to quote'), findsOneWidget);
    });

    testWidgets('adds with quantity and spec, warning under the minimum', (
      tester,
    ) async {
      final site = Site();
      await site.pump(tester, const CatalogueScreen());
      final quantity = field('Quantity').first;
      expect(tester.widget<TextField>(quantity).controller!.text, '1000');

      await tester.enterText(quantity, '');
      await tester.tap(find.text('Add to quote').first);
      await tester.pump();
      expect(site.list.isEmpty, isTrue);

      await tester.enterText(quantity, '200');
      await tester.pump();
      expect(find.textContaining('Below the minimum of 1,000'), findsOneWidget);
      await tester.enterText(
        field('Size, printing or other needs (optional)').first,
        'logo',
      );
      await tester.tap(find.text('Add to quote').first);
      await tester.pump();
      expect(site.list.items.single.quantity, 200);
      expect(site.list.items.single.spec, 'logo');
      expect(find.text('Added 200 x C4 Envelope'), findsOneWidget);
    });

    testWidgets('explains a slow start, then recovers from an error', (
      tester,
    ) async {
      final site = Site();
      site.catalogue
        ..gate = Completer()
        ..productsError = Exception('down');
      await site.pump(tester, const CatalogueScreen());
      expect(find.text('Loading the catalogue...'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.textContaining('waking up'), findsOneWidget);

      site.catalogue.gate!.complete();
      await tester.pump();
      await tester.pump();
      site.catalogue.productsError = null;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Add to quote'), findsNWidgets(3));
    });
  });

  group('landing and about', () {
    testWidgets('category tile opens the filtered catalogue', (tester) async {
      final site = Site();
      await site.pump(tester, const LandingScreen());
      await tester.tap(find.text('Paper'));
      expect(site.nav.section, AppSection.catalogue);
      expect(site.provider.category, 'Paper');
    });

    for (final size in const [
      Size(375, 700),
      Size(800, 700),
      Size(1200, 800),
    ]) {
      testWidgets('all pages fit at ${size.width.toInt()} px', (tester) async {
        final site = Site()..addEnvelopes();
        for (final page in [
          const LandingScreen(),
          const AboutScreen(),
          const CatalogueScreen(),
          site.quoteScreen,
        ]) {
          await site.pump(tester, page, size: size);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  testWidgets('cards in a row are tall enough for their text', (tester) async {
    for (var width = 800.0; width <= 1200; width += 7) {
      await Site().pump(tester, const LandingScreen(), size: Size(width, 3000));
      for (final text in [
        'Add what you need, with quantities and sizes.',
        'Tell us who you are. No account needed.',
        'Our sales team reviews the list and replies.',
      ]) {
        final card = find.ancestor(
          of: find.text(text),
          matching: find.byType(ArcoCard),
        );
        expect(
          tester.getBottomLeft(find.text(text)).dy,
          lessThan(tester.getBottomLeft(card).dy),
          reason: 'at $width px: $text',
        );
      }
    }
  });

  group('quote list', () {
    testWidgets('empty list links to the catalogue', (tester) async {
      final site = Site();
      await site.pump(tester, site.quoteScreen);
      await tester.tap(find.text('Browse catalogue'));
      expect(site.nav.section, AppSection.catalogue);
    });

    testWidgets('removing a line keeps the other line\'s text', (tester) async {
      final site = Site()..addEnvelopes();
      site.list.add(
        const QuoteListItem(
          productId: 'a80',
          productName: 'A4 Paper 80gsm',
          unit: 'per ream',
          quantity: 7,
        ),
      );
      await site.pump(tester, site.quoteScreen);
      await tester.enterText(field('Quantity').last, '8');
      await tester.tap(find.byTooltip('Remove C4 Envelope'));
      await tester.pump();
      expect(site.list.items.single.quantity, 8);
      expect(tester.widget<TextField>(field('Quantity')).controller!.text, '8');
    });

    testWidgets('guest sends once and gets a reference', (tester) async {
      final site = Site()..addEnvelopes();
      site.http.gate = Completer();
      await site.pump(tester, site.quoteScreen);

      await send(tester);
      expect(find.text('Required'), findsNWidgets(4));
      expect(site.http.sent, isEmpty);

      await fillContact(tester);
      await send(tester);
      expect(find.text('Send quote request'), findsNothing);
      await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 5));
      expect(find.textContaining('waking up'), findsOneWidget);
      site.http.gate!.complete();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(site.http.sent, hasLength(1));
      final sent = site.http.sent.single;
      expect(sent['name'], 'Ali');
      expect(sent['items'], [
        {'product_id': 'c4', 'quantity': 5000, 'spec': ''},
      ]);
      expect(sent.containsKey('source_request_id'), isFalse);
      expect(site.list.isEmpty, isTrue);
      expect(site.list.guestClaimTokens, ['tok']);
      expect(find.text('AP-7K3QF2'), findsOneWidget);
      expect(
        find.text('Create an account to track this request'),
        findsOneWidget,
      );
      expect(find.text('Ask on WhatsApp'), findsOneWidget);
    });

    testWidgets('failure keeps the list and explains itself', (tester) async {
      final site = Site()..addEnvelopes();
      await site.pump(tester, site.quoteScreen);
      await fillContact(tester);
      final cases = <(int, Object, String)>[
        (500, {'detail': 'x'}, 'could not send your request'),
        (429, {'detail': 'Too many requests.'}, 'Too many requests.'),
        (401, {'detail': 'x'}, 'login has expired'),
        (
          422,
          {
            'detail': {
              'message': 'x',
              'unknown_product_ids': ['c4'],
            },
          },
          'Please remove it',
        ),
        (422, {'detail': <Object>[]}, 'Some details were not accepted'),
      ];
      for (final (status, body, text) in cases) {
        site.http
          ..status = status
          ..body = body;
        await send(tester);
        expect(find.textContaining(text), findsOneWidget, reason: '$status');
        expect(site.list.count, 1);
      }
      expect(site.list.guestClaimTokens, isEmpty);
    });

    testWidgets('earlier request prefills notes and is referenced', (
      tester,
    ) async {
      final site = Site();
      site.list.loadFrom(
        requestId: 'old',
        notes: 'Deliver to Lahore',
        items: const [
          QuoteListItem(
            productId: 'c4',
            productName: 'C4 Envelope',
            unit: 'per envelope',
            quantity: 1000,
          ),
        ],
      );
      await site.pump(tester, site.quoteScreen);
      expect(find.text('Based on an earlier request.'), findsOneWidget);
      expect(find.text('Deliver to Lahore'), findsOneWidget);
      await fillContact(tester);
      await send(tester);
      expect(site.http.sent.single['source_request_id'], 'old');
    });
  });

  test('draft survives login but not a change of user', () {
    final draft = QuoteFormDraft();
    final list = QuoteListProvider();
    draft.prepare(userId: null, userEmail: null, list: list);
    draft.name.text = 'Ali';
    draft.prepare(userId: 'u1', userEmail: 'a@example.com', list: list);
    expect(draft.name.text, 'Ali');
    expect(draft.email.text, 'a@example.com');
    draft.prepare(userId: null, userEmail: null, list: list);
    expect(draft.name.text + draft.email.text, '');
  });

  group('WhatsApp button', () {
    test('link encodes the message', () {
      expect(
        WhatsAppButton.link('920000000000', 'C4 & more?').toString(),
        'https://wa.me/920000000000?text=C4%20%26%20more%3F',
      );
    });

    testWidgets('is hidden without a number or when the call fails', (
      tester,
    ) async {
      for (final failed in [true, false]) {
        final site = Site();
        site.catalogue.number = null;
        if (failed) site.catalogue.configError = Exception('down');
        await site.pump(tester, const AboutScreen());
        expect(find.text('Ask on WhatsApp'), findsNothing);
      }
      final site = Site();
      await site.pump(tester, const AboutScreen());
      expect(find.text('Ask on WhatsApp'), findsOneWidget);
    });

    test('service rejects anything that is not a number', () async {
      final site = Site();
      for (final (value, expected) in [
        ('920000000000', '920000000000'),
        (null, null),
        ('evil/path', null),
      ]) {
        site.http.body = {'sales_whatsapp': value};
        final got = await CatalogueService(site.dio).fetchWhatsAppNumber();
        expect(got, expected);
      }
    });
  });

  test('parses the API shape and formats numbers', () async {
    final site = Site();
    site.http.body = [
      {
        'id': 'x',
        'name': 'N',
        'category': 'Paper',
        'description': '',
        'unit': 'per ream',
        'min_order': 10,
        'specs': {'gsm': '80'},
      },
    ];
    final got = (await CatalogueService(site.dio).fetchProducts()).single;
    expect(got.minOrder, 10);
    expect(got.specs, {'gsm': '80'});
    expect(formatCount(1234567), '1,234,567');
    expect(formatCount(100), '100');
    expect(formatQuantity(1000, 'per envelope'), '1,000 envelopes');
    expect(formatQuantity(1, 'per ream'), '1 ream');
  });
}
