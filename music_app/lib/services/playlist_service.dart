import '../models/models.dart';

/// 本地歌单服务（可用 Hive/shared_preferences 替换）
class PlaylistService {
  final Map<String, Playlist> _map = {};

  List<Playlist> get all => _map.values.toList();

  Playlist createLocal({required String name, String desc = ''}) {
    final id = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final pl = Playlist(id: id, name: name, desc: desc, isLocal: true);
    _map[id] = pl;
    return pl;
  }

  void addImported(Playlist p) {
    _map[p.id] = p;
  }

  void remove(String id) => _map.remove(id);

  void rename(String id, String name) {
    final p = _map[id];
    if (p != null) _map[id] = p.copyWith(name: name);
  }

  Playlist? get(String id) => _map[id];

  void addSong(String playlistId, Song song) {
    final p = _map[playlistId];
    if (p == null) return;
    if (p.songs.any((s) => s.id == song.id)) return;
    _map[playlistId] = p.copyWith(songs: [...p.songs, song]);
  }

  void removeSong(String playlistId, String songId) {
    final p = _map[playlistId];
    if (p == null) return;
    _map[playlistId] =
        p.copyWith(songs: p.songs.where((s) => s.id != songId).toList());
  }

  List<Song> searchIn(String id, String keyword) {
    final p = _map[id];
    if (p == null) return [];
    final k = keyword.toLowerCase().trim();
    if (k.isEmpty) return p.songs;
    return p.songs.where((s) {
      return s.title.toLowerCase().contains(k) ||
          s.artist.toLowerCase().contains(k) ||
          s.album.toLowerCase().contains(k);
    }).toList();
  }

  /// 收藏歌曲到某歌单
  List<String> playlistNamesContaining(Song song) {
    return _map.values
        .where((p) => p.songs.any((s) => s.id == song.id))
        .map((p) => p.name)
        .toList();
  }
}
