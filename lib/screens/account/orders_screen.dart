import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/quote_list_item.dart';
import '../../models/quote_record.dart';
import '../../providers/auth_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/quote_list_provider.dart';
import '../../services/dio_factory.dart';
import '../../services/sent_quotes_service.dart';
import '../../shell/app_section.dart';
import '../../theme/app_theme.dart';
import '../../theme/arco_components.dart';
import '../../utils/formatters.dart';
import '../../widgets/quote_record_widgets.dart';

/// The customer's quotes, and their orders: quotes they have accepted.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.service});

  /// Replaced in tests.
  final MyQuotesService? service;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final MyQuotesService _service;
  List<QuoteRecord>? _quotes;
  String? _error;
  bool _loading = false;
  bool _showOrders = false;

  /// Quote being accepted or declined. Only one at a time.
  String? _busyId;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _service =
        widget.service ??
        MyQuotesService(createAuthenticatedDio(() => auth.accessToken));
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _claimGuestRequests();
      final quotes = await _service.list();
      if (mounted) setState(() => _quotes = quotes);
    } catch (e) {
      if (mounted) {
        setState(() {
          _quotes = null;
          _error = describeQuoteError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Attaches what was sent before logging in. A token that could not be
  /// checked is kept for the next load, and does not stop the list showing.
  Future<void> _claimGuestRequests() async {
    final tokens = context.read<QuoteListProvider>().guestClaimTokens;
    for (final token in List.of(tokens)) {
      try {
        await _service.claim(token);
        tokens.remove(token);
      } catch (_) {
        return;
      }
    }
  }

  Future<void> _accept(QuoteRecord quote) async {
    final confirmed = await confirmQuoteAction(
      context,
      title: 'Order ${quote.reference}?',
      total: quote.total,
      message:
          'This orders ${quoteItemCount(quote.items.length)} at the prices '
          'shown.',
      confirmLabel: 'Place order',
      cancelLabel: 'Not yet',
    );
    if (confirmed) {
      await _decide(
        quote,
        _service.accept,
        'Order placed. We will contact you about delivery.',
        thenShowOrders: true,
      );
    }
  }

  Future<void> _decline(QuoteRecord quote) async {
    final confirmed = await confirmQuoteAction(
      context,
      title: 'Decline ${quote.reference}?',
      total: quote.total,
      message:
          'You will not be able to accept these prices afterwards. You can '
          'still request the same items again.',
      confirmLabel: 'Decline',
      cancelLabel: 'Keep it',
      destructive: true,
    );
    if (confirmed) {
      await _decide(quote, _service.decline, 'Quote declined.');
    }
  }

  Future<void> _decide(
    QuoteRecord quote,
    Future<void> Function(QuoteRecord) send,
    String done, {
    bool thenShowOrders = false,
  }) async {
    if (!mounted || _busyId != null) return;
    setState(() => _busyId = quote.id);
    String message;
    try {
      await send(quote);
      message = done;
      if (thenShowOrders) _showOrders = true;
    } catch (e) {
      message = describeQuoteError(e);
    }
    if (!mounted) return;
    showQuoteMessage(context, message);
    // Reload after a failure too: the answer may have been lost on the way
    // back, or the prices may have changed.
    await _load();
    if (mounted) setState(() => _busyId = null);
  }

  Future<void> _requestAgain(QuoteRecord quote) async {
    final list = context.read<QuoteListProvider>();
    final nav = context.read<NavigationProvider>();
    final items = [
      for (final i in quote.items)
        if (i.productId != null)
          QuoteListItem(
            productId: i.productId!,
            productName: i.productName,
            unit: i.unit,
            quantity: i.quantity,
            spec: i.spec,
          ),
    ];
    if (items.isEmpty) {
      showQuoteMessage(context, 'These products are no longer available.');
      return;
    }
    if (!list.isEmpty) {
      final replace = await confirmQuoteAction(
        context,
        title: 'Replace your quote list?',
        message:
            'Your quote list already has ${quoteItemCount(list.count)}. They '
            'will be removed and replaced with the items from '
            '${quote.reference}.',
        confirmLabel: 'Replace',
      );
      if (!replace || !mounted) return;
    }
    final gone = [
      for (final i in quote.items)
        if (i.productId == null) i.productName,
    ];
    if (gone.isNotEmpty) {
      showQuoteMessage(
        context,
        'No longer available, so left out: ${gone.join(', ')}',
      );
    }
    list.loadFrom(requestId: quote.id, items: items, notes: quote.notes);
    nav.go(AppSection.quoteList);
  }

  @override
  Widget build(BuildContext context) {
    final quotes = _quotes;
    if (quotes == null) {
      return _error == null
          ? const QuotesLoading()
          : QuotesMessage(
              icon: Icons.error_outline,
              title: 'Could not load your quotes',
              message: _error,
              actionLabel: 'Try again',
              onAction: _load,
            );
    }

    final orders = [
      for (final q in quotes)
        if (q.status == QuoteStatus.accepted) q,
    ];
    final open = [
      for (final q in quotes)
        if (q.status != QuoteStatus.accepted) q,
    ];
    final shown = _showOrders ? orders : open;

    return QuotePageWidth(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ArcoSegTabs(
                  labels: [
                    'Quotes (${open.length})',
                    'Orders (${orders.length})',
                  ],
                  selectedIndex: _showOrders ? 1 : 0,
                  onSelected: (i) => setState(() => _showOrders = i == 1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.s3),
                child: IconButton(
                  icon: const Icon(Icons.refresh),
                  color: AppColorsResolver.text2(context),
                  tooltip: 'Refresh',
                  onPressed: _loading ? null : _load,
                ),
              ),
            ],
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: shown.isEmpty
                ? _empty(hasQuotes: open.isNotEmpty)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s4,
                      AppSpacing.s2,
                      AppSpacing.s4,
                      AppSpacing.s8,
                    ),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.s4),
                    itemBuilder: (_, i) => _card(shown[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _empty({required bool hasQuotes}) {
    if (_showOrders && hasQuotes) {
      return QuotesMessage(
        icon: Icons.receipt_long_outlined,
        title: 'No orders yet',
        message: 'When you accept the prices on a quote, it becomes an order.',
        actionLabel: 'See your quotes',
        onAction: () => setState(() => _showOrders = false),
      );
    }
    return QuotesMessage(
      icon: Icons.receipt_long_outlined,
      title: _showOrders ? 'No orders yet' : 'No quotes waiting',
      message:
          'Choose products from the catalogue and send us your quote list. '
          'Our prices will appear here.',
      actionLabel: 'Browse the catalogue',
      onAction: () =>
          context.read<NavigationProvider>().go(AppSection.catalogue),
    );
  }

  Widget _card(QuoteRecord quote) {
    final isPriced = quote.status == QuoteStatus.priced && quote.total != null;
    final idle = _busyId == null && !_loading;
    return ArcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quote.reference,
                      style: AppText.bodyLgFor(
                        context,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Sent ${formatLocalDate(quote.createdAt)}',
                      style: AppText.smallFor(context),
                    ),
                  ],
                ),
              ),
              QuoteStatusBadge(status: quote.status),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          const ArcoDivider(),
          for (final item in quote.items) QuoteItemRow(item: item),
          if (quote.total != null) ...[
            const ArcoDivider(),
            QuoteTotalRow(total: quote.total!),
          ],
          if (quote.ownerNote.isNotEmpty)
            QuoteNote(label: 'Note from Arco Papers', text: quote.ownerNote),
          if (quote.notes.isNotEmpty)
            QuoteNote(label: 'Your note', text: quote.notes),
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s3,
            runSpacing: AppSpacing.s2,
            children: [
              if (isPriced) ...[
                ArcoButton(
                  label: 'Accept and order',
                  loading: _busyId == quote.id,
                  onPressed: idle ? () => _accept(quote) : null,
                ),
                ArcoButton(
                  label: 'Decline',
                  variant: ArcoButtonVariant.danger,
                  onPressed: idle ? () => _decline(quote) : null,
                ),
              ],
              ArcoButton(
                label: 'Edit and request again',
                variant: ArcoButtonVariant.secondary,
                onPressed: () => _requestAgain(quote),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
