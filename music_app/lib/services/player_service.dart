import 'package:just_audio/just_audio.dart';
import '../models/models.dart';

/// 全局播放服务
class PlayerService {
  final AudioPlayer player = AudioPlayer();
  final List<Song> _queue = [];
  int _index = 0;

  Song? get current => _queue.isEmpty ? null : _queue[_index];
  List<Song> get queue => List.unmodifiable(_queue);
  int get index => _index;

  Stream<PlayerState> get stateStream => player.playerStateStream;
  Stream<Duration> get positionStream => player.positionStream;
  Stream<Duration?> get durationStream => player.durationStream;
  Stream<bool> get playingStream => player.playingStream;

  Future<void> play(List<Song> songs, int startIndex) async {
    _queue.clear();
    _queue.addAll(songs);
    _index = startIndex.clamp(0, _queue.length - 1);
    final url = _queue[_index].url;
    if (url.isNotEmpty) {
      try {
        await player.setUrl(url);
        await player.play();
      } catch (_) {}
    }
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
    final url = _queue[_index].url;
    if (url.isNotEmpty) {
      await player.setUrl(url);
      await player.play();
    }
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    _index = (_index + 1) % _queue.length;
    final url = _queue[_index].url;
    if (url.isNotEmpty) {
      await player.setUrl(url);
      await player.play();
    }
  }

  Future<void> seekTo(Duration d) async {
    await player.seek(d);
  }

  Future<void> seekRatio(double ratio) async {
    final dur = player.duration ?? Duration.zero;
    await player.seek(dur * ratio.clamp(0.0, 1.0));
  }

  void dispose() {
    player.dispose();
  }
}
