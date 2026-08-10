import 'package:flutter/material.dart';
import 'models/models.dart';
import 'services/music_source_service.dart';
import 'services/player_service.dart';
import 'services/playlist_service.dart';
import 'services/settings_service.dart';
import 'pages/search_page.dart';
import 'pages/playlist_page.dart';
import 'pages/chart_page.dart';
import 'pages/settings_page.dart';
import 'pages/player_page.dart';
import 'utils/constants.dart';
import 'utils/a11y.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ChenxiMusicApp());
}

class ChenxiMusicApp extends StatefulWidget {
  const ChenxiMusicApp({super.key});

  @override
  State<ChenxiMusicApp> createState() => _ChenxiMusicAppState();
}

class _ChenxiMusicAppState extends State<ChenxiMusicApp> {
  late final MusicSourceService _sourceService;
  late final PlayerService _player;
  late final PlaylistService _playlistService;
  late final SettingsService _settings;

  int _tab = 0;
  bool _playerOpen = false;
  final _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _sourceService = MusicSourceService();
    _player = PlayerService();
    _playlistService = PlaylistService();
    _settings = SettingsService();
    _player.attachSettings(_settings);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initDefaultSource());
  }

  Future<void> _initDefaultSource() async {
    try {
      await _sourceService.importFromUrl(AppConst.builtinSourceUrl);
    } catch (_) {}
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _openPlayer() {
    if (_playerOpen) return;
    _playerOpen = true;
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => PlayerPage(
          player: _player,
          playlistService: _playlistService,
        ),
      ),
    ).then((_) => _playerOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConst.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: _navKey,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primarySwatch: _createMaterialColor(const Color(0xFF69F0AE)),
        fontFamily: null,
      ),
      home: _buildScaffold(),
    );
  }

  MaterialColor _createMaterialColor(Color color) {
    final strengths = <double>[.05];
    final swatch = <int, Color>{};
    final r = color.red, g = color.green, b = color.blue;
    for (int i = 1; i < 10; i++) strengths.add(0.1 * i);
    for (final s in strengths) {
      final ds = 0.5 - s;
      swatch[(s * 1000).round()] = Color.fromRGBO(
        r + ((ds < 0 ? r : (255 - r)) * ds).round(),
        g + ((ds < 0 ? g : (255 - g)) * ds).round(),
        b + ((ds < 0 ? b : (255 - b)) * ds).round(),
        1,
      );
    }
    return MaterialColor(color.value, swatch);
  }

  Widget _buildScaffold() {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          SearchPage(
            sourceService: _sourceService,
            player: _player,
            playlistService: _playlistService,
            onOpenPlayer: _openPlayer,
          ),
          PlaylistPage(
            playlistService: _playlistService,
            sourceService: _sourceService,
            player: _player,
            onOpenPlayer: _openPlayer,
          ),
          ChartPage(
            sourceService: _sourceService,
            player: _player,
            playlistService: _playlistService,
            onOpenPlayer: _openPlayer,
          ),
          SettingsPage(
            sourceService: _sourceService,
            settings: _settings,
            player: _player,
            onSettingsChanged: () => setState(() {}),
          ),
        ],
      ),
      bottomNavigationBar: Semantics(
        label: '底部导航，共4项，单指左右滑动切换，双击选中',
        child: NavigationBar(
          backgroundColor: const Color(0xFF1A1A1A),
          selectedIndex: _tab,
          onDestinationSelected: (i) {
            setState(() => _tab = i);
            A11y.announce('已切换到${_tabLabel(i)}');
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.search_outlined),
              selectedIcon: const Icon(Icons.search),
              label: '搜索',
            ),
            NavigationDestination(
              icon: const Icon(Icons.library_music_outlined),
              selectedIcon: const Icon(Icons.library_music),
              label: '歌单',
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart),
              label: '排行榜',
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: '设置',
            ),
          ],
        ),
      ),
    );
  }

  static String _tabLabel(int i) {
    return switch (i) {
      0 => '搜索',
      1 => '歌单',
      2 => '排行榜',
      3 => '设置',
      _ => '',
    };
  }
}
