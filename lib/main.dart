import 'dart:async';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'pages.dart';
import 'theme.dart';

final navKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(ChangeNotifierProvider(create: (_) => AppState(), child: const App()));
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _RootState();
}

class _RootState extends State<App> {
  StreamSubscription<Uri?>? _sub;

  @override
  void initState() {
    super.initState();
    HomeWidget.initiallyLaunchedFromHomeWidget().then(_onUri);
    _sub = HomeWidget.widgetClicked.listen(_onUri);
    WidgetSync.refresh();
  }

  void _onUri(Uri? uri) {
    if (uri?.host != 'tambah') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AddTxPage()));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navKey,
      title: 'DuitlySpace',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  static const pages = <Widget>[HomePage(), HistoryPage(), StatsPage(), AccountsPage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: pages[index],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: C.ink, width: kBorder)),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Beranda'),
            NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: 'Riwayat'),
            NavigationDestination(icon: Icon(Icons.pie_chart_rounded), label: 'Statistik'),
            NavigationDestination(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Aset'),
          ],
        ),
      ),
    );
  }
}
