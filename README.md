<p align="center"><img src="assets/logo_128.png" width="96" alt="classeur logo"></p>

<h1 align="center">classeur</h1>

<p align="center"><b>File manager</b></p>

classeur shows your folders in tabs and panels, and does everything from the keyboard: a command palette, a filter as
you type, the path typed or clicked.

**Mac (Apple Silicon, macOS 13 or later):** Download the DMG and its `.sha256` file from the [latest release](https://github.com/sachahjkl/classeur/releases/latest).
In Terminal, run `shasum -a 256` followed by the DMG path. Compare the result with the hash in the `.sha256` file.
If the checksum matches, open the DMG and drag Classeur to Applications. To update, replace the existing app.
The app has an ad hoc signature. Apple has not notarized it. macOS can block the first launch.
See [Finder integration](docs/development.md#apple-silicon).

Classeur uses [Formula](https://github.com/sachahjkl/formula) on
[Trame](https://github.com/sachahjkl/trame), and its model is [File Pilot](https://filepilot.tech).

![classeur's window](site/screenshots/main.png)

## Why, and where it comes from

Plainly: classeur is a clean-room reimplementation, strongly inspired by [File Pilot](https://filepilot.tech). File Pilot is
a closed-source file manager for Windows; we have no access to its code, and none of it is here. What classeur copies is
what anyone can see: its layout, its keys, its behaviour, studied from its site, its release notes and its use.

It exists because Linux has, to my mind, no good native and fast file manager: one that opens a folder of 100 000 files
without a wait, does everything from the keyboard, and stays out of the way. classeur tries to fill that gap. It runs on
Windows too, but Linux is the reason.

classeur is not affiliated with File Pilot or its authors. If you are on Windows and want the original, use
[File Pilot](https://filepilot.tech).

Its site: [classeur.froment.software](https://classeur.froment.software/).

## Features

- **Fast**: a folder is read on worker threads with the system's fastest calls, and only the rows in view are built. The
  window never waits for the disk.
- **Tabs and panels**: drag a tab along its row, to another panel or to a new one.
  Use the chevron beside the window controls to search all open tabs in this window.
  The next start restores the session. A second `classeur <folder>` opens a tab.
- **Path bar**: click a folder name to open it. Click the separator after it to choose a subfolder.
  The last separator lists subfolders of the current folder. Middle-click a name to open it in a new tab.
- **Toolbar**: hover over a button to see its active shortcut. The navigation buttons also show the destination.
- **Zoom** (Ctrl+wheel): the details, the names alone, the names in columns, then cards with thumbnails, ever larger.
- **GoTo** (Ctrl+G) and the path field (Ctrl+L, or click empty space in the path bar): a path completed as you type, or a few
  letters of any file or folder below the current one, at any depth, of a recent folder, a bookmark, a place.
- **Search** (Ctrl+Shift+F): every file under a folder, flattened, filtered by a few letters in order (fuzzy). The types'
  popup keeps files or folders alone, or some extensions.
- **Batch rename** (F2 on several items): a pattern with numbers, dates and ids, find and replace, the case, the names
  from the clipboard.
- **Undo and redo** (Ctrl+Z, Ctrl+Y): renames, new folders and files, copies, moves, the trash.
- **Drag and drop**: drag files and folders between applications. The preview shows the item name and icon.
  For multiple items, it also shows the count. Drop files onto folders, lists, tabs or the sidebar.
- **Copy, cut, paste, trash** in a queue of jobs with their progress; a cut is a move for the other file managers too.
- **ZIP**: select one or more archives and right-click. Choose **Extract here** to unpack each ZIP beside its source.
  Choose **Extract to `*/`** for one folder per archive, or **Extract to…** for a shared folder.
  **Test archives** checks the contents without writing files. Double-click a ZIP to browse it.
  In an open ZIP, use the bottom toolbar or right-click. **Extract all…** includes the entire archive.
  **Extract selection…** preserves subfolders relative to the folder on screen.
  To compress a selection, choose the suggested ZIP name or **Add to archive…**.
  Choose **Create new archive** to set the name, destination and optional comment. You can verify the ZIP before saving it.
  To update an existing ZIP, choose **Add or replace files** or **Replace existing files only**.
  Both modes preserve the archive comment and copy unchanged entries without recompressing them.
  Classeur checks the original and the new ZIP before replacing the file.
  Updates support ZIP32 with stored or Deflate entries. Classeur refuses encrypted, self-extracting and ZIP64 archives
  and entries with data descriptors.

  **Auto** uses Deflate only when it saves space. **Store** skips compression.
  **Fast**, **Normal** and **Maximum** set the Deflate search effort.
  Keep the selected folders, start at their contents, or store only file names.
  To exclude names, enter patterns separated by semicolons, for example `*.tmp;cache;log-?.txt`.
  Each pattern matches a file or folder name at any depth. You can also skip hidden files and folders.

  The footer shows progress and the result, even for a quick operation. Click the status to cancel or retry a job.
- **Folder sizes**: what each folder holds all the way down, its folders, files and bytes, measured as you look.
- **Command palette** (Ctrl+K, or the "…" menu): every action found by typing, the last ones first, under their groups; resizable
  by its corner. **Settings** (Ctrl+,): a page per subject, searched, the themes as cards. The menus are searched by
  typing too, each line with its icon; "Open with", a terminal here (F4) or in the folder under the cursor (Shift+F4).
- **Sidebar groups**: click a heading to open its page. Middle-click to open a new tab.
  Use the chevron to collapse the group. Select **New group** to collect folder shortcuts.
  Removing a shortcut or its group keeps the files in place. Press F6 to reach the sidebar.
- **Storage** on macOS shows the startup disk and mounted volumes by their Finder names. Double-click a volume to open it.
  Select **Volume Info** for the file system, capacity and mount point. You can unmount a verified local volume.
- **Network** on macOS lists recognized SMB and NFS shares. Enter `smb://server/share` or `nfs://server/export` in the path bar.
  For an unmounted NFS share, enter the export root. Only explicit navigation can ask macOS to connect.
- **This PC** on Linux and Windows groups partitions by disk. Select the information icon for the file system, capacity, mount point and identifiers.
  Double-click a mounted volume to open it. On Linux, enable the UDisks2 service for disk discovery and mount actions.
  Classeur uses the system D-Bus directly. Without the service, you can still browse mounted folders.
- **The trash** opens as a folder: put back what it holds, or empty it.
  On macOS, Classeur can put back an item if it recorded the move during this session and the item still matches.
  If a name is taken, keep both items or skip the restore.
- **The inspector** (Space): the picture with its own size, the text in its language's colours, the folder's rows to
  open, a summary of several items. For complete `.json` files up to 64 KiB, press F6 to focus the tree.
  Use Up and Down to move, Right to expand and Left to collapse. Click an ancestor in the path to return to it.
  Press Escape to return to the file list. Invalid or incomplete JSON stays in the text preview.
- **Image previews**: Classeur reads PNG, JPEG, BMP, GIF, WebP and SVG directly. Other formats such as AVIF,
  HEIC, TIFF, JXL and ICO need a system thumbnailer for the grid and the inspector. On Linux, install a
  thumbnailer such as `glycin-thumbnailer`. If none handles the image, the inspector shows its MIME type.
- **Panes and dialogs where you want them**: the sidebar, the inspector and each dialog (GoTo, batch rename, the
  settings, the palette, a question) can float inside the window, open in a window of their own, or dock to the left,
  the right or the bottom. To move or close a docked pane, right-click an unused spot along its top edge.
  In the sidebar, right-click the top of the search icon.
  classeur remembers where each one was, its size, and whether the sidebar and the inspector were open.
- **The system's icons**: the desktop's icon theme on Linux, the shell's on Windows.
- **Watched folders**: a change made by any program shows at once.
- **The default file manager, if you want**: a box of the install (and of the settings' Installation page) makes
  classeur open the folders other programs open. On Windows, folders, drives and Win+E open in classeur in place of
  File Explorer. The box shows what the system does, and unticked, it gives the former file manager back.

| | |
|---|---|
| ![Two panels](site/screenshots/panels.png) | ![Go to folder](site/screenshots/goto.png) |
| The grid beside the details | Go to folder |
| ![Batch rename](site/screenshots/batch.png) | ![The search](site/screenshots/search.png) |
| Batch rename | The search of a whole folder |
| ![The palette](site/screenshots/palette.png) | ![Settings](site/screenshots/options.png) |
| The command palette | Settings |

What comes next is in [ROADMAP.md](ROADMAP.md). Why the program has its shape is in [src/md](src/md/README.md).

## Keys

| Key | |
|---|---|
| Enter, double click | open |
| Ctrl+click, Shift+click, Ctrl+Shift+click | the item toggled; the range from the last one clicked; the range added |
| Shift+arrows, Ctrl+arrows, Ctrl+Space | the range to the cursor; the cursor alone; the item at the cursor toggled |
| Ctrl+A, Ctrl+Shift+A, Escape | select all; select none; several items: the cursor's alone |
| Backspace, Alt+Up | the parent folder |
| Alt+Left, Alt+Right, the mouse's side buttons | back, forward |
| Ctrl+G | GoTo |
| Ctrl+L | type a path |
| Ctrl+F | filter |
| Ctrl+Shift+F | search every folder below |
| Ctrl+wheel, Ctrl+=, Ctrl+- | zoom: details, names, columns, cards |
| Space | the inspector |
| Ctrl+, | settings |
| Ctrl+D | bookmark the folder |
| Ctrl+T, Ctrl+W, Ctrl+Shift+T | new tab, close it, open it again |
| Ctrl+Enter | the folder in a new tab |
| Ctrl+Shift+D | a new panel |
| F6, Ctrl+Shift+F6 | the keyboard to the next stop, the one before: the sidebar, each panel, the inspector |
| F2 | rename (several items: batch rename) |
| Ctrl+Shift+N, Ctrl+Alt+N | new folder, new file |
| Ctrl+Z, Ctrl+Y | undo, redo |
| F4 | a terminal here |
| Ctrl+H | hidden files |
| Ctrl+K, Ctrl+Shift+P | the command palette |
| F1 | every key, by group |

## Documentation

- [Configuration](docs/configuration.md): every preference.
- [Architecture](docs/architecture.md): the packages, the threads, the files and the tests.
- [Intent](src/md/README.md): why the code has its shape, the decisions and the refused alternatives.
- [Development](docs/development.md): building, testing, `classeurtool`.

## Build

```sh
git clone --recurse-submodules https://github.com/sachahjkl/classeur && cd classeur
nix develop
./build.sh release      # build/classeur
```

Every step of the project is a command of `tools/classeurtool`: see [docs/development.md](docs/development.md).

## Licence

MIT, see [LICENSE](LICENSE). The icons of files are the system's (the icon theme on Linux, the shell's on Windows); the
buttons' icons are [Lucide](https://lucide.dev)'s, ISC.
