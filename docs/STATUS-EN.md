# IrisGram — Project Status

AperturePrism's Telegram desktop client, based on AyuGram and synced to upstream Telegram Desktop **v7.5.2**.

This document tracks the state of the upstream sync, the rebrand, and the CI setup.

English | [ 简体中文 ](STATUS.md)

## Status

| Item | State |
|---|---|
| Upstream sync | ✅ official v7.5.2 merged |
| Source conflicts | ✅ 91 resolved, 0 remaining |
| Submodules | ✅ 39 initialized; `lib_ui` / `codegen` forks hosted on GitHub |
| Rebrand | ✅ app name, bundle id, packaging metadata, UI strings |
| Icons | ✅ every icon asset regenerated from the IrisGram logo |
| GitHub / CI | ✅ three repositories created, macOS / Windows CI and releases working |
| Compile verification | ✅ macOS (universal Intel + Apple Silicon binary) and Windows both build and publish |
| Feature regression testing | ⏳ in progress |

This is a **work in progress**. Expect rough edges.

## GitHub repositories

| Repository | Purpose | Default branch |
|---|---|---|
| `AperturePrism/IrisGramDesktop` | Main repository | `sync/v7.5.2` |
| `AperturePrism/irisgram-lib_ui` | `lib_ui` fork (upstream + AyuGram changes) | `sync/v7.5.2` |
| `AperturePrism/irisgram-codegen` | `codegen` fork (upstream + AyuGram changes) | `sync/v7.5.2` |
| `AperturePrism/IrisGramResources` | Runtime resources: interface translations and remote config | `main` |
| `AperturePrism/IrisGramAndroid` | Android fork | `main` |

All of them are public, as required by the GPL.

CI credentials are stored as repository secrets:

- `TDESKTOP_API_ID`
- `TDESKTOP_API_HASH`

## Runtime resources

The app no longer asks the AyuGram / exteraGram servers for anything: it reads its own
`AperturePrism/IrisGramResources` instead.

- **Interface translations**: `values/langs/<lang>/Shared.json`. The client prefixes every key
  with `ayu_` and overwrites the matching `lang.strings` entry, so a translation that
  contradicts the client's own English silently replaces it. Every file in the repository is
  therefore checked against `lang.strings`: a value is kept only when, after the runtime's
  placeholder conversion (`%1$d` → `{count}`, `%2$s` → `{item2}`, …) and the brand substitution
  (`AyuGram` → `IrisGram`, `Radolyn Labs` → `AperturePrism`), it still reproduces the client's
  English. A key that cannot be reconciled is left out of the file, so the client falls back to
  its own English instead of a stale or mis-branded translation.
- **Remote config (RC)**: `rc/desktop2.json`, holding the extera badge rosters (developers,
  official channels, supporters, custom badges) and the donation details. The client polls it
  hourly and falls back to `raw.githubusercontent.com` when the CDN is unreachable.

The files must be regenerated and re-checked whenever `lang.strings` changes, or the two sides
drift apart again.

## CI

`.github/workflows/macos-build.yml` (adapted from the upstream `canary.yml` per-architecture
build) has three jobs:

- **`libraries`** prepares the dependencies only. `prepare.py` is **no longer called with
  `skip-release`**: a Release app links against the release variants of the dependencies, and a
  debug-only dependency tree leaves it with nothing to link. The tree is **pruned before it is
  cached**, not after — the previous order kept every source file in the cache, which is what
  pushed the repository past its cache limit.
- **`macos-build`** does the whole job in one runner: prepare the dependencies, compile, upload.
  The hosted macOS arm64 pool is small: with two jobs at once one of them does not get a runner at
  all ("The job was not acquired by Runner of type hosted"), so a daily push uses **one** runner and
  compiles the runner's own architecture (**arm64**). `prepare.py` is no longer called with
  `skip-release`: a Release app links against the release variants of the dependencies, and a
  debug-only tree leaves it with nothing to link. The dependency tree is **pruned before it is
  cached** (the previous order kept every source file, which is what pushed the repository past its
  cache limit).
- A release runs that job twice (x86_64, arm64) with `max-parallel: 1`, so the two legs take the
  runner one after the other: the first one prepares the dependencies and writes the cache, the
  second one finds them cached. Each half is tarred for transport (`upload-artifact` resolves
  symlinks and drops the executable bit, which an `.app` bundle does not survive).
- **`macos`** runs for a release only: it merges the two halves with `lipo -create`, walks every
  executable in the bundle to confirm it really carries an `x86_64` slice (a new Mach-O left out
  would stay arm64-only and break every Intel Mac), and then runs `Packer` per architecture.

So the **daily artifact is arm64** (quick, one runner) while **the released package is universal**.

- The runner is **`macos-15`** (arm64 image). Newer Xcode clang no longer accepts `_Nonnull` on
  non-pointer types, and abseil's `absl_nonnull` expands to exactly that, breaking `tg_owt` with
  `nullability specifier '_Nonnull' cannot be applied to non-pointer type`. `prepare.py` now
  applies `Telegram/build/patches/tg_owt/absl-nonnull-scoped-refptr.patch` automatically.
- The released result is a **universal Intel + Apple Silicon binary**, assembled by `lipo` and checked by
  the `Verify universal binary.` step.
- CI artifacts carry the release bundle id `one.irisgram.IrisGram` (configure passes
  `-D IRISGRAM_RELEASE_BUNDLE_ID=ON`); local Xcode Debug builds keep the
  `one.irisgram.IrisGramDebug` suffix so notifications and test setups are unaffected.
- The minimum system version follows the SDK the libraries were prepared with
  (`deployment_target` in `Libraries/macos_toolchain.json`), so the app and its dependencies stay
  in step instead of one silently being raised by a newer SDK.
  The effective floor differs per slice: **macOS 10.13** for Intel, **macOS 11.0** for Apple
  Silicon (the platform's own starting point, which the linker never goes below).
  `LSMinimumSystemVersion` in `Info.plist` carries 10.13; the system decides launchability per slice.
- Dependencies are cached with `actions/cache`, keyed on the toolchain fingerprint and the hash
  of `prepare.py`. Once the cache is warm, the dependency stage is skipped. Both architecture
  jobs have to build on the **same image**: the fingerprint is part of the key, and the Intel
  and arm64 images carry different Xcode and SDK versions, so the key would not match and the
  job would restore nothing.
- The hosted macOS arm64 pool is small: too many jobs at once and they do not get a runner at
  all (the job ends as `cancelled`, annotated "The job was not acquired by Runner of type
  hosted"). That is why the tests run on Windows, and why a macOS run takes at most two runners
  at a time.
- `cancel-in-progress: true` — a new push supersedes the running one; the dependency cache is
  written by the `libraries` job before the build starts, so a cancelled run does not waste the
  dependencies it already compiled.
- The artifact is named `IrisGram` and is kept for 30 days.
- API credentials are read from the `TDESKTOP_API_ID` / `TDESKTOP_API_HASH` secrets.
- Manual release: `workflow_dispatch` with `release=true` runs `Packer` after the build and
  uploads the `IrisGram-mac-update` artifact (`td-update-mac-*`).

Windows uses `.github/workflows/windows-build.yml`: `windows-latest` with MSVC 14.44 (Windows 7
baseline retained), `/MP` off (one cl.exe compiles one file, so the heaviest translation units get
the memory to themselves) and four of them at once, which is what the runner's four cores are for:
with two of them the last Windows run took five and a half hours. It caches ThirdParty and
Libraries the same way (pruned before caching);
`workflow_dispatch` also supports `release=true` (producing `IrisGram-Windows-update`).
`Check Windows 7 imports` is now a **real gate**: both the checker and the Win7 export table
come from the `qt6_windows7` clone that `prepare.py` already made at the pinned revision, so
nothing is downloaded (that download used to fail with a 503), and a finding fails the build.
Each run produces two artifacts:
`IrisGram-Windows` (portable zip, data stays next to the exe) and `IrisGram-Windows-Setup`
(an Inno Setup installer compiled from `Telegram/build/setup.iss`; installs into
`%APPDATA%\IrisGram` with Start menu/desktop shortcuts and an uninstall entry, data also lives
there).

`.github/workflows/tests.yml` runs the **display-free unit tests** on **Windows**
(`test_mtproto_aes`, `test_update_verify`, `test_update_unpack`, `test_export_formats`,
`test_calls_broadcast`, `test_wallet_card_tint`, `test_wallet_phrase_shares`,
`test_speech_model_rules`, `test_iv_editor_table_grid`, `test_stories_content`,
`test_core_settings`, `test_text_contracts`, `td_gram_test`); any failure turns the
run red. Windows rather than macOS for two reasons: the hosted macOS arm64 runner
pool is small enough that a test run competes with the build for it, and
`test_core_settings` and `test_text_contracts` only exist on Windows anyway.

Releases are triggered by `v*` tags through `.github/workflows/release.yml`, which builds in the
**Release** configuration (it used to build Debug, so the published artifacts were not release
builds at all); `attach-downloads.yml` attaches the full app zips, the Windows installer and
update packages to a release. The source run is now resolved from the tag automatically, and
can still be given by hand.

Extracting compile errors from a run:

```bash
./scripts/ci-errors.sh            # latest run
./scripts/ci-errors.sh <run-id>   # specific run
./scripts/ci-errors.sh --list     # list runs
```

### CI pitfalls hit so far

1. **Workflow not indexed at all** — the `.github/**` entry in `paths-ignore` filtered out the
   workflow file itself. A `!.github/workflows/mac.yml` re-include does not bring it back;
   the whole rule had to go.
2. **"The job was not acquired by Runner of type hosted"** — GitHub's hosted macOS arm64
   pool is capacity constrained and occasionally fails to acquire; rerun it. Builds now run on `macos-15`.
3. **`_Nonnull` compile error** — see above; newer Xcode is too strict. A patch is ready at
   `Telegram/build/patches/tg_owt/absl-nonnull-scoped-refptr.patch` and is applied automatically
   by the `tg_owt` stage in `prepare.py`.
4. **`brew update && brew upgrade` taking over an hour** — copied verbatim from upstream,
   glacial on the Intel image. Now only the missing tools are installed; the image already
   ships usable versions.
5. **`sed: /opt/homebrew/.../GNU.cmake: No such file or directory`** — upstream hardcodes
   the arm64 Homebrew prefix. Now both `/opt/homebrew` and `/usr/local` are probed.

## Branches

```
sync/v7.5.2   ← working branch: AyuGram + official v7.5.2 + IrisGram branding
main          ← AyuGram baseline (7.2.9), kept for reference
v7.5.2       ← official upstream tag
```

## Local submodule forks

`lib_ui` and `codegen` are AyuGram's forks, each merged with the corresponding upstream
update and pushed to the team repositories above:

```
/Users/coldbreeze/Dev/TG-Self-construction/forks/
├── lib_ui      ← branch sync/v7.5.2
└── codegen     ← branch sync/v7.5.2
```

`.gitmodules` points at the GitHub URLs, so any machine can clone.

## Branding

| Item | Value |
|---|---|
| App name | `IrisGram` |
| Bundle ID | `one.irisgram.IrisGram` |
| Executable | `IrisGram` |
| Team | AperturePrism |
| Desktop ID | `com.irisgram.desktop` |

Deliberately **not** renamed, to keep upstream merges small:

- the `ayu/` directory and `ayu_*` symbols
- `ayu_*` language keys (their values now say IrisGram)

## What is left

### 1. Compile verification (required)

CI builds on every push to `sync/**`. The first successful run exposes the real API
adaptation errors, which then need fixing one by one.

### 2. Feature regression

After merging 3365 upstream commits, these AyuGram features need testing on a real client:

- Ghost mode / anti-recall / message history (`ayu/data/messages_storage.cpp`)
- Filters (`ayu/features/filters/`)
- Translator (`ayu/features/translator/`)
- Streamer mode, message shot, forward sync
- Settings pages (`ayu/ui/settings/`)
- macOS menus and tray

### 3. Update and signing infrastructure

Auto-update now uses IrisGram's own GitHub releases:

- Feed: `https://github.com/AperturePrism/IrisGramDesktop/releases/latest/download/current6`
- Trust root and manifest: `Telegram/Resources/update/` (IrisGram's own Ed25519 root and channel keys)
- Packing: the `Packer` target built in CI (macOS produces `td-update-mac-arm-*` /
  `td-update-mac-x64-*`, Windows produces `td-update-win-x64-*`). macOS packs each
  **per-architecture thin bundle** separately, so an update package now carries only its own
  architecture's binaries instead of the universal app in both.
- Publishing: pushing a `v*` tag runs `.github/workflows/release.yml`, which needs the
  `IRISGRAM_UPDATE_KEY` repository secret (the stable-channel Ed25519 private key, never committed).
  Each release carries the `current6` feed, the `td-update-*` packages, the full client
  zips (`IrisGram-<version>-macOS.zip`, `IrisGram-<version>-Windows.zip`) and the Windows
  installer (`IrisGram-<version>-Windows-Setup.exe`; installed data lives in
  `%APPDATA%\IrisGram`, portable data next to the exe, downloads still default to
  `Downloads\IrisGram`). Builds can also be
  triggered manually and their assets attached or overwritten through `attach-downloads.yml`.
- Signing: the macOS app is signed after the two halves are merged, because `lipo` rewrites the
  binaries and would invalidate an earlier signature. With the `MACOS_SIGN_IDENTITY` repository
  secret set, the bundle is signed with that identity, the hardened runtime and a timestamp;
  without it the bundle is signed ad hoc, which runs locally but is not notarised. **There is
  no Apple or Windows certificate secret yet**, so released builds are unnotarised; adding the
  secret is enough, the workflow needs no change.

The parts that used to point at AyuGram's servers are all handled now (2026-12-27): the
translations and the remote config come from `AperturePrism/IrisGramResources`, the settings links
point at IrisGram / AperturePrism resources, and the Windows taskbar shortcut paths are
`IrisGram.lnk`.

Still missing: **signing certificates**. The repository has no Apple / Windows certificate secret,
so macOS is signed ad hoc and not notarised. The workflow already takes the certified path when a
secret is present, so adding the secret is enough.

## Merge problems found and fixed

1. `Ui::Painter` was removed upstream → 12 AyuGram files switched to `QPainter`.
2. `QPainter(this)` as a temporary destroyed it immediately → replaced with a named variable.
3. Leftover half-line in `settings_experimental.cpp` → unbalanced parentheses.
4. A function duplicated into the top of `history_view_media_grouped.cpp` → removed.
5. A function body in `history.cpp` trapped inside a `/*LOG(...)*/` comment → restored.
6. `intro_start.h` deleted by AyuGram but still included by its `.cpp` → restored from
   upstream and added to CMake.
7. Submodule gitlinks pointed at commits that did not exist on any remote → repointed at
   the team forks.

## Syncing upstream again

Upstream moves every one or two releases — do not let the gap grow. The procedure:

```bash
git fetch upstream
git switch -c sync/v7.x.x
git merge v7.x.x
# resolve conflicts → build → regression test → merge back
```

Conflicts concentrate in `history/` (26), `settings/` (10), `info/` (8) and `boxes/` (7).
Upstream refactors the contact list, the settings framework and message rendering most
often.
