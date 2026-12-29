import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/catalogue_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/quote_form_draft.dart';
import 'providers/quote_list_provider.dart';
import 'providers/role_provider.dart';
import 'providers/services_provider.dart';
import 'providers/theme_provider.dart';
import 'shell/app_shell.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ArcoPapersApp());
}

class ArcoPapersApp extends StatelessWidget {
  const ArcoPapersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => QuoteListProvider()),
        Provider(
          create: (_) => QuoteFormDraft(),
          dispose: (_, d) => d.dispose(),
        ),
        // Not lazy: the first request also wakes the API while people read.
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => CatalogueProvider()..load(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, RoleProvider>(
          lazy: false,
          create: (_) => RoleProvider(),
          update: (_, auth, role) => role!..update(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ChatProvider>(
          create: (_) => ChatProvider(),
          update: (_, auth, chat) {
            chat ??= ChatProvider();
            chat.updateApiService(auth);
            return chat;
          },
        ),
      ],
      child: ServicesProvider(
        child: Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) => MaterialApp(
            title: 'Arco Papers',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.themeMode,
            home: const AppShell(),
          ),
        ),
      ),
    );
  }
}
