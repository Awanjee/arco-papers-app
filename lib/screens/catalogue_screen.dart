import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/catalogue_provider.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';
import '../utils/product_format.dart';
import '../widgets/product_card.dart';
import '../widgets/public_page.dart';

class CatalogueScreen extends StatelessWidget {
  const CatalogueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final catalogue = context.watch<CatalogueProvider>();
    if (catalogue.products == null) {
      return catalogue.isLoading
          ? const _Loading()
          : _LoadError(onRetry: catalogue.load);
    }

    final products = catalogue.filtered;
    final width = MediaQuery.sizeOf(context).width;
    return PublicPage(
      children: [
        const SizedBox(height: AppSpacing.s4),
        const ArcoSectionHead(
          title: 'Catalogue',
          subtitle:
              'Add what you need to your quote list. Our sales team replies '
              'with a price.',
        ),
        const SizedBox(height: AppSpacing.s5),
        const _Filters(),
        const SizedBox(height: AppSpacing.s5),
        if (products.isEmpty)
          const _NoMatches()
        else
          EqualColumns(
            columns: width >= 1000
                ? 3
                : width >= 660
                ? 2
                : 1,
            children: [
              for (final p in products)
                ProductCard(key: ValueKey(p.id), product: p),
            ],
          ),
      ],
    );
  }
}

class _Filters extends StatefulWidget {
  const _Filters();

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  late final _search = TextEditingController(
    text: context.read<CatalogueProvider>().search,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = context.watch<CatalogueProvider>();
    // "Show all products" clears the search from outside this field.
    if (catalogue.search.isEmpty && _search.text.trim().isNotEmpty) {
      _search.clear();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          onChanged: catalogue.setSearch,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search products',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        _chips([
          ArcoChip(
            label: 'All',
            selected: catalogue.category == null,
            onTap: () => catalogue.setCategory(null),
          ),
          for (final c in catalogue.categories)
            ArcoChip(
              label: c,
              selected: catalogue.category == c,
              onTap: () => catalogue.setCategory(c),
            ),
        ]),
        for (final key in CatalogueProvider.filterKeys)
          // One option would filter nothing.
          if (catalogue.specOptions(key).length > 1) ...[
            const SizedBox(height: AppSpacing.s3),
            _chips([
              for (final value in catalogue.specOptions(key))
                ArcoChip(
                  label: formatSpec(key, value),
                  selected: catalogue.specFilter(key) == value,
                  onTap: () => catalogue.toggleSpec(key, value),
                ),
            ]),
          ],
      ],
    );
  }

  Widget _chips(List<Widget> children) => Wrap(
    spacing: AppSpacing.s2,
    runSpacing: AppSpacing.s2,
    children: children,
  );
}

class _NoMatches extends StatelessWidget {
  const _NoMatches();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
      child: Column(
        children: [
          Text('No products match.', style: AppText.bodyFor(context)),
          const SizedBox(height: AppSpacing.s4),
          ArcoButton(
            label: 'Show all products',
            variant: ArcoButtonVariant.secondary,
            onPressed: context.read<CatalogueProvider>().resetFilters,
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatefulWidget {
  const _Loading();

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> {
  bool _slow = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(seconds: 4),
      () => setState(() => _slow = true),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Message(
    leading: const CircularProgressIndicator(),
    text: _slow
        ? 'Our server is waking up. This can take up to a minute.'
        : 'Loading the catalogue...',
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _Message(
    leading: Icon(
      Icons.cloud_off_outlined,
      size: 40,
      color: AppColorsResolver.text2(context),
    ),
    text: 'We could not load the catalogue. Check your connection.',
    action: ArcoButton(label: 'Try again', onPressed: onRetry),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.leading, required this.text, this.action});

  final Widget leading;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s8),
        child: Column(
          children: [
            leading,
            const SizedBox(height: AppSpacing.s5),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.bodyFor(context),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.s5),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
