# The layers

classeur is built in layers: each layer adds to a program that works. Its model is File Pilot (filepilot.tech): copy its
behaviour where it is good, with no shame. Two constraints hold for every layer:

- A folder of 100 000 files must read and scroll without a wait.
- The program is the same on Linux and Windows.

This file keeps, per layer, the decisions that the code does not explain. The planned work is in
[ROADMAP.md](../../ROADMAP.md); the map of the code is [docs/architecture.md](../../docs/architecture.md).

## Layer 1: browse

- A folder is read on the workers (`fs.list`: getdents64 + statx on Linux, FindFirstFileExW on Windows); the answer
  comes through `ui.post`; only the last read asked counts.
- The details view is a virtual list: only the rows in view are built.
- The natural sort: digits by value, case and Latin accents ignored.
- The selection survives a sort, a filter and a refresh: it is a flag per entry, and a new listing gets it back by name.
- Backspace and Alt+Up put the cursor on the folder we came from. A typed path that names a file opens its folder with the
  file at the cursor.
- Classeur names Home, shares and the Recycle Bin. Trame fits the breadcrumb and lists hidden ancestors in a menu.
  Each destination uses its full path, since folders can share a name. The position of each visible button identifies
  its drop target even when the menu hides intervening folders. A separate gap keeps path entry available when the
  current name fills the bar. The breadcrumb fits its own width. If its buttons contribute a minimum width, the
  previous layout pushes the gap and panel menu past the panel edge. Clipping alone cannot keep them in reach.
- The site and README share the screenshots in `site/screenshots/`. Separate copies let the site keep showing an old
  interface after a refresh. `test_shots` drives Classeur headlessly with sample files. It keeps local drives, network
  names and the file owner out of the pictures and waits for transitions to finish. The gallery uses WebP at several
  widths. The home folder preview stays in PNG because Trame declares that format in the Open Graph metadata.
  A failed or filtered test can leave files from the previous run. Only a complete set from the current run can
  replace the published screenshots.

## Layer 2: change files

- **Jobs.** Copy, move, trash, delete run one at a time on a thread of their own (`src/jobs.fm`); progress is in
  atomics. A copy counts first, then copies. A cancelled copy leaves nothing. A move is a rename on its volume, else a
  copy then the source removed. A folder onto a folder merges.
  The application owns the operation. Its attempt serial identifies one worker and one conflict dialog.
  A retry keeps the operation ID and replaces the previous row after the panel finishes building.
  Never skip a destination just because the previous attempt created it. Check conflicts again.
  Keep progress and cancellation available while the panel is closed. Retire completed rows on completion,
  rather than scanning history on every frame.
  The operations menu keeps the first file name separate from the action and destination so a short width
  can still show the file. Only a transfer in progress needs a progress bar. Completed operations use the past tense.
  The worker runs in queue order and posts completions in that order. The active jobs form the tail of
  the list. Only its first job can ask a question or make progress. Read that job directly.
- **A name taken** asks (`src/dialogs.fm`): replace, skip, keep both ("name 2.ext"), the same for the next ones; the job
  waits on a semaphore for the answer. Pasted into the folder it comes from, a copy keeps both without asking.
- **The clipboard of files.** A cut is a move for every file manager: trame's `files_cut` writes
  `x-special/gnome-copied-files`, `application/x-kde-cutselection` and Windows' `Preferred DropEffect`. A paste asks
  with `platform.clipboard_request` and starts its job when the files come: a program that holds the clipboard and does
  not answer never freezes the window.
- **The trash.** Linux: the freedesktop.org specification (home trash on its volume, else `<top>/.Trash-<uid>`, a
  `.trashinfo` taken with `O_EXCL`). Windows: the Recycle Bin. Shift+Delete deletes for good after a confirmation.
  - Trash navigation, ZIP actions and job completions use the same path from the startup worker. The path is ready
    before the first tab opens. It names the user's Trash folder on macOS and the virtual Recycle Bin on Windows.
    Trash, Restore and Delete reload tabs at that path even when a job's source and result paths are elsewhere.
  - Undo needs the item's place in the Recycle Bin, its `$R` file. On Windows, `IFileOperation` gives it to the sink of
    the delete (`PostDeleteItem`, its new item). Refused: the search of the `$I` records written since the trash began,
    by path and date. A clock or a timestamp off by a moment, or a record not yet seen, lost it now and then. The
    trash then left no undo step, and each Ctrl+Z after it undid a step older than the one the person meant.
  - An item that the shell deletes for good (a drive without a Recycle Bin) has no new item: no undo step.
- **Watching.** Changes close together come as one; a folder read again keeps its cursor and its selection.
- **The look** is File Pilot's, faithfully. No status bar: messages are toasts. The zoom goes from the details (0 %) to
  names alone (10 %), names in columns (20 %), then cards ever larger (30 % to 100 %).
- **Thumbnails** are decoded and shrunk to 256 px on a pool of their own; the 400 last used are kept. See "The
  thumbnails" below: the cache is the toolkit's now.
- **Folder measures** run on a pool of their own (2 threads), kept by path and date; a navigation drops the measures not
  started.

## Layers 3 to 6

- **Undo and redo** (`src/undo.fm`): a stack of steps, each a list of (before, after) paths. The jobs record what they
  did. History and its queued replay retain the same immutable job result. The worker prepares the source and
  destination lists from those paths before it starts a replay. Renames go through free names in two steps. What
  an undo removes goes to the trash, never deleted for good.
- **GoTo** (`src/goto.fm`): the folder a path names is read on a worker; its folders are found by the letters after the
  last separator.
- **Batch rename** (`src/batch.fm`): the problems come from the names read at the opening, never from the disk while
  typing. The `{id}` field needs a short label, not a cryptographic token. Each window seeds a generator from its
  startup timestamp. Opening the dialog uses that generator without calling the system, and previews reuse its IDs.
  F2 requests a snapshot on a worker. The dialog opens only when the interface applies the reply for the current
  tab and selection. Tests wait for the open view and its controls because input frames do not bound worker delivery.
- **Drag and drop** (`src/dnd.fm`): the places that take a drop are noted each frame. Tabs dragged and torn off at the
  window's edge (`src/tab_drag.fm`); the rectangle selection (`src/band.fm`).
- **What the toolkit now holds.** trame 0.329 took classeur's file view into its table (its
  `src/md/features/view-modes.md`). Classeur keeps its own model (tabs, groups, the tree, its look, its drag and drop),
  so its grid and its columns view stay its own, but it no longer keeps copies of what the toolkit has:
  - the rectangle is `ui.Item_Band`. `src/band.fm` adds only what the folder has and the toolkit's band does not
    know: one band for the window (`Band.tab`: the other panels' lists are left alone while it runs), the folder's menu
    on a right click in the empty part, and the selection's bytes kept row by row through `Item_Band.changed` (a count
    over the folder at each frame of a drag was refused). Escape gives the selection back (`item_band_cancel`).
    In Details and List a press on the empty part of a row (after the name's text, between the cells) waits
    (`Item_Band.pending`): past the drag threshold it is a rectangle, let go before it is a click that picks the row. A
    press on the name or the icon drags the files. A full list would otherwise have no place to start a rectangle; half
    a row of empty space stays at its end too (`Virtual_List.end_space`). A pending press is a gesture: no file is
    dragged by it, and Escape ends it. A band whose list is shown no more (`Band.frame`) does not block another tab's.
    In Columns the rectangle moves the cursor, but the view follows the pointer and does not reveal the cursor.
  - a row's box checks on its way (`check_progress`, `src/view_panel.fm`): it fills at once, at its size, and its tick is
    drawn stroke by stroke in 225 ms, gentle at both ends (a tween: an easing that tends to its end put the whole move in
    50 ms, which nobody saw). Refused: a fill that grows past its size, and a halo: the box that grows looked ugly;
    what was missing was a tick slow enough to be seen. No empty outline shows
    first, and an unchecked row gets its icon back at once: both read as a delay. A rectangle drawn over the
    rows then checks them one after the other as it reaches them. Its state is the box shown checked (the row
    selected among others), not the selection: a row selected alone shows its icon. On the active selection, a
    monochrome file or folder glyph needs contrast against the selection fill. The muted colour is for the list
    background. System images keep their colours so their file types stay recognisable.
    Only the rows built ask for it (one `ui.tween` each, by tab and row id): a row scrolled into view
    starts at its state, and no frame passes over the folder. The Animations setting off: at once.
  - a folded group's title row cannot be selected (`Folder.selectable`, given in `folder_rows`, made with the rows in
    `folder_refilter`). The row stands for a group whose files are not shown: no click, key, Select all, Invert
    selection or rectangle takes its first file, which an action would then act on unseen. The band, the clicks and
    the keys read the same rule from `Item_Rows.selectable`.
  - the keys' moves in the grid and the columns view are `ui.item_move_target` (Lines of a row's cards, Columns of a
    column's names); what a move does to the selection was already `item_selection_move`.
  - a card's name is cut by `ui.table_card_name` (its middle, its extension kept).
  - the tab strip uses the toolkit's tab face (`ui.tabs_over(.Folder, ...)`, `ui.tab_face`, `ui.tab_body`,
    `ui.tab_strip_start`, `ui.tab_line_draw`; `src/view.fm`, `src/view_panel.fm`, `src/tab_drag.fm`): fixed-width
    tabs, drags, drop zones and close buttons stay classeur's, while the Folder silhouette, concave feet, strip line,
    and hover fill come from the toolkit. Leave the top mark empty. Focus and selection change the surface, not its outline.
  - About Classeur (`Shift+F1`, `src/dialogs.fm`, `src/program_actions.fm`) uses `ui.about_modal`: the logo given
    once with `ui.set_logo` (the desktop icon's PNGs, also drawn by `ui.logo` in the title bar), version, toolkit version, licence, prioritized built-in "What's new" button (opening Settings >
    What's new), Website, Online release notes, Copy version, and Copy diagnostics (renderer adapter and theme from
    in-memory state, never blocking). Links open through `launch` so workers, elevation restrictions and headless tests
    stay unified.
  - **The inline tree (`t.tree`, `Ctrl+Shift+E`)** stays on `folder_list` and `grid_list` rather than `ui.tree_row`,
    because Details mode is a multi-column `ui.Table_Layout` with horizontal scroll sync, `Group_By` headers,
    `Item_Band` rectangle selection, File Pilot pills, system icon textures with checkboxes, Tab-cycling rename, and
    file-manager semantics (single-click selects, Enter navigates, Space opens the Inspector), and Columns mode lays out
    several items per row. It shares `ui.tree`'s design (`src/md/features/tree-view.md`): `ui.TREE_INDENT_EM` and
    `ui.TREE_CHEVRON_EM` geometry, derived topology (`tree_depths`, `tree_parents`, `tree_ends`, `tree_places`,
    `tree_kids` computed on data change in `folder_refilter`), continuous hairline indent guides with active-branch
    highlighting, an animated quarter-turn chevron (`trame:turn`), WAI-ARIA `Right` to first child and `Left` to parent,
    and `Tree` / `Tree_Item` accessibility. The sidebar stays File Pilot's reorderable sections (Recents, Bookmarks,
    Storage, Network, Places) rather than a `ui.file_tree`.
  - **Standard files and second start.** `App.files` (`prefs_page.Program_Files`) holds the config and state file paths
    once (`prefs_page.prefs_open` starts the registry); a second start encodes its activation token and folders with
    `instance.launch_encode` / `instance.launch_decode`.
- **Places that are not paths** (`src/locations.fm`): `trame:location` reads a file's URI and the network's shares
  (resolve, mount, share_root, shares). classeur keeps only `trash:///` (`fs.trash_path`), read before it asks the
  toolkit, and maps `ssh://` to `sftp://` (as gvfs does). A URI typed in the path field or GoTo skips local deep search
  and goes to `tab_go` as typed: a path test (`fs.looks_like_path`) is false for it, and the first suggestion or a join
  with the current folder would replace it. Inside a share, the path field opens with the share's URI
  (`tab_display_path`, derived from the cached `share_root` and `share_uri` with no mount I/O), and `tab_up` stops at
  the share's root rather than escaping into gvfs's mount folder.
- **Open with** (`src/menu.fm`): the toolkit's `ui.Open_With`. Its last item, "Choose an application…", opens the
  toolkit's chooser, which the toolkit builds itself. The file opens with the application chosen through `launch`
  (`Open_With.on_chosen`), as from the submenu, so the tests see it in `app.opened`.
- **One window per person** (`trame:instance` `serve_start`), the session (`src/session.fm`).
- Back and Forward come back to the row and the scroll left (`Visit`, `src/tab.fm`). A refused rename keeps its name.
- The letters typed go to the panel's filter (`no_typeahead`), not to a jump in the list.

## The thumbnails

- **The cache is the toolkit's** `ui.Thumb_Cache` (trame's `src/md/features/thumbnails.md`): only the cards built
  ask (`thumb_cache_get`), the asks leave newest first and `THUMB_THREADS` at a time, one whose card was not built for
  `ui.THUMB_STALE_FRAMES` builds is dropped before it is read, the least used go over the budget (`THUMBS_KEPT`; the
  bytes limit is that many full thumbnails, so the count decides), a texture is made at its first draw. The key is the
  file's path, size and date (`ui.thumb_key`). Classeur's own cache, with a frame counter shared with its workers for
  the stale test, was refused once the toolkit had the same rules on the interface's thread.
- **A thumbnail is made by the toolkit** (`ui.file_thumbnail_make`, the local source's rules: what `trame:image` reads is
  decoded and reduced; another type, a picture over 64 MB, or one `trame:image` cannot read gets the system's thumbnail),
  on classeur's own pool (`app.thumb_pool`), one call per ask. Classeur passes `app.system_thumbs` as its `system`: off
  headless, so a test never reads nor writes the person's cache.
- **Clear thumbnails** invalidates completed entries and their pending upgrades. Initial requests can still finish.
  Trame frees old entries in batches so the next frame never has to scan the entire cache.
- The inspector shows a PDF's first page and a frame of a video: the system's large thumbnail, said so under it
  (Trame's `desktop.thumbnail`). The inspector subscribes to a local read by path, file revision, sort order
  and preview policy. An explicit refresh also replaces the request when size and timestamp match.
  A new revision at the same path replaces the request. Leaving the single selection
  or closing the inspector cancels its subscription. The worker never holds the application.
  The inspector retains the immutable result, not a copy of every folder row. Each subscriber uploads
  its own texture. The last delivery releases the temporary pixels.
- The memory limit bounds texture use, not the number of photos worth revisiting. On Linux, workers check the
  desktop cache even for small files. A compressed JPEG can cost more to decode than its file size suggests.
  Keep the two workers and the 400-entry budget. Reuse completed work instead of increasing memory with folder size.
- A cold cache still needs a first decode. Enable Trame's native JPEG decoder for progressive files and scaled
  decoding. A grid card does not need a full-resolution camera image.

## Disks and partitions

A mount is a place to browse, not a physical disk. The sidebar must show offline partitions too.
Group the worker's snapshot by disk. Keep the system volume first within the first group so the
keyboard still reaches it directly. A device without a path is never a folder or a drop target.
Keep an unlocked encrypted filesystem with its partition. Do not list every bind mount as another disk.

Use the disk's reported capacity for its heading. Partition size and filesystem capacity can differ.
Only report free space from a mounted filesystem. Never infer free space from unmounted partitions.
The properties view follows the stable device identity across refreshes, never a borrowed string or row index.
Mounting is an explicit action through the system service. Discovery never changes the disk.
Recheck both device path and filesystem UUID before the request. Linux can reuse a device path after unplugging a disk.
The application calls only fs.volumes and fs.volume_mount. On Linux a provider returns flat block records
and accepts an opaque mount target. Only the adapter knows the UDisks2 object graph and D-Bus methods.
Linux joins the records with mountinfo in the current namespace and checks eligibility again before a change.
Tests supply a provider in memory. A replacement needs no changes to the page, the workers or the mount policy.
Do not start a helper process. The service has a minimal PATH and the data already has a typed API.
If UDisks2 is unavailable, keep the mount points from the kernel and disable mount actions.

## Known gaps

- The sessions of papier and classeur both have a shots command; papier's runs a headless sway, classeur's runs
  headless in a test. If papier moves to the headless test, nothing is left to share.
- Windows: the CI runs the tests and checks the icon and `classeur.com` there. Drags between two real windows are tested
  by hand only.
