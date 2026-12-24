# IrisGram

<p align="center">
  <img src=".github/IrisGram.png" width="180" alt="IrisGram">
</p>

**IrisGram** 是 AperturePrism 团队的 Telegram 桌面客户端 —— 基于 [AyuGram](https://github.com/AyuGram/AyuGramDesktop)，重新对齐到官方 Telegram Desktop **v7.5.2**。

我们保留 AyuGram 的功能集（幽灵模式、防撤回、消息历史、过滤器、翻译、直播模式等），同时跟进官方上游，让安全修复和平台变更的同步成本可控。

[ English ](README.md) | 简体中文

## 功能

继承自 AyuGram：

- 完整幽灵模式（可灵活配置）
- 消息历史
- 防撤回
- 字体自定义
- 直播模式
- 本地 Telegram Premium
- 翻译
- 媒体预览与强制点击快速反应（macOS）
- 增强外观

## 状态

| 项目 | 状态 |
|---|---|
| 上游同步 | ✅ 已合入官方 v7.5.2 |
| 源码冲突 | ✅ 91 个全部解决，0 个剩余 |
| 子模块 | ✅ 39 个已初始化；`lib_ui` / `codegen` fork 已托管在 GitHub |
| 品牌改名 | ✅ 应用名、bundle id、打包元数据、界面文案 |
| macOS / Windows CI | ✅ 均构建成功并出包（macOS 为 Intel + Apple Silicon 通用二进制） |
| 功能回归测试 | ⏳ 进行中 |

这是一个**进行中的项目**，请预期会有粗糙的地方。

完整的项目状态见 [`docs/STATUS.md`](docs/STATUS.md)，英文版见
[`docs/STATUS-EN.md`](docs/STATUS-EN.md)。

## 仓库

| 仓库 | 用途 |
|---|---|
| [`AperturePrism/IrisGramDesktop`](https://github.com/AperturePrism/IrisGramDesktop) | 主仓库 |
| [`AperturePrism/irisgram-lib_ui`](https://github.com/AperturePrism/irisgram-lib_ui) | `lib_ui` fork（上游更新 + AyuGram 改动） |
| [`AperturePrism/irisgram-codegen`](https://github.com/AperturePrism/irisgram-codegen) | `codegen` fork（上游更新 + AyuGram 改动） |

三个仓库均为公开，这是 GPL 的要求。

## 分支

```
sync/v7.5.2   ← 工作分支：AyuGram + 官方 v7.5.2 + IrisGram 品牌
main          ← AyuGram 基线（7.2.9），保留作参考
```

## 下载

每个 GitHub Release 除了更新包，还附带完整客户端：

- `IrisGram-<版本>-macOS.zip` — 解压即可得到 `IrisGram.app`
- `IrisGram-<版本>-Windows.zip` — 解压后运行 `IrisGram.exe`

发布页：<https://github.com/AperturePrism/IrisGramDesktop/releases>

## 构建

### macOS

```bash
brew install git automake libtool cmake wget pkg-config gnu-tar ninja nasm meson

git clone --recursive https://github.com/AperturePrism/IrisGramDesktop.git
cd IrisGramDesktop

# 编译全部依赖库（约 35GB，耗时较长）
Telegram/build/prepare/mac.sh

cmake -S . -B out -G Ninja \
  -D TDESKTOP_API_ID=你的_api_id \
  -D TDESKTOP_API_HASH=你的_api_hash

cmake --build out
```

`api_id` / `api_hash` 在 [my.telegram.org/apps](https://my.telegram.org/apps) 申请。创建应用后，
凭据显示在 **App configuration** 一栏。

### Windows 与 Linux

参见 [`docs/`](docs) 下的上游指南：`building-win.md`、`building-linux.md`。

### 持续集成

`.github/workflows/macos-build.yml` 会在每次推送到 `sync/**` 时构建。API 凭据从仓库的
`TDESKTOP_API_ID` / `TDESKTOP_API_HASH` secret 读取。

从一次构建中提取编译错误：

```bash
./scripts/ci-errors.sh            # 最近一次
./scripts/ci-errors.sh <run-id>   # 指定某次
./scripts/ci-errors.sh --list     # 列出所有构建
```

## 已知限制

- **自动更新使用 IrisGram 自己的 GitHub 发行版。** 客户端从
  `https://github.com/AperturePrism/IrisGramDesktop/releases/latest/download/current6`
  读取更新源，并用 IrisGram 自己的签名密钥校验安装包。发布新版本需要仓库 secret
  `IRISGRAM_UPDATE_KEY` 并推送 `v*` tag：`.github/workflows/release.yml` 会构建两个平台、
  打包更新文件，并发布带 `current6` 源和完整客户端压缩包的 Release。
- **代码内部命名未改。** `ayu/` 目录、`ayu_*` 符号和 `ayu_*` 语言键保留原名，以减小与上游合并的
  冲突面。只有用户可见的文案是 IrisGram。

更换 logo 后重新生成全套图标：

```bash
./scripts/make-icons.sh path/to/logo.png
```

## 致谢

### Telegram 客户端

- [Telegram Desktop](https://github.com/telegramdesktop/tdesktop) —— 本项目跟踪的上游
- [AyuGram](https://github.com/AyuGram/AyuGramDesktop) —— 本项目的功能集与 fork 起点
- [Kotatogram](https://github.com/kotatogram/kotatogram-desktop)
- [64Gram](https://github.com/TDesktop-x64/tdesktop)
- [Forkgram](https://github.com/forkgram/tdesktop)

### 使用的库

- [JSON for Modern C++](https://github.com/nlohmann/json)
- [SQLite](https://github.com/sqlite/sqlite)
- [sqlite_orm](https://github.com/fnc12/sqlite_orm)
- [androidx sources](https://github.com/androidx/androidx)

### 图标

- [Solar Icon Set](https://www.figma.com/community/file/1166831539721848736)

## 许可证

GPL-3.0，与 Telegram Desktop 和 AyuGram 一致。见 [LICENSE](LICENSE) 和 [LEGAL](LEGAL)。
