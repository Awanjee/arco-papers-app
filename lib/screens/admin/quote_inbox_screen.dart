import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/quote_record.dart';
import '../../providers/auth_provider.dart';
import '../../services/dio_factory.dart';
import '../../services/sent_quotes_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/arco_components.dart';
import '../../utils/formatters.dart';
import '../../widgets/quote_record_widgets.dart';
import 'quote_pricing_screen.dart';

/// Quote requests from all customers, for the owner to price.
class QuoteInboxScreen extends StatefulWidget {
  const QuoteInboxScreen({super.key, this.service});

  /// Replaced in tests.
  final QuoteInboxService? service;

  @override
  State<QuoteInboxScreen> createState() => _QuoteInboxScreenState();
}

class _QuoteInboxScreenState extends State<QuoteInboxScreen> {
  late final QuoteInboxService _service;

  /// Null shows every status.
  QuoteStatus? _filter = QuoteStatus.waiting;
  List<InboxQuote>? _quotes;
  String? _error;

  /// Latest request wins when the filter changes quickly.
  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _service =
        widget.service ??
        QuoteInboxService(createAuthenticatedDio(() => auth.accessToken));
    _load();
  }

  Future<void> _load() async {
    final loadId = ++_loadId;
    setState(() {
      _quotes = null;
      _error = null;
    });
    try {
      final quotes = await _service.list(status: _filter);
      if (mounted && loadId == _loadId) setState(() => _quotes = quotes);
    } catch (e) {
      if (mounted && loadId == _loadId) {
        setState(() => _error = describeQuoteError(e));
      }
    }
  }

  void _setFilter(QuoteStatus? filter) {
    _filter = filter;
    _load();
  }

  Future<void> _open(InboxQuote quote) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => QuotePricingScreen(service: _service, quote: quote),
      ),
    );
    if (mounted && changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return QuotePageWidth(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s1,
              AppSpacing.s3,
              AppSpacing.s3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.s2,
                    runSpacing: AppSpacing.s2,
                    children: [
                      for (final s in [...QuoteStatus.values, null])
                        ArcoChip(
                          label: s?.ownerLabel ?? 'All',
                          selected: s == _filter,
                          onTap: () => _setFilter(s),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  color: AppColorsResolver.text2(context),
                  tooltip: 'Refresh',
                  onPressed: _load,
                ),
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_error != null) {
      return QuotesMessage(
        icon: Icons.error_outline,
        title: 'Could not load the quote inbox',
        message: _error,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    final quotes = _quotes;
    if (quotes == null) return const QuotesLoading();
    if (quotes.isEmpty) {
      return QuotesMessage(
        icon: Icons.inbox_outlined,
        title: switch (_filter) {
          null => 'No quote requests yet',
          QuoteStatus.waiting => 'No new requests',
          final s => 'Nothing marked "${s.ownerLabel}"',
        },
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s4,
        0,
        AppSpacing.s4,
        AppSpacing.s8,
      ),
      itemCount: quotes.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s3),
      itemBuilder: (_, i) => _card(quotes[i]),
    );
  }

  Widget _card(InboxQuote quote) {
    final first = quote.items.first.productName;
    final more = quote.items.length - 1;
    return ArcoCard(
      onTap: () => _open(quote),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.company,
                  style: AppText.bodyLgFor(
                    context,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${quote.name} · ${quote.reference} · '
                  '${formatLocalDate(quote.createdAt)}',
                  style: AppText.smallFor(context),
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(
                  more == 0 ? first : '$first and $more more',
                  style: AppText.bodyFor(context),
                ),
                if (quote.total != null && quote.pricedAt != null)
                  Text(
                    formatMoney(quote.total!),
                    style: AppText.bodyFor(context).copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColorsResolver.link(context),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s3),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              QuoteStatusBadge(status: quote.status, forOwner: true),
              if (!quote.hasAccount) ...[
                const SizedBox(height: AppSpacing.s2),
                const ArcoBadge(label: 'No account'),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
