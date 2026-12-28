import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/extraction_result.dart';
import '../services/extraction_service.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';
import '../utils/formatters.dart';
import '../utils/transaction_labels.dart';

class ExtractionReviewScreen extends StatefulWidget {
  final ExtractionResult result;

  const ExtractionReviewScreen({super.key, required this.result});

  @override
  State<ExtractionReviewScreen> createState() => _ExtractionReviewScreenState();
}

class _ExtractionReviewScreenState extends State<ExtractionReviewScreen> {
  late final TextEditingController _partyCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _totalCtrl;

  bool _saving = false;
  String? _saveError;
  late String _transactionType;

  static const _txTypeDefaults = {
    'sales_slip': 'sale',
    'account_ledger': 'sale',
    'distribution_record': 'sale',
    'price_list': 'sale',
    'calculation_note': 'sale',
  };

  @override
  void initState() {
    super.initState();
    final r = widget.result;
    _partyCtrl = TextEditingController(text: r.partyName ?? '');
    _dateCtrl = TextEditingController(text: r.date ?? '');
    _totalCtrl = TextEditingController(
      text: r.totals.grandTotal?.toStringAsFixed(0) ?? '',
    );
    _transactionType = _txTypeDefaults[r.documentType] ?? 'sale';
  }

  @override
  void dispose() {
    _partyCtrl.dispose();
    _dateCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await context.read<ExtractionService>().confirmExtraction(
        result: widget.result,
        editedPartyName: _partyCtrl.text.trim().isEmpty
            ? null
            : _partyCtrl.text.trim(),
        editedDate: _dateCtrl.text.trim().isEmpty
            ? null
            : _dateCtrl.text.trim(),
        editedTotal: double.tryParse(_totalCtrl.text.trim()),
        transactionType: _transactionType,
      );
      if (!mounted) return;

      // Reset saving state so the screen renders normally before sheet appears
      setState(() => _saving = false);

      await _showWhatsAppSheet(_buildWhatsAppMessage());
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      setState(() {
        _saving = false;
        _saveError = 'Could not save. Please try again.';
      });
    }
  }

  String _buildWhatsAppMessage() {
    final party = _partyCtrl.text.trim();

    final date = _dateCtrl.text.trim().isNotEmpty
        ? _dateCtrl.text.trim()
        : 'today';
    final total = double.tryParse(_totalCtrl.text.trim());
    final totalStr = total != null ? 'PKR ${formatPkr(total)}' : '';

    // Build product summary from line items (up to 3)
    final items = widget.result.lineItems;
    String productSummary = '';
    if (items.isNotEmpty) {
      final lines = items
          .take(3)
          .map((i) {
            final code = i.productCode ?? '-';
            final qty = i.quantity != null
                ? ' x${i.quantity!.toStringAsFixed(0)}'
                : '';
            return '$code$qty';
          })
          .join(', ');
      productSummary = '\nItems: $lines${items.length > 3 ? ' ...' : ''}';
    }

    final txLabel = txTypeLabelsLong[_transactionType] ?? 'Transaction';

    final buffer = StringBuffer();
    buffer.writeln('Arco Papers');
    buffer.writeln('$txLabel — $date');
    if (party.isNotEmpty) buffer.writeln('Party: $party');
    if (totalStr.isNotEmpty) buffer.writeln('Amount: $totalStr');
    if (productSummary.isNotEmpty) buffer.write(productSummary);
    return buffer.toString().trim(); // always returns a non-null string
  }

  Future<void> _showWhatsAppSheet(String message) async {
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => _WhatsAppSheet(initialMessage: message),
    );
  }

  // ------------------------------------------------------------------
  // Confidence colour helpers
  // ------------------------------------------------------------------

  Color _confColor(BuildContext context, double conf) =>
      AppConfidence.fg(context, conf);

  Color _confBg(BuildContext context, double conf) =>
      AppConfidence.bg(context, conf);

  // ------------------------------------------------------------------
  // Build
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final r = widget.result;

    return Scaffold(
      backgroundColor: AppColorsResolver.canvas(context),
      appBar: ArcoTopBar(
        title: 'Review Extraction',
        subtitle: docTypeLabel(r.documentType),
        showBrand: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s2),
            child: _ConfidenceBadge(confidence: r.overallConfidence),
          ),
        ],
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(r),
      bottomNavigationBar: _saving ? null : _buildBottomBar(),
    );
  }

  Widget _buildBody(ExtractionResult r) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.s4),
      children: [
        // Warning banner
        if (r.hasWarnings)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s3),
            child: ArcoAlert(
              variant: ArcoAlertVariant.warning,
              message: _warningMessage(r),
            ),
          ),

        // Header fields
        _SectionCard(
          title: 'Document Details',
          child: Column(
            children: [
              _EditField(
                label: 'Party / Name',
                controller: _partyCtrl,
                urduHint: r.partyNameUrdu,
              ),
              const SizedBox(height: 12),
              _EditField(
                label: 'Date',
                controller: _dateCtrl,
                hint: 'DD/MM/YY',
                keyboardType: TextInputType.datetime,
              ),
              const SizedBox(height: 12),
              _EditField(
                label: 'Total Amount (PKR)',
                controller: _totalCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Transaction type selector
        _SectionCard(
          title: 'Transaction Type',
          child: _TxTypeSelector(
            value: _transactionType,
            onChanged: (v) => setState(() => _transactionType = v),
          ),
        ),

        const SizedBox(height: 12),

        // Line items
        if (r.lineItems.isNotEmpty)
          _SectionCard(
            title: 'Line Items (${r.lineItems.length})',
            child: Column(
              children: r.lineItems
                  .map(
                    (item) => _LineItemTile(
                      item: item,
                      confColor: _confColor(context, item.confidence),
                      confBg: _confBg(context, item.confidence),
                    ),
                  )
                  .toList(),
            ),
          ),

        // Unreadable sections note
        if (r.unreadableSections != null && r.unreadableSections!.isNotEmpty)
          _InfoTile(
            icon: Icons.visibility_off_outlined,
            color: AppColorsResolver.text2(context),
            bg: AppColorsResolver.surface2(context),
            text: 'Could not read: ${r.unreadableSections}',
          ),

        // Urdu raw text
        if (r.rawTextUrdu != null && r.rawTextUrdu!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _SectionCard(
              title: 'Urdu Text (verbatim)',
              child: Text(
                r.rawTextUrdu!,
                textDirection: TextDirection.rtl,
                style: AppText.urdu(
                  color: AppColorsResolver.text1(context),
                  fontSize: 14,
                ).copyWith(height: 1.8),
              ),
            ),
          ),

        if (_saveError != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s3),
            child: ArcoAlert(
              variant: ArcoAlertVariant.danger,
              message: _saveError!,
            ),
          ),

        const SizedBox(height: 100), // space above bottom bar
      ],
    );
  }

  String _warningMessage(ExtractionResult r) {
    final fields = r.lowConfidenceFields;
    final hasUnread =
        r.unreadableSections != null && r.unreadableSections!.isNotEmpty;

    if (fields.isNotEmpty) {
      var message = 'Low confidence: ${fields.take(3).join(", ")}';
      if (fields.length > 3) message += ' +${fields.length - 3} more';
      return message;
    }
    if (hasUnread) return 'Some sections could not be read';
    return 'Some fields may need review';
  }

  Widget _buildBottomBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s4,
          AppSpacing.s2,
          AppSpacing.s4,
          AppSpacing.s4,
        ),
        child: Row(
          children: [
            Expanded(
              child: ArcoButton(
                label: 'Discard',
                variant: ArcoButtonVariant.ghost,
                expand: true,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              flex: 2,
              child: ArcoButton(
                label: 'Confirm & save',
                expand: true,
                loading: _saving,
                onPressed: _confirm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Sub-widgets
// ------------------------------------------------------------------

class _TxTypeSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TxTypeSelector({required this.value, required this.onChanged});

  static List<(String, String, IconData, Color Function(BuildContext))>
  _options(BuildContext context) => [
    ('sale', 'Sale', Icons.arrow_upward, AppColorsResolver.link),
    (
      'payment_received',
      'Payment In',
      Icons.payments_outlined,
      AppColorsResolver.link,
    ),
    ('purchase', 'Purchase', Icons.arrow_downward, AppColorsResolver.link),
    ('expense', 'Expense', Icons.receipt_outlined, AppColorsResolver.warning),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _options(context).map((opt) {
        final (key, label, icon, _) = opt;
        final selected = value == key;
        return ArcoChip(
          label: label,
          selected: selected,
          onTap: () => onChanged(key),
        );
      }).toList(),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  final double confidence;
  const _ConfidenceBadge({required this.confidence});

  @override
  Widget build(BuildContext context) {
    final pct = (confidence * 100).round();
    final bg = AppConfidence.fg(context, confidence);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s1,
      ),
      decoration: BoxDecoration(
        color: bg.withOpacity(0.2),
        borderRadius: AppRadius.rPill,
        border: Border.all(color: bg.withOpacity(0.4)),
      ),
      child: Text('$pct%', style: AppText.chip.copyWith(color: bg)),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return ArcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.overline),
          const SizedBox(height: AppSpacing.s3),
          child,
        ],
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? urduHint;
  final TextInputType? keyboardType;

  const _EditField({
    required this.label,
    required this.controller,
    this.hint,
    this.urduHint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: AppSpacing.s2),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: AppText.body.copyWith(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            suffix: urduHint != null
                ? Text(
                    urduHint!,
                    style: AppText.caption,
                    textDirection: TextDirection.rtl,
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _LineItemTile extends StatelessWidget {
  final LineItem item;
  final Color confColor;
  final Color confBg;

  const _LineItemTile({
    required this.item,
    required this.confColor,
    required this.confBg,
  });

  @override
  Widget build(BuildContext context) {
    final code = item.editedProductCode ?? item.productCode ?? '-';
    final desc = item.editedDescription;
    final qty = item.editedQuantity;
    final price = item.editedUnitPrice;
    final amt = item.editedAmount;
    final pct = (item.confidence * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: confBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: confColor.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  code,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                ),
                if (desc != null && desc.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(desc, style: AppText.caption),
                ],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  children: [
                    if (qty != null)
                      _MiniStat(
                        label: 'qty',
                        value: qty.toStringAsFixed(
                          qty.truncateToDouble() == qty ? 0 : 2,
                        ),
                      ),
                    if (price != null)
                      _MiniStat(label: 'unit', value: price.toStringAsFixed(0)),
                    if (amt != null)
                      _MiniStat(label: 'total', value: amt.toStringAsFixed(0)),
                  ],
                ),
                if (item.notes != null && item.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.notes!,
                    style: AppText.caption.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: confColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$pct%',
              style: AppText.chip.copyWith(color: confColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Text('$label: $value', style: AppText.caption);
  }
}

class _WhatsAppSheet extends StatefulWidget {
  final String initialMessage;
  const _WhatsAppSheet({required this.initialMessage});

  @override
  State<_WhatsAppSheet> createState() => _WhatsAppSheetState();
}

class _WhatsAppSheetState extends State<_WhatsAppSheet> {
  late final TextEditingController _msgCtrl;

  @override
  void initState() {
    super.initState();
    _msgCtrl = TextEditingController(text: widget.initialMessage);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _launch() async {
    final encoded = Uri.encodeComponent(_msgCtrl.text.trim());
    final uri = Uri.parse('https://wa.me/?text=$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: _msgCtrl.text.trim()));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColorsResolver.successSoft(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.chat_outlined,
                    color: AppColorsResolver.success(context),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Send on WhatsApp',
                      style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text('Edit then open WhatsApp', style: AppText.caption),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Editable message
            Container(
              decoration: BoxDecoration(
                color: AppColorsResolver.surface1(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColorsResolver.success(context).withOpacity(0.3),
                ),
              ),
              child: TextField(
                controller: _msgCtrl,
                maxLines: 6,
                style: AppText.small,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.all(14),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Buttons
            Row(
              children: [
                ArcoIconButton(
                  icon: Icons.copy_outlined,
                  onPressed: _copyToClipboard,
                ),
                const SizedBox(width: AppSpacing.s1),
                Expanded(
                  child: ArcoButton(
                    label: 'Skip',
                    variant: ArcoButtonVariant.secondary,
                    expand: true,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  flex: 2,
                  child: ArcoButton(
                    label: 'Open WhatsApp',
                    icon: Icons.send_outlined,
                    expand: true,
                    onPressed: _launch,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bg;
  final String text;

  const _InfoTile({
    required this.icon,
    required this.color,
    required this.bg,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppText.small.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
