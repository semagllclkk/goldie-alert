import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_assets.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/pixel_image.dart';
import 'features/alarms/presentation/alarms_page.dart';
import 'features/dashboard/data/gold_repository.dart';
import 'features/dashboard/presentation/dashboard_page.dart';
import 'features/history/presentation/history_page.dart';
import 'features/settings/presentation/settings_page.dart';

class GoldieApp extends StatelessWidget {
  const GoldieApp({
    super.key,
    required this.repository,
    this.autoRefresh = true,
  });

  final GoldRepository repository;
  final bool autoRefresh;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Goldie Alert',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Material bileşenlerinin (tarih seçici, ipuçları vb.) metinleri Türkçe olsun.
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeShell(repository: repository, autoRefresh: autoRefresh),
    );
  }
}

/// Alt navigasyonlu ana iskelet. Sekmeler arasında geçince sayfaların
/// durumu kaybolmasın diye IndexedStack kullanılır.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.repository,
    this.autoRefresh = true,
  });

  final GoldRepository repository;
  final bool autoRefresh;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(
        repository: widget.repository,
        autoRefresh: widget.autoRefresh,
      ),
      const AlarmsPage(),
      const HistoryPage(),
      const SettingsPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: _NavIcon(AppAssets.home, selected: false),
            selectedIcon: _NavIcon(AppAssets.home, selected: true),
            label: 'Ana sayfa',
          ),
          NavigationDestination(
            icon: _NavIcon(AppAssets.bell, selected: false),
            selectedIcon: _NavIcon(AppAssets.bell, selected: true),
            label: 'Bildirimler',
          ),
          NavigationDestination(
            icon: _NavIcon(AppAssets.chartUp, selected: false),
            selectedIcon: _NavIcon(AppAssets.chartUp, selected: true),
            label: 'Geçmiş',
          ),
          NavigationDestination(
            icon: _NavIcon(AppAssets.settings, selected: false),
            selectedIcon: _NavIcon(AppAssets.settings, selected: true),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }
}

/// Pixel-art ikon. Seçili değilse biraz soluk gösterilir.
class _NavIcon extends StatelessWidget {
  const _NavIcon(this.asset, {required this.selected});

  final String asset;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: selected ? 1.0 : 0.55,
      child: PixelImage(asset, width: 28, height: 28),
    );
  }
}
