import 'dart:async';
import 'package:just_audio/just_audio.dart';
import '../models/models.dart';
import 'settings_service.dart';

/// 全局播放服务
class PlayerService {
  final AudioPlayer player = AudioPlayer();
  final List<Song> _queue = [];
  int _index = 0;

  SettingsService? _settings;
  Timer? _sleepTimer;

  final StreamController<Song?> _currentController =
      StreamController<Song?>.broadcast();

  Song? get current => _queue.isEmpty ? null : _queue[_index];
  List<Song> get queue => List.unmodifiable(_queue);
  int get index => _index;

  Stream<PlayerState> get stateStream => player.playerStateStream;
  Stream<Duration> get positionStream => player.positionStream;
  Stream<Duration?> get durationStream => player.durationStream;
  Stream<bool> get playingStream => player.playingStream;
  Stream<Song?> get currentStream => _currentController.stream;

  void attachSettings(SettingsService settings) {
    _settings = settings;
  }

  void _notifyCurrent() => _currentController.add(current);

  Future<void> play(List<Song> songs, int startIndex) async {
    _queue
      ..clear()
      ..addAll(songs);
    if (_queue.isEmpty) return;
    _index = startIndex.clamp(0, _queue.length - 1);
    _notifyCurrent();
    await _loadAndPlay();
  }

  Future<void> _loadAndPlay() async {
    final url = _queue[_index].url;
    if (url.isEmpty) return;
    try {
      await player.setUrl(url);
      await player.play();
    } catch (_) {}
  }

  Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    _index = (_index - 1 + _queue.length) % _queue.length;
    _notifyCurrent();
    try {
      await _loadAndPlay();
    } catch (_) {}
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    _index = (_index + 1) % _queue.length;
    _notifyCurrent();
    try {
      await _loadAndPlay();
    } catch (_) {}
  }

  Future<void> seekTo(Duration d) async {
    await player.seek(d);
  }

  Future<void> seekRatio(double ratio) async {
    final dur = player.duration ?? Duration.zero;
    await player.seek(dur * ratio.clamp(0.0, 1.0));
  }

  /// 启动定时关闭（分钟），0 = 取消
  void startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    if (minutes <= 0) return;
    _sleepTimer = Timer(Duration(minutes: minutes), () async {
      await player.pause();
    });
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
  }

  AudioQuality get quality => _settings?.quality ?? AudioQuality.high;

  void dispose() {
    _sleepTimer?.cancel();
    _currentController.close();
    player.dispose();
  }
}
