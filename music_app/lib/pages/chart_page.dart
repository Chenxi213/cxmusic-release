import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/music_source_service.dart';
import '../services/player_service.dart';
import '../services/playlist_service.dart';
import '../utils/a11y.dart';
import '../widgets/song_tile.dart';

class ChartPage extends StatefulWidget {
  final MusicSourceService sourceService;
  final PlayerService player;
  final PlaylistService playlistService;
  final VoidCallback onOpenPlayer;

  const ChartPage({
    super.key,
    required this.sourceService,
    required this.player,
    required this.playlistService,
    required this.onOpenPlayer,
  });

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  MusicPlatform _platform = MusicPlatform.qq;
  Future<List<ChartItem>>? _future;

  @override
  void initState() {
    super.initState();
    _future = widget.sourceService.getCharts(_platform);
  }

  void _movePlatform(int delta) {
    final values = MusicPlatform.values;
    final idx = values.indexOf(_platform);
    final next = (idx + delta).clamp(0, values.length - 1);
    if (next != idx) {
      setState(() {
        _platform = values[next];
        _future = widget.sourceService.getCharts(_platform);
      });
      A11y.announce('切换到${_platform.label}排行榜');
    } else {
      A11y.announce('已到边界');
    }
  }

  void _openMenu() {
    showModalBottomSheet(
      context: context,
      builder: (c) => Container(
        color: const Color(0xFF1A1A1A),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: MusicPlatform.values
              .map((p) => ListTile(
                    title: Text(p.label,
                        style: TextStyle(
                            color: p == _platform
                                ? Colors.greenAccent
                                : Colors.white)),
                    selected: p == _platform,
                    onTap: () {
                      setState(() {
                        _platform = p;
                        _future = widget.sourceService.getCharts(p);
                      });
                      Navigator.pop(c);
                      A11y.announce('切换到${p.label}排行榜');
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('排行榜', style: TextStyle(color: Colors.white)),
        actions: [
          Semantics(
            label: '平台选择，当前${_platform.label}，单指上下滑动切换平台：QQ音乐、酷狗音乐、网易云音乐、酷我音乐、咪咕音乐，双击打开完整列表',
            onIncrease: () => _movePlatform(1),
            onDecrease: () => _movePlatform(-1),
            button: true,
            child: GestureDetector(
              onVerticalDragUpdate: (d) {
                if (d.primaryDelta == null || d.primaryDelta!.abs() < 8) return;
                _movePlatform(d.primaryDelta! > 0 ? -1 : 1);
              },
              onTap: _openMenu,
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.greenAccent),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.filter_list,
                        color: Colors.greenAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(_platform.label,
                        style: const TextStyle(
                            color: Colors.greenAccent, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<ChartItem>>(
        future: _future,
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.greenAccent));
          }
          final list = snap.data ?? [];
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: list.length,
            itemBuilder: (c, i) {
              final chart = list[i];
              return Semantics(
                button: true,
                label: '第${i + 1}个排行榜，${chart.name}，${chart.desc}，双击查看歌曲',
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: _platformColor(chart.platform),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(chart.name,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    chart.desc.isEmpty ? chart.platform.label : chart.desc,
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                  trailing:
                      const Icon(Icons.chevron_right, color: Colors.white38),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _ChartSongsPage(
                          chart: chart,
                          sourceService: widget.sourceService,
                          player: widget.player,
                          playlistService: widget.playlistService,
                          onOpenPlayer: widget.onOpenPlayer,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _platformColor(MusicPlatform p) {
    switch (p) {
      case MusicPlatform.qq:
        return const Color(0xFF31C27C);
      case MusicPlatform.kugou:
        return const Color(0xFF3F8BFF);
      case MusicPlatform.netease:
        return const Color(0xFFC41E3A);
      case MusicPlatform.kuwo:
        return const Color(0xFFFF8200);
      case MusicPlatform.migu:
        return const Color(0xFFE60026);
    }
  }
}

class _ChartSongsPage extends StatefulWidget {
  final ChartItem chart;
  final MusicSourceService sourceService;
  final PlayerService player;
  final PlaylistService playlistService;
  final VoidCallback onOpenPlayer;

  const _ChartSongsPage({
    required this.chart,
    required this.sourceService,
    required this.player,
    required this.playlistService,
    required this.onOpenPlayer,
  });

  @override
  State<_ChartSongsPage> createState() => _ChartSongsPageState();
}

class _ChartSongsPageState extends State<_ChartSongsPage> {
  late Future<List<Song>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.sourceService.getChartSongs(widget.chart);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(widget.chart.name,
            style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<List<Song>>(
        future: _future,
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.greenAccent));
          }
          final list = snap.data ?? [];
          return list.isEmpty
              ? const Center(
                  child: Text('暂无数据', style: TextStyle(color: Colors.white54)),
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
                      if (widget.playlistService.all.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('请先在歌单页创建歌单')),
                        );
                      } else {
                        _showFavoritePicker(context, list[i]);
                      }
                    },
                    onDownload: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('开始下载：${list[i].title}')),
                      );
                    },
                  ),
                );
        },
      ),
    );
  }

  void _showFavoritePicker(BuildContext context, Song song) {
    final pls = widget.playlistService.all;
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
            Text('收藏《${song.title}》到歌单',
                style: const TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 12),
            SizedBox(
              height: 320,
              child: ListView(
                children: [
                  ...pls.map(
                    (p) => ListTile(
                      title: Text(p.name,
                          style: const TextStyle(color: Colors.white)),
                      subtitle: Text('${p.songs.length}首',
                          style: TextStyle(color: Colors.grey[400])),
                      onTap: () {
                        widget.playlistService.addSong(p.id, song);
                        Navigator.pop(c);
                        A11y.announce('已收藏到${p.name}');
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
