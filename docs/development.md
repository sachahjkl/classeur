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

## classeurtool

Every step is a command of `tools/classeurtool`, a list of the toolkit's `toolbox.Command`s (trame
`docs/toolbox.md`):

| Command | |
|---|---|
| `build [release]` | the toolkit's text library when its sources changed (Linux); Windows: what the toolkit's build makes from the Project, the resource (icon, version, manifest) and `build/classeur.com` (the console launcher, which classeur embeds); then `build/classeur` |
| `test [names]` | `src` (the whole program, no window of the system), `src/fs`, and `tools/classeurtool`; names given (`src`, `fs`, `classeurtool`): those packages alone |
| `test --build-only` | Build the application tests without running them. Run the file system and tool tests. |
| `check` | the changelog's fragments and the roadmap, the scopes, classeur's own checks (`target.OS` out of the interface), the French catalogue, the flake pin, `formula check` of the program for this system, for Windows (from Linux) or Linux `src/fs` (from Windows), and of the tool, the tests, a release build; Windows: `classeur.com version` gives classeur's output, `classeur.exe` has its icon |
| `logo` | `assets/logo*.png`, `assets/classeur.ico` (the exe's icon) and `.project/image.png`, drawn by trame's `paint` |
| `changelog new <type> <text> -subject:<subject>` / `check` / `preview` | the fragments of `changelog.d/` |
| `package`, `notes <version>`, `ship <patch\|minor\|major\|x.y.z> [--dry-run]` | a release (trame's `release.commands`) |
| `site build <site> <out>` / `check` / `card` | the site (trame's `site.command`) |
| `licence keygen` / `pubkey` / `issue` / `verify` / `secrets`, `paddle [-apply]` | classeur's licences and the shop's Paddle catalogue (Trame's `toolbox.licence_commands`, `docs/licence.md`); the product is `src/licence/product.fm`, the development pair's private half `DEV_SEED` |
| `shop` | the shop's six pages (pricing, thanks, terms, refunds, privacy, imprint) written into `site/` from `shop()` (`tools/classeurtool/shop.fm`) |
| `shots [--out folder]` | Capture the site and README screenshots in `site/screenshots/`. Use `--out` to preview them in a separate folder. |
| `timed` | the tests that measure time (`CLASSEUR_TIMED=true`): opt-in, a loaded machine fails them for nothing |

## Tests

A test of the program opens it headless and drives it as a person would (`src/app_test.fm`). Its folders are made with
`testkit.temp_folder`; it waits for the workers with `wait_read`. What a failing test left (its last frame and its box
tree) is in `build/session/<test>/`.

Run one test package:

```sh
./build/classeurtool test fs
```
