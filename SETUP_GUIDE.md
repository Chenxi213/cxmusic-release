# 完整操作手册：从 0 到 IPA 装到你的 iPhone

## 目录
1. [第一步：在 GitHub 建远程仓库](#第一步在-github-建远程仓库)
2. [第二步：提交代码推上去](#第二步提交代码推上去)
3. [第三步：等 Actions 自动打包](#第三步等-actions-自动打包)
4. [第四步：借电脑一次装 AltStore](#第四步借电脑一次装-altstore只需做一次)
5. [第五步：用 AltStore 装 IPA 到 iPhone](#第五步用-altstore-装-ipa-到-iphone)
6. [后续：手机改代码 / 触发打包 / 无线重签](#后续手机改代码--触发打包--无线重签)

---

## 第一步：在 GitHub 建远程仓库

**手机浏览器操作就行，不用电脑：**

1. 打开 `github.com` 登录你的账号
2. 右上角 **+** → **New repository**
3. Repository name 填：`music-app`（随便起，但后面命令要对应）
4. **Public**（免费版 Public 才能用 macOS runner 做 Actions，Private 要收费额度）
5. **不要**勾选 "Add a README file"、".gitignore"、"License" —— 我们本地已经有了
6. 点 **Create repository**
7. 进入新建的仓库页，**记下仓库地址**，形如：
   ```
   https://github.com/你的用户名/music-app.git
   ```

---

## 第二步：提交代码推上去

下次借到电脑的时候，在本机终端运行（把 URL 换成你自己的）：

```bash
cd /path/to/下载的项目目录   # 也就是本 README 所在目录

git remote add origin https://github.com/你的用户名/music-app.git
git branch -M main
git push -u origin main
```

> 💡 如果你只能在手机上操作：
> 可以把这个工作目录打包成 zip → 手机下载解压 → 用 GitHub App 的 "Create new repository" 选择这个文件夹上传。

---

## 第三步：等 Actions 自动打包

代码推完之后：

1. 手机或电脑浏览器打开仓库页
2. 点顶部 **Actions** tab
3. 你会看到一条正在跑的 workflow，叫 **Build Unsigned iOS IPA (Flutter)**
4. 正常耗时 **15~25 分钟**（第一次跑要下载 Flutter 和 CocoaPods，比较慢）
5. 前面的圈圈变成 ✅ → 点进去 → 页面底部 **Artifacts** → 有个 `unsigned-ipa` 压缩包
6. 下载它 → 解压出来就是 `.ipa` 文件

如果打 tag 推送，比如：
```bash
git tag v1.0.0 && git push origin v1.0.0
```
Actions 跑完会自动创建 **GitHub Release** 并把 IPA 直接挂上去，更方便下载。

---

## 第四步：借电脑一次装 AltStore（只需做一次）

AltStore 是免费自签工具。需要用电脑**首次安装**到 iPhone，之后可无线重签。

### 电脑要求
- Windows 10/11 或 macOS
- 安装 **iTunes**（Microsoft Store 版也行），确保 iPhone 插电脑能被识别

### 安装步骤

1. 电脑上打开 [altstore.io](https://altstore.io) → 下载 AltServer
2. 解压/安装 AltServer
3. iPhone 用数据线连电脑 → iPhone 上弹窗点「信任」
4. **Windows**: 系统托盘里找 AltServer 菱形图标 → 左键 → Install AltStore → 选你的 iPhone
5. **Mac**: 菜单栏 AltServer → Install AltStore → 选你的 iPhone
6. 弹出输入框，**填你的 Apple ID 和密码**（放心，是发给 Apple 官方，不是发给第三方）
   - 如果你的 Apple ID 开了 2FA，密码要填「Apple ID 专用密码」：去 [appleid.apple.com](https://appleid.apple.com) → App 专用密码 → 生成一个贴进去
7. 等 1 分钟左右，AltStore 就出现在你 iPhone 桌面了
8. iPhone 打开：**设置 → 通用 → VPN 与设备管理 → 你的 Apple ID → 信任开发者**

✅ 之后就可以拔掉数据线，**电脑可以不用了**。

---

## 第五步：用 AltStore 装 IPA 到 iPhone

1. **iPhone 和电脑连同一个 Wi-Fi**（或者 iPhone 和运行 AltServer 的电脑同一局域网）
2. iPhone 打开 **AltStore** → 底部 **My Apps**
3. 右上角 **+** 号 → 选择你第三步从 GitHub 下载的 `.ipa` 文件
4. 第一次会让你再输一次 Apple ID，和第四步一样的
5. 等安装完成 → 桌面就会出现「音乐」App 图标
6. 打开就能用了 🎉

---

## 后续：手机改代码 / 触发打包 / 无线重签

### 改代码（手机浏览器即可）
- GitHub 仓库里直接点文件 → 点右上角 ✏️（Edit this file） → 修改 → Commit changes
- 提交完 Actions 会自动再跑一次打包，15~25 分钟

### 7 天重签（免费账号的限制）
- 免费 Apple 开发者账号签出来的 App 只能用 7 天
- **不用电脑**：只要 iPhone 和运行 AltServer 的电脑在同一 Wi-Fi，AltStore 会自动帮你续期
- 手动续期：打开 AltStore → My Apps → 点 App 旁边的「7 Days」按钮

---

## 常见问题

**Q: Actions 跑失败怎么办？**
A: 进失败的那条 run → 点左边某一步看日志，最常见原因是：
- Flutter 版本和插件不兼容：修改 `.github/workflows/build-ios.yml` 里的 `flutter-version`
- Xcode 版本过新：同样改 workflow 里的 `xcode-version` 为具体数字，如 `'15.4'`

**Q: IPA 装完点开就闪退？**
A: 大概率是签名没信任。再走一遍：设置 → 通用 → VPN 与设备管理 → 信任该开发者

**Q: 想换安卓同样的音乐源？**
A: 编辑 [main.dart](music_app/lib/main.dart) 里的 `_demoSongs`，把 url/title/artist 替换成你安卓版实际的数据，或改成调用你自己的后端 API。
