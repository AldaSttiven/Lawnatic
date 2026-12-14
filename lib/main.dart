import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const LauncherApp());

const _channel = MethodChannel('stvn.launcher/apps');

class AppInfo {
  final String label;
  final String package;
  final Uint8List? icon;

  AppInfo(this.label, this.package, this.icon);

  factory AppInfo.fromMap(Map<dynamic, dynamic> m) =>
      AppInfo(m['label'] as String, m['package'] as String, m['icon'] as Uint8List?);
}

class LauncherApp extends StatelessWidget {
  const LauncherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Launcher',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<AppInfo> _apps = [];
  String _query = '';
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadApps();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    super.dispose();
  }

  // Al volver al launcher se recarga la lista (apps instaladas/desinstaladas).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _search.clear();
      setState(() => _query = '');
      _loadApps();
    }
  }

  Future<void> _loadApps() async {
    try {
      final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('getApps') ?? [];
      final apps = raw.map(AppInfo.fromMap).toList()
        ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
      if (mounted) setState(() { _apps = apps; _loading = false; });
    } on PlatformException catch (e) {
      debugPrint('Error cargando apps: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _launch(AppInfo app) =>
      _channel.invokeMethod('launch', {'package': app.package});

  Future<void> _openInfo(AppInfo app) =>
      _channel.invokeMethod('openInfo', {'package': app.package});

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? _apps
        : _apps.where((a) => a.label.toLowerCase().contains(_query.toLowerCase())).toList();

    // canPop:false -> el botón atrás no cierra el launcher.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const _Clock(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar apps',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.8,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final app = filtered[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _launch(app),
                            onLongPress: () => _openInfo(app),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: app.icon != null
                                      ? Image.memory(app.icon!, gaplessPlayback: true)
                                      : const Icon(Icons.android, size: 48),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  app.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DateTime>(
      stream: Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
      initialData: DateTime.now(),
      builder: (_, snap) {
        final t = snap.data!;
        final hh = t.hour.toString().padLeft(2, '0');
        final mm = t.minute.toString().padLeft(2, '0');
        return Padding(
          padding: const EdgeInsets.only(top: 32, bottom: 8),
          child: Text('$hh:$mm',
              style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w200)),
        );
      },
    );
  }
}
