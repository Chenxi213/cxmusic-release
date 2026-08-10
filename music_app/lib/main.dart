import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:audio_service/audio_service.dart';

class Song {
  final String title;
  final String artist;
  final String cover;
  final String url;

  Song({
    required this.title,
    required this.artist,
    required this.cover,
    required this.url,
  });
}

// =====================================================================
// 在这里替换成你安卓版实际的音乐源 / API 数据
// =====================================================================
final List<Song> _demoSongs = [
  Song(
    title: '示例歌曲 1',
    artist: '演示歌手',
    cover:
        'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=600',
    url:
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
  ),
  Song(
    title: '示例歌曲 2',
    artist: '演示歌手',
    cover:
        'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=600',
    url:
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
  ),
  Song(
    title: '示例歌曲 3',
    artist: '演示歌手',
    cover:
        'https://images.unsplash.com/photo-1459749411175-04bf5292ceea?w=600',
    url:
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
  ),
];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MusicApp());
}

class MusicApp extends StatelessWidget {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: Colors.white,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AudioPlayer _player;
  int _currentIndex = 0;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _loadPlaylist();
  }

  Future<void> _loadPlaylist() async {
    final playlist = ConcatenatingAudioSource(
      children: _demoSongs
          .map((s) => AudioSource.uri(
                Uri.parse(s.url),
                tag: MediaItem(
                  id: s.url,
                  title: s.title,
                  artist: s.artist,
                  artUri: Uri.parse(s.cover),
                ),
              ))
          .toList(),
    );
    try {
      await _player.setAudioSource(playlist);
    } catch (e) {
      debugPrint('加载失败: $e');
    }
    if (mounted) setState(() => _initialized = true);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Song get _currentSong => _demoSongs[_currentIndex];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('我的音乐', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _initialized
                  ? ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: _demoSongs.length,
                      itemBuilder: (context, index) {
                        final song = _demoSongs[index];
                        final isPlaying =
                            _currentIndex == index &&
                            _player.playing;
                        return ListTile(
                          onTap: () async {
                            setState(() => _currentIndex = index);
                            await _player.seek(Duration.zero, index: index);
                            _player.play();
                          },
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              song.cover,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 48,
                                height: 48,
                                color: Colors.grey[800],
                                child:
                                    const Icon(Icons.music_note, color: Colors.white54),
                              ),
                            ),
                          ),
                          title: Text(
                            song.title,
                            style: TextStyle(
                              color: isPlaying
                                  ? Colors.greenAccent
                                  : Colors.white,
                              fontWeight:
                                  isPlaying ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          subtitle: Text(
                            song.artist,
                            style: TextStyle(color: Colors.grey[400]),
                          ),
                          trailing: isPlaying
                              ? const Icon(Icons.equalizer, color: Colors.greenAccent)
                              : const Icon(Icons.play_arrow, color: Colors.white54),
                        );
                      },
                    )
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
            ),
            _PlayerBar(
              player: _player,
              song: _currentSong,
              onPrevious: () {
                setState(() {
                  _currentIndex =
                      (_currentIndex - 1 + _demoSongs.length) %
                      _demoSongs.length;
                });
                _player.seekToPrevious();
              },
              onNext: () {
                setState(() {
                  _currentIndex = (_currentIndex + 1) % _demoSongs.length;
                });
                _player.seekToNext();
              },
              onTogglePlay: () => _player.playing ? _player.pause() : _player.play(),
              onSeek: (p) => _player.seek(_player.duration! * p),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerBar extends StatelessWidget {
  final AudioPlayer player;
  final Song song;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTogglePlay;
  final ValueChanged<double> onSeek;

  const _PlayerBar({
    required this.player,
    required this.song,
    required this.onPrevious,
    required this.onNext,
    required this.onTogglePlay,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  song.cover,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 56,
                    height: 56,
                    color: Colors.grey[800],
                    child: const Icon(Icons.album, color: Colors.white54),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      song.artist,
                      style: TextStyle(color: Colors.grey[400], fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onPrevious,
                icon: const Icon(Icons.skip_previous, color: Colors.white),
              ),
              StreamBuilder<PlayerState>(
                stream: player.playerStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return IconButton(
                    iconSize: 40,
                    onPressed: onTogglePlay,
                    icon: Icon(
                      playing ? Icons.pause_circle_filled : Icons.play_circle_filled,
                      color: Colors.greenAccent,
                    ),
                  );
                },
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.skip_next, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildProgressBar(),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return StreamBuilder<Duration?>(
      stream: Rx.combineLatest2<Duration?, Duration?, (Duration?, Duration?)>(
        player.positionStream,
        player.durationStream,
        (a, b) => (a, b),
      ),
      builder: (context, snapshot) {
        final position = snapshot.data?.$1 ?? Duration.zero;
        final duration = snapshot.data?.$2 ?? Duration.zero;
        final ratio = duration.inMilliseconds == 0
            ? 0.0
            : position.inMilliseconds / duration.inMilliseconds;
        return Row(
          children: [
            Text(
              _format(position),
              style: TextStyle(color: Colors.grey[500], fontSize: 11),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 10),
                ),
                child: Slider(
                  value: ratio.clamp(0.0, 1.0),
                  activeColor: Colors.greenAccent,
                  inactiveColor: Colors.grey[700],
                  onChanged: onSeek,
                ),
              ),
            ),
            Text(
              _format(duration),
              style: TextStyle(color: Colors.grey[500], fontSize: 11),
            ),
          ],
        );
      },
    );
  }

  static String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
