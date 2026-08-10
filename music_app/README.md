# Music App

跨平台音乐播放器（iOS + Android）。基于 Flutter 开发。

## 功能
- 在线/本地音乐播放
- 后台播放 + 锁屏控制
- 歌单、歌词展示界面骨架
- GitHub Actions 自动打未签名 IPA

## 快速开始

### 借电脑一次（只需要做一次）
```bash
# 1. 安装 Flutter
git clone https://github.com/flutter/flutter.git -b stable
# 放到 ~/development/flutter，加到 PATH

# 2. 验证
flutter doctor

# 3. 安装 AltStore 到 iPhone
# Windows/Mac 都要装 iTunes
# 下载 AltServer → 连 iPhone → 输入 Apple ID → 安装 AltStore
# 手机设置 → 通用 → VPN与设备管理 → 信任开发者
```

### 日常开发（手机即可）
1. 用 GitHub App 或手机浏览器编辑 `lib/main.dart`、`pubspec.yaml`
2. 提交到 main 分支
3. 等 Actions 跑完 → 下载 Artifact 里的 unsigned IPA
4. iPhone 同一 Wi-Fi → AltStore → My Apps → + → 选 IPA 安装
5. 每 7 天用 AltStore 无线重签（免费账号限制）

## 替换成你自己的音乐源
打开 `lib/main.dart`，搜索 `_demoSongs` 这个 List，把里面的 url、title、artist 改成你安卓版里实际的 API 地址。
