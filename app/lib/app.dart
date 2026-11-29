import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/store.dart';

import 'data/database.dart';
import 'design/components.dart' show BackLabel, pullToSync;
import 'design/sand_add.dart' show AddButton;
import 'design/sand_opening.dart' show OpeningRise;
import 'design/sand_tab_icons.dart' show TabGlyph;
import 'design/sand_ui.dart';
import 'design/signal.dart';
import 'data/clock.dart';
import 'data/today_data.dart';
import 'devices/notifications.dart';
import 'screens/notify_wiring.dart';
import 'data/training.dart' show dueSessions;
import 'data/live_session.dart' show liveSession;
import 'devices/home_widgets.dart';
import 'devices/live_activity.dart';
import 'screens/activity_tab.dart';
import 'screens/data_tab.dart';
import 'screens/nutrition_tab.dart';
import 'screens/opening.dart';
import 'screens/notifications_screen.dart';
import 'screens/sleep_tab.dart';
import 'screens/add_sheet.dart' show showAddSheet;
import 'screens/tab_common.dart' show kSessionRoute, openPage;
import 'screens/you_screen.dart';
import 'screens/strap_entry.dart' show notifyBouts, notifyMorning, notifyTodayOpened, notifyWatchToday, strapGapInputs, strapHeartLimits, strapScreen, strapSync;
import 'screens/today_screen.dart';
import 'screens/training/training_section.dart' show startPlanned;
import 'design/sand_motion_nav.dart' show SandRoute;

/// Light, dark or follow the system. Shared so the You tab can change it.
final appearance = ValueNotifier<ThemeMode>(ThemeMode.system);

const _appearanceKey = 'appearance';

/// Restores the saved choice, and saves every change after it.
Future<void> loadAppearance() async {
  final p = await SharedPreferences.getInstance();
  final saved = p.getString(_appearanceKey);
  appearance.value = ThemeMode.values.firstWhere(
    (m) => m.name == saved,
    orElse: () => appearance.value,
  );
  appearance.addListener(
    () => p.setString(_appearanceKey, appearance.value.name),
  );
}

class TrainingOsApp extends StatelessWidget {
  const TrainingOsApp({super.key, required this.db, this.intro = true});

  final AppDatabase db;

  /// Show the opening screen. Once per cold start: the widget lives as long
  /// as the process, so returning from the background never shows it again.
  final bool intro;

  @override
  Widget build(BuildContext context) => AppScope(
    db: db,
    child: ValueListenableBuilder<ThemeMode>(
      valueListenable: appearance,
      builder: (context, mode, _) => MaterialApp(
        title: 'SAND',
        debugShowCheckedModeBanner: false,
        theme: signalTheme(SignalColors.light),
        darkTheme: signalTheme(SignalColors.dark),
        themeMode: mode,
        themeAnimationDuration: Motion.base,
        themeAnimationCurve: Motion.settle,
        home: Shell(opening: intro),
      ),
    ),
  );
}

class _Tab {
  const _Tab(this.label, this.icon, this.page);
  final String label;
  final TabGlyph icon;
  final Widget page;
}

/// Five tabs (docs/design/app-structure.md), each with its own navigation stack so detail screens keep the
/// tab bar visible and each tab remembers where you were.
class Shell extends StatefulWidget {
  const Shell({super.key, this.opening = false});

  /// Play the opening (screens/opening.dart).
  final bool opening;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _tabs = [
    _Tab('Today', TabGlyph.today, TodayScreen()),
    _Tab('Sleep', TabGlyph.sleep, SleepTab()),
    _Tab('Activity', TabGlyph.activity, ActivityTab()),
    _Tab('Nutrition', TabGlyph.nutrition, NutritionTab()),
    _Tab('Data', TabGlyph.data, DataTab()),
  ];

  TodayData? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null) {
      _data = TodayData(AppScope.dbOf(context), strap: strapGapInputs(AppScope.dbOf(context)));
      // The motion-capture trigger uses today's daytime resting and max HR.
      _data!.addListener(() {
        final t = _data!.tank;
        if (t != null) strapHeartLimits(t.day.heartRate?.lowest30 ?? t.restingHr, t.hrMax);
        _publishWidgets();
        // Worded here, decided by the engine (docs/design/data-gaps-and-notifications.md §4.2).
        notifyMorning(morningNews(_data!.tank, _data!.picture));
        notifyBouts(boutNews(_data!.tank, _data!.day));
      });
      notifyWatchToday(_data!);
      notifyTodayOpened(); // Today is the first tab.
      _routes = SandNotifications.instance.routes.listen(_openRoute);
      SandNotifications.instance.launchRoute().then((r) {
        if (r != null) _openRoute(r);
      });
      WidgetsBinding.instance.addObserver(this);
      HomeWidgets.listen(_openLink);
      // Not in the design preview (pinned clock, no strap).
      if (!const bool.hasEnvironment('SAND_NOW')) LiveActivity(liveSession).start();
    }
    pullToSync = strapSync;
  }

  /// A changed tab fades in from 60 % over 180 ms, rather than cutting; no slide (motion.md §5.1).
  late final _arrive = AnimationController(vsync: this, duration: Motion.quick, value: 1);
  late final _fade = Tween(begin: 0.6, end: 1.0).animate(CurvedAnimation(parent: _arrive, curve: Motion.ease));

  /// Today's numbers for the Home Screen widgets, after each change and on
  /// leaving the app (so a program edited since the last sync shows too).
  Future<void> _publishWidgets() async {
    final now = appNow();
    final due = await dueSessions(AppScope.dbOf(context), now);
    await HomeWidgets.publish(_data?.tank, _data?.picture, due, now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && mounted) _publishWidgets();
  }

  StreamSubscription<String>? _routes;

  /// A tap on a notification opens the screen it is about: `today`, `sleep`,
  /// `tonight`, `activity`, `strap` or a session (`session:<id>`,
  /// `session:new:lift`), which land on Today.
  Future<void> _openRoute(String route) async {
    if (!mounted) return;
    final base = route.split(':').first;
    if (base == 'sleep' || base == 'tonight') {
      _select(AppTab.sleep.index);
    } else if (base == 'activity') {
      _select(AppTab.activity.index);
    } else if (base == 'strap') {
      _select(AppTab.today.index);
      final page = strapScreen();
      final nav = _keys[AppTab.today.index].currentState;
      if (page != null && nav != null) nav.push(SandRoute(builder: (_) => page));
    } else {
      _select(AppTab.today.index);
      // `session:<id>` is a planned session (N11); `session:new:<sport>` only lands on Today.
      final parts = route.split(':');
      final id = base == 'session' && parts.length == 2 ? int.tryParse(parts[1]) : null;
      if (id != null) await _startPlanned(id);
    }
  }

  /// Opens the planned session [id] as Today's Start does.
  Future<void> _startPlanned(int id) async {
    final due = await dueSessions(AppScope.dbOf(context), appNow());
    final d = due.where((x) => x.session.id == id).firstOrNull;
    final nav = _keys[AppTab.today.index].currentContext;
    if (d == null || nav == null || !nav.mounted) return;
    await startPlanned(nav, d);
  }

  /// A tap on a widget: sand://today, sand://sleep, sand://you,
  /// sand://you/notifications, or `sand://start/<id>` to
  /// start that planned session as Today's Start does.
  Future<void> _openLink(Uri link) async {
    if (!mounted) return;
    if (link.host == 'sleep') {
      _select(AppTab.sleep.index);
      return;
    }
    _select(AppTab.today.index);
    if (link.host == 'you') {
      final at = _keys[AppTab.today.index].currentContext;
      if (at == null || !at.mounted) return;
      openPage(at, const YouScreen());
      if (link.pathSegments.firstOrNull == 'notifications') openPage(at, const NotificationsScreen());
      return;
    }
    final id = link.host == 'start' && link.pathSegments.isNotEmpty ? int.tryParse(link.pathSegments.first) : null;
    if (id == null) return;
    await _startPlanned(id);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _routes?.cancel();
    _arrive.dispose();
    _tabShown.dispose();
    _addHidden.dispose();
    _addOpen.dispose();
    _data?.dispose();
    super.dispose();
  }

  final _keys = List.generate(_tabs.length, (_) => GlobalKey<NavigatorState>());
  // One hero controller per tab, so a shared number flies inside its own tab.
  late final _heroes = [for (var i = 0; i < _tabs.length; i++) MaterialApp.createMaterialHeroController()];
  late final _watchers = [for (var i = 0; i < _tabs.length; i++) _SessionWatcher(_syncAdd)];
  int _index = 0;

  /// The + is hidden inside a live session screen, and turns to × while its
  /// sheet is open (docs/design/add-sheet.md §2, §3.1).
  final _addHidden = ValueNotifier<bool>(false);
  final _addOpen = ValueNotifier<bool>(false);
  int _addTab = 0;

  void _syncAdd() => _addHidden.value = _watchers[_index].inSession;

  /// Closes the + sheet, on the tab that opened it.
  void _closeAdd() {
    if (_addOpen.value) _keys[_addTab].currentState?.pop();
  }

  Future<void> _openAdd() async {
    if (_addOpen.value) return _closeAdd();
    final tab = _keys[_index].currentContext;
    if (tab == null || !tab.mounted) return;
    _addTab = _index;
    _addOpen.value = true;
    try {
      await showAddSheet(tab, from: AppTab.values[_index]);
    } finally {
      _addOpen.value = false;
    }
  }

  /// Long-press on the +: the next planned session starts, with no sheet.
  Future<void> _startNext() async {
    final tab = _keys[_index].currentContext;
    if (tab == null || !tab.mounted) return;
    final due = await dueSessions(AppScope.dbOf(context), appNow());
    final next = due.where((d) => d.doneToday == null).firstOrNull;
    if (next == null || !tab.mounted) return;
    Feel.start();
    await startPlanned(tab, next);
  }

  /// The tab showing, for the opening to know when Today comes forward.
  final _tabShown = ValueNotifier<int>(0);

  /// The tab bar slims while you scroll down a page, and returns when you
  /// scroll up, reach the top, or change tab.
  bool _compact = false;

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n is! ScrollUpdateNotification) return false;
    final dy = n.scrollDelta ?? 0;
    bool? want;
    if (n.metrics.pixels <= 8) {
      want = false;
    } else if (dy > 2 && n.metrics.pixels > 24) {
      want = true;
    } else if (dy < -2) {
      want = false;
    }
    if (want != null && want != _compact) setState(() => _compact = want!);
    return false;
  }

  /// Today's first screen, for the overnight refill on returning.
  void _showToday() {
    if (_index != AppTab.today.index) _select(AppTab.today.index);
    _keys[AppTab.today.index].currentState?.popUntil((r) => r.isFirst);
  }

  void _select(int i) {
    if (i == _index) {
      // Tapping the current tab again returns to its first screen, then to its top.
      final nav = _keys[i].currentState;
      if (nav == null) return;
      if (nav.canPop()) {
        nav.popUntil((r) => r.isFirst);
      } else {
        _scrollToTop(nav.context);
      }
      return;
    }
    _closeAdd();
    Feel.choose();
    setState(() {
      _index = i;
      _compact = false;
    });
    _syncAdd();
    _tabShown.value = i;
    if (i == AppTab.today.index) notifyTodayOpened();
    // A fade is allowed under Reduce Motion; only the slide is not.
    _arrive.forward(from: 0);
  }

  /// Scrolls the first vertical scroll view under [from] (the visible page)
  /// to its top.
  void _scrollToTop(BuildContext from) {
    ScrollController? found;
    void visit(Element e) {
      if (found != null) return;
      final w = e.widget;
      if (w is PrimaryScrollController && w.controller != null) {
        found = w.controller;
        return;
      }
      e.visitChildren(visit);
    }

    (from as Element).visitChildren(visit);
    final ctrl = found;
    if (ctrl == null || !ctrl.hasClients || ctrl.offset <= 0) return;
    if (Motion.still(context)) {
      ctrl.jumpTo(0);
    } else {
      ctrl.animateTo(0, duration: Motion.base, curve: Motion.move);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.signal;
    final overlay = c.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: OpeningStage(
        enabled: widget.opening,
        data: _data!,
        showToday: _showToday,
        atRoot: () => !(_keys[_index].currentState?.canPop() ?? false),
        atToday: () => _index == AppTab.today.index && !(_keys[_index].currentState?.canPop() ?? false),
        tab: _tabShown,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _keys[_index].currentState?.maybePop();
          },
          child: Scaffold(
            backgroundColor: c.canvas,
            extendBody: true,
            body: TodayScope(
              data: _data!,
              select: (t) => _select(t.index),
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: FadeTransition(
                  opacity: _fade,
                  child: IndexedStack(
                      index: _index,
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          // Back links on pushed screens name the tab they came from.
                          BackLabel(
                            _tabs[i].label,
                            child: HeroControllerScope(
                              controller: _heroes[i],
                              child: Navigator(
                                key: _keys[i],
                                observers: [_watchers[i]],
                                onGenerateRoute: (_) =>
                                    SandRoute(builder: (_) => _tabs[i].page),
                              ),
                            ),
                          ),
                      ],
                    ),
                ),
              ),
            ),
            bottomNavigationBar: OpeningRise(
              order: 7,
              child: SandTabBar(
                items: [
                  for (final (i, t) in _tabs.indexed)
                    (t.label, t.icon, Tone.values[i]),
                ],
                index: _index,
                onSelect: _select,
                compact: _compact,
                trailing: ListenableBuilder(
                  listenable: Listenable.merge([_addHidden, _addOpen]),
                  builder: (context, _) => _addHidden.value
                      ? const SizedBox.shrink()
                      : AddButton(open: _addOpen.value, compact: _compact, onTap: _openAdd, onLongPress: _startNext),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tells the Shell whether a live session screen is on a tab's stack, by the
/// name `openPage` and the session pushes give its route.
class _SessionWatcher extends NavigatorObserver {
  _SessionWatcher(this.changed);
  final VoidCallback changed;
  final _stack = <Route<dynamic>>[];

  bool get inSession => _stack.any((r) => r.settings.name == kSessionRoute);

  void _update(void Function() change) {
    change();
    // Navigator callbacks can arrive while the tree is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => changed());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(() {
        if (route is PageRoute) _stack.add(route);
      });

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(() => _stack.remove(route));

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(() => _stack.remove(route));

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _update(() {
        final at = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
        if (at >= 0) _stack.removeAt(at);
        if (newRoute is PageRoute) _stack.insert(at < 0 ? _stack.length : at, newRoute);
      });
}
