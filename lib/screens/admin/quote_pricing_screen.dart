import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/quote_record.dart';
import '../../services/sent_quotes_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/arco_components.dart';
import '../../utils/formatters.dart';
import '../../utils/price_input.dart';
import '../../widgets/quote_record_widgets.dart';

/// One request from the inbox: who sent it, and a price for each line.
///
/// Pops with true if anything changed.
class QuotePricingScreen extends StatefulWidget {
  const QuotePricingScreen({
    super.key,
    required this.service,
    required this.quote,
  });

  final QuoteInboxService service;
  final InboxQuote quote;

  @override
  State<QuotePricingScreen> createState() => _QuotePricingScreenState();
}

class _QuotePricingScreenState extends State<QuotePricingScreen> {
  late InboxQuote _quote = widget.quote;
  final Map<String, TextEditingController> _prices = {};
  final _note = TextEditingController();
  bool _busy = false;
  bool _changed = false;

  /// Errors on empty fields only appear after trying to send.
  bool _showMissing = false;

  @override
  void initState() {
    super.initState();
    _fillFields();
  }

  @override
  void dispose() {
    for (final c in _prices.values) {
      c.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  void _fillFields() {
    for (final item in _quote.items) {
      (_prices[item.id!] ??= TextEditingController()).text =
          PriceInput.editText(item.unitPrice);
    }
    _note.text = _quote.ownerNote;
  }

  PriceInput? _priceOf(QuoteRecordItem item) =>
      PriceInput.tryParse(_prices[item.id!]!.text);

  /// Null until every line has a valid price.
  double? get _grandTotal {
    var paisa = 0;
    for (final item in _quote.items) {
      final price = _priceOf(item);
      if (price == null) return null;
      paisa += price.linePaisa(item.quantity);
    }
    return paisa / 100;
  }

  Future<void> _send() async {
    final total = _grandTotal;
    if (total == null) {
      setState(() => _showMissing = true);
      showQuoteMessage(context, 'Enter a price for every item first.');
      return;
    }
    final again = _quote.status == QuoteStatus.priced;
    final confirmed = await confirmQuoteAction(
      context,
      title: _quote.hasAccount
          ? 'Send prices to ${_quote.company}?'
          : 'Save prices for ${_quote.company}?',
      total: total,
      message: !_quote.hasAccount
          ? 'This customer has no account and will not see these prices. Call '
                'or email them yourself.'
          : again
          ? 'These replace the prices sent before. The customer will see them '
                'straight away and can order at these prices.'
          : 'The customer will see these prices straight away and can order '
                'at them.',
      confirmLabel: _sendLabel,
    );
    if (!confirmed) return;
    final prices = {
      for (final item in _quote.items) item.id!: _priceOf(item)!.apiText,
    };
    await _run(
      () => widget.service.sendPrices(
        _quote.id,
        prices: prices,
        note: _note.text.trim(),
      ),
      done: _quote.hasAccount
          ? 'Prices sent.'
          : 'Prices saved. Now contact the customer.',
    );
  }

  Future<void> _close() async {
    final confirmed = await confirmQuoteAction(
      context,
      title: 'Close ${_quote.reference}?',
      message:
          'Use this when nothing more will happen in the app. The customer '
          'can no longer accept it, and it cannot be reopened.',
      confirmLabel: 'Close request',
      destructive: true,
    );
    if (confirmed) {
      await _run(() => widget.service.close(_quote.id), done: 'Closed.');
    }
  }

  Future<void> _run(
    Future<InboxQuote> Function() action, {
    required String done,
  }) async {
    if (!mounted || _busy) return;
    setState(() => _busy = true);
    try {
      final updated = await action();
      _changed = true;
      if (!mounted) return;
      setState(() {
        _quote = updated;
        _showMissing = false;
        _fillFields();
      });
      showQuoteMessage(context, done);
    } catch (e) {
      // It may still have gone through, so the inbox should reload.
      _changed = true;
      if (!mounted) return;
      showQuoteMessage(context, describeQuoteError(e));
      await _refreshStatus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Shows the current status after a failure, keeping what was typed as long
  /// as it can still be sent.
  Future<void> _refreshStatus() async {
    try {
      final latest = await widget.service.get(_quote.id);
      if (mounted) setState(() => _quote = latest);
    } catch (_) {
      // The message about the first failure is already on screen.
    }
  }

  Future<void> _launch(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri);
    } catch (_) {
      // No app for this kind of link.
    }
    if (!opened && mounted) {
      showQuoteMessage(context, 'Could not open that on this device.');
    }
  }

  String get _sendLabel => !_quote.hasAccount
      ? 'Save prices'
      : _quote.status == QuoteStatus.priced
      ? 'Send new prices'
      : 'Send prices';

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColorsResolver.canvas(context),
        appBar: AppBar(
          backgroundColor: AppColorsResolver.canvas(context),
          title: Text(_quote.reference, style: AppText.navTitleFor(context)),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s2,
            AppSpacing.s4,
            AppSpacing.s8,
          ),
          child: QuotePageWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _contactCard(),
                const SizedBox(height: AppSpacing.s4),
                _itemsCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _contactCard() {
    final phone = _quote.phone.replaceAll(RegExp(r'[^\d+]'), '');
    return ArcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(_quote.company, style: AppText.h3For(context)),
              ),
              const SizedBox(width: AppSpacing.s3),
              QuoteStatusBadge(status: _quote.status, forOwner: true),
            ],
          ),
          Text(
            '${_quote.name} · sent ${formatLocalDate(_quote.createdAt)}',
            style: AppText.smallFor(context),
          ),
          const SizedBox(height: AppSpacing.s2),
          _contactLink(
            Icons.phone_outlined,
            _quote.phone,
            Uri(scheme: 'tel', path: phone),
          ),
          _contactLink(
            Icons.mail_outline,
            _quote.email,
            Uri(
              scheme: 'mailto',
              path: _quote.email,
              query:
                  'subject=${Uri.encodeComponent('Quote ${_quote.reference}')}',
            ),
          ),
          if (_quote.notes.isNotEmpty)
            QuoteNote(label: 'Note from the customer', text: _quote.notes),
          if (!_quote.hasAccount) ...[
            const SizedBox(height: AppSpacing.s4),
            const ArcoAlert(
              variant: ArcoAlertVariant.warning,
              message:
                  'This customer has no account and will not see prices in '
                  'the app. Call or email them with your prices.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _contactLink(IconData icon, String text, Uri uri) => InkWell(
    onTap: () => _launch(uri),
    borderRadius: AppRadius.rSm,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColorsResolver.link(context)),
          const SizedBox(width: AppSpacing.s2),
          Flexible(
            child: Text(
              text,
              style: AppText.bodyFor(
                context,
              ).copyWith(color: AppColorsResolver.link(context)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _itemsCard() {
    if (!_quote.isOpen) {
      // Prices on a request closed before they were sent are only drafts.
      final total = _quote.pricedAt == null ? null : _quote.total;
      return ArcoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in _quote.items) QuoteItemRow(item: item),
            if (total != null) ...[
              const ArcoDivider(),
              QuoteTotalRow(total: total),
            ],
            if (_quote.ownerNote.isNotEmpty)
              QuoteNote(label: 'Your note', text: _quote.ownerNote),
          ],
        ),
      );
    }
    final total = _grandTotal;
    return ArcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in _quote.items) ...[
            _priceRow(item),
            const ArcoDivider(),
          ],
          if (total != null)
            QuoteTotalRow(total: total)
          else
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s3),
              child: Text(
                'The total appears once every item has a price.',
                style: AppText.smallFor(context),
              ),
            ),
          const SizedBox(height: AppSpacing.s5),
          TextField(
            controller: _note,
            enabled: !_busy,
            maxLength: 2000,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Note to the customer (optional)',
              alignLabelWithHint: true,
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s3,
            runSpacing: AppSpacing.s2,
            children: [
              ArcoButton(label: _sendLabel, loading: _busy, onPressed: _send),
              ArcoButton(
                label: 'Close request',
                variant: ArcoButtonVariant.ghost,
                onPressed: _busy ? null : _close,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(QuoteRecordItem item) {
    final controller = _prices[item.id!]!;
    final price = _priceOf(item);
    final invalid =
        price == null && (_showMissing || controller.text.trim().isNotEmpty);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.productName,
            style: AppText.bodyFor(
              context,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          if (item.spec.isNotEmpty)
            Text(item.spec, style: AppText.smallFor(context)),
          Text(
            'Quantity ${formatPkr(item.quantity.toDouble())}',
            style: AppText.smallFor(context),
          ),
          const SizedBox(height: AppSpacing.s3),
          Row(
            children: [
              SizedBox(
                width: 180,
                child: TextField(
                  key: ValueKey('price-${item.id}'),
                  controller: controller,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'PKR ${item.perUnit}',
                    errorText: invalid ? 'Enter a price like 12.50' : null,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Text(
                  price == null
                      ? ''
                      : formatMoney(price.linePaisa(item.quantity) / 100),
                  textAlign: TextAlign.end,
                  style: AppText.bodyFor(
                    context,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
