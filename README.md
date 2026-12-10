# 仿微信界面 Demo（Flutter 跨平台）

前端 + 本地假数据，无服务端，**不接真实微信、不登录任何账号**。
消息与朋友圈动态保存在本地（shared_preferences），重启后仍在。

## 功能

- 底部 4 个 Tab：微信 / 通讯录 / 发现 / 我
- 微信：聊天列表（未读角标、按时间排序），点开可发文字消息，假人 1 秒后自动回一句
- 通讯录：按字母分组，可搜索，点联系人直接进聊天
- 发现：朋友圈动态流，可点赞、评论、发一条文字动态
- 我：头像、微信号、服务 / 收藏 / 朋友圈 / 卡包 / 表情 / 设置（演示占位）
- 搜索：聊天列表和通讯录可按名字 / 内容搜索
- 宽屏（>700px，Windows 桌面）自动双栏：左侧列表 + 右侧聊天

## 本地构建

### Windows（用户本机，推荐）

1. 到 https://flutter.dev/docs/get-started/install/windows 下载安装
   Flutter SDK（stable），把 `flutter\bin` 加入 PATH。
2. `flutter doctor` 确认通过（需要 Visual Studio 的 Desktop development
   with C++，`flutter doctor` 会提示安装）。
3. 在本项目目录执行：

```bat
flutter pub get
flutter build windows --release
```

4. 生成的程序在：

```
build\windows\x64\runner\Release\wechat_clone.exe
```

双击即可运行（同目录的 DLL 需要一起保留）。

### Linux（验证编译用）

```bash
flutter pub get
flutter analyze
flutter build linux --release
# 产物：build/linux/x64/release/bundle/wechat_clone
```

### Android（后续）

```bash
flutter build apk --release
# 产物：build/app/outputs/flutter-apk/app-release.apk
```

## GitHub Actions 自动编 Windows 版

已带 `.github/workflows/windows-build.yml`：把本项目推到 GitHub 后，
每次 push 到 main 都会在 `windows-latest` 上跑
`flutter build windows --release`，产物以 Artifact
`wechat-clone-windows` 上传，可在 Actions 页面下载，里面有
`wechat_clone.exe`。

仓库为公开库 `shuaixitao/wechat-flutter-clone`，GitHub Actions 自动编 Windows 版。
