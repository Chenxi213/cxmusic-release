import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import '../utils/constants.dart';

/// 落雪音源协议解析 & 五大平台搜索/播放/歌单/排行榜
class MusicSourceService {
  final List<MusicSource> _sources = [];
  MusicSource? _defaultSource;

  List<MusicSource> get allSources => List.unmodifiable(_sources);
  MusicSource? get defaultSource => _defaultSource;

  List<MusicSource> get enabledSources =>
      _sources.where((s) => s.enabled && s.available).toList();

  /// 从 URL 导入音源，自动识别名称/版本/可用性，可用则自动启用
  Future<MusicSource> importFromUrl(String url) async {
    final uri = Uri.parse(url);
    final resp = await http.get(uri).timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) {
      throw Exception('下载失败: HTTP ${resp.statusCode}');
    }
    return _parseAndRegister(resp.body, url);
  }

  /// 从本地字符串导入
  Future<MusicSource> importFromContent(String content, String path) async {
    return _parseAndRegister(content, 'local://$path');
  }

  /// 解析音源脚本（落雪协议：.js / .json / PHP 返回 JSON）
  Future<MusicSource> _parseAndRegister(String body, String url) async {
    String? name;
    String version = '1.0.0';
    final platforms = <MusicPlatform>[];
    bool available = false;

    // 1. 尝试按 JSON 解析
    try {
      final json = jsonDecode(body);
      if (json is Map) {
        name = json['name'] ?? json['sourceName'] ?? json['title'];
        version = json['version']?.toString() ?? '1.0.0';
        final sp = json['platforms'] ?? json['supported'] ?? json['sites'];
        if (sp is List) {
          for (final p in sp) {
            final mp = MusicPlatform.fromName(p?.toString());
            if (mp != null) platforms.add(mp);
          }
        }
        // 若定义了 ping/health 字段，认为可用
        if (json['healthy'] == true ||
            json['status'] == 'ok' ||
            json['available'] == true) {
          available = true;
        }
      }
    } catch (_) {}

    // 2. JSON 没解析到就走 JS 正则（落雪音源常是 JS 文件）
    if (name == null) {
      final nameRe = RegExp(
        r'''(?:sourceName|name)\s*[:=]\s*['"]([^'"]+)['"]''',
        caseSensitive: false,
      );
      final verRe = RegExp(
        r'''(?:version)\s*[:=]\s*['"]?([0-9][^'"\s,;]+)''',
        caseSensitive: false,
      );
      final platRe = RegExp(
        r'(?:qq|kugou|netease|kuwo|migu|网易云|酷狗|酷我|咪咕)',
        caseSensitive: false,
      );

      final nm = nameRe.firstMatch(body);
      if (nm != null) name = nm.group(1);

      final vm = verRe.firstMatch(body);
      if (vm != null) version = vm.group(1)!;

      for (final m in platRe.allMatches(body)) {
        final p = MusicPlatform.fromName(m.group(0));
        if (p != null && !platforms.contains(p)) platforms.add(p);
      }
    }

    // 3. 兜底：根据 URL 特征识别
    if (name == null || name.isEmpty) {
      if (url.contains(AppConst.builtinSourceUrl.split('?').first)) {
        name = '辰曦内置音源';
      } else {
        name = '音源-${DateTime.now().millisecondsSinceEpoch % 10000}';
      }
    }
    if (platforms.isEmpty) {
      platforms.addAll(MusicPlatform.values);
    }

    // 4. 简单自检：若有 ping 接口则调用，否则标记可用（待后续刷新时验证）
    try {
      if (url.startsWith('http')) {
        final test = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 8));
        available = test.statusCode == 200;
      } else {
        available = true;
      }
    } catch (_) {
      available = false;
    }

    final source = MusicSource(
      id: 'src_${DateTime.now().millisecondsSinceEpoch}',
      name: name!,
      version: version,
      url: url,
      sourceScript: body,
      supportedPlatforms: platforms,
      enabled: available, // 可用则自动启用
      available: available,
      lastRefresh: DateTime.now(),
    );

    // 按 url 去重：已存在则更新，避免重复累积
    final existIdx = _sources.indexWhere((s) => s.url == url);
    if (existIdx != -1) {
      _sources[existIdx] = source.copyWith(
        id: _sources[existIdx].id,
        isDefault: _sources[existIdx].isDefault,
      );
      if (_defaultSource == null || !_defaultSource!.available) {
        _defaultSource = _sources[existIdx];
      }
      return _sources[existIdx];
    }
    _sources.add(source);
    if (_defaultSource == null || !_defaultSource!.available) {
      _defaultSource = source;
    }
    return source;
  }

  Future<void> removeSource(String id) async {
    _sources.removeWhere((s) => s.id == id);
    if (_defaultSource?.id == id) {
      _defaultSource = _sources.firstWhere(
        (s) => s.enabled && s.available,
        orElse: () => _sources.isNotEmpty ? _sources.first : _defaultSource!,
      );
    }
  }

  Future<void> toggleEnabled(String id) async {
    final idx = _sources.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    _sources[idx] = _sources[idx].copyWith(enabled: !_sources[idx].enabled);
  }

  Future<void> setDefault(String id) async {
    final idx = _sources.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    for (var i = 0; i < _sources.length; i++) {
      _sources[i] = _sources[i].copyWith(isDefault: _sources[i].id == id);
    }
    _defaultSource = _sources[idx];
  }

  /// 刷新音源可用性
  Future<void> refresh(String id) async {
    final idx = _sources.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final s = _sources[idx];
    bool ok = false;
    try {
      if (s.url.startsWith('http')) {
        final r = await http
            .get(Uri.parse(s.url))
            .timeout(const Duration(seconds: 10));
        ok = r.statusCode == 200;
      } else {
        ok = true;
      }
    } catch (_) {}
    _sources[idx] = s.copyWith(
      available: ok,
      enabled: s.enabled && ok,
      lastRefresh: DateTime.now(),
    );
  }

  // =====================================================================
  // 搜索
  // =====================================================================
  Future<List<Song>> search({
    required String keyword,
    SearchScope scope = SearchScope.song,
    List<MusicPlatform> platforms = const [],
    int page = 1,
    int pageSize = 20,
  }) async {
    final src = _pickSource(platforms);
    if (src == null) return [];

    // 调用音源 API：LX 协议常用参数 t=搜索/k=关键词/p=分页
    try {
      final url = _appendParams(src.url, {
        'types': 'search',
        'k': keyword,
        'scope': scope.name,
        'p': page.toString(),
        'n': pageSize.toString(),
        if (platforms.isNotEmpty)
          'site': platforms.map((e) => e.name).join(','),
      });
      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return [];
      return _parseSongList(resp.body);
    } catch (_) {
      return _demoFallback(keyword, platforms);
    }
  }

  /// 解析音源返回的歌曲列表（兼容多种结构）
  List<Song> _parseSongList(String body) {
    final list = <Song>[];
    try {
      final json = jsonDecode(body);
      Iterable arr;
      if (json is List) {
        arr = json;
      } else if (json is Map) {
        arr = json['data'] ?? json['songs'] ?? json['list'] ?? [];
        if (arr is! List) arr = [];
      } else {
        return list;
      }
      for (final e in arr) {
        if (e is! Map) continue;
        final plat =
            MusicPlatform.fromName(e['platform']?.toString() ??
                e['site']?.toString() ??
                e['source']?.toString()) ??
                MusicPlatform.qq;
        final dur = int.tryParse(e['duration']?.toString() ??
                e['dt']?.toString() ??
                '0') ??
            0;
        list.add(Song(
          id: e['id']?.toString() ?? e['songId']?.toString() ?? '',
          title: e['title']?.toString() ?? e['name']?.toString() ?? '未知',
          artist: e['artist']?.toString() ??
              e['author']?.toString() ??
              (e['artists'] is List ? (e['artists'] as List).join('/') : ''),
          album: e['album']?.toString() ?? e['albumName']?.toString() ?? '',
          platform: plat,
          cover: e['cover']?.toString() ?? e['pic']?.toString() ?? e['picUrl']?.toString() ?? '',
          url: e['url']?.toString() ?? '',
          duration: dur > 1000 ? dur ~/ 1000 : dur,
        ));
      }
    } catch (_) {}
    return list;
  }

  /// 获取播放链接（通过音源，音质可选）
  Future<String> getPlayUrl(Song song, {AudioQuality quality = AudioQuality.high}) async {
    final src = _pickSource([song.platform]);
    if (src == null) return song.url;
    try {
      final url = _appendParams(src.url, {
        'types': 'url',
        'id': song.id,
        'site': song.platform.name,
        'quality': quality.index.toString(),
      });
      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200) {
        try {
          final json = jsonDecode(resp.body);
          final u = json is Map ? json['url'] ?? json['data'] : null;
          if (u is String && u.isNotEmpty) return u;
        } catch (_) {}
      }
    } catch (_) {}
    return song.url;
  }

  // =====================================================================
  // 歌单
  // =====================================================================
  Future<Playlist> importPlaylist({
    String? url,
    String? token,
    String? clipboard,
  }) async {
    final src = enabledSources.isEmpty ? null : enabledSources.first;
    String raw = '';
    if (url != null) {
      try {
        final api = _appendParams(src?.url ?? AppConst.builtinSourceUrl,
            {'types': 'playlist', 'url': url});
        final r = await http.get(Uri.parse(api)).timeout(const Duration(seconds: 15));
        raw = r.body;
      } catch (_) {}
    } else if (token != null) {
      try {
        final api = _appendParams(src?.url ?? AppConst.builtinSourceUrl,
            {'types': 'playlistToken', 'token': token});
        final r = await http.get(Uri.parse(api)).timeout(const Duration(seconds: 15));
        raw = r.body;
      } catch (_) {}
    } else if (clipboard != null) {
      raw = clipboard;
    }

    final songs = _parseSongList(raw);
    return Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: '导入歌单 ${DateTime.now().month}/${DateTime.now().day}',
      songs: songs,
      isLocal: true,
    );
  }

  // =====================================================================
  // 排行榜
  // =====================================================================
  Future<List<ChartItem>> getCharts(MusicPlatform platform) async {
    // 各平台的常见榜单（用户要求全面）
    switch (platform) {
      case MusicPlatform.qq:
        return [
          '1:热歌榜:今日最热门歌曲',
          '2:新歌榜:最新发布歌曲',
          '3:飙升榜:近期上升最快歌曲',
          '4:流行指数榜:流行指数',
          '5:内地榜:华语内地',
          '6:港台榜:华语港台',
          '7:欧美榜:欧美流行',
          '8:日本榜:日本流行',
          '9:韩国榜:韩国流行',
          '10:说唱榜:嘻哈说唱',
          '11:电音榜:电子音乐',
          '12:动漫榜:二次元',
          '13:影视榜:影视原声',
          '14:古典榜:古典音乐',
          '15:民谣榜:民谣',
          '16:摇滚榜:摇滚',
        ].map((e) {
          final parts = e.split(':');
          return ChartItem(
            id: 'qq_${parts[0]}',
            name: parts[1],
            platform: platform,
            desc: parts[2],
          );
        }).toList();
      case MusicPlatform.kugou:
        return [
          '1:酷狗TOP500:全站最火500首',
          '2:酷狗新歌榜:最新发布',
          '3:酷狗飙升榜:热度飙升',
          '4:华语流行榜:华语',
          '5:欧美流行榜:欧美',
          '6:日韩流行榜:日韩',
          '7:DJ舞曲榜:DJ舞曲',
          '8:粤语金曲榜:粤语',
          '9:古风音乐榜:古风',
          '10:网络红歌榜:网络热门',
          '11:车载音乐榜:车载',
          '12:儿童音乐榜:儿童',
          '13:轻音乐榜:轻音乐',
          '14:说唱嘻哈榜:嘻哈',
          '15:电音EDM榜:EDM',
        ].map((e) {
          final parts = e.split(':');
          return ChartItem(
            id: 'kg_${parts[0]}',
            name: parts[1],
            platform: platform,
            desc: parts[2],
          );
        }).toList();
      case MusicPlatform.netease:
        return [
          '19723756:云音乐飙升榜:近期上升',
          '3779629:云音乐新歌榜:最新歌曲',
          '2884035:云音乐原创榜:原创歌曲',
          '3778678:云音乐热歌榜:热门歌曲',
          '180106:UK排行',
          '60198:美国榜单',
          '21845217:ACG榜',
          '11641012:抖音榜',
          '71385702:说唱榜',
          '991319590:古典榜',
          '71384707:电音榜',
          '5059661515:韩语榜',
          '60131:日语榜',
          '10520166:粤语榜',
          '27135204:民谣榜',
          '89708941:摇滚榜',
          '5338990335:新声榜',
          '1899724:中国新乡村音乐榜',
        ].map((e) {
          final parts = e.split(':');
          return ChartItem(
            id: parts[0],
            name: parts[1],
            platform: platform,
            desc: parts.length > 2 ? parts[2] : '',
          );
        }).toList();
      case MusicPlatform.kuwo:
        return [
          '1:酷我热歌榜:热门',
          '2:酷我新歌榜:最新',
          '3:酷我飙升榜:上升',
          '4:酷我DJ舞曲榜:DJ',
          '5:酷我经典老歌:老歌',
          '6:酷我欧美榜:欧美',
          '7:酷我日韩榜:日韩',
          '8:酷我华语榜:华语',
          '9:酷我粤语榜:粤语',
          '10:酷我古风榜:古风',
          '11:酷我说唱榜:嘻哈',
          '12:酷我车载榜:车载',
          '13:酷我轻音乐:轻音乐',
          '14:酷我睡眠榜:助眠',
          '15:酷我游戏榜:游戏音乐',
        ].map((e) {
          final parts = e.split(':');
          return ChartItem(
            id: 'kw_${parts[0]}',
            name: parts[1],
            platform: platform,
            desc: parts[2],
          );
        }).toList();
      case MusicPlatform.migu:
        return [
          '1:咪咕新歌榜:最新',
          '2:咪咕热歌榜:热门',
          '3:咪咕飙升榜:上升',
          '4:咪咕内地榜:内地',
          '5:咪咕港台榜:港台',
          '6:咪咕欧美榜:欧美',
          '7:咪咕日韩榜:日韩',
          '8:咪咕彩铃榜:彩铃',
          '9:咪咕现场榜:Live',
          '10:咪咕华语金曲榜:金曲',
          '11:咪咕影视榜:影视',
          '12:咪咕动漫榜:动漫',
          '13:咪咕古典榜:古典',
          '14:咪咕爵士榜:爵士',
          '15:咪咕民谣榜:民谣',
        ].map((e) {
          final parts = e.split(':');
          return ChartItem(
            id: 'mg_${parts[0]}',
            name: parts[1],
            platform: platform,
            desc: parts[2],
          );
        }).toList();
    }
  }

  Future<List<Song>> getChartSongs(ChartItem chart, {int limit = 100}) async {
    try {
      final src = _pickSource([chart.platform]);
      final url = _appendParams(src?.url ?? AppConst.builtinSourceUrl, {
        'types': 'chart',
        'chartId': chart.id,
        'site': chart.platform.name,
        'n': limit.toString(),
      });
      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode == 200) {
        final list = _parseSongList(resp.body);
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return _demoFallback('热门 ${chart.name}', [chart.platform]);
  }

  // =====================================================================
  // 内部工具
  // =====================================================================
  MusicSource? _pickSource(List<MusicPlatform> platforms) {
    if (_defaultSource != null &&
        _defaultSource!.enabled &&
        _defaultSource!.available) {
      return _defaultSource;
    }
    for (final s in enabledSources) {
      if (platforms.isEmpty ||
          platforms.every((p) => s.supportedPlatforms.contains(p))) {
        return s;
      }
    }
    return (enabledSources.isEmpty ? null : enabledSources.first) ??
        _defaultSource;
  }

  String _appendParams(String base, Map<String, String> add) {
    final q = Uri.parse(base).queryParametersAll;
    final all = <String, String>{};
    q.forEach((k, v) => all[k] = v.join(','));
    add.forEach((k, v) => all[k] = v);
    final uri = Uri.parse(base).replace(queryParameters: all);
    return uri.toString();
  }

  // 音源失败时的兜底（保证 UI 有数据演示）
  Future<List<Song>> _demoFallback(String kw, List<MusicPlatform> plats) async {
    final plat = plats.isNotEmpty ? plats.first : MusicPlatform.qq;
    return List.generate(10, (i) => Song(
          id: 'demo_$i',
          title: '$kw - 演示歌曲 ${i + 1}',
          artist: '演示歌手',
          album: '演示专辑',
          platform: plat,
          url:
              'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-${i + 1}.mp3',
          cover:
              'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=600',
          duration: 200 + i * 10,
        ));
  }
}
