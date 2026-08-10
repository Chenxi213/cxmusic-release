import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/music_source_service.dart';
import '../services/player_service.dart';
import '../services/settings_service.dart';
import '../utils/a11y.dart';
import '../utils/constants.dart';

class SettingsPage extends StatelessWidget {
  final MusicSourceService sourceService;
  final SettingsService settings;
  final PlayerService player;
  final VoidCallback onSettingsChanged;

  const SettingsPage({
    super.key,
    required this.sourceService,
    required this.settings,
    required this.player,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('设置', style: TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            _sectionTile(context, '音源管理', Icons.queue_music, () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SourceManagementPage(
                    sourceService: sourceService,
                    onChanged: onSettingsChanged,
                  ),
                ),
              );
            }, subtitle: '${sourceService.allSources.length}个音源'),
            _sectionTile(context, '定时播放', Icons.timer, () {
              _showSleepTimer(context);
            }, subtitle: settings.sleepMinutes > 0
                ? '${settings.sleepMinutes}分钟后停止'
                : '未开启'),
            _sectionTile(context, '播放音质', Icons.high_quality, () {
              _showQualityPicker(context);
            }, subtitle: settings.quality.label),
            _sectionTile(context, '关于辰曦音乐', Icons.info_outline, () {
              _showAbout(context);
            }),
          ],
        ),
      ),
    );
  }

  Widget _sectionTile(
    BuildContext c,
    String title,
    IconData icon,
    VoidCallback onTap, {
    String subtitle = '',
  }) {
    return Semantics(
      button: true,
      label:
          '$title${subtitle.isNotEmpty ? '，$subtitle' : ''}，双击打开${title}页面',
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icon, color: Colors.greenAccent, size: 28),
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600)),
        subtitle: subtitle.isNotEmpty
            ? Text(subtitle, style: TextStyle(color: Colors.grey[400]))
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
        onTap: onTap,
      ),
    );
  }

  void _showSleepTimer(BuildContext context) {
    final options = [0, 15, 30, 45, 60, 90, 120];
    showModalBottomSheet(
      context: context,
      builder: (c) => Container(
        color: const Color(0xFF1A1A1A),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('定时关闭',
                style: TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 12),
            ...options.map(
              (m) => ListTile(
                title: Text(
                  m == 0 ? '关闭定时' : '$m 分钟后停止播放',
                  style: TextStyle(
                      color: m == settings.sleepMinutes
                          ? Colors.greenAccent
                          : Colors.white),
                ),
                selected: m == settings.sleepMinutes,
                onTap: () {
                  settings.setSleepTimer(m);
                  if (m > 0) {
                    player.startSleepTimer(m);
                  } else {
                    player.cancelSleepTimer();
                  }
                  Navigator.pop(c);
                  onSettingsChanged();
                  A11y.announce(m == 0
                      ? '已关闭定时关闭'
                      : '已设置${m}分钟后停止播放');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQualityPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (c) => Container(
        color: const Color(0xFF1A1A1A),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('播放音质',
                style: TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 12),
            ...AudioQuality.values.map(
              (q) => ListTile(
                title: Text(
                  q.label,
                  style: TextStyle(
                      color: q == settings.quality
                          ? Colors.greenAccent
                          : Colors.white),
                ),
                subtitle: Text(
                  _qualityHint(q),
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
                selected: q == settings.quality,
                onTap: () {
                  settings.quality = q;
                  Navigator.pop(c);
                  onSettingsChanged();
                  A11y.announce('已选择${q.label}音质');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _qualityHint(AudioQuality q) {
    switch (q) {
      case AudioQuality.standard:
        return '128kbps · 最省流量';
      case AudioQuality.high:
        return '320kbps · 平衡音质与流量';
      case AudioQuality.superQuality:
        return '无损前级 · 需音源支持';
      case AudioQuality.lossless:
        return 'FLAC 无损 · 需音源支持，流量较大';
    }
  }

  void _showAbout(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(AppConst.appName,
            style: TextStyle(color: Colors.white)),
        content: const SingleChildScrollView(
          child: ListBody(
            children: [
              Text(
                '版本 1.0.0\n\n'
                '一款专为视障朋友打造的聚合音乐播放器，支持五大音乐平台：\n'
                'QQ音乐、酷狗音乐、网易云音乐、酷我音乐、咪咕音乐。\n\n'
                '【旁白适配说明】\n'
                '· 所有列表支持朗读序号和总数\n'
                '· 歌曲项支持单指上下滑动切换：播放 / 收藏 / 下载\n'
                '· 播放页进度条支持单指上下滑动 ±1% 调整\n'
                '· 弹出式菜单（搜索范围、站点、排行榜平台等）\n'
                '  均支持单指上下滑动切换 + 双击选中\n'
                '· 所有按钮带明确的无障碍标签\n\n'
                '兼容落雪音源协议，支持音源导入与自动识别。',
                style: TextStyle(color: Color(0xFFCCCCCC), fontSize: 14, height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// 音源管理页
// =====================================================================

class SourceManagementPage extends StatefulWidget {
  final MusicSourceService sourceService;
  final VoidCallback onChanged;

  const SourceManagementPage({
    super.key,
    required this.sourceService,
    required this.onChanged,
  });

  @override
  State<SourceManagementPage> createState() => _SourceManagementPageState();
}

class _SourceManagementPageState extends State<SourceManagementPage> {
  @override
  Widget build(BuildContext context) {
    final sources = widget.sourceService.allSources;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('音源管理', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回设置',
        ),
        actions: [
          Semantics(
            button: true,
            label: '添加音源，双击打开音源添加方式菜单',
            child: IconButton(
              icon: const Icon(Icons.add, color: Colors.greenAccent, size: 30),
              onPressed: () => _openAddPage(context),
            ),
          ),
        ],
      ),
      body: sources.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off, size: 80, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  const Text('还没有音源，点右上角 + 添加',
                      style: TextStyle(color: Colors.white54)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: sources.length,
              itemBuilder: (c, i) {
                final s = sources[i];
                return _SourceTile(
                  source: s,
                  index: i,
                  total: sources.length,
                  onChanged: () {
                    setState(() {});
                    widget.onChanged();
                  },
                  sourceService: widget.sourceService,
                );
              },
            ),
    );
  }

  void _openAddPage(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (c) => Container(
        color: const Color(0xFF1A1A1A),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.link, color: Colors.greenAccent),
              title: const Text('网址导入', style: TextStyle(color: Colors.white)),
              subtitle: Text('输入音源 URL 地址，如落雪音源链接',
                  style: TextStyle(color: Colors.grey[400])),
              onTap: () {
                Navigator.pop(c);
                _inputUrl(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_open, color: Colors.blueAccent),
              title: const Text('本地导入', style: TextStyle(color: Colors.white)),
              subtitle: Text('从本地文件选择音源脚本',
                  style: TextStyle(color: Colors.grey[400])),
              onTap: () {
                Navigator.pop(c);
                _inputLocal(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bolt, color: Colors.amber),
              title: const Text('导入辰曦内置音源',
                  style: TextStyle(color: Colors.amber)),
              subtitle: Text(AppConst.builtinSourceUrl.length > 30
                  ? '${AppConst.builtinSourceUrl.substring(0, 30)}...'
                  : AppConst.builtinSourceUrl,
                  style: TextStyle(color: Colors.grey[500], fontSize: 11)),
              onTap: () async {
                Navigator.pop(c);
                A11y.announce('正在导入内置音源');
                try {
                  final s = await widget.sourceService
                      .importFromUrl(AppConst.builtinSourceUrl);
                  if (mounted) {
                    setState(() {});
                    widget.onChanged();
                    A11y.announce(
                        '导入成功：${s.name} 版本${s.version}，${s.available ? '可用' : '不可用'}');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('已添加音源：${s.name}')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    A11y.announce('导入失败');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('导入失败：$e')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _inputUrl(BuildContext context) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('网址导入音源', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: c,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'https://... 或 http://...',
            hintStyle: TextStyle(color: Colors.grey[500]),
            fillColor: Colors.grey[800],
            filled: true,
          ),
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
              try {
                final s = await widget.sourceService.importFromUrl(url);
                if (mounted) {
                  setState(() {});
                  widget.onChanged();
                  A11y.announce(
                      '导入成功：${s.name} 版本${s.version}，${s.available ? '可用已自动启用' : '不可用'}');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('已添加：${s.name}')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  A11y.announce('导入失败');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('导入失败：$e')),
                  );
                }
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _inputLocal(BuildContext context) {
    final nameCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('本地导入音源', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: '音源名称',
                fillColor: Colors.grey[800],
                filled: true,
                hintStyle: TextStyle(color: Colors.grey[500]),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentCtrl,
              maxLines: 6,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: '粘贴音源脚本内容（.js 或 JSON）',
                fillColor: Colors.grey[800],
                filled: true,
                hintStyle: TextStyle(color: Colors.grey[500]),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              if (contentCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              A11y.announce('正在导入');
              try {
                final s = await widget.sourceService.importFromContent(
                  contentCtrl.text,
                  nameCtrl.text.trim().isEmpty
                      ? DateTime.now().toString()
                      : nameCtrl.text.trim(),
                );
                if (mounted) {
                  setState(() {});
                  widget.onChanged();
                  A11y.announce(
                      '导入成功：${s.name} 版本${s.version}，${s.available ? '可用已自动启用' : '不可用'}');
                }
              } catch (e) {
                if (mounted) A11y.announce('导入失败');
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

/// 音源行：单指上下滑动切换操作 启用/禁用、刷新/更新、设为默认/删除
class _SourceTile extends StatefulWidget {
  final MusicSource source;
  final int index;
  final int total;
  final VoidCallback onChanged;
  final MusicSourceService sourceService;

  const _SourceTile({
    required this.source,
    required this.index,
    required this.total,
    required this.onChanged,
    required this.sourceService,
  });

  @override
  State<_SourceTile> createState() => _SourceTileState();
}

class _SourceTileState extends State<_SourceTile> {
  int _action = 0; // 0:启用/禁用 1:刷新 2:设为默认/删除

  final _labels = ['启用/禁用', '刷新/更新', '设为默认/删除'];

  void _move(int delta) {
    final n = (_action + delta).clamp(0, _labels.length - 1);
    if (n != _action) {
      setState(() => _action = n);
      A11y.announce('当前操作：${_labels[_action]}，双击执行');
    } else {
      A11y.announce('已到边界');
    }
  }

  Future<void> _execute() async {
    final s = widget.source;
    switch (_action) {
      case 0:
        await widget.sourceService.toggleEnabled(s.id);
        A11y.announce(s.enabled ? '已禁用${s.name}' : '已启用${s.name}');
        break;
      case 1:
        A11y.announce('正在刷新${s.name}');
        await widget.sourceService.refresh(s.id);
        final updated = widget.sourceService.allSources
            .firstWhere((e) => e.id == s.id, orElse: () => s);
        A11y.announce('刷新完成，状态：${updated.statusLabel}');
        break;
      case 2:
        if (s.isDefault) {
          _confirmDelete();
        } else {
          await widget.sourceService.setDefault(s.id);
          A11y.announce('已设置${s.name}为默认音源');
        }
        break;
    }
    widget.onChanged();
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('删除音源 ${widget.source.name}？'),
        content: const Text('删除后需要重新导入'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              await widget.sourceService.removeSource(widget.source.id);
              Navigator.pop(c);
              A11y.announce('已删除音源');
              widget.onChanged();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.source;
    Color statusColor;
    if (!s.enabled) {
      statusColor = Colors.grey;
    } else if (!s.available) {
      statusColor = Colors.red;
    } else if (s.isDefault) {
      statusColor = Colors.greenAccent;
    } else {
      statusColor = Colors.blueAccent;
    }
    return Semantics(
      label: '第${widget.index + 1}个音源，共${widget.total}个。${s.accessibilityInfo}。'
          '当前操作：${_labels[_action]}。单指上下滑动切换操作，双击执行。',
      onIncrease: () => _move(1),
      onDecrease: () => _move(-1),
      child: GestureDetector(
        onVerticalDragUpdate: (d) {
          if (d.primaryDelta == null || d.primaryDelta!.abs() < 8) return;
          _move(d.primaryDelta! > 0 ? -1 : 1);
        },
        onTap: _execute,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: CircleAvatar(
            backgroundColor: statusColor.withOpacity(0.2),
            child: Icon(
              s.isDefault ? Icons.star : Icons.music_note,
              color: statusColor,
            ),
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(s.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 6),
              Text('v${s.version}',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            ],
          ),
          subtitle: Text(
            '${s.statusLabel} · 支持${s.supportedPlatforms.map((e) => e.label).join('/')}',
            style: TextStyle(color: Colors.grey[400]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(_labels[_action],
                style: TextStyle(color: statusColor, fontSize: 11)),
          ),
        ),
      ),
    );
  }
}
