import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/stock_provider.dart';
import 'screens/login_screen.dart';
import 'screens/batch_form_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/stock_list_screen.dart';
import 'screens/waste_report_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (_, snap) {
        final user = snap.data;
        if (user == null) return const ShelfLifeApp(home: LoginScreen());
        return ChangeNotifierProvider(
          key: ValueKey(user.uid),
          create: (_) => StockProvider(user.uid),
          child: const ShelfLifeApp(home: HomeShell()),
        );
      },
    ),
  );
}

class ShelfLifeApp extends StatelessWidget {
  final Widget home;
  const ShelfLifeApp({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShelfLife',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: home,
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

  static const _titles = ['Dashboard', 'Stock', 'Waste report'];
  static const _pages = <Widget>[
    DashboardScreen(),
    StockListScreen(),
    WasteReportScreen(),
  ];

  Future<String?> _ask(String title) {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(autofocus: true, onChanged: (v) => value = v),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, value.trim()),
              child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _onMenu(String action) async {
    final stock = context.read<StockProvider>();
    switch (action) {
      case 'new':
        final name = await _ask('New store name');
        if (name != null && name.isNotEmpty) await stock.createStore(name);
      case 'join':
        final code = await _ask('Invite code');
        if (code != null && code.isNotEmpty) await stock.joinStore(code);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: stock.storeId!));
        showMessage('Invite code copied');
      case 'sample':
        await stock.loadSampleData();
      case 'signout':
        await FirebaseAuth.instance.signOut();
      default:
        stock.selectStore(action.substring('store:'.length));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    final hasStore = stock.storeId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text('${_titles[_index]} • ${stock.storeName}'),
        actions: [
          PopupMenuButton<String>(
            onSelected: _onMenu,
            itemBuilder: (_) => [
              for (final st in stock.stores)
                CheckedPopupMenuItem(
                    value: 'store:${st.id}',
                    checked: st.id == stock.storeId,
                    child: Text(st.name)),
              const PopupMenuItem(value: 'new', child: Text('New store')),
              const PopupMenuItem(value: 'join', child: Text('Join a store')),
              if (hasStore) ...const [
                PopupMenuItem(value: 'copy', child: Text('Copy invite code')),
                PopupMenuItem(value: 'sample', child: Text('Load sample data')),
              ],
              const PopupMenuItem(value: 'signout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: hasStore
          ? IndexedStack(index: _index, children: _pages)
          : Center(
              child: stock.isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Use the menu to create or join a store.'),
            ),
      floatingActionButton: _index == 2 || !hasStore
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BatchFormScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add batch'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Stock'),
          NavigationDestination(icon: Icon(Icons.delete_sweep), label: 'Waste'),
        ],
      ),
    );
  }
}
