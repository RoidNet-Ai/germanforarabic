import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/ads/ad_flow.dart';
import '../core/ads/banner_ad_bar.dart';
import '../core/store.dart';
import '../core/strings.dart';
import 'info_tab.dart';
import 'study_tab.dart';
import 'practice_tab.dart';
import 'settings_tab.dart';
import 'stats_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store, this.initialTab = 0});
  final Store store;
  final int initialTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  late int tab = widget.initialTab;
  S get s => S(widget.store.locale);
  void refresh() => setState(() {});

  DateTime? _lastBack;

  /// How long the second back press has to arrive for it to count as "again".
  static const Duration backWindow = Duration(seconds: 2);

  bool _wasResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed && !_wasResumed) unawaited(AdFlow.onResume());
    _wasResumed = resumed;
  }

  /// The Android back button, in one place.
  ///
  /// On a tab that is not home, back returns to home and the app stays open. On
  /// home, the first press warns and stays; a second press inside [backWindow]
  /// leaves.
  void _onBack() {
    if (tab != 0) {
      setState(() => tab = 0);
      return;
    }
    final now = clock.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < backWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.t('backToExit')),
          duration: backWindow,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.store;
    final pages = [
      StudyTab(store: st, s: s),
      PracticeTab(store: st, s: s, onBreak: AdFlow.atBreak),
      StatsTab(store: st, s: s),
      InfoTab(s: s),
      SettingsTab(store: st, s: s, onChanged: refresh),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Localizations.override(
        context: context,
        locale: Locale(st.locale),
        child: Builder(builder: (context) => Directionality(
        textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(title: Text(s.t('app_name'))),
          body: SafeArea(child: pages[tab]),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BannerAdBar(),
              NavigationBar(
                height: 60,
                selectedIndex: tab,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (v) => setState(() => tab = v),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.school),
                    label: s.t('tab_learn'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.quiz),
                    label: s.t('tab_practice'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.insights),
                    label: s.t('tab_stats'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.menu_book),
                    label: s.t('tab_info'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.settings),
                    label: s.t('tab_settings'),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
        ),
      ),
    );
  }
}
