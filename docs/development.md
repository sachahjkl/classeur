# Development

## Build

```sh
git clone --recurse-submodules https://github.com/sachahjkl/classeur && cd classeur
nix develop
./build.sh            # build/classeur, debug
./build.sh release    # build/classeur, optimized
build/classeur ~/Downloads ~/Pictures
```

On Windows, install Formula and LLVM (`lld-link`). Run `build.bat`.

### Apple Silicon

Use macOS 13 or later, the Xcode Command Line Tools, and a Formula compiler
with Darwin arm64 object support. Install Rust with the `aarch64-apple-darwin` target
for Trame's native archive.

From the checkout with submodules initialized, run:

```sh
mkdir -p build
formula build tools/classeurtool --target darwin --emit obj \
  --collection trame=ext/trame/src --collection vendor=ext/trame/vendor \
  -o build/classeurtool.o
clang -arch arm64 -mmacosx-version-min=13.0 build/classeurtool.o -framework AppKit -framework QuartzCore -lobjc -o build/classeurtool
./build/classeurtool build
./build/classeur --version
./build/classeurtool test
```

The version command prints `classeur x.y.z` without opening a window. The tests run headless.

CI opens a folder at launch and reveals a file in another folder in the same debug bundle.
Trame then builds the optimized executable and tests installation from `build/macos/Classeur.dmg`.
The [Apple Silicon workflow](https://github.com/sachahjkl/classeur/actions/workflows/darwin.yml) uploads the test image.
**Mac (Apple Silicon, macOS 13 or later):** Download the DMG and its `.sha256` file from the [latest release](https://github.com/sachahjkl/classeur/releases/latest).
In Terminal, run `shasum -a 256` followed by the DMG path. Compare the result with the hash in the `.sha256` file.
If the checksum matches, open the DMG and drag Classeur to Applications. To update, replace the existing app.
The app has an ad hoc signature. Apple has not notarized it. macOS can block the first launch.
Use Finder's **Open With** menu to open folders and volumes in Classeur tabs.
If macOS sends Classeur a file, Classeur reveals it in its parent folder.

External file drops into Classeur copy the files. Classeur can browse, test, create, update and extract ZIP archives.
ZIP replacement requires the destination volume to support exchanging two entries.
Trash undo only knows the paths of items Classeur moved to the Trash during the current run.

## classeurtool

Every step is a command of `tools/classeurtool`, a list of the toolkit's `toolbox.Command`s (trame
`docs/toolbox.md`):

| Command | |
|---|---|
| `build [release]` | Build Trame's native dependencies and Classeur. On Windows, include the executable resources and console launcher. |
| `test [names]` | `src` (the whole program, no window of the system), `src/fs`, and `tools/classeurtool`; names given (`src`, `fs`, `classeurtool`): those packages alone |
| `test --build-only` | Build the application tests without running them. Run the file system and tool tests. |
| `check` | Check the changelog, roadmap, scopes, system separation, catalogues, flake pin, application and tool. On Linux, also check the Windows and Darwin sources. On macOS, also check the Windows sources. On Windows, also check Linux `src/fs`. Run the tests and a release build. On Windows, check the console launcher and executable icon. |
| `logo` | `assets/logo*.png`, `assets/classeur.ico` (the exe's icon) and `.project/image.png`, drawn by trame's `paint` |
| `changelog new <type> <text> -subject:<subject>` / `check` / `preview` | the fragments of `changelog.d/` |
| `package`, `notes <version>`, `ship <patch\|minor\|major\|x.y.z> [--dry-run]` | a release (trame's `release.commands`) |
| `notices [--check]` | Write or verify `THIRD-PARTY-NOTICES`. Requires Cargo, the locked crates for all supported targets and Formula's license. |
| `site build <site> <out>` / `check` / `card` | the site (trame's `site.command`) |
| `licence keygen` / `pubkey` / `issue` / `verify` / `secrets`, `paddle [-apply]` | classeur's licences and the shop's Paddle catalogue (Trame's `toolbox.licence_commands`, `docs/licence.md`); the product is `src/licence/product.fm`, the development pair's private half `DEV_SEED` |
| `shop` | the shop's six pages (pricing, thanks, terms, refunds, privacy, imprint) written into `site/` from `shop()` (`tools/classeurtool/shop.fm`) |
| `shots [--out folder]` | Capture the site and README screenshots in `site/screenshots/`. Use `--out` to preview them in a separate folder. |
| `timed` | the tests that measure time (`CLASSEUR_TIMED=true`): opt-in, a loaded machine fails them for nothing |

## Publish a release

1. Start on a clean `master`. Configure Git to sign commits and tags in this clone (`commit.gpgSign` and `tag.gpgSign`).
2. Run `./build/classeurtool ship patch`. This prepares the signed release commit and annotated tag locally.
   Verify both signatures with `git verify-commit HEAD` and `git verify-tag vX.Y.Z`.
3. Push only the branch: `git -c push.followTags=false push origin master`.
4. Wait for CI, Apple Silicon, Formula formatting and Pages to succeed for that exact commit on `master`.
   Pages can defer deployment until the downloads exist.
5. Use the version printed by `classeurtool ship`. Push only the verified tag:
   `git -c push.followTags=false push origin refs/tags/vX.Y.Z`.

The release job publishes the tested Apple Silicon DMG and its checksum with `update-macos-arm64.json` and
`update-macos-arm64.json.sig`. It publishes them with the Linux and Windows files in one release.

## Tests

A test of the program opens it headless and drives it as a person would (`src/app_test.fm`). Its folders are made with
`testkit.temp_folder`; it waits for the workers with `wait_read`. What a failing test left (its last frame and its box
tree) is in `build/session/<test>/`.

Run one test package:

```sh
./build/classeurtool test fs
```
