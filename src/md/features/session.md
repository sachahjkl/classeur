# The session at the start

The desktop's ShowItems request names files, not folders. Carry the selection through the same instance
message and session restore as a normal launch. Apply it when the parent folder finishes loading. The
FileManager1 service has no window and waits on the session bus independently of the file manager.

Finder uses the window's native open queue. Take ownership of one batch and pause delivery until it finishes.
Mark startup as acted on at receipt, even if the worker has not read the paths yet. Finder never queues a transfer.
The worker checks the original paths and resolves stored spellings for tab and entry lookup.
Keep the native storage for unchanged paths. Pack changed spellings together and keep one reveal target per folder.
Keep paths in request order and advance through the results with a frame budget.
Files in one folder share a reveal target and one hidden-file decision across frame boundaries.
Reserve selection storage with the folder read so a frame does not grow a large selection table.
After a tab closes or changes location, the remaining files for that target must not reopen it or select another tab.
The batch owns its result storage. Closing abandons the current batch without walking its paths.

The session (`session.fm`: the panels and their tabs, the bookmarks, the recent folders) and the layouts
(`layouts.fm`) are two small files of the settings' folder. They come back at the start.

The order of sidebar sections belongs to the profile, not to an open folder. A move must survive
closing the window immediately. A second window that saves its placement must not restore an older
order. Verify this by reopening the same profile, not by inspecting the live list after a drag.

One process owns the user layer and its writer. Each window keeps its effective preferences and command-line overrides.
Apply each edit to the user layer when it occurs. A closing window cannot publish its own snapshot.
A new window takes the live user layer before the first frame, even when the disk write is pending.
Keep placement and view memory with the window. Only the primary window supplies the placement for the next launch.
Flush the process writer on the last close, on the shutdown worker.
An explicit `--window` process can read the profile at startup but keeps its edits in memory.

The Settings tab is transient. Save the previous location tab as active when Settings is visible.
If a panel only contains Settings, omit that panel from the session or layout.

The tab edge belongs to a panel unless a tab has an exception. Save the panel edge and location tab exceptions
with the layout. Applying an edge to the panel clears its exceptions so new tabs use the same edge.

## Group pages

The tab path identifies a location. A group URI such as `computer:///` survives history, layouts and session restore
without a file system path. Resolve the title when drawing so a rename or language change reaches every tab.
Keep the selected device in the live tab only. Devices can change between sessions.

Entering a group invalidates outstanding reads and clears the previous folder. Keeping its rows until the next
read would leave file commands active forever: a group uses the window's places and never reads a folder.

## Decision: read on a worker

The window opens at once with the start's panels: one panel, a tab for each folder of the command line, or one tab at
the home folder. Reserve a reply before admitting the task to `app.pool`. The worker reads and parses both files,
then publishes the reserved reply. The interface applies it in `start_read_done`.
Only an admitted read counts in `app.answers_due`, so tests can wait for it with `wait_read`.

Refused: a read on the interface's thread before the first frame. It was "only two small files", but the settings'
folder can be on a share. A share that does not answer blocks that read, and the window never opens.

## The state machine: `app.start_read`

- `Reading`: the task runs. The zero value, so a new `App` starts in it. Nothing of the session or of the layouts is
  written in this state (see below).
- `Applied`: the answer came and was applied. If the session had panels, they replaced the start's panels; if it had
  none (no file, a file with no tab), the start's panels stay.
- `Dropped`: the answer came after the person changed the panels or the tabs. Its panels are dropped.
- `Unavailable`: admission failed. Keep the start's panels and stop waiting for an answer. Disable writes to both
  files for this window because it never loaded them.

When the read has no file to read (headless with no session file given), `start_read_ask` goes to `Applied` at once.

### The rule: the person's first action wins

The session's panels replace the start's panels only if the person has not acted yet. Two signals say that they acted:

- The panels changed. `start_read_ask` keeps the start's panels as text (`panels_text`, the session's own format) in
  `app.start_panels`. At the answer the panels are written as text again: if the text differs, they changed. Any
  change counts: a tab opened, closed, moved, a folder entered, a sort, a zoom, a panel, a second start's folders. The
  comparison is one pass over the tabs, once.
- A key, a text, a mouse button or a finger came to the window while `Reading` (`app_input` sets `app.start_acted`). A
  filter typed, a selection, a rename begun are not in `panels_text`, and replacing the tab would lose them.

If either is true, the session's panels are dropped (`Dropped`).

Refused: apply the session over the person's changes, or merge them. A tab the person just opened, or a folder they
entered, must not vanish under them. Merging tabs gives a set of tabs that nobody chose.

A subtle case: a folder of the command line that is gone goes up to its parent when its read comes (`load_done`). If
that read comes before the session's, the session is dropped too. That is rare, and the window then shows what the
person asked for.

The rest of the answer is merged, whatever the state:

- Bookmarks: the file's first, then those the person added before the answer.
- Recent folders: those visited since the start first, then the file's, to `RECENTS_MAX`. This is the order that the
  old synchronous read gave: the start's reads put their folders in front.
- Layouts: the file's, except a name that the person saved before the answer (theirs is newer). If the person saved
  one, the merged list is written.

### The command line's folders

They keep their priority as before. If the session is applied, its panels open, then the command line's folders open in
the panel with the keyboard (`folders_show`), beside the session's tabs. With no session's panels, the start's panel
already holds them. `app.start_folders` keeps them until the answer.

### No write before the answer

Session and layout writes require an applied or dropped answer. An early save or a refused read must leave both files
as they were. A close can discard the admitted read or its reply; each path releases its own storage. The window's
place is a preference of the toolkit (`window.placement`) and is not concerned.

## Tests

`app_open`'s `start_gate` (tests only) holds the task before it reads, until the test posts the semaphore. This makes a
late answer certain: `test_session_late` acts first, checks that nothing is written, then lets the read go and checks
that the person's tabs stay.

A stopped read pool refuses admission after the window reserves a reply. The refusal test closes with a pending
layout save and checks that both files keep their original contents.
