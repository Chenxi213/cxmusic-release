import 'package:flutter/material.dart';

/// 五大音乐平台
enum MusicPlatform {
  qq('QQ音乐'),
  kugou('酷狗音乐'),
  netease('网易云音乐'),
  kuwo('酷我音乐'),
  migu('咪咕音乐');

  const MusicPlatform(this.label);
  final String label;

  static MusicPlatform? fromName(String? name) {
    if (name == null) return null;
    name = name.toLowerCase().trim();
    for (final p in MusicPlatform.values) {
      if (p.name == name || p.label.contains(name)) return p;
    }
    return null;
  }
}

/// 搜索范围
enum SearchScope {
  song('歌曲'),
  artist('歌手'),
  album('专辑'),
  playlist('歌单');

  const SearchScope(this.label);
  final String label;
}

/// 歌曲
class Song {
  final String id;
  final String title;
  final String artist;
  final String album;
  final MusicPlatform platform;
  final String cover;
  final String url;
  final String? lyrics;
  final int duration; // 秒

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.platform,
    this.cover = '',
    this.url = '',
    this.lyrics,
    this.duration = 0,
  });

  String get durationText {
    if (duration <= 0) return '未知时长';
    final m = duration ~/ 60;
    final s = duration % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get accessibilityLabel {
    return '$title，$artist，专辑$album，来自${platform.label}，时长$durationText';
  }
}

/// 歌单
class Playlist {
  final String id;
  final String name;
  final String desc;
  final String cover;
  final List<Song> songs;
  final MusicPlatform? platform;
  final bool isLocal; // 本地自建歌单

  Playlist({
    required this.id,
    required this.name,
    this.desc = '',
    this.cover = '',
    this.songs = const [],
    this.platform,
    this.isLocal = true,
  });

  Playlist copyWith({
    String? id,
    String? name,
    String? desc,
    String? cover,
    List<Song>? songs,
    MusicPlatform? platform,
    bool? isLocal,
  }) => Playlist(
        id: id ?? this.id,
        name: name ?? this.name,
        desc: desc ?? this.desc,
        cover: cover ?? this.cover,
        songs: songs ?? this.songs,
        platform: platform ?? this.platform,
        isLocal: isLocal ?? this.isLocal,
      );
}

/// 排行榜分类
class ChartItem {
  final String id;
  final String name;
  final MusicPlatform platform;
  final String desc;
  final String cover;

  ChartItem({
    required this.id,
    required this.name,
    required this.platform,
    this.desc = '',
    this.cover = '',
  });
}

/// 音源模型（兼容落雪音乐音源协议）
class MusicSource {
  final String id;
  final String name;
  final String version;
  final String url;            // 远程地址或本地路径
  final String sourceScript;   // 原始脚本/JSON内容
  final List<MusicPlatform> supportedPlatforms;
  final bool enabled;
  final bool isDefault;
  final bool available;       // 自检结果
  final DateTime? lastRefresh;

  MusicSource({
    required this.id,
    required this.name,
    required this.version,
    required this.url,
    required this.sourceScript,
    this.supportedPlatforms = const [],
    this.enabled = true,
    this.isDefault = false,
    this.available = false,
    this.lastRefresh,
  });

  MusicSource copyWith({
    String? id,
    String? name,
    String? version,
    String? url,
    String? sourceScript,
    List<MusicPlatform>? supportedPlatforms,
    bool? enabled,
    bool? isDefault,
    bool? available,
    DateTime? lastRefresh,
  }) => MusicSource(
        id: id ?? this.id,
        name: name ?? this.name,
        version: version ?? this.version,
        url: url ?? this.url,
        sourceScript: sourceScript ?? this.sourceScript,
        supportedPlatforms: supportedPlatforms ?? this.supportedPlatforms,
        enabled: enabled ?? this.enabled,
        isDefault: isDefault ?? this.isDefault,
        available: available ?? this.available,
        lastRefresh: lastRefresh ?? this.lastRefresh,
      );

  String get statusLabel {
    if (!enabled) return '已禁用';
    if (!available) return '不可用';
    return isDefault ? '默认音源' : '已启用';
  }

  String get accessibilityInfo {
    return '$name，版本$version，支持${supportedPlatforms.map((e) => e.label).join('、')}，当前状态：$statusLabel';
  }
}

/// 播放音质
enum AudioQuality {
  standard('标准'),
  high('高品质'),
  superQuality('超高音质'),
  lossless('无损');

  const AudioQuality(this.label);
  final String label;
}
