import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/player_service.dart';
import '../services/playlist_service.dart';
import '../utils/a11y.dart';

class PlayerPage extends StatefulWidget {
  final PlayerService player;
  final PlaylistService playlistService;

  const PlayerPage({
    super.key,
    required this.player,
    required this.playlistService,
  });

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  @override
  Widget build(BuildContext context) {
    final song = widget.player.current;
    if (song == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('暂未播放', style: TextStyle(color: Colors.white54)),
                const SizedBox(height: 16),
                Semantics(
                  button: true,
                  label: '返回按钮，双击返回搜索列表',
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('返回'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 顶栏：返回
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: '返回，双击返回搜索列表',
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      iconSize: 28,
                    ),
                  ),
                  const Spacer(),
                  Semantics(
                    label: '播放页，当前播放${song.title}',
                    child: const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 封面
            Semantics(
              label: '歌曲封面图，${song.title}',
              image: true,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: song.cover.isNotEmpty
                    ? Image.network(
                        song.cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.album,
                              size: 96, color: Colors.white24),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.album, size: 96, color: Colors.white24),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            // 标题 & 歌手
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${song.artist} · 来自 ${song.platform.label}',
                    style: TextStyle(color: Colors.grey[400], fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 进度条（单指上下滑调节）
            _ProgressSlider(player: widget.player),
            const SizedBox(height: 16),
            // 控制按钮：上一首 / 播放暂停 / 下一首
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Semantics(
                    button: true,
                    label: '上一首，双击播放上一首',
                    child: IconButton(
                      iconSize: 40,
                      onPressed: () => widget.player.previous(),
                      icon: const Icon(Icons.skip_previous, color: Colors.white),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: '播放或暂停，双击切换',
                    child: StreamBuilder<PlayerState>(
                      stream: widget.player.stateStream,
                      builder: (c, s) {
                        final playing = s.data?.playing ?? false;
                        return IconButton(
                          iconSize: 72,
                          onPressed: () => widget.player.toggle(),
                          icon: Icon(
                            playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_filled,
                            color: Colors.greenAccent,
                          ),
                        );
                      },
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: '下一首，双击播放下一首',
                    child: IconButton(
                      iconSize: 40,
                      onPressed: () => widget.player.next(),
                      icon: const Icon(Icons.skip_next, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // 收藏 + 下载
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildBottomAction(
                  icon: Icons.favorite_border,
                  label: '收藏',
                  activeColor: Colors.pinkAccent,
                  onTap: () => _showFavoritePicker(song),
                ),
                const SizedBox(width: 48),
                _buildBottomAction(
                  icon: Icons.download,
                  label: '下载',
                  activeColor: Colors.blueAccent,
                  onTap: () {
                    A11y.announce('已加入下载队列：${song.title}');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('开始下载：${song.title}')),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomAction({
    required IconData icon,
    required String label,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$label按钮，双击$label',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            iconSize: 30,
            onPressed: onTap,
            icon: Icon(icon, color: activeColor),
          ),
          Text(label, style: TextStyle(color: activeColor, fontSize: 12)),
        ],
      ),
    );
  }

  void _showFavoritePicker(Song song) {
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
            Text(
              '收藏《${song.title}》到歌单',
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 12),
            if (pls.isEmpty)
              ListTile(
                leading: const Icon(Icons.add, color: Colors.greenAccent),
                title: const Text('创建歌单',
                    style: TextStyle(color: Colors.greenAccent)),
                onTap: () {
                  Navigator.pop(c);
                  _createPlaylist(song);
                },
              )
            else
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
                    ListTile(
                      leading: const Icon(Icons.add, color: Colors.greenAccent),
                      title: const Text('新建歌单',
                          style: TextStyle(color: Colors.greenAccent)),
                      onTap: () {
                        Navigator.pop(c);
                        _createPlaylist(song);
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

  void _createPlaylist(Song song) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('新建歌单'),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.black),
          decoration: const InputDecoration(hintText: '歌单名称'),
          onSubmitted: (name) {
            if (name.trim().isEmpty) return;
            final pl = widget.playlistService.createLocal(name: name.trim());
            widget.playlistService.addSong(pl.id, song);
            Navigator.pop(c);
            A11y.announce('已创建歌单${pl.name}并收藏');
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              final pl = widget.playlistService.createLocal(
                  name: controller.text.trim());
              widget.playlistService.addSong(pl.id, song);
              Navigator.pop(c);
              A11y.announce('已创建歌单${pl.name}并收藏');
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

/// 进度条：单指上下滑动 ±1% 进度，双击暂停/播放，同时显示时间
class _ProgressSlider extends StatefulWidget {
  final PlayerService player;
  const _ProgressSlider({required this.player});

  @override
  State<_ProgressSlider> createState() => _ProgressSliderState();
}

class _ProgressSliderState extends State<_ProgressSlider> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: widget.player.positionStream,
      builder: (_, posSnap) {
        return StreamBuilder<Duration?>(
          stream: widget.player.durationStream,
          builder: (_, durSnap) {
            final pos = posSnap.data ?? Duration.zero;
            final dur = durSnap.data ?? Duration.zero;
            final ratio = dur.inSeconds == 0
                ? 0.0
                : pos.inSeconds / dur.inSeconds;
            return Semantics(
              label:
                  '播放进度，当前${_fmt(pos)}，总时长${_fmt(dur)}，单指上下滑动调整进度，向上快进，向下后退',
              value: '${(ratio * 100).round()}%',
              increasedBy: 1,
              decreasedBy: 1,
              onIncrease: () {
                final target = ratio + 0.01;
                widget.player.seekRatio(target);
                A11y.announce('快进到${_fmt(dur * target.clamp(0.0, 1.0))}');
              },
              onDecrease: () {
                final target = ratio - 0.01;
                widget.player.seekRatio(target);
                A11y.announce('后退到${_fmt(dur * target.clamp(0.0, 1.0))}');
              },
              child: GestureDetector(
                onVerticalDragUpdate: (d) {
                  if (d.primaryDelta == null) return;
                  final delta = -d.primaryDelta! / 400; // 向下 = 后退
                  widget.player.seekRatio(ratio + delta);
                },
                onTap: () => widget.player.toggle(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 7),
                        ),
                        child: Slider(
                          value: ratio.clamp(0.0, 1.0),
                          activeColor: Colors.greenAccent,
                          inactiveColor: Colors.grey[700],
                          onChanged: (r) => widget.player.seekRatio(r),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(pos),
                              style: TextStyle(
                                  color: Colors.grey[500], fontSize: 12)),
                          Text(_fmt(dur),
                              style: TextStyle(
                                  color: Colors.grey[500], fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static String _fmt(Duration d) {
    if (d.inMilliseconds < 0) return '00:00';
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
