import 'dart:async' show scheduleMicrotask;
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lichess_mobile/src/tab_navigation.dart';
import 'package:lichess_mobile/src/utils/l10n_context.dart';
import 'package:lichess_mobile/src/view/home/home_tab_screen.dart';
import 'package:lichess_mobile/src/view/learn/learn_tab_screen.dart';
import 'package:lichess_mobile/src/view/more/more_tab_screen.dart';
import 'package:lichess_mobile/src/view/puzzle/puzzle_tab_screen.dart';
import 'package:lichess_mobile/src/view/watch/watch_tab_screen.dart';
import 'package:lichess_mobile/src/widgets/background.dart';
import 'package:lichess_mobile/src/widgets/gear_icon.dart';
import 'package:lichess_mobile/src/widgets/platform.dart'
show BlurredBarBackground, tintedGlassSettings, useLiquidGlass;
import 'package:lichess_mobile/src/widgets/syn_bulb_icon.dart';
import 'package:lichess_mobile/src/widgets/syn_icons_button.dart';
import 'package:lichess_mobile/src/widgets/syn_pie_icon.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassScaffold, GlassTab, GlassTabBar, LiquidGlassSettings;
import 'package:material_ui/material_ui.dart';

final _moreTaps = ValueNotifier<int>(0);
bool _tapHandled = false;

class const MainTabScaffold({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(currentBottomTabProvider);

    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    final body = _TabSwitchingView(currentTab: currentTab, tabBuilder: _tabBuilder);

    if (!isIOS) {
      return FullScreenBackground(
        child: MainTabScaffoldProperties(
          extendBody: false,
          child: Scaffold(
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: currentTab.index,
              destinations: [
                for (final tab in BottomTab.values)
                  if (tab == BottomTab.puzzles)
                    NavigationDestination(
                      icon: Listener(
                        onPointerUp: (_) => _tapOnce(ref, tab.index),
                        child: const SizedBox.square(
                          dimension: 44,
                          child: FittedBox(child: SynIconsButton()),
                        ),
                      ),
                      label: '',
                    )
                  else if (tab == BottomTab.learn)
                    NavigationDestination(
                      icon: Listener(
                        onPointerUp: (_) => _tapOnce(ref, tab.index),
                        child: const SynBulbIcon(size: 32),
                      ),
                      label: tab.label(context.l10n),
                    )
                  else if (tab == BottomTab.home)
                    NavigationDestination(
                      icon: SynPieIcon(selected: tab == currentTab),
                      label: tab.label(context.l10n),
                    )
                  else if (tab == BottomTab.more)
                    NavigationDestination(
                      icon: ValueListenableBuilder<int>(
                        valueListenable: _moreTaps,
                        builder: (context, taps, _) => GearIcon(trigger: taps),
                      ),
                      label: tab.label(context.l10n),
                    )
                  else
                    NavigationDestination(
                      icon: Icon(tab.icon, fill: tab == currentTab ? 1 : 0),
                      label: tab.label(context.l10n),
                    ),
              ],
              onDestinationSelected: (i) {
                if (i == BottomTab.more.index) _moreTaps.value++;
                _tapOnce(ref, i);
              },
            ),
          ),
        ),
      );
    }

    final tabColor = CupertinoColors.label.resolveFrom(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final PreferredSizeWidget tabBar = !useLiquidGlass(context)
        ? _BlurredTabBar(
            currentTab: currentTab,
            onTap: (i) => _onItemTapped(ref, i),
            bottomPadding: MediaQuery.paddingOf(context).bottom,
          )
        : GlassTabBar.bottom(
            settings: isDark
                ? _kTabBarGlassSettings.copyWith(
                    glassColor: tintedGlassSettings(context).glassColor,
                  )
                : _kTabBarGlassSettings,
            indicatorColor: isDark ? const Color(0x80000000) : null,
            selectedIconColor: tabColor,
            unselectedIconColor: tabColor,
            selectedIndex: currentTab.index,
            tabs: [
              for (final tab in BottomTab.values)
                GlassTab(
                  icon: Icon(tab.icon),
                  activeIcon: Icon(tab.icon, fill: 1),
                  label: tab.label(context.l10n),
                ),
            ],
            onTabSelected: (i) => _onItemTapped(ref, i),
          );

    return FullScreenBackground(
      child: MainTabScaffoldProperties(
        extendBody: true,
        child: Material(
          type: MaterialType.transparency,
          child: GlassScaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            enableBackgroundSampling: false,
            resizeToAvoidBottomInset: false,
            bottomBar: tabBar,
            bottomEdgeFade: false,
            body: Builder(
              builder: (innerContext) {
                final mediaQuery = MediaQuery.of(innerContext);
                return MediaQuery(
                  data: mediaQuery.copyWith(
                    padding: mediaQuery.padding.copyWith(bottom: tabBar.preferredSize.height),
                  ),
                  child: IconTheme(data: IconTheme.of(context), child: body),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _tapOnce(WidgetRef ref, int index) {
    if (_tapHandled) return;
    _tapHandled = true;
    scheduleMicrotask(() => _tapHandled = false);
    _onItemTapped(ref, index);
  }

  void _onItemTapped(WidgetRef ref, int index) {
    final curTab = ref.read(currentBottomTabProvider);
    final tappedTab = BottomTab.values[index];

    if (tappedTab == curTab) {
      final navState = ref.read(currentNavigatorKeyProvider).currentState;
      final scrollController = ref.read(currentRootScrollControllerProvider);
      if (navState?.canPop() == true) {
        navState?.popUntil((route) => route.isFirst);
      } else if (scrollController.hasClients && scrollController.offset > 0) {
        scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        switch (tappedTab) {
          case BottomTab.home:
            homeTabInteraction.notifyItemTapped();
          case BottomTab.puzzles:
            puzzlesTabInteraction.notifyItemTapped();
          case BottomTab.learn:
            learnTabInteraction.notifyItemTapped();
          case BottomTab.watch:
            watchTabInteraction.notifyItemTapped();
          case BottomTab.more:
            moreTabInteraction.notifyItemTapped();
        }
      }
    } else {
      ref.read(currentBottomTabProvider.notifier).state = tappedTab;
    }
  }

  Widget _tabBuilder(BuildContext context, int index) {
    switch (index) {
      case 0:
        return _MaterialTabView(
          navigatorKey: homeNavigatorKey,
          tab: BottomTab.home,
          builder: (context) => const HomeTabScreen(),
        );
      case 1:
        return _MaterialTabView(
          navigatorKey: puzzlesNavigatorKey,
          tab: BottomTab.puzzles,
          builder: (context) => const PuzzleTabScreen(),
        );
      case 2:
        return _MaterialTabView(
          navigatorKey: learnNavigatorKey,
          tab: BottomTab.learn,
          builder: (context) => const LearnTabScreen(),
        );
      case 3:
        return _MaterialTabView(
          navigatorKey: watchNavigatorKey,
          tab: BottomTab.watch,
          builder: (context) => const WatchTabScreen(),
        );
      case 4:
        return _MaterialTabView(
          navigatorKey: moreNavigatorKey,
          tab: BottomTab.more,
          builder: (context) => const MoreTabScreen(),
        );
      default:
        assert(false, 'Unexpected tab');
        return const SizedBox.shrink();
    }
  }
}

// Below code taken and adapted from https://github.com/flutter/flutter/blob/135454af32477f815a7525073027a3ff9eff1bfd/packages/flutter/lib/src/cupertino/tab_scaffold.dart#L403

class const _TabSwitchingView({
  required final BottomTab currentTab,
  required final IndexedWidgetBuilder tabBuilder,
}) extends StatefulWidget {
  @override
  _TabSwitchingViewState createState() => _TabSwitchingViewState();
}

class _TabSwitchingViewState() extends State<_TabSwitchingView> {
  final List<bool> shouldBuildTab = <bool>[];
  final List<FocusScopeNode> tabFocusNodes = <FocusScopeNode>[];

  final List<FocusScopeNode> discardedNodes = <FocusScopeNode>[];

  @override
  void initState() {
    super.initState();
    shouldBuildTab.addAll(List<bool>.filled(BottomTab.values.length, false));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _focusActiveTab();
  }

  @override
  void didUpdateWidget(_TabSwitchingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _focusActiveTab();
  }

  void _focusActiveTab() {
    if (tabFocusNodes.length != BottomTab.values.length) {
      if (tabFocusNodes.length > BottomTab.values.length) {
        discardedNodes.addAll(tabFocusNodes.sublist(BottomTab.values.length));
        tabFocusNodes.removeRange(BottomTab.values.length, tabFocusNodes.length);
      } else {
        tabFocusNodes.addAll(
          List<FocusScopeNode>.generate(
            BottomTab.values.length - tabFocusNodes.length,
            (int index) =>
                FocusScopeNode(debugLabel: '$MainTabScaffold Tab ${index + tabFocusNodes.length}'),
          ),
        );
      }
    }
    FocusScope.of(context).setFirstFocus(tabFocusNodes[widget.currentTab.index]);
  }

  @override
  void dispose() {
    for (final FocusScopeNode focusScopeNode in tabFocusNodes) {
      focusScopeNode.dispose();
    }
    for (final FocusScopeNode focusScopeNode in discardedNodes) {
      focusScopeNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: List<Widget>.generate(BottomTab.values.length, (int index) {
        final bool active = index == widget.currentTab.index;
        shouldBuildTab[index] = active || shouldBuildTab[index];

        return HeroMode(
          enabled: active,
          child: Offstage(
            offstage: !active,
            child: TickerMode(
              enabled: active,
              child: FocusScope(
                node: tabFocusNodes[index],
                child: Builder(
                  builder: (BuildContext context) {
                    return shouldBuildTab[index] ? widget.tabBuilder(context, index) : Container();
                  },
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// Following code copied and adapted from
// https://github.com/flutter/flutter/blob/2ad6cd72c040113b47ee9055e722606a490ef0da/packages/flutter/lib/src/cupertino/tab_view.dart#L41

class const _MaterialTabView({
  // ignore: unused_element_parameter
  super.key,
  required final BottomTab tab,
  final WidgetBuilder? builder,
  final GlobalKey<NavigatorState>? navigatorKey,
  // ignore: unused_element_parameter
  final Map<String, WidgetBuilder>? routes,
  // ignore: unused_element_parameter
  final RouteFactory? onGenerateRoute,
  // ignore: unused_element_parameter
  final RouteFactory? onUnknownRoute,
  // ignore: unused_element_parameter
  final List<NavigatorObserver> navigatorObservers = const <NavigatorObserver>[],
  // ignore: unused_element_parameter
  final String? restorationScopeId,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_MaterialTabView> createState() => _MaterialTabViewState();
}

class _MaterialTabViewState() extends ConsumerState<_MaterialTabView> {
  late HeroController _heroController;
  late List<NavigatorObserver> _navigatorObservers;

  @override
  void initState() {
    super.initState();
    _heroController = MaterialApp.createMaterialHeroController();
    _updateObservers();
  }

  @override
  void didUpdateWidget(_MaterialTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.navigatorKey != oldWidget.navigatorKey ||
        widget.navigatorObservers != oldWidget.navigatorObservers) {
      _updateObservers();
    }
  }

  void _updateObservers() {
    _navigatorObservers = List<NavigatorObserver>.of(widget.navigatorObservers)
      ..add(_heroController);
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = ref.watch(currentBottomTabProvider);
    final enablePopHandler = currentTab == widget.tab;
    return NavigatorPopHandler(
      onPopWithResult: enablePopHandler
          ? (_) {
              widget.navigatorKey?.currentState?.maybePop();
            }
          : null,
      enabled: enablePopHandler,
      child: Navigator(
        key: widget.navigatorKey,
        onGenerateRoute: _onGenerateRoute,
        onUnknownRoute: _onUnknownRoute,
        observers: _navigatorObservers,
        restorationScopeId: widget.restorationScopeId,
      ),
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    final String? name = settings.name;
    WidgetBuilder? routeBuilder;
    if (name == Navigator.defaultRouteName && widget.builder != null) {
      routeBuilder = widget.builder;
    } else if (widget.routes != null) {
      routeBuilder = widget.routes![name];
    }
    if (routeBuilder != null) {
      return MaterialPageRoute<dynamic>(builder: routeBuilder, settings: settings);
    }
    if (widget.onGenerateRoute != null) {
      return widget.onGenerateRoute!(settings);
    }
    return null;
  }

  Route<dynamic>? _onUnknownRoute(RouteSettings settings) {
    assert(() {
      if (widget.onUnknownRoute == null) {
        throw FlutterError(
          'Could not find a generator for route $settings in the $runtimeType.\n'
          'Generators for routes are searched for in the following order:\n'
          ' 1. For the "/" route, the "builder" property, if non-null, is used.\n'
          ' 2. Otherwise, the "routes" table is used, if it has an entry for '
          'the route.\n'
          ' 3. Otherwise, onGenerateRoute is called. It should return a '
          'non-null value for any valid route not handled by "builder" and "routes".\n'
          ' 4. Finally if all else fails onUnknownRoute is called.\n'
          'Unfortunately, onUnknownRoute was not set.',
        );
      }
      return true;
    }());
    final Route<dynamic>? result = widget.onUnknownRoute!(settings);
    assert(() {
      if (result == null) {
        throw FlutterError(
          'The onUnknownRoute callback returned null.\n'
          'When the $runtimeType requested the route $settings from its '
          'onUnknownRoute callback, the callback returned null. Such callbacks '
          'must never return null.',
        );
      }
      return true;
    }());
    return result;
  }
}

const _kTabBarGlassSettings = LiquidGlassSettings(
  thickness: 30,
  blur: 1,
  chromaticAberration: 0.3,
  lightIntensity: 0.6,
  refractiveIndex: 1.59,
  saturation: 1.0,
  ambientStrength: 1,
  lightAngle: 0.75 * math.pi,
  glassColor: Color(0xBFFFFFFF),
);

const double _kBlurredTabBarHeight = 50.0;

class const _BlurredTabBar({
  required final BottomTab currentTab,
  required final ValueChanged<int> onTap,

  required final double bottomPadding,
}) extends StatelessWidget implements PreferredSizeWidget {
  @override
  Size get preferredSize => Size.fromHeight(_kBlurredTabBarHeight + bottomPadding);

  @override
  Widget build(BuildContext context) {
    final activeColor = ColorScheme.of(context).onSurface;
    final inactiveColor = CupertinoColors.inactiveGray.resolveFrom(context);
    return MediaQuery.withNoTextScaling(
      child: BlurredBarBackground(
        atBottom: true,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: SizedBox(
            height: _kBlurredTabBarHeight,
            child: Row(
              children: [
                for (final tab in BottomTab.values)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: tab == currentTab,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(tab.index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 2.0,
                          children: [
                            Icon(
                              tab.icon,
                              fill: tab == currentTab ? 1 : 0,
                              color: tab == currentTab ? activeColor : inactiveColor,
                            ),
                            Text(
                              tab.label(context.l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.0,
                                fontWeight: FontWeight.w500,
                                color: tab == currentTab ? activeColor : inactiveColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
