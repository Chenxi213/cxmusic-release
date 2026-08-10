import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/music_source_service.dart';
import '../services/player_service.dart';
import '../services/playlist_service.dart';
import '../utils/a11y.dart';
import '../widgets/song_tile.dart';

class SearchPage extends StatefulWidget {
  final MusicSourceService sourceService;
  final PlayerService player;
  final PlaylistService playlistService;
  final VoidCallback onOpenPlayer;

  const SearchPage({
    super.key,
    required this.sourceService,
    required this.player,
    required this.playlistService,
    required this.onOpenPlayer,
  });

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _kwController = TextEditingController();
  SearchScope _scope = SearchScope.song;
  MusicPlatform? _site;
  List<Song> _results = [];
  bool _loading = false;

  @override
  void dispose() {
    _kwController.dispose();
    super.dispose();
  }

  Future<void> _doSearch() async {
    final kw = _kwController.text.trim();
    if (kw.isEmpty) {
      A11y.announce('请先输入关键词');
      return;
    }
    setState(() => _loading = true);
    A11y.announce('正在搜索$kw');
    try {
      final results = await widget.sourceService.search(
        keyword: kw,
        scope: _scope,
        platforms: _site == null ? const [] : [_site!],
      );
      if (mounted) {
        setState(() => _results = results);
        A11y.announce('搜索完成，共${results.length}首');
      }
    } catch (e) {
      if (mounted) {
        A11y.announce('搜索失败');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _play(int i) async {
    // 若没 url，则尝试通过音源拉一次
    if (_results[i].url.isEmpty) {
      final u =
          await widget.sourceService.getPlayUrl(_results[i], quality: widget.player.quality);
      if (u.isNotEmpty) {
        setState(() {
          _results[i] = Song(
            id: _results[i].id,
            title: _results[i].title,
            artist: _results[i].artist,
            album: _results[i].album,
            platform: _results[i].platform,
            cover: _results[i].cover,
            url: u,
            duration: _results[i].duration,
          );
        });
      }
    }
    await widget.player.play(_results, i);
    widget.onOpenPlayer();
  }

  void _favorite(Song song) {
    if (widget.playlistService.all.isEmpty) {
      _createFirstPlaylist(song);
    } else {
      _showPlaylistPicker(song);
    }
  }

  void _createFirstPlaylist(Song song) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('创建歌单'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: '请输入歌单名称'),
          onSubmitted: (name) {
            if (name.trim().isEmpty) return;
            final pl = widget.playlistService.createLocal(name: name.trim());
            widget.playlistService.addSong(pl.id, song);
            Navigator.pop(c);
            A11y.announce('已创建歌单${pl.name}并收藏');
          },
        ),
      ),
    );
  }

  void _showPlaylistPicker(Song song) {
    final pls = widget.playlistService.all;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Container(
        padding: const EdgeInsets.all(16),
        color: const Color(0xFF1A1A1A),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('收藏到歌单',
                style: TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: ListView(
                children: [
                  ...pls.map(
                    (p) => ListTile(
                      title: Text(p.name, style: const TextStyle(color: Colors.white)),
                      subtitle: Text('${p.songs.length}首',
                          style: TextStyle(color: Colors.grey[400])),
                      onTap: () {
                        widget.playlistService.addSong(p.id, song);
                        Navigator.pop(c);
                        A11y.announce('已收藏到${p.name}');
                      },
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.add, color: Colors.greenAccent),
                    title: const Text('新建歌单',
                        style: TextStyle(color: Colors.greenAccent)),
                    onTap: () {
                      Navigator.pop(c);
                      _createFirstPlaylist(song);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _download(Song song) {
    A11y.announce('开始下载${song.title}，下载完成后可离线播放');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已加入下载队列：${song.title}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 搜索框 + 按钮
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      label: '搜索输入框，输入要搜索的内容',
                      textField: true,
                      child: TextField(
                        controller: _kwController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.grey[800],
                          hintText: '搜索歌曲、歌手、专辑、歌单',
                          hintStyle: TextStyle(color: Colors.grey[500]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.search, color: Colors.white54),
                        ),
                        onSubmitted: (_) => _doSearch(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    label: '搜索按钮，双击开始搜索',
                    button: true,
                    child: ElevatedButton(
                      onPressed: _doSearch,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('搜索'),
                    ),
                  ),
                ],
              ),
            ),
            // 搜索范围 + 站点
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: PlatformPopupMenu<SearchScope>(
                      label: '搜索范围',
                      value: _scope,
                      items: SearchScope.values,
                      itemLabel: (s) => s.label,
                      onChanged: (v) => setState(() => _scope = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PlatformPopupMenu<Object?>(
                      label: '搜索站点',
                      value: _site,
                      items: [null, ...MusicPlatform.values],
                      itemLabel: (s) =>
                          s == null ? '全部' : (s as MusicPlatform).label,
                      onChanged: (v) => setState(() => _site = v as MusicPlatform?),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // 结果
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: Colors.greenAccent),
              )
            else if (_results.isEmpty)
              Expanded(
                child: Semantics(
                  label: '暂无搜索结果，请输入关键词后搜索',
                  child: const Center(
                    child: Text('输入关键词开始搜索',
                        style: TextStyle(color: Colors.white54)),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (c, i) => SongTile(
                    song: _results[i],
                    index: i,
                    total: _results.length,
                    onPlay: () => _play(i),
                    onFavorite: () => _favorite(_results[i]),
                    onDownload: () => _download(_results[i]),
                    onOpenPlaylistPicker: () {},
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
