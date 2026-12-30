import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'data/local_database.dart';
import 'screens/auth_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/route_screen.dart';
import 'screens/sleep_screen.dart';
import 'screens/today_screen.dart';
import 'theme/langkah_theme.dart';
import 'widgets/ui.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.instance.init();
  runApp(const LangkahkuApp());
}

class LangkahkuApp extends StatefulWidget {
  const LangkahkuApp({super.key});

  @override
  State<LangkahkuApp> createState() => _LangkahkuAppState();
}

class _LangkahkuAppState extends State<LangkahkuApp> with WidgetsBindingObserver {
  final LocalDatabase db = LocalDatabase.instance;
  AppState? _state;
  Account? _account;
  bool _loading = true;
  bool _darkTheme = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _state?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.hidden ||
        lifecycle == AppLifecycleState.detached) {
      _state?.flush();
    }
  }

  Future<void> _restoreSession() async {
    await db.init();
    final active = db.activeAccount;
    if (active == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    await _openAccount(active);
  }

  Future<void> _openAccount(Account account) async {
    final records = db.readRecords(account.id);
    final nextState = AppState(
      data: records,
      accountName: account.name,
      accountId: account.id,
      onPersist: db.writeRecords,
    );
    final prefs = records?['preferences'] as Map<String, dynamic>?;
    final dark = prefs?['darkTheme'] as bool? ?? false;
    if (records == null || records.isEmpty) {
      await nextState.flush();
    }
    if (!mounted) {
      nextState.dispose();
      return;
    }
    setState(() {
      _state?.dispose();
      _state = nextState;
      _account = account;
      _darkTheme = dark;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await _state?.flush();
    await db.logout();
    if (!mounted) return;
    setState(() {
      _state?.dispose();
      _state = null;
      _account = null;
      _darkTheme = false;
    });
  }

  Future<void> _deleteAccount() async {
    final id = _account?.id;
    if (id == null) return;
    await _state?.flush();
    await db.deleteAccount(id);
    if (!mounted) return;
    setState(() {
      _state?.dispose();
      _state = null;
      _account = null;
      _darkTheme = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return MaterialApp(
        title: 'Langkahku',
        debugShowCheckedModeBanner: false,
        theme: buildLangkahTheme(dark: false),
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final state = _state;
    final account = _account;

    Widget home(Widget child) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      child: child,
    );

    if (state == null || account == null) {
      return MaterialApp(
        title: 'Langkahku',
        debugShowCheckedModeBanner: false,
        theme: buildLangkahTheme(dark: _darkTheme),
        home: home(AuthScreen(
          key: const ValueKey('auth'),
          db: db,
          onAuthenticated: _openAccount,
        )),
      );
    }

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'Langkahku',
        debugShowCheckedModeBanner: false,
        theme: buildLangkahTheme(dark: state.darkTheme),
        home: home(LangkahkuShell(
          key: ValueKey('shell-${account.id}'),
          state: state,
          account: account,
          onLogout: _logout,
          onDeleteAccount: _deleteAccount,
        )),
      ),
    );
  }
}

class LangkahkuShell extends StatefulWidget {
  const LangkahkuShell({
    super.key,
    required this.state,
    required this.account,
    required this.onLogout,
    required this.onDeleteAccount,
  });

  final AppState state;
  final Account account;
  final VoidCallback onLogout;
  final Future<void> Function() onDeleteAccount;

  @override
  State<LangkahkuShell> createState() => _LangkahkuShellState();
}

class _LangkahkuShellState extends State<LangkahkuShell> {
  late int _tab;
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _tab = int.tryParse(Uri.base.queryParameters['tab'] ?? '') ?? 0;
    if (_tab < 0 || _tab > 3) _tab = 0;
    _controller = PageController(initialPage: _tab);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    if (index < 0 || index > 3) return;
    if (index == _tab) return;
    setState(() => _tab = index);
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final account = widget.account;
    final pages = <Widget>[
      TodayScreen(state: state, goToTab: _goToTab),
      RouteScreen(state: state),
      SleepScreen(state: state),
      ProfileScreen(
        state: state,
        account: account,
        onLogout: widget.onLogout,
        onDeleteAccount: widget.onDeleteAccount,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Scaffold(
            body: Row(
              children: [
                LangkahSideNav(
                  index: _tab,
                  onChanged: _goToTab,
                  userName: account.name,
                  userEmail: account.email,
                  userInitials: state.userInitials,
                  onLogout: widget.onLogout,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: _pageView(pages),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: _pageView(pages),
          bottomNavigationBar: LangkahBottomNav(index: _tab, onChanged: _goToTab),
        );
      },
    );
  }

  Widget _pageView(List<Widget> pages) => PageView(
    controller: _controller,
    onPageChanged: (index) {
      if (index != _tab) setState(() => _tab = index);
    },
    children: pages,
  );
}
