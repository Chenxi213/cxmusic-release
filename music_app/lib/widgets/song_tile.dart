import 'package:flutter/material.dart';
import '../models/models.dart';
import '../utils/a11y.dart';

/// 歌曲操作 Rotor 菜单：单指上下滑切换 (播放/收藏/下载)，双击执行
/// 对应需求：手指在歌曲上可以单指下滑切换：播放、收藏、下载
enum SongAction { play, favorite, download }

class SongTile extends StatefulWidget {
  final Song song;
  final int index;
  final int total;
  final VoidCallback onPlay;
  final VoidCallback onFavorite;
  final VoidCallback onDownload;
  final VoidCallback? onOpenPlaylistPicker;

  const SongTile({
    super.key,
    required this.song,
    required this.index,
    required this.total,
    required this.onPlay,
    required this.onFavorite,
    required this.onDownload,
    this.onOpenPlaylistPicker,
  });

  @override
  State<SongTile> createState() => _SongTileState();
}

class _SongTileState extends State<SongTile> {
  SongAction _action = SongAction.play;

  String get _actionLabel {
    switch (_action) {
      case SongAction.play:
        return '播放';
      case SongAction.favorite:
        return '收藏';
      case SongAction.download:
        return '下载';
    }
  }

  void _move(int delta) {
    final values = SongAction.values;
    final next = (_action.index + delta).clamp(0, values.length - 1);
    if (next != _action.index) {
      setState(() => _action = values[next]);
      A11y.announce('当前操作：$_actionLabel，双击执行');
    } else {
      A11y.announce('已到边界');
    }
  }

  void _execute() {
    A11y.announce('执行$_actionLabel');
    switch (_action) {
      case SongAction.play:
        widget.onPlay();
        break;
      case SongAction.favorite:
        widget.onOpenPlaylistPicker?.call();
        widget.onFavorite();
        break;
      case SongAction.download:
        widget.onDownload();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '第 ${widget.index + 1} 首，共 ${widget.total} 首，${widget.song.accessibilityLabel}。'
          '当前操作：$_actionLabel，单指上下滑动切换操作，双击执行。',
      onTap: () => A11y.announce('当前操作 $_actionLabel'),
      onIncrease: () => _move(1),
      onDecrease: () => _move(-1),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: Colors.grey[800],
          child: Text(
            '${widget.index + 1}',
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
        title: Text(
          widget.song.title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${widget.song.artist} · ${widget.song.album} · ${widget.song.platform.label}',
          style: TextStyle(color: Colors.grey[400], fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _actionBgColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            _actionLabel,
            style: TextStyle(color: _actionTextColor, fontSize: 12),
          ),
        ),
        onTap: _execute,
      ),
    );
  }

  Color get _actionBgColor {
    switch (_action) {
      case SongAction.play:
        return Colors.greenAccent.withOpacity(0.2);
      case SongAction.favorite:
        return Colors.pinkAccent.withOpacity(0.2);
      case SongAction.download:
        return Colors.blueAccent.withOpacity(0.2);
    }
  }

  Color get _actionTextColor {
    switch (_action) {
      case SongAction.play:
        return Colors.greenAccent;
      case SongAction.favorite:
        return Colors.pinkAccent;
      case SongAction.download:
        return Colors.blueAccent;
    }
  }
}
