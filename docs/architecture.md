# Architecture

classeur is one process and one window. The interface is built again at every frame from the program's data (trame
is immediate-mode); the data changes only on the interface's thread. This page is the map of the code; the reasons behind
it (the decisions, the refused alternatives, the subtle points) are in [src/md](../src/md/README.md).

## Packages and files

The inspector (`src/inspector.fm`, `src/inspector_json.fm`) reads at most 64 KiB plus one byte.
The file worker transfers complete JSON text to Trame with `ui.json_parse_owned`.
The inspector attaches the document with `ui.json_attach`. Trame queues branch changes behind the active update.
Changing the selection cancels both the file read and the JSON inspector.
The frame reads visible rows and follows parent indices for the selected path.

| Where | What |
|---|---|
| `src/fs/` | The file system, the same interface on every system. `list` reads a folder into a `Listing` (one array of `Entry`, the names in one arena). Linux: `getdents64` into 64 KB, then one `statx` per entry relative to the folder's descriptor. Windows: `FindFirstFileExW` with the basic level and large fetches (no call per file). `stat`, `space`, `volumes`, the operations (`copy_file`, `copy_link`, `rename` that never replaces, `make_folder`, `remove`, `trash`, `free_name`), the paths (`clean`, `join`, `parent`, `base`, `crumbs`), the devices of the network (`network_devices`, `dns_parse`) and the natural sort (`name_compare`: digits by value, case and Latin accents ignored, so it is kept over the toolkit's `ascii.compare_natural`, which ignores only the ASCII case; `sort_order`: a stable merge sort of indices). |
| `src/folder.fm` | A folder as a panel shows it: the listing, its order, the rows shown (filter, hidden files), the selection (the toolkit's `Item_Selection` over the rows' ids, the hashes of their names, so that it survives a sort, a filter or a new listing) and its cursor. No interface. |
| `src/tab.fm` | Tabs (a path, its history, a `Folder`, the fields of the toolbar) and panels (tabs, one active). Reading a folder: `tab_load` gives a task to the workers; `load_done` (through `ui.post`) gives the listing to the tab only if it is the read the tab waits for (`serial`). The worker also sorts and filters the listing with a copy of the tab's settings (`folder_view_copy`, `folder_prepare`); `load_done` swaps the prepared arrays in (`folder_take`) and only puts the selection and the cursor back by name. |
| `src/jobs.fm` | One thread runs jobs in order, including ZIP compression and extraction. `tasks.Operations` keeps progress and recent results across panels. Retry replaces the previous attempt. |
| `src/dialogs.fm` | The name-taken question and the delete-for-good confirmation. |
| `src/watcher.fm` | The folders of the tabs, watched on a thread (the toolkit's `fsx.Watch`: inotify, change notifications on Windows); a change reads the tab again. |
| `src/commands.fm` | The table of every command: id, title, icon, keys, whether its keys work while a text field has the keyboard, the arguments the palette asks. The keyboard (`commands_keys`), the palette and the menus read it. |
| `src/actions.fm` | What the commands do, and the rename in place. |
| `src/palette.fm` | The command palette (the toolkit's `ui.Command_Palette`): the commands source's table, the settings source, the choice, the sheet of the keys. The person's keys and aliases are the toolkit's (`ui.Keymap`, its recorder). |
| `src/palette_sources.fm` | The palette's own sources: `@` the tabs, `/` the folders (listed on the workers, answered in an arena of their own). |
| `src/menu.fm` | Entry and folder context menus. Toolbar menus follow their button. The window menu lists tabs by panel. |
| `src/crumbs.fm`, `src/crumb_menu.fm` | Folder and separator targets. A worker reads and sorts the subfolders. The popup builds only visible rows. |
| `src/view.fm` | The window: the top row (the sidebar's head, each panel's tabs as wide as the panel under them, from the last frame's boxes; the window's buttons), then the views' frame (`ui.views_frame`) around the panels; the keys of the commands and of the selection. |
| `src/views.fm` | The views (trame's `ui.Views`, `app.views`): the sidebar, inspector, GoTo, name-taken question and batch rename. The view state is in `<state>/FromentSoftware/Classeur/views.txt`. |
| `src/settings_view.fm` | The Settings tab and its preference page. |
| `src/view_panel.fm` | A panel: toolbar (back, forward, up, history, lock, bookmark, the crumbs or the typed path, the panel's menu), the columns' header, the virtual list (a box per row, the measures of folders), the footer (the filter, the counts). |
| `src/sidebar.fm`, `src/groups*.fm` | The sidebar, its built-in sections and the profile's shortcut groups. |
| `src/icons.fm` | The sidebar and file views share system icons. Linux caches theme icons by type or special location. Windows caches each path separately because Shell overlays can differ. |
| `src/measure.fm` | Folder measures (folders, files, bytes all the way down) on a pool of their own. |
| `src/thumbs.fm` | Two workers make grid thumbnails with `ui.file_thumbnail_make`. On Linux they check the desktop cache before decoding even small photos. Trame decodes JPEGs at reduced resolution when possible. The grid uses a 400-entry budget and protects visible cards. It skips stale requests before work starts. Tests disable the system cache unless they supply their own XDG folders. |
| `src/goto.fm`, `src/deep_find.fm` | GoTo and the path field's rows (`goto_rows`): a path's entries, the places, and every entry below the current folder. The tree is walked on a worker into a `Deep_Index`, each text is matched on a worker, the best rows posted (`deep_rows`). |
| `src/inspector.fm` | Workers read the selected file or folder and its properties. The inspector decodes supported images locally. For other image formats, PDF pages and video frames, it requests a 1024-pixel system thumbnail. Only a confirmed missing image thumbnailer triggers the MIME message. |
| `src/places.fm`, `src/group_page.fm` | A worker reads known folders and shares. Group pages show shortcuts at the tab's zoom level. |
| `src/storage.fm`, `src/storage_page.fm` | A separate worker reads disks and free space for This PC. The page shows partitions by disk. |
| `src/integration.fm` | classeur on the desktop (trame's `desktop` and `setup`): the identity, the install's boxes (`SETUP_CHOICES`: on the PATH; the default file manager, which on Windows also takes Win+E), each tied to its part so that it shows what the system has. The settings' menu and session switches are the toolkit's (`prefs_page.install_follow`, which applies them to the installed copy and keeps the install's own parts as it left them). |
| `src/network.fm` | The devices of the network that share files, searched on a worker (`fs.network_devices`: one query of multicast DNS for the file services, and on Windows the network neighbourhood) when the Network section shows or opens, and by Find network devices. |
| `src/format.fm` | Sizes, dates (local time zone), types and icons of entries. |
| `src/app.fm` | The App, its window (`app_open`, `app_frame`, `app_close`: the tests drive the same procedures), the theme. |

## Threads

- The interface's thread owns every `App`, `Panel`, `Tab` and `Folder`.
- The workers (`tasks.Pool`s of trame's `trame:tasks`: `app.pool` grows while a read of a share hangs, the
  thumbnails' runs the newest first, an urgent task before the rest) run tasks: a task gets what it needs as a copy (a path), makes its result in memory of its own, and
  posts it with `ui.post(&app.main.state, proc, data)`. The procedure runs at the start of the next build, on the
  interface's thread, and frees the task.
- A read that is no longer wanted (the tab went elsewhere) still runs; its result is dropped because its `serial` is
  old.
- The changes to files the interface makes itself (a rename, a new folder or file, a batch rename, the undo and redo of
  these) go to a worker of their own (`app.edit_pool`, one thread: `edit_submit`), so they are done in the order asked.
  The interface keeps what it shows until the answer (the rename's field stays open). The places of the sidebar, a
  share's folder and the share a tab's folder is under (its title, its first crumb) are read on the workers too, and so
  is whether the folder is in an archive (`Tab.in_archive`: what writes is refused at once, what opens as a folder).
- A thumbnailer the system runs for an image, PDF or video (`desktop.thumbnail`) runs on a worker, which waits for it (at
  most 30 seconds): the grid's on the thumbnails' pool, the inspector's on the workers.
- A program started (the system's application for a file, Open with, a terminal) is a task of the workers (`launch`):
  a failure comes back to be said. An elevated classeur (administrator, root) starts none of them: the toolkit refuses
  (`base.restricted`), and the message says that reason, not a missing application. The files written as the window runs (the session, the layouts) are
  each a `store.Writer` (trame:store: its own thread, the latest text wins), the preferences a `config.User_Writer`.
  A startup worker prepares preferences and view state before the first host opens. A secondary window takes a prepared
  registry and sidebar groups. A worker prepares the next registry. Secondary windows keep their view state in memory.
  A separate task reads the session and layouts while the window
  shows its starting tab (`app.start_read`, src/md/features/session.md).
- The tests wait for the answers with `wait_read` (`app.answers_due`).

## The keyboard

The order in which a build reads the keys, and who has the keyboard, are in
[src/md/features/keyboard.md](../src/md/features/keyboard.md).

## Tests

`src/app_test.fm` opens the real program with no window of the system (`app_open({headless = true})`) and drives it
with trame's `testkit/session`: keys and clicks go through the event path, the workers really read a folder made
for the test, and `wait_read` makes frames until every tab has its folder.
`classeurtool shots` runs `test_shots` to capture the views that the site and README share.

## The system and the interface

The interface (`src/*.fm`) never says which system it runs on. What differs between Linux and Windows is asked of:

- `src/fs`: the file system (reading folders, statx or FindFirstFileExW, copies, renames that never replace, the trash,
  the volumes, watching, the places of the system, how names compare, what a typed path looks like), one file per
  system (`*_linux.fm`, `*_windows.fm`). The Recycle Bin of Windows is no folder: `fs.list` reads every drive's
  `$I` records into a listing whose entries carry their real paths (`Listing.trashed`; `entry_path` in the program);
- trame: the window, the input, the clipboard, drag and drop (`platform`), the icons of files, Open with, the
  terminal, the install (`desktop`, `setup`), one window per person (`instance`);
- a constant of the program's own in `src/system_<os>.fm` (`SETUP_AT_START`).

`classeurtool check` refuses `target.OS` anywhere else in `src/` (`check_systems`).
