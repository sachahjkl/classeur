# classeur: intent

Settings belong to the same workspace as the file panels. Use the panels' small corner radius,
flat surfaces and checkboxes. Keep the person's finish and rounding choices. Files and Opening come first.
Each window has one live Settings tab. Its entry points bring it to the active panel.
The tab has no location, so file commands cannot act on it. Close or go back to return to the
previous tab with its history and selection intact. Settings never enter sessions, layouts or closed-tab history.
Leave the Settings page when its last visible panel goes away or its window closes. Commit pending field edits
and cancel the remaining import rows. Moving the Settings tab between panels keeps the same page and import.

classeur is a file manager: tabs in panels, a command palette, fast search, an inspector, keyboard first. Its model is
File Pilot. This folder follows <https://srcmd.org>: it records why the code has its shape, the decisions, the refused
alternatives, the subtle points. The map of the code (packages, files, threads, tests) is
[docs/architecture.md](../../docs/architecture.md); building and testing is
[docs/development.md](../../docs/development.md); the preferences are
[docs/configuration.md](../../docs/configuration.md).

## Overview

The Nix build reads Trame directly from the store. Classeur owns its native outputs, including
the Windows runtime beside the tests. A writable copy can hide accidental writes to the dependency.

- One process per person (`trame:instance`), holding one or more windows on a shared `host.Shared` (`App_Hub`: one graphics
  device, one font atlas, one theme; see [features/windows.md](features/windows.md)). The interface is built again at
  every frame from each window's data; the data changes only on the interface's thread.
- `src/fs` is the file system with one interface on every system. The interface (`src/*.fm`) never says which system
  it runs on: `classeurtool check` refuses `target.OS` outside `src/fs` and `src/system_<os>.fm`.
- Workers (`trame:tasks` pools in `App`) do every read and write; a task gets a copy of what it needs and posts its result
  with `ui.post`. Separate pools keep slow work from blocking quick work:
  - `app.pool`: folder reads, places, shares, launches. It grows while a read of a share hangs.
  - `app.edit_pool`: one thread, the interface's own changes to files, in the order asked.
  - `app.thumb_pool`: two threads, the thumbnails the toolkit's cache asks for (newest first, a card scrolled past
    not read), the icons and the types' names.
  - the measures' pool: folders measured all the way down.
- The jobs (copy, move, trash, delete) run one at a time on a thread of their own; a name taken asks the interface and
  the job waits on a semaphore.
- Files written while the window runs (the session, the layouts) are each a `store.Writer`; the preferences are a
  `config.User_Writer`.

## State machines

- A tab's read: asked (with a `serial`), then done; an answer with an old serial is dropped.
- The initial read of the session and layouts can finish as Applied or Dropped. A refusal leaves it Unavailable.
  Keep both files unchanged while Reading or Unavailable. See [features/session.md](features/session.md).
- A job: counting, copying, asking (name taken), done or cancelled.
- Who has the keyboard (`app.keys_at`): see [features/keyboard.md](features/keyboard.md).
- A paste: asked of the clipboard, then started when the files come (a `Clipboard_Data` event).
- The undo stack: steps of (before, after) paths, undone and redone through free names.

## Subtleties

- The inspector uses Trame's image extensions to decide when to ask the system for a preview. The worker checks
  the cache and asks the system. Only a confirmed missing thumbnailer explains a failure by MIME type.
  A broken file or a failed thumbnailer needs a different remedy. A thumbnail's dimensions say nothing about
  the original image, so only a local decode supplies the dimensions in the header.

- The inspector treats a JSON prefix as text even if it parses. Only EOF within 64 KiB proves that the tree represents
  the whole file. The file worker gives Trame the complete text for a JSON document. The inspector owns the
  document after delivery. Changing files cancels both the file read and any outstanding expansion.

- The startup worker prepares preferences, view state and base paths before the first host opens. A secondary
  window copies the live profile's paths and keeps its views in memory. It does not start or wait for a worker
  to resolve these paths. The session and layouts arrive on a worker after opening ([features/session.md](features/session.md)).
- Frame callbacks submit work without taking the pool's lock. If the submission ring fills, the window hands the
  remaining requests to the pool after the frame. The clock and update status are sampled outside the build.
- A frame does no work in proportion to the number of entries: orders, counts and sizes are made when the data changes
  and kept.
- The Recycle Bin of Windows is no folder: `fs.list` reads every drive's `$I` records into a listing whose entries
  carry their real paths (`Listing.trashed`).
- A rename never replaces (`fs.rename`).
- The dates' words, units and order are the toolkit's (`trame:timefmt`), but classeur converts each date to the local time
  itself, with the time zone's region (`app.tz`): timefmt takes one offset, today's, and a file's date from the other
  side of a change of the clock (summer time) would read an hour off. timefmt then writes that wall clock with an
  offset of 0 (`format.fm`).
- The person reads the name `APP_TITLE` ("Classeur"); `APP_NAME` ("classeur") stays the technical one. The settings,
  the state and the caches are in the vendor's folder (`APP_FOLDER`, `FromentSoftware/Classeur`). `app_run` moves the
  folders of the old name there once (`platform.user_dirs_move`). The single instance's name keeps `APP_NAME`: an old and
  a new copy still find each other.
- The tests open the real program headless; they wait for the answers with `wait_read` (`app.answers_due`), never for
  a delay.
- Once a test has built a frame, its thread keeps the toolkit's interface marker. Read files for assertions on a
  fixture worker and keep the application's frames on the interface thread. Run standalone CLI checks on a fixture
  worker because they exercise commands that run without an interface.

Trame checks each consumer on every push. Its fast check builds the application tests to catch API changes
and runs the smaller file system and tool suites. Release checks still run the entire application suite.

Keep the release commit and annotated tag local until the commit passes the master checks.
The tag starts publication only when GitHub verifies its signature and it points to the build commit.
Use the tested Apple Silicon image from that exact master push, so the public DMG is the one CI installed.
Build the signing tool from the verified release commit and its Trame submodule before giving the signing action the key.
Publish all three platforms and their signed update manifests together. An existing release or draft stops publication for that tag.
Manual builds on master run their own checks without publishing. The Linux package uses Debian for its glibc baseline.
Packages copy the checked-in license and third-party notices so they can use prebuilt dependencies offline.
The archive test compares the packaged files with the source files. The macOS workflow checks the signed app's resources.
Linux CI runs `classeurtool notices --check` separately. The development shell provides Cargo and the Formula license.
The check uses Trame's native lockfile and target features even when the local build uses a prebuilt library.

The site takes its download version from the changelog. Packaging can still be in progress when master changes.
Keep the current site until Trame verifies all three downloads.
Pass the same three files to Trame for generation and browser checks. A separate check for two filename suffixes
omitted macOS and accepted links to older versions.
On macOS, the release DMG and its SHA-256 file must agree with the release metadata.
Use Trame's update worker to replace the installed app bundle. Keep the current process until the person chooses to restart.
Close all windows through the existing shutdown path. Launch the installed bundle after releasing the instance.
The app has a local signature. Explain the first launch warning before users install it.
Keep the download links in the HTML. A desktop hint can add a shortcut, but every file must remain reachable
without JavaScript. Let mobile and unknown browsers choose instead of guessing their operating system.
Keep Apple's explanation next to the first-launch warning. The signature does not establish notarization.
After a release, rebuild from the current master so a delayed notification cannot restore an older page.

## Mac installation

Keep the folder tabs in the Classeur repository. The image contains the product name and installation text.
Trame supplies the Finder layout. Keep the artwork outside the signed application.

## Trial

Classeur uses its application folder for Trame’s seven-day trial. Private windows and offscreen runs keep the licence in memory.
Expiry only changes the Licence page. Session writes and window closure stay independent of the trial.

## File Index

- [features/crumbs.md](features/crumbs.md): separate targets for folders and their subfolders.
- [features/volumes.md](features/volumes.md): the startup disk, mounted volumes and unmount checks on macOS.
- [features/shares.md](features/shares.md): explicit connections, local paths and the target of each navigation.
- [features/trash.md](features/trash.md): Finder Trash origins, item identity and restoration conflicts.
- [features/toolbar.md](features/toolbar.md): action hints, menu anchors and system icon identity.

- [features/zip.md](features/zip.md): ZIP navigation, member selection and queued operations.

- [layers.md](layers.md): how the program grew layer by layer, and the decisions of each layer (jobs, the clipboard of
  files, the trash, undo, batch rename, thumbnails), what of the file view is the toolkit's; the known gaps
- [features/keyboard.md](features/keyboard.md): the order in which a build reads the keys, the person's keys and
  aliases (the toolkit's keymap, classeur's ids), who has the keyboard, why F6 stays classeur's
- [features/groups.md](features/groups.md): sidebar groups, their identities and folder shortcuts.
- [features/folder-watch.md](features/folder-watch.md): watched locations, activation refresh and window ownership.
- [features/instance-admission.md](features/instance-admission.md): launch order, profile ownership and shutdown.
- [features/frame-persistence.md](features/frame-persistence.md): session and layout snapshots, refused saves and final writes.
- [features/prepared-file-transfers.md](features/prepared-file-transfers.md): selection snapshots, clipboard changes and drag ownership.
- [features/drop-ownership.md](features/drop-ownership.md): offer identity and the transfer of dropped files to a job.
- [features/session.md](features/session.md): the session and the layouts read on a worker at the start, the state
  machine of that read, why a late session does not replace what the person did, no write before the answer
- [features/palette.md](features/palette.md): the command palette's sources (commands, moves, settings, `@` tabs, `/`
  folders), what reads on the workers, what each choice does, the buttons go to reaches, the commands with arguments
- [features/goto.md](features/goto.md): GoTo and the path field: one set of rows, the deep search below the current
  folder (the index read on a worker, the matches on a worker, the serial), why a click on the toolbar opens no dialog
- [features/windows.md](features/windows.md): in-process multi-window (`App_Hub` sharing `host.Shared`), instant tab
  extraction that moves the `^Tab` directly, preloaded graphics device at startup, and instant close (`host.host_hide`,
  cancellable mDNS discovery, direct `tasks.stop`)
- [features/debug-panels.md](features/debug-panels.md): the debug window's panels, one per part of the program that
  keeps state; acts that call the program's own procedures; a simulated failure sets the real failure's state
- [features/context-menu.md](features/context-menu.md): asynchronous system shell context-menu integration via
  `trame:desktop`'s `Context_Menu` (Windows shell extensions, Linux KIO/Nemo/Thunar actions) without delaying menu open
- [data/folder.md](data/folder.md): prepared rows, virtual selection by identity, and worker-owned folder reads.
