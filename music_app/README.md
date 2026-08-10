# 辰曦音乐 · Chenxi Music

**一款专为视障（VoiceOver 旁白）用户打造的 iOS 聚合音乐播放器。**
聚合 QQ音乐 / 酷狗音乐 / 网易云音乐 / 酷我音乐 / 咪咕音乐 五大平台，
兼容**落雪音乐（LXMusic）音源协议**，支持音源自动识别与导入。

基于 Flutter 开发 → 一套代码同时输出 iOS（iPhone）+ Android。

---

## 功能概览

### 🔎 1. 搜索页（底部Tab 1）
- 顶部：搜索框 + 搜索按钮
- 「搜索范围」下拉：歌曲 / 歌手 / 专辑 / 歌单
  - VoiceOver 单指上下滑动切换，双击弹出完整列表
- 「搜索站点」下拉：全部 / QQ音乐 / 酷狗 / 网易云 / 酷我 / 咪咕
  - 操作同上
- 搜索结果列表：
  - 显示 **歌名 · 歌手 · 专辑 · 平台来源**
  - **每首歌单指上下滑切换操作：播放 ↔ 收藏 ↔ 下载**，默认播放
  - 双击执行当前操作，播放时自动进入播放页
  - VoiceOver 会读「第 X 首，共 Y 首，当前操作：播放」

### 🎵 2. 歌单页（底部Tab 2）
- 右上角「导入」按钮（单指上下滑切换 4 种方式）：
  - 新建歌单 / 网址导入 / 口令导入 / 剪贴板导入
- 导入支持五大平台的歌单链接、分享口令、剪贴板内容
- 双击歌单进入详情页：
  - 顶部：歌单内搜索框 + 搜索按钮
  - 每首歌操作同搜索列表
- 长按歌单：删除、重命名

### 📊 3. 排行榜页（底部Tab 3）
- 右上角「平台选择」弹出式菜单：
  - 单指上下滑切换：QQ / 酷狗 / 网易云 / 酷我 / 咪咕
  - 每个平台内置 15 个以上完整排行榜（热歌、新歌、飙升、流行、地区、风格……）
- 双击榜单进入歌曲列表，操作同搜索页

### ⚙️ 4. 设置页（底部Tab 4）
- **音源管理**：
  - 所有音源列表，**单指上下滑切换 3 种操作**：
    ① 启用/禁用  ② 刷新/更新  ③ 设为默认（若是默认音源则变为删除）
  - 左上角「＋」添加按钮：
    - 网址导入：输入音源 URL（支持落雪 .js / .json / PHP）
    - 本地导入：粘贴音源脚本内容
    - 一键导入**辰曦内置音源**
  - 导入音源会**自动识别名称、版本、支持的平台、可用性**，可用则自动启用
- **定时播放**：15/30/45/60/90/120 分钟后停止，或关闭
- **播放音质**：标准 / 高品质 / 超高音质 / 无损（FLAC），全部支持
- **关于**：版本号 + VoiceOver 适配说明

### 🎧 播放页
- 左上角「返回」按钮回到搜索列表
- 封面 / 歌名 / 歌手 / 平台
- **进度条：单指上下滑 ±1% 调整，VoiceOver 读出调整后的时间点**
- 控制：上一首 · 播放暂停 · 下一首
- 收藏按钮：
  - 无歌单时 → 弹出「创建歌单」
  - 有歌单时 → 弹出歌单列表 + 「新建歌单」选项
- 下载按钮

### 🧠 VoiceOver（旁白）适配要点
| 控件 | 手势 | 说明 |
|------|------|------|
| 弹出式菜单（搜索范围/站点/平台选择/音源操作/歌曲操作/歌单导入） | 单指上下滑切换，双击打开完整列表或执行 | 全部统一 |
| 播放进度 | 单指上下滑 ±1% | VoiceOver 读具体时间点 |
| 歌曲列表项 | 单指上下滑切 播放/收藏/下载，双击执行 | 序号+总数+当前操作全朗读 |
| 音源列表项 | 单指上下滑切 启用/刷新/默认删除，双击执行 | 同歌曲 |
| 按钮 | 双击 | 都有明确语义化标签 |

---

## 工程结构

```
music_app/
├── lib/
│   ├── main.dart                     App 入口 + 底部 4 Tab
│   ├── models/models.dart            数据模型：歌曲/歌单/音源/枚举
│   ├── utils/
│   │   ├── a11y.dart                 无障碍工具 + 弹出菜单组件
│   │   └── constants.dart            内置音源 URL、应用名
│   ├── services/
│   │   ├── music_source_service.dart 落雪音源解析 + 5 平台搜索/播放/歌单/排行榜
│   │   ├── player_service.dart       全局播放器
│   │   ├── playlist_service.dart     本地歌单与收藏
│   │   └── settings_service.dart     音质、定时设置
│   ├── widgets/
│   │   └── song_tile.dart            歌曲行（上滑切播放/收藏/下载）
│   └── pages/
│       ├── search_page.dart          搜索 + 双下拉 + 结果列表
│       ├── playlist_page.dart        歌单 + 4 种导入 + 歌单详情
│       ├── chart_page.dart           排行榜 + 平台选择 + 榜单详情
│       ├── settings_page.dart        设置 + 音源管理页
│       └── player_page.dart          播放页 + 上下滑进度 + 收藏菜单
├── ios/
│   ├── Runner/Info.plist             后台播放 / ATS / 旁白 / 高帧率
│   └── Podfile                       关闭签名，支持构建未签名 IPA
└── pubspec.yaml                      Flutter 依赖（just_audio / audio_service）
```

---

## 内置音源（落雪协议兼容）

```
http://ynx.de5.net/API/lx-ynx.php?APIKEY=6c1f8cfa00e2e32448ca4f1336600b9d2dca992b4be73ad15818f8f489c9567a
```
App 首次启动会**自动尝试导入**；在「设置 → 音源管理」可随时一键导入。

落雪音源参数约定（LX 兼容）：
- `types=search` + `k=关键词` + `scope=song|artist|album|playlist` + `p=页码` + `site=平台`
- `types=url` + `id=歌曲ID` + `site=平台` + `quality=0~3` → 获取播放链接
- `types=playlist` + `url=歌单链接` → 返回歌曲列表
- `types=chart` + `chartId=榜单ID` + `site=平台` → 榜单歌曲

**你后续提供的任何落雪音源，直接「音源管理 → 网址导入」即可，App 会自动识别并启用。**

---

## 推送到 GitHub + 自动打未签名 IPA

### Step 1 · 在 GitHub 网页上创建仓库（你手机浏览器就能做）
1. 打开 https://github.com/new （登录你账号）
2. Repository name 填 `chenxi-music`，选 Private，**不要**勾选 README/.gitignore
3. 点 Create Repository

### Step 2 · 把本地代码推上去（借电脑一次）
```bash
cd /workspace
# 如果你在自己电脑上：先下载 workspace 里的文件再 cd 进去
git remote add origin https://github.com/<你的用户名>/chenxi-music.git
git branch -M main
git push -u origin main
```
如果你只有手机：把 `/workspace/` 打包成 zip，用 GitHub App 或网页端 `Add file → Upload files` 全选上传也行。

### Step 3 · 等 GitHub Actions 自动打包
- push 后自动跑 → Actions → `Build Unsigned iOS IPA (Flutter)`
- 跑完进入该次 Run → Artifacts → 下载 `unsigned-ipa.zip`
- 解压得到 `music-app-unsigned-main.ipa`
- 打 tag 如 `v1.0.0` 会自动创建 GitHub Release 并附上 IPA

### Step 4 · 借电脑一次安装 AltStore 到 iPhone
1. 装 iTunes（Windows/Mac 都要）
2. 下载 AltServer（https://altstore.io）→ 启动
3. iPhone 数据线连电脑 → 菜单栏 AltServer → 安装 AltStore → 选你的 iPhone → 输入你的 Apple ID 和密码（App 专用密码更好）
4. iPhone 设置 → 通用 → VPN 与设备管理 → 信任你的 Apple ID 开发者
5. 之后就可以无线自签了，**每 7 天让 iPhone 和电脑连同一个 Wi-Fi → AltStore → My Apps → 点 Refresh All**

### Step 5 · 安装 IPA 到 iPhone
- 手机浏览器下载 GitHub Actions 的 IPA
- 打开 AltStore → My Apps → 左上角 ＋ → 选刚才下载的 IPA → 自动签名安装
- 免费账号签名有效期 7 天，到期同 Wi-Fi 下 AltStore 会自动续签

---

## 后续可以继续扩展的内容（已预留接口）
- 歌词同步显示（LRC 解析 + 逐行定位）
- 播放队列管理（随机播放、单曲循环、列表循环）
- 均衡器 / 混响（AVAudioEngine）
- 频谱可视化（FFT）
- 睡眠定时到点**渐弱音量**后停止（当前是到点后可加此效果）
- 锁屏控制中心完整适配（MPNowPlayingInfoCenter）
- iCloud / WebDAV 歌单与收藏同步
- 导入导出本地歌单 JSON
- App 内检查更新 + 自动下载新 IPA
- 支持 CarPlay（车载）

有需要我继续加哪一项，告诉我就行。
