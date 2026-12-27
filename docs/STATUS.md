# IrisGram — 项目状态

AperturePrism 团队的 Telegram 桌面客户端，基于 AyuGram，已同步官方 tdesktop **v7.5.2**。

本文档记录上游同步、品牌改名与 CI 的进展。

[ English ](STATUS-EN.md) | 简体中文

## 当前状态

| 项目 | 状态 |
|---|---|
| 上游同步 | ✅ 已合入官方 v7.5.2（781 个提交） |
| 源码冲突 | ✅ 91 个全部解决，0 个剩余 |
| 子模块 | ✅ 39 个已初始化；`lib_ui` / `codegen` 已推送到团队 GitHub |
| 品牌改名 | ✅ 应用名、bundle id、打包元数据、界面文案 |
| 图标 | ✅ 全部图标资源已用 IrisGram logo 重新生成 |
| GitHub / CI | ✅ 三个仓库已建，macOS / Windows CI 与自动发布均已打通 |
| 编译验证 | ✅ macOS（Intel + Apple Silicon 通用二进制）与 Windows 均构建成功并出包 |
| 功能回归 | ⏳ 进行中 |

这是一个**进行中的项目**，请预期会有粗糙的地方。

## GitHub 仓库

| 仓库 | 用途 | 默认分支 |
|---|---|---|
| `AperturePrism/IrisGramDesktop` | 主仓库 | `sync/v7.5.2` |
| `AperturePrism/irisgram-lib_ui` | `lib_ui` fork（上游更新 + AyuGram 改动） | `sync/v7.5.2` |
| `AperturePrism/irisgram-codegen` | `codegen` fork（上游更新 + AyuGram 改动） | `sync/v7.5.2` |
| `AperturePrism/IrisGramResources` | 运行时资源：界面翻译 + 远程配置（RC） | `main` |
| `AperturePrism/IrisGramAndroid` | Android 端 fork | `main` |

这些仓库均为公开，这是 GPL 的要求。CI 凭据以 secret 形式存放：

- `TDESKTOP_API_ID`
- `TDESKTOP_API_HASH`

## 运行时资源

应用启动后不再向 AyuGram / exteraGram 的服务器发请求，改为读自己的
`AperturePrism/IrisGramResources`：

- **界面翻译**：`values/langs/<lang>/Shared.json`。客户端会加 `ayu_` 前缀并覆盖
  `lang.strings` 里的同名条目，所以翻译一旦与客户端自带的英文冲突就会把英文顶掉。
  仓库里的每个文件因此都对着 `lang.strings` 校验过：只有在经过运行时的占位符转换
  （`%1$d` → `{count}`、`%2$s` → `{item2}` 等）与品牌替换（`AyuGram` → `IrisGram`、
  `Radolyn Labs` → `AperturePrism`）之后**仍然等于客户端的英文**时才保留；对不上的键直接不写进
  文件，让客户端用回自己的英文，而不是一段过时或串了品牌的译文。
- **远程配置（RC）**：`rc/desktop2.json`，即 extera 徽章名单（开发者、官方频道、赞助者、
  自定义徽章）与赞助信息。客户端每小时拉取一次，CDN 不通时退回 `raw.githubusercontent.com`。

改 `lang.strings` 之后要重新生成并复核这些文件，否则两边会再次对不上。

## CI

`.github/workflows/macos-build.yml`（基于官方 `canary.yml` 的分架构改造）分三个 job：

- **`macos-build`** —— 一个 job 干完：准备依赖 → 编译 → 上传。GitHub 托管的 macOS arm64 runner
  很少，同时排两个 job 会有一个拿不到 runner 而被取消（"The job was not acquired by Runner of
  type hosted"），所以日常 push 只用**一台** runner，只编 **arm64**（runner 自己的架构）。
  `prepare.py` **不再传 `skip-release`**：Release 配置的应用要链接依赖的 release 变体，
  只编 debug 的依赖树会让 Release 根本链不上。依赖树**先裁剪再写缓存**（此前顺序相反，
  缓存里留着全部源码，这是仓库缓存超限的主因）。
- 发版时这个 job 跑两遍（x86_64、arm64），`max-parallel: 1` 让它们**一台接一台**用 runner：
  第一遍准备依赖并写缓存，第二遍直接命中缓存。各架构的产物打成 tar 上传
  （`upload-artifact` 会解符号链接、丢执行位，`.app` 活不过它）。
- **`macos`** —— 只在发版时跑：合并两个半成品，`lipo -create` 出通用二进制，再遍历 bundle 里所有
  可执行文件校验是否真的含 `x86_64` slice（漏进一个新 Mach-O 就会变成只跑 arm64，Intel Mac 全部打不开），
  随后用 `Packer` 按架构分别打包更新。

所以**日常 CI 的 artifact 是 arm64 的**（快，一台 runner），**发布出去的包是通用二进制**。

runner 用 **`macos-15`**（arm64 镜像）。较新的 Xcode 里 clang 不再允许把 `_Nonnull` 标注用在非指针
类型上，而 abseil 的 `absl_nonnull` 正是这么展开的 —— 构建 `tg_owt` 会报
`nullability specifier '_Nonnull' cannot be applied to non-pointer type`。
`prepare.py` 现在会自动应用 `Telegram/build/patches/tg_owt/absl-nonnull-scoped-refptr.patch`。

- 发布产物是 **Intel + Apple Silicon 通用二进制**，由 `lipo` 合并，最后由 `Verify universal binary.` 校验。
- CI 产物带正式 bundle id `one.irisgram.IrisGram`（configure 传 `-D IRISGRAM_RELEASE_BUNDLE_ID=ON`）；
  本地 Xcode Debug 构建仍保留 `one.irisgram.IrisGramDebug` 后缀，避免影响现有通知与测试环境。
- 最低系统版本跟随准备依赖时的 SDK（`Libraries/macos_toolchain.json` 的 `deployment_target`），
  应用与依赖库保持一致，避免新 SDK 悄悄抬高其中一方。
  实际下限按架构区分：Intel 切片为 **macOS 10.13**，Apple Silicon 切片为 **macOS 11.0**
  （Apple Silicon 平台本身的起点，链接器不会更低）。`Info.plist` 的 `LSMinimumSystemVersion` 取
  10.13，由系统按切片各自的最低版本决定能否启动。
- 依赖库走 `actions/cache`，key 带工具链指纹与 `prepare.py` 哈希，命中后跳过几十分钟的编译。
  两个架构 job 必须用**同一个镜像**：工具链指纹进了缓存 key，Intel 与 arm64 镜像的 Xcode/SDK 不同，
  key 就对不上，job 会恢复到空的依赖树。
- macOS 托管 runner 的 arm64 数量有限，同时排太多 job 会拿不到 runner（job 显示 `cancelled`，
  注解是 "The job was not acquired by Runner of type hosted"）。所以测试放在 Windows 上跑，
  macOS 每个 run 最多同时占两个 runner。
- `cancel-in-progress: true` —— 新 push 会取消旧的 run；依赖缓存在 `libraries` job 里已经写好，
  被取消的 run 不会浪费已经编好的依赖。
- 产物名 `IrisGram`，上传为 artifact，保留 30 天。
- API 凭据从仓库 secret 读取。
- 手动发布：`workflow_dispatch` 传 `release=true` 会在构建后运行 `Packer`，生成
  `IrisGram-mac-update` artifact（`td-update-mac-*`）。

Windows 使用 `.github/workflows/windows-build.yml`：`windows-latest` + MSVC 14.44（保留 Windows 7 基线），
关掉 `/MP`（一个 cl.exe 一次只编一个文件，最重的编译单元能独占内存），并行度给到 4 —— runner 有四个核，
之前只给 2 时上一次 Windows 构建跑了 5 个半小时。
同样缓存 ThirdParty 与 Libraries（同样先裁剪再写缓存），`workflow_dispatch` 同样支持 `release=true`
（生成 `IrisGram-Windows-update`）。
`Check Windows 7 imports` 现在是**真门禁**：检查脚本与 Win7 导出表都取自 `prepare.py` 已经 clone 的
`qt6_windows7`（固定 revision），不再从网上下载（有 503 的历史），发现问题直接让构建失败。
构建出两份产物：`IrisGram-Windows`（便携压缩包，数据跟随 exe 所在目录）与
`IrisGram-Windows-Setup`（用 Inno Setup 由 `Telegram/build/setup.iss` 编译的安装包，
安装到 `%APPDATA%\IrisGram`，带开始菜单/桌面快捷方式与卸载项，数据也在该目录）。

`.github/workflows/tests.yml` 在 **Windows** 上跑**无需显示器的单元测试**
（`test_mtproto_aes`、`test_update_verify`、`test_update_unpack`、`test_export_formats`、
`test_calls_broadcast`、`test_wallet_card_tint`、`test_wallet_phrase_shares`、
`test_speech_model_rules`、`test_iv_editor_table_grid`、`test_stories_content`、
`test_core_settings`、`test_text_contracts`、`td_gram_test`），任何一个失败都会让 CI 变红。
放在 Windows 而不是 macOS 有两个原因：GitHub 托管的 macOS arm64 runner 数量有限，
和构建抢不到；而 `test_core_settings` 与 `test_text_contracts` 本来就只在 Windows 上存在。

发布由 `.github/workflows/release.yml` 在推送 `v*` tag 时触发，以 **Release** 配置构建
（此前是 Debug，发布出去的产物根本不是发布版）；`attach-downloads.yml` 负责把完整客户端
压缩包、Windows 安装包与更新包挂到 Release，run 现在可以按 tag 自动解析（也仍可手动指定）。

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
   runner 容量紧张，偶尔获取失败需要重跑；现在统一在 `macos-15` 上构建。
3. **`_Nonnull` 报错** —— 见上，较新的 Xcode 太严。已备好 patch：
   `Telegram/build/patches/tg_owt/absl-nonnull-scoped-refptr.patch`，并在 `prepare.py`
   的 `tg_owt` 阶段自动应用。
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
  Windows 生成 `td-update-win-x64-*`）。macOS 从**分架构的瘦包**打两次：每个架构用自己那份
  `IrisGram.<arch>.app`，因此更新包只含目标架构的二进制，不再像以前那样两个包内都是通用二进制。
- 发布：推送 `v*` tag 触发 `.github/workflows/release.yml`，需要仓库 secret
  `IRISGRAM_UPDATE_KEY`（stable 通道的 Ed25519 私钥，绝不入库）。Release 附带 `current6`
  更新源、`td-update-*` 更新包，以及完整客户端 `IrisGram-<版本>-macOS.zip` /
  `IrisGram-<版本>-Windows.zip` 与 Windows 安装包 `IrisGram-<版本>-Windows-Setup.exe`
  （安装版数据在 `%APPDATA%\IrisGram`，便携版数据在 exe 旁；下载目录仍默认
  `Downloads\IrisGram`）。也可以手动触发构建并用 `attach-downloads.yml`
  重新挂载或覆盖 Release 资产。
- 签名：macOS 合并出通用二进制后签名（`lipo` 会改写二进制，先签会失效）。
  配置了仓库 secret `MACOS_SIGN_IDENTITY` 时用该身份 + 硬运行时 + 时间戳签名，否则退化为
  ad hoc 签名（本地可跑，未公证）。**目前还没有任何 Apple/Windows 证书 secret**，
  因此发布出去的包是未公证的；补上证书只需加 secret，不必改 workflow。

原先指向 AyuGram 服务器的部分已全部处理（2026-12-27）：翻译与远程配置改由
`AperturePrism/IrisGramResources` 提供，设置里的链接指向 IrisGram / AperturePrism 自有的资源，
Windows 任务栏快捷方式路径也改成了 `IrisGram.lnk`。

仍然缺少的：**签名证书**。仓库里没有 Apple / Windows 证书 secret，macOS 目前是 ad hoc 签名、
未公证。workflow 已经写好了有证书就用证书的分支，补 secret 即可生效。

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
