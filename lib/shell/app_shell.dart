import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/quote_list_provider.dart';
import '../providers/role_provider.dart';
import '../providers/theme_provider.dart';
import '../screens/account/orders_screen.dart';
import '../screens/admin/quote_inbox_screen.dart';
import '../screens/assistant_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/catalogue_screen.dart';
import '../screens/import_document_screen.dart';
import '../screens/public/about_screen.dart';
import '../screens/public/landing_screen.dart';
import '../screens/public/quote_list_screen.dart';
import '../screens/transaction_history_screen.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';
import '../widgets/login_prompt.dart';
import 'app_section.dart';

/// Top bar, section tabs and the current section. The public site needs no
/// login; see [AppSection] for who sees what.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final nav = context.watch<NavigationProvider>();
    final isOwner = context.watch<RoleProvider>().isOwner;
    final quoteCount = context.watch<QuoteListProvider>().count;

    final sections = AppSection.visibleTo(isOwner: isOwner);
    // Signing out of an owner section must not leave it on screen.
    final current = sections.contains(nav.section)
        ? nav.section
        : AppSection.home;

    return Scaffold(
      backgroundColor: AppColorsResolver.canvas(context),
      appBar: ArcoTopBar(
        title: 'Arco Papers',
        subtitle: 'Envelopes, paper & file carriers',
        actions: [
          if (current == AppSection.assistant && auth.isAuthenticated)
            IconButton(
              icon: const Icon(Icons.refresh_outlined),
              color: AppColorsResolver.text2(context),
              onPressed: () => context.read<ChatProvider>().clearMessages(),
              tooltip: 'Clear chat',
            ),
          IconButton(
            icon: Icon(
              theme.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            color: AppColorsResolver.text2(context),
            onPressed: theme.toggle,
            tooltip: theme.isDark ? 'Light theme' : 'Dark theme',
          ),
          if (auth.isAuthenticated)
            IconButton(
              icon: const Icon(Icons.logout),
              color: AppColorsResolver.text2(context),
              onPressed: () {
                context.read<ChatProvider>().clearMessages();
                context.read<QuoteListProvider>().clear();
                auth.signOut();
              },
              tooltip: 'Log out',
            )
          else
            ArcoButton(
              label: 'Log in',
              variant: ArcoButtonVariant.ghost,
              size: ArcoButtonSize.sm,
              onPressed: () => LoginScreen.open(context),
            ),
        ],
      ),
      body: Column(
        children: [
          ArcoSegTabs(
            labels: [
              for (final s in sections)
                s == AppSection.quoteList && quoteCount > 0
                    ? '${s.label} ($quoteCount)'
                    : s.label,
            ],
            selectedIndex: sections.indexOf(current),
            onSelected: (i) => nav.go(sections[i]),
          ),
          Expanded(
            child:
                current.access == SectionAccess.customer &&
                    !auth.isAuthenticated
                ? LoginPrompt(
                    message: current == AppSection.orders
                        ? 'Log in to see your quotes and orders.'
                        : 'Log in to use the assistant.',
                  )
                // Keyed by user so one account's data never shows to the next.
                : KeyedSubtree(
                    key: ValueKey('${current.name}/${auth.userId}'),
                    child: _screen(current),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _screen(AppSection section) => switch (section) {
    AppSection.home => const LandingScreen(),
    AppSection.catalogue => const CatalogueScreen(),
    AppSection.quoteList => const QuoteListScreen(),
    AppSection.about => const AboutScreen(),
    AppSection.orders => const OrdersScreen(),
    AppSection.assistant => const AssistantScreen(),
    AppSection.quoteInbox => const QuoteInboxScreen(),
    AppSection.importDocument => const ImportDocumentScreen(),
    AppSection.ledger => const TransactionHistoryScreen(),
  };
}
