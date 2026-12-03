import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/store.dart';
import 'screens/campaigns_screen.dart';
import 'screens/clients_screen.dart';
import 'screens/collections_screen.dart';
import 'screens/home_screen.dart';

const brandSeed = Color(0xFF9C2F62);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandSeed);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
  );
}

class VendoFacilApp extends StatelessWidget {
  const VendoFacilApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'Vendo Fácil',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final debtors = store.debtors.length;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onNavigate: _go),
          const ClientsScreen(),
          const CampaignsScreen(),
          const CollectionsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Clientas',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Campañas',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: debtors > 0,
              label: Text('$debtors'),
              child: const Icon(Icons.payments_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: debtors > 0,
              label: Text('$debtors'),
              child: const Icon(Icons.payments_rounded),
            ),
            label: 'Cobros',
          ),
        ],
      ),
    );
  }
}
