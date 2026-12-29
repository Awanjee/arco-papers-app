import 'package:flutter/material.dart';

import '../models/quote_record.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';
import '../utils/formatters.dart';

/// Keeps quote pages readable on wide screens.
class QuotePageWidth extends StatelessWidget {
  const QuotePageWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: child,
    ),
  );
}

class QuoteStatusBadge extends StatelessWidget {
  const QuoteStatusBadge({
    super.key,
    required this.status,
    this.forOwner = false,
  });

  final QuoteStatus status;
  final bool forOwner;

  @override
  Widget build(BuildContext context) => ArcoBadge(
    label: forOwner ? status.ownerLabel : status.customerLabel,
    variant: switch (status) {
      QuoteStatus.waiting => ArcoBadgeVariant.warning,
      QuoteStatus.priced => ArcoBadgeVariant.accent,
      QuoteStatus.accepted => ArcoBadgeVariant.success,
      QuoteStatus.declined || QuoteStatus.closed => ArcoBadgeVariant.neutral,
    },
  );
}

/// Item name, specs and quantity, with the prices once there are any.
class QuoteItemRow extends StatelessWidget {
  const QuoteItemRow({super.key, required this.item});

  final QuoteRecordItem item;

  @override
  Widget build(BuildContext context) {
    final price = item.unitPrice;
    final quantity = 'Quantity ${formatPkr(item.quantity.toDouble())}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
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
                  price == null
                      ? quantity
                      : '$quantity at ${formatMoney(price)} ${item.perUnit}',
                  style: AppText.smallFor(context),
                ),
              ],
            ),
          ),
          if (item.lineTotal != null) ...[
            const SizedBox(width: AppSpacing.s3),
            Text(
              formatMoney(item.lineTotal!),
              style: AppText.bodyFor(
                context,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

class QuoteTotalRow extends StatelessWidget {
  const QuoteTotalRow({super.key, required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    final style = AppText.bodyLgFor(
      context,
    ).copyWith(fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s3),
      child: Row(
        children: [
          Expanded(child: Text('Total', style: style)),
          Text(
            formatMoney(total),
            style: style.copyWith(color: AppColorsResolver.link(context)),
          ),
        ],
      ),
    );
  }
}

/// A labelled free-text note.
class QuoteNote extends StatelessWidget {
  const QuoteNote({super.key, required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s3),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.labelFor(context)),
        const SizedBox(height: AppSpacing.s1),
        Text(text, style: AppText.bodyFor(context)),
      ],
    ),
  );
}

class QuotesLoading extends StatelessWidget {
  const QuotesLoading({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Loading. This can take up to a minute.',
          style: AppText.smallFor(context),
        ),
      ],
    ),
  );
}

/// Centred message with one action, for empty and error states.
class QuotesMessage extends StatelessWidget {
  const QuotesMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.s8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColorsResolver.text3(context)),
            const SizedBox(height: AppSpacing.s4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.bodyLgFor(
                context,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.s2),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppText.bodyFor(
                  context,
                ).copyWith(color: AppColorsResolver.text2(context)),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpacing.s5),
              ArcoButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Asks before something that matters. True only if confirmed.
Future<bool> confirmQuoteAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  double? total,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: AppText.h3For(context)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (total != null) ...[
                Text('Total', style: AppText.labelFor(context)),
                Text(formatMoney(total), style: AppText.h2For(context)),
                const SizedBox(height: AppSpacing.s3),
              ],
              Text(message, style: AppText.bodyFor(context)),
            ],
          ),
        ),
      ),
      actions: [
        ArcoButton(
          label: cancelLabel,
          variant: ArcoButtonVariant.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
        ArcoButton(
          label: confirmLabel,
          variant: destructive
              ? ArcoButtonVariant.danger
              : ArcoButtonVariant.primary,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

void showQuoteMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

String quoteItemCount(int count) => count == 1 ? '1 item' : '$count items';
