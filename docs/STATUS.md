# IrisGram — 项目状态

AperturePrism 团队的 Telegram 桌面客户端，基于 AyuGram，已同步官方 tdesktop **v7.5.2**。

本文档记录上游同步、品牌改名与 CI 的进展。

[ English | [简体中文](README-CN.md) ]

## 当前状态

| 项目 | 状态 |
|---|---|
| 上游同步 | ✅ 已合入官方 v7.5.2（781 个提交） |
| 源码冲突 | ✅ 91 个全部解决，0 个剩余 |
| 子模块 | ✅ 39 个已初始化；`lib_ui` / `codegen` 已推送到团队 GitHub |
| 品牌改名 | ✅ 应用名、bundle id、打包元数据、界面文案 |
| 图标 | ✅ 全部图标资源已用 IrisGram logo 重新生成 |
| GitHub / CI | ✅ 三个仓库已建，macOS CI 已跑起来 |
| 编译验证 | 🔄 CI 首次构建中（依赖库编译阶段） |
| 功能回归 | ⏳ 进行中 |

这是一个**进行中的项目**，请预期会有粗糙的地方。

## GitHub 仓库

| 仓库 | 用途 | 默认分支 |
|---|---|---|
| `AperturePrism/IrisGramDesktop` | 主仓库 | `sync/v7.5.2` |
| `AperturePrism/irisgram-lib_ui` | `lib_ui` fork（上游更新 + AyuGram 改动） | `sync/v7.5.2` |
| `AperturePrism/irisgram-codegen` | `codegen` fork（上游更新 + AyuGram 改动） | `sync/v7.5.2` |

三个仓库均为公开，这是 GPL 的要求。CI 凭据以 secret 形式存放：

- `TDESKTOP_API_ID`
- `TDESKTOP_API_HASH`

## CI

`.github/workflows/macos-build.yml`（基于官方 `mac.yml` 改造）：

- runner 用 **`macos-15-intel`**（x86_64 + Xcode 16.4）。
  arm64 镜像（`macos-15` / `macos-latest`）带的是 Xcode 26/27，其 clang 不再允许把
  `_Nonnull` 标注用在非指针类型上，而 abseil 的 `absl_nonnull` 正是这么展开的 —— 于是
  构建 `tg_owt` 时报 `nullability specifier '_Nonnull' cannot be applied to non-pointer type`。
  上游在 arm64 上同样撞墙，这不是我们的合并引入的问题。
- 依赖库走 `actions/cache`，key 基于 `prepare.py` 哈希，命中后跳过几十分钟的编译。
- `cancel-in-progress: false` —— 取消 run 会丢掉已经编译好的依赖缓存。
- 产物名 `IrisGram`，上传为 artifact。
- API 凭据从仓库 secret 读取。

排查编译错误：

```bash
./scripts/ci-errors.sh            # 最近一次 run
./scripts/ci-errors.sh <run-id>   # 指定 run
./scripts/ci-errors.sh --list     # 列出所有 run
```

### CI 踩过的坑

1. **workflow 完全不被索引** —— `paths-ignore` 里的 `.github/**` 把 workflow 自己也过滤掉了。
   自引用规则 `!.github/workflows/mac.yml` 不足以救回来，去掉整条规则才生效。
2. **"The job was not acquired by Runner of type hosted"** —— GitHub 托管的 macOS arm64
   runner 容量紧张。换 `macos-15-intel` 后队列正常。
3. **`_Nonnull` 报错** —— 见上，arm64 的新 Xcode 太严。已备好 patch：
   `Telegram/build/patches/tg_owt/absl-nonnull-scoped-refptr.patch`，并在 `prepare.py`
   的 `tg_owt` 阶段自动应用。Intel 镜像若也报这个错，patch 会直接生效。
4. **`brew update && brew upgrade` 卡住一小时** —— 上游照抄的步骤，在 Intel 镜像上极慢。
   已改为只装缺失的工具（镜像自带版本够用）。
5. **`sed: /opt/homebrew/.../GNU.cmake: No such file or directory`** —— 上游硬编码了
   arm64 的 Homebrew 路径。已改为自动探测 `/opt/homebrew` 与 `/usr/local`。

## 分支结构

```
sync/v7.5.2   ← 工作分支：AyuGram + 官方 v7.5.2 + IrisGram 品牌
main          ← AyuGram 基线（7.2.9），保留作参考
v7.5.2       ← 官方上游 tag
```

## 本地子模块 fork

`lib_ui` 和 `codegen` 是 AyuGram 的 fork，已各自合入官方更新，并推送到上表的团队仓库：

```
/Users/coldbreeze/Dev/TG-Self-construction/forks/
├── lib_ui      ← 分支 sync/v7.5.2
└── codegen     ← 分支 sync/v7.5.2
```

`.gitmodules` 已指向 GitHub URL，任何机器都能 clone。

## 品牌标识

| 项 | 值 |
|---|---|
| 应用名 | `IrisGram` |
| Bundle ID | `one.irisgram.IrisGram` |
| 可执行文件 | `IrisGram` |
| 团队 | AperturePrism |
| 桌面 ID | `com.irisgram.desktop` |

保留未改的部分（内部命名，减少冲突面）：

- `ayu/` 目录和 `ayu_*` 符号
- `ayu_*` 语言键名（值已改为 IrisGram）

## 还剩什么

### 1. 编译验证（必须）

CI 会在每次推送到 `sync/**` 时构建。第一次成功跑通后暴露的就是真正的 API 适配错误，
需要逐个修复。

### 2. 功能回归

合入 3365 个上游提交后，这些 AyuGram 功能需要在真机上验证：

- Ghost mode / 防撤回 / 消息历史（`ayu/data/messages_storage.cpp`）
- 过滤器（`ayu/features/filters/`）
- 翻译（`ayu/features/translator/`）
- streamer mode、message shot、转发同步
- 设置页（`ayu/ui/settings/`）
- macOS 菜单与 tray

### 3. 更新与签名基础设施

自动更新已经切换到 IrisGram 自己的 GitHub 发行版：

- 更新源：`https://github.com/AperturePrism/IrisGramDesktop/releases/latest/download/current6`
- 签名信任根与清单：`Telegram/Resources/update/`（IrisGram 自己的 Ed25519 根密钥和通道密钥）
- 打包：CI 中构建的 `Packer`（macOS 生成 `td-update-mac-arm-*` / `td-update-mac-x64-*`，
  Windows 生成 `td-update-win-x64-*`）
- 发布：推送 `v*` tag 触发 `.github/workflows/release.yml`，需要仓库 secret
  `IRISGRAM_UPDATE_KEY`（stable 通道的 Ed25519 私钥，绝不入库）。Release 附带 `current6`
  更新源、`td-update-*` 更新包，以及完整客户端 `IrisGram-<版本>-macOS.zip` /
  `IrisGram-<版本>-Windows.zip`

仍指向 AyuGram 服务器的部分（待处理）：

```cpp
ayu/utils/rc_manager.cpp:   https://update.ayugram.one/rc/current/desktop2
ayu/ui/settings/settings_main.cpp: docs.ayugram.one / translate.ayugram.one
```

## 已修复的合并问题

1. `Ui::Painter` 类已被上游删除 → AyuGram 代码里 12 个文件改用 `QPainter`
2. `QPainter(this)` 临时对象立即析构 → 改为具名变量
3. `settings_experimental.cpp` 残留半行代码 → 删除
4. `history_view_media_grouped.cpp` 函数被重复插入到文件头 → 删除
5. `history.cpp` 函数体被误包在 `/*LOG(...)*/` 注释里 → 恢复
6. `intro_start.h` 被 AyuGram 删除但 `.cpp` 仍引用 → 从上游恢复并加入 CMake
7. 子模块 gitlink 指向不存在的远端提交 → 改用团队仓库

## 后续同步建议

上游每 1-2 个版本同步一次，不要拖太久。流程：

```bash
git fetch upstream
git switch -c sync/v7.x.x
git merge v7.x.x
# 解决冲突 → 编译 → 功能回归 → 合并
```

本次经验：冲突集中在 `history/`（26 个）、`settings/`（10 个）、`info/`（8 个）、
`boxes/`（7 个）。上游重构频繁的是联系人列表、设置框架和消息渲染。
