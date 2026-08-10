import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/music_source_service.dart';
import '../services/player_service.dart';
import '../services/playlist_service.dart';
import '../utils/a11y.dart';
import '../widgets/song_tile.dart';

class PlaylistPage extends StatefulWidget {
  final PlaylistService playlistService;
  final MusicSourceService sourceService;
  final PlayerService player;
  final VoidCallback onOpenPlayer;

  const PlaylistPage({
    super.key,
    required this.playlistService,
    required this.sourceService,
    required this.player,
    required this.onOpenPlayer,
  });

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  int _selectedIndex = 0; // 单指上下滑选导入方式
  final List<_ImportOption> _options = [
    _ImportOption(Icons.add, '新建歌单'),
    _ImportOption(Icons.link, '网址导入'),
    _ImportOption(Icons.password, '口令导入'),
    _ImportOption(Icons.paste, '剪贴板导入'),
  ];

  void _moveImportOption(int delta) {
    final next = (_selectedIndex + delta).clamp(0, _options.length - 1);
    if (next != _selectedIndex) {
      setState(() => _selectedIndex = next);
      A11y.announce('当前导入方式：${_options[_selectedIndex].label}，双击执行');
    } else {
      A11y.announce('已到边界');
    }
  }

  Future<void> _executeImport() async {
    final opt = _options[_selectedIndex];
    switch (_selectedIndex) {
      case 0:
        _createPlaylist();
        break;
      case 1:
        _importByUrl();
        break;
      case 2:
        _importByToken();
        break;
      case 3:
        _importByClipboard();
        break;
    }
  }

  void _createPlaylist() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建歌单'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: '歌单名称'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                widget.playlistService.createLocal(name: c.text.trim());
                Navigator.pop(ctx);
                A11y.announce('已创建歌单${c.text.trim()}');
                if (mounted) setState(() {});
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _importByUrl() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('网址导入歌单'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
              hintText: '粘贴 QQ/网易云/酷狗/酷我/咪咕 歌单链接'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              final url = c.text.trim();
              if (url.isEmpty) return;
              Navigator.pop(ctx);
              A11y.announce('正在导入');
              final pl = await widget.sourceService.importPlaylist(url: url);
              widget.playlistService.addImported(pl);
              if (mounted) {
                setState(() {});
                A11y.announce('导入完成，共${pl.songs.length}首');
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _importByToken() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('口令导入歌单'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: '粘贴分享口令'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              final t = c.text.trim();
              if (t.isEmpty) return;
              Navigator.pop(ctx);
              A11y.announce('正在导入');
              final pl = await widget.sourceService.importPlaylist(token: t);
              widget.playlistService.addImported(pl);
              if (mounted) {
                setState(() {});
                A11y.announce('导入完成，共${pl.songs.length}首');
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  Future<void> _importByClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty) {
      A11y.announce('剪贴板为空');
      return;
    }
    A11y.announce('正在从剪贴板导入');
    final pl = await widget.sourceService.importPlaylist(clipboard: text);
    widget.playlistService.addImported(pl);
    if (mounted) {
      setState(() {});
      A11y.announce('导入完成，共${pl.songs.length}首');
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlists = widget.playlistService.all;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('歌单', style: TextStyle(color: Colors.white)),
        actions: [
          Semantics(
            label: '导入按钮，单指上下滑动切换导入方式：${_options.map((e) => e.label).join('、')}，当前${_options[_selectedIndex].label}，双击执行',
            onIncrease: () => _moveImportOption(1),
            onDecrease: () => _moveImportOption(-1),
            button: true,
            child: GestureDetector(
              onVerticalDragUpdate: (d) {
                if (d.primaryDelta == null || d.primaryDelta!.abs() < 8) return;
                _moveImportOption(d.primaryDelta! > 0 ? -1 : 1);
              },
              onTap: _executeImport,
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.greenAccent, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_options[_selectedIndex].icon,
                        color: Colors.greenAccent, size: 18),
                    const SizedBox(width: 4),
                    Text(_options[_selectedIndex].label,
                        style: const TextStyle(
                            color: Colors.greenAccent, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: playlists.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.library_music_outlined,
                      size: 80, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  Text('还没有歌单，点右上角导入或新建',
                      style: TextStyle(color: Colors.grey[500])),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: playlists.length,
              itemBuilder: (c, i) {
                final pl = playlists[i];
                return Semantics(
                  button: true,
                  label: '${pl.name}，共${pl.songs.length}首歌，${pl.isLocal ? '本地歌单' : '导入歌单'}，双击打开',
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 56,
                        height: 56,
                        color: Colors.grey[800],
                        child: pl.cover.isNotEmpty
                            ? Image.network(pl.cover, fit: BoxFit.cover)
                            : const Icon(Icons.queue_music,
                                color: Colors.white54),
                      ),
                    ),
                    title: Text(pl.name,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${pl.songs.length}首 · ${pl.isLocal ? '本地歌单' : (pl.platform?.label ?? '导入')}',
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                    trailing:
                        const Icon(Icons.chevron_right, color: Colors.white38),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _PlaylistDetailPage(
                            playlistId: pl.id,
                            playlistService: widget.playlistService,
                            sourceService: widget.sourceService,
                            player: widget.player,
                            onOpenPlayer: widget.onOpenPlayer,
                          ),
                        ),
                      );
                    },
                    onLongPress: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('操作歌单：${pl.name}'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading:
                                    const Icon(Icons.delete, color: Colors.red),
                                title: const Text('删除歌单'),
                                onTap: () {
                                  widget.playlistService.remove(pl.id);
                                  Navigator.pop(ctx);
                                  if (mounted) setState(() {});
                                  A11y.announce('已删除歌单${pl.name}');
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.edit),
                                title: const Text('重命名'),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  final c = TextEditingController(text: pl.name);
                                  showDialog(
                                    context: context,
                                    builder: (ctx2) => AlertDialog(
                                      title: const Text('重命名歌单'),
                                      content: TextField(controller: c),
                                      actions: [
                                        TextButton(
                                            onPressed: () => Navigator.pop(ctx2),
                                            child: const Text('取消')),
                                        TextButton(
                                          onPressed: () {
                                            if (c.text.trim().isNotEmpty) {
                                              widget.playlistService.rename(
                                                  pl.id, c.text.trim());
                                              Navigator.pop(ctx2);
                                              if (mounted) setState(() {});
                                            }
                                          },
                                          child: const Text('确定'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

class _ImportOption {
  final IconData icon;
  final String label;
  _ImportOption(this.icon, this.label);
}

// =============== 歌单详情页 ===============
class _PlaylistDetailPage extends StatefulWidget {
  final String playlistId;
  final PlaylistService playlistService;
  final MusicSourceService sourceService;
  final PlayerService player;
  final VoidCallback onOpenPlayer;

  const _PlaylistDetailPage({
    required this.playlistId,
    required this.playlistService,
    required this.sourceService,
    required this.player,
    required this.onOpenPlayer,
  });

  @override
  State<_PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<_PlaylistDetailPage> {
  final _kwController = TextEditingController();
  String _kw = '';

  @override
  void dispose() {
    _kwController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pl = widget.playlistService.get(widget.playlistId);
    if (pl == null) {
      return const Scaffold(body: Center(child: Text('歌单不存在')));
    }
    final list = widget.playlistService.searchIn(widget.playlistId, _kw);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(pl.name, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 搜索栏
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      label: '搜索${pl.name}内的歌曲',
                      textField: true,
                      child: TextField(
                        controller: _kwController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.grey[800],
                          hintText: '搜索歌单内歌曲',
                          hintStyle: TextStyle(color: Colors.grey[500]),
                          prefixIcon:
                              const Icon(Icons.search, color: Colors.white54),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (v) => setState(() => _kw = v),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: '搜索按钮',
                    child: ElevatedButton(
                      onPressed: () => setState(() => _kw = _kwController.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 16),
                      ),
                      child: const Text('搜索'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(_kw.isEmpty ? '歌单为空' : '没有匹配的歌曲',
                          style: const TextStyle(color: Colors.white54)),
                    )
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (c, i) => SongTile(
                        song: list[i],
                        index: i,
                        total: list.length,
                        onPlay: () async {
                          final songs = List.of(list);
                          if (songs[i].url.isEmpty) {
                            final u = await widget.sourceService
                                .getPlayUrl(songs[i], quality: widget.player.quality);
                            if (u.isNotEmpty) {
                              songs[i] = Song(
                                id: songs[i].id,
                                title: songs[i].title,
                                artist: songs[i].artist,
                                album: songs[i].album,
                                platform: songs[i].platform,
                                cover: songs[i].cover,
                                url: u,
                                duration: songs[i].duration,
                              );
                            }
                          }
                          await widget.player.play(songs, i);
                          widget.onOpenPlayer();
                        },
                        onFavorite: () {
                          _showFavoritePickerInDetail(context, pl, list[i]);
                        },
                        onDownload: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('开始下载：${list[i].title}')),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFavoritePickerInDetail(
      BuildContext context, Playlist current, Song song) {
    final others =
        widget.playlistService.all.where((p) => p.id != current.id).toList();
    if (others.isEmpty) {
      A11y.announce('没有其他歌单可收藏');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        color: const Color(0xFF1A1A1A),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('收藏《${song.title}》到其他歌单',
                style: const TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: ListView(
                children: others
                    .map((p) => ListTile(
                          title: Text(p.name,
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text('${p.songs.length}首',
                              style: TextStyle(color: Colors.grey[400])),
                          onTap: () {
                            widget.playlistService.addSong(p.id, song);
                            Navigator.pop(c);
                            A11y.announce('已收藏到${p.name}');
                          },
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
