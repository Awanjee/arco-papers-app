import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/quote_list_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/quote_form_draft.dart';
import '../../providers/quote_list_provider.dart';
import '../../services/quote_request_service.dart';
import '../../shell/app_section.dart';
import '../../theme/app_theme.dart';
import '../../theme/arco_components.dart';
import '../../widgets/public_page.dart';
import '../../widgets/quantity_field.dart';
import '../../widgets/whatsapp_button.dart';
import '../auth/login_screen.dart';

class QuoteListScreen extends StatefulWidget {
  const QuoteListScreen({super.key, this.service});

  /// For tests.
  final QuoteRequestService? service;

  @override
  State<QuoteListScreen> createState() => _QuoteListScreenState();
}

class _QuoteListScreenState extends State<QuoteListScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AuthProvider _auth = context.read<AuthProvider>();
  late final QuoteListProvider _list = context.read<QuoteListProvider>();
  late final QuoteFormDraft _draft = context.read<QuoteFormDraft>();
  late final QuoteRequestService _service =
      widget.service ??
      QuoteRequestService(accessTokenProvider: () => _auth.accessToken);

  /// One key per line, so removing a line does not mix up the text fields.
  late final List<Key> _lineKeys = [for (final _ in _list.items) UniqueKey()];

  bool _sending = false;
  bool _slow = false;
  QuoteSubmitException? _error;

  @override
  void initState() {
    super.initState();
    _draft.prepare(
      userId: _auth.userId,
      userEmail: _auth.userEmail,
      list: _list,
    );
  }

  Future<void> _submit() async {
    if (_sending) return;
    if (!_formKey.currentState!.validate()) {
      setState(
        () => _error = const QuoteSubmitException(
          'Please fill in the fields marked in red.',
        ),
      );
      return;
    }
    setState(() {
      _sending = true;
      _slow = false;
      _error = null;
    });
    final slowTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _slow = true);
    });
    try {
      final result = await _service.submit(
        name: _draft.name.text.trim(),
        company: _draft.company.text.trim(),
        phone: _draft.phone.text.trim(),
        email: _draft.email.text.trim(),
        notes: _draft.notes.text.trim(),
        items: _list.items,
        sourceRequestId: _list.sourceRequestId,
      );
      // Runs even if the visitor has moved to another section meanwhile.
      final token = result.claimToken;
      if (token != null) _list.guestClaimTokens.add(token);
      _draft.sent(result);
      _list.clear();
    } on QuoteSubmitException catch (e) {
      _error = e;
    } finally {
      slowTimer.cancel();
      _sending = false;
      if (mounted) setState(() {});
    }
  }

  void _removeAt(int index) {
    setState(() => _lineKeys.removeAt(index));
    _list.removeAt(index);
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<QuoteListProvider>();
    if (list.isEmpty) {
      final submitted = _draft.submitted;
      return submitted == null ? const _Empty() : _Success(result: submitted);
    }

    final wide = PublicPage.isWide(context);
    final lines = _lines(list);
    final form = _contactForm(context);
    return PublicPage(
      children: [
        const SizedBox(height: AppSpacing.s4),
        const ArcoSectionHead(
          title: 'Your quote list',
          subtitle:
              'Check the quantities, tell us who you are and send. Our sales '
              'team replies with a price.',
        ),
        const SizedBox(height: AppSpacing.s5),
        if (list.sourceRequestId != null) ...[
          const ArcoAlert(message: 'Based on an earlier request.'),
          const SizedBox(height: AppSpacing.s4),
        ],
        Form(
          key: _formKey,
          // Nothing may change under a request that is on its way.
          child: AbsorbPointer(
            absorbing: _sending,
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: lines),
                      const SizedBox(width: AppSpacing.s6),
                      Expanded(child: form),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      lines,
                      const SizedBox(height: AppSpacing.s6),
                      form,
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _lines(QuoteListProvider list) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in list.items.indexed) ...[
          _LineEditor(
            key: _lineKeys[i],
            item: item,
            unavailable:
                _error?.unknownProductIds.contains(item.productId) ?? false,
            onQuantity: (n) => list.updateAt(i, quantity: n),
            onSpec: (s) => list.updateAt(i, spec: s),
            onRemove: () => _removeAt(i),
          ),
          const SizedBox(height: AppSpacing.s3),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: ArcoButton(
            label: 'Add more products',
            icon: Icons.add,
            variant: ArcoButtonVariant.ghost,
            onPressed: () =>
                context.read<NavigationProvider>().go(AppSection.catalogue),
          ),
        ),
      ],
    );
  }

  Widget _contactForm(BuildContext context) {
    final error = _error;
    return ArcoCard(
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Your details', style: AppText.h3For(context)),
            const SizedBox(height: AppSpacing.s4),
            _field(
              _draft.name,
              'Your name',
              max: 120,
              autofill: AutofillHints.name,
            ),
            _field(
              _draft.company,
              'Company or organisation',
              max: 160,
              autofill: AutofillHints.organizationName,
            ),
            _field(
              _draft.phone,
              'Phone number',
              max: 40,
              keyboard: TextInputType.phone,
              autofill: AutofillHints.telephoneNumber,
              check: (v) => RegExp(r'\d').allMatches(v).length < 5
                  ? 'Enter a valid phone number'
                  : null,
            ),
            _field(
              _draft.email,
              'Email',
              max: 200,
              keyboard: TextInputType.emailAddress,
              autofill: AutofillHints.email,
              check: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
                  ? null
                  : 'Enter a valid email',
            ),
            _field(
              _draft.notes,
              'Notes, such as delivery city or date (optional)',
              max: 2000,
              lines: 3,
              required: false,
            ),
            if (error != null) ...[
              ArcoAlert(
                variant: ArcoAlertVariant.danger,
                message: error.message,
              ),
              const SizedBox(height: AppSpacing.s4),
              if (error.sessionExpired) ...[
                ArcoButton(
                  label: 'Log in again',
                  variant: ArcoButtonVariant.secondary,
                  onPressed: () => LoginScreen.open(context),
                ),
                const SizedBox(height: AppSpacing.s4),
              ],
            ],
            if (_sending && _slow) ...[
              const ArcoAlert(
                message:
                    'Still sending. Our server is waking up, which can take '
                    'up to a minute.',
              ),
              const SizedBox(height: AppSpacing.s4),
            ],
            ArcoButton(
              label: 'Send quote request',
              expand: true,
              loading: _sending,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    required int max,
    int lines = 1,
    bool required = true,
    TextInputType? keyboard,
    String? autofill,
    String? Function(String value)? check,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: TextFormField(
        controller: controller,
        maxLines: lines,
        keyboardType: keyboard ?? (lines > 1 ? TextInputType.multiline : null),
        autofillHints: autofill == null ? null : [autofill],
        inputFormatters: [LengthLimitingTextInputFormatter(max)],
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: lines > 1,
        ),
        validator: (v) {
          final value = (v ?? '').trim();
          if (value.isEmpty) return required ? 'Required' : null;
          return check?.call(value);
        },
      ),
    );
  }
}

class _LineEditor extends StatefulWidget {
  const _LineEditor({
    super.key,
    required this.item,
    required this.unavailable,
    required this.onQuantity,
    required this.onSpec,
    required this.onRemove,
  });

  final QuoteListItem item;
  final bool unavailable;
  final ValueChanged<int> onQuantity;
  final ValueChanged<String> onSpec;
  final VoidCallback onRemove;

  @override
  State<_LineEditor> createState() => _LineEditorState();
}

class _LineEditorState extends State<_LineEditor> {
  late final _quantity = TextEditingController(text: '${widget.item.quantity}');
  late final _spec = TextEditingController(text: widget.item.spec);

  @override
  void dispose() {
    _quantity.dispose();
    _spec.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = context.watch<CatalogueProvider>().productById(
      widget.item.productId,
    );
    return ArcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.item.productName,
                  style: AppText.h3For(context),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                color: AppColorsResolver.text2(context),
                tooltip: 'Remove ${widget.item.productName}',
                onPressed: widget.onRemove,
              ),
            ],
          ),
          if (widget.unavailable) ...[
            const SizedBox(height: AppSpacing.s2),
            const ArcoAlert(
              variant: ArcoAlertVariant.danger,
              message: 'No longer in the catalogue. Please remove it.',
            ),
          ],
          const SizedBox(height: AppSpacing.s3),
          QuantityField(
            controller: _quantity,
            product: product,
            onChanged: widget.onQuantity,
          ),
          const SizedBox(height: AppSpacing.s3),
          TextField(
            controller: _spec,
            inputFormatters: [
              LengthLimitingTextInputFormatter(QuoteListItem.maxSpecLength),
            ],
            onChanged: (v) => widget.onSpec(v.trim()),
            decoration: const InputDecoration(
              labelText: 'Size, printing or other needs (optional)',
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return PublicPage(
      maxWidth: 480,
      children: [
        const SizedBox(height: AppSpacing.s16),
        Icon(
          Icons.playlist_add,
          size: 48,
          color: AppColorsResolver.text2(context),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Your quote list is empty',
          textAlign: TextAlign.center,
          style: AppText.h2For(context),
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(
          'Add products from the catalogue, then send us the list to get a '
          'price.',
          textAlign: TextAlign.center,
          style: AppText.bodyFor(
            context,
          ).copyWith(color: AppColorsResolver.text2(context)),
        ),
        const SizedBox(height: AppSpacing.s6),
        ArcoButton(
          label: 'Browse catalogue',
          expand: true,
          onPressed: () =>
              context.read<NavigationProvider>().go(AppSection.catalogue),
        ),
      ],
    );
  }
}

class _Success extends StatelessWidget {
  const _Success({required this.result});

  final QuoteSubmitted result;

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthProvider>().isAuthenticated;
    final nav = context.read<NavigationProvider>();
    return PublicPage(
      maxWidth: 520,
      children: [
        const SizedBox(height: AppSpacing.s10),
        Icon(
          Icons.check_circle_outline,
          size: 48,
          color: AppColorsResolver.success(context),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Request sent',
          textAlign: TextAlign.center,
          style: AppText.h1For(context),
        ),
        const SizedBox(height: AppSpacing.s5),
        ArcoPanel(
          child: Column(
            children: [
              Text('Your reference', style: AppText.labelFor(context)),
              const SizedBox(height: AppSpacing.s1),
              SelectableText(result.reference, style: AppText.h2For(context)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s5),
        Text(
          'Our sales team will review your list and send you the prices.',
          textAlign: TextAlign.center,
          style: AppText.bodyFor(context),
        ),
        const SizedBox(height: AppSpacing.s6),
        ArcoButton(
          label: signedIn
              ? 'See it in My orders'
              : 'Create an account to track this request',
          expand: true,
          onPressed: signedIn
              ? () => nav.go(AppSection.orders)
              : () => LoginScreen.open(context),
        ),
        WhatsAppButton(
          padding: const EdgeInsets.only(top: AppSpacing.s3),
          expand: true,
          message:
              'Hello Arco Papers, I sent quote request ${result.reference}.',
        ),
        const SizedBox(height: AppSpacing.s3),
        ArcoButton(
          label: 'Back to the catalogue',
          variant: ArcoButtonVariant.ghost,
          expand: true,
          onPressed: () => nav.go(AppSection.catalogue),
        ),
      ],
    );
  }
}
