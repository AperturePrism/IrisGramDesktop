# IrisGram

<p align="center">
  <img src=".github/IrisGram.png" width="180" alt="IrisGram">
</p>

**IrisGram** is AperturePrism's Telegram desktop client — a fork of [AyuGram](https://github.com/AyuGram/AyuGramDesktop) rebased onto upstream Telegram Desktop **v7.5.2**.

We keep AyuGram's feature set (ghost mode, anti-recall, message history, filters, translator, streamer mode, and more) while staying current with official Telegram Desktop so that upstream security fixes and platform changes land with a manageable merge.

English | [ 简体中文 ](README-CN.md)

## Features

Inherited from AyuGram:

- Full ghost mode (flexible)
- Messages history
- Anti-recall
- Font customization
- Streamer mode
- Local Telegram Premium
- Translator
- Media preview & quick reaction on force click (macOS)
- Enhanced appearance

## Status

| Item | State |
|---|---|
| Upstream sync | ✅ merged official v7.5.2 |
| Source conflicts | ✅ 91 resolved, 0 remaining |
| Submodules | ✅ 39 initialized; `lib_ui` / `codegen` forks hosted on GitHub |
| Rebrand | ✅ app name, bundle id, packaging metadata, UI strings |
| macOS / Windows CI | ✅ building and publishing (macOS is a universal Intel + Apple Silicon binary) |
| Feature regression testing | ⏳ in progress |

This is a **work in progress**. Expect rough edges.

See [`docs/STATUS.md`](docs/STATUS.md) for the full project status, or
[`docs/STATUS-EN.md`](docs/STATUS-EN.md) for the English version.

## Repositories

| Repository | Purpose |
|---|---|
| [`AperturePrism/IrisGramDesktop`](https://github.com/AperturePrism/IrisGramDesktop) | Main repository |
| [`AperturePrism/irisgram-lib_ui`](https://github.com/AperturePrism/irisgram-lib_ui) | `lib_ui` fork (upstream + AyuGram changes) |
| [`AperturePrism/irisgram-codegen`](https://github.com/AperturePrism/irisgram-codegen) | `codegen` fork (upstream + AyuGram changes) |
| [`AperturePrism/IrisGramResources`](https://github.com/AperturePrism/IrisGramResources) | Runtime resources: interface translations and remote config |
| [`AperturePrism/IrisGramAndroid`](https://github.com/AperturePrism/IrisGramAndroid) | Android fork |

All of them are public, as required by the GPL.

## Branches

```
sync/v7.5.2   ← working branch: AyuGram + official v7.5.2 + IrisGram branding
main          ← AyuGram baseline (7.2.9), kept for reference
```

## Downloads

Full builds are attached to every GitHub release, alongside the update packages:

- `IrisGram-<version>-macOS.zip` — unzip to get `IrisGram.app`
- `IrisGram-<version>-Windows.zip` — unzip and run `IrisGram.exe`

Releases: <https://github.com/AperturePrism/IrisGramDesktop/releases>

## Building

### macOS

```bash
brew install git automake libtool cmake wget pkg-config gnu-tar ninja nasm meson

git clone --recursive https://github.com/AperturePrism/IrisGramDesktop.git
cd IrisGramDesktop

# Build all dependency libraries (~35GB, takes a while).
Telegram/build/prepare/mac.sh

cmake -S . -B out -G Ninja \
  -D TDESKTOP_API_ID=your_api_id \
  -D TDESKTOP_API_HASH=your_api_hash

cmake --build out
```

Get `api_id` / `api_hash` from [my.telegram.org/apps](https://my.telegram.org/apps). Create an app; the credentials are shown under **App configuration**.

### Windows & Linux

See the upstream guides in [`docs/`](docs): `building-win.md`, `building-linux.md`.

### Continuous integration

`.github/workflows/macos-build.yml` builds on every push to `sync/**`. API credentials are read from the `TDESKTOP_API_ID` / `TDESKTOP_API_HASH` repository secrets.

To pull compile errors out of a run:

```bash
./scripts/ci-errors.sh            # latest run
./scripts/ci-errors.sh <run-id>   # specific run
./scripts/ci-errors.sh --list     # list runs
```

## Known limitations

- **Auto-update uses IrisGram's GitHub releases.** Clients read the feed at `https://github.com/AperturePrism/IrisGramDesktop/releases/latest/download/current6` and verify packages against IrisGram's own signing keys. Publishing a release needs the `IRISGRAM_UPDATE_KEY` repository secret and a `v*` tag; pushing the tag runs `.github/workflows/release.yml`, which builds both platforms, packs the update files and publishes the release with the `current6` feed and the full app zips.
- **Naming inside the code is unchanged.** The `ayu/` directory, `ayu_*` symbols and `ayu_*` language keys keep their original names to keep upstream merges small. Only user-visible strings say IrisGram.

Regenerate the icon set after a logo change:

```bash
./scripts/make-icons.sh path/to/logo.png
```

## Credits

### Telegram clients

- [Telegram Desktop](https://github.com/telegramdesktop/tdesktop) — the upstream this project tracks
- [AyuGram](https://github.com/AyuGram/AyuGramDesktop) — the feature set and fork this project starts from
- [Kotatogram](https://github.com/kotatogram/kotatogram-desktop)
- [64Gram](https://github.com/TDesktop-x64/tdesktop)
- [Forkgram](https://github.com/forkgram/tdesktop)

### Libraries used

- [JSON for Modern C++](https://github.com/nlohmann/json)
- [SQLite](https://github.com/sqlite/sqlite)
- [sqlite_orm](https://github.com/fnc12/sqlite_orm)
- [androidx sources](https://github.com/androidx/androidx)

### Icons

- [Solar Icon Set](https://www.figma.com/community/file/1166831539721848736)

## License

GPL-3.0, same as Telegram Desktop and AyuGram. See [LICENSE](LICENSE) and [LEGAL](LEGAL).
