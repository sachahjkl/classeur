# GoTo and the path field

GoTo (Ctrl+G) and the path field of a panel (Ctrl+L, or a click on the empty part of the crumbs) answer one question:
"where do I want to go?". Both give the same rows, from `goto_rows`. GoTo is a dialog; the path field shows its rows in a
list that drops down under it, in the panel's toolbar. A click on the toolbar never opens a dialog over the panel.

## What a text finds

- **An absolute path** (`/`, `~`, a drive): the entries of the folder it names so far, found by the letters after its last
  separator. Folders and files. Tab completes the path to the row chosen.
- **Anything else**: the recent folders, the bookmarks and the places whose path has the letters, then every file and
  folder **below the current folder, at any depth**, ranked by `trame:filesearch` (fff-search): typo-tolerant fuzzy
  matching and LMDB frecency.
  - A relative path that exists is placed first, even before the initial scan finishes.
  - Entries under a hidden folder (its name starts with a dot) are left out unless hidden files are shown or the text
    starts with a dot.

Enter goes to the row chosen; a file's row opens its folder with the file at the cursor (`tab_go`). Opening a file also
records it in the shared frecency store (`ui.palette_files_opened`).

## Absolute-path completion

The read pool lists and ranks the entries. It also checks for an exact name before it filters hidden entries.
Keep one directory warm on the workers while the person edits its last component. Reopening either field invalidates it.
While a read or match for that directory is pending, the field asks for the latest text after the reply.
A different directory can start its own read so a slow share does not hold up local completion.

The interface indexes the ranked rows directly. It shows a reply only for the current directory, suffix and
hidden-file setting. A refused request never sets the pending state. An edit resets row selection, and Enter
uses the current text if no matching reply is ready. Keep directory and result disposal on workers, including
the shutdown worker after it joins the read pool and discards its closed replies.

Both fields process edits before selection, Tab and Enter. A single event poll can deliver new text and a key.
If the new query has no reply yet, Tab must not complete it from a previous row.

## Why `trame:filesearch`, and where the index lives

The command palette owns the folder index. GoTo and the address bar borrow it for their own searches.
Trame opens and closes it on workers through `ui.palette_files_root`. A root change invalidates pending matches.
Only show results for the current text and hidden-file setting. Otherwise Enter can open a result from the previous query.

- Page Up and Page Down select a result just as the arrow keys do. Enter respects that selection even for a complete path.
- Tab adds a separator only to folders. A completed file stays a valid path for Enter.
- In normal runs, the index runs with `watch = true` and shares the vendor frecency store
  (`<data>/FromentSoftware/filesearch`) so files opened in `classeur` rank higher across the suite. Because the
  watcher keeps the index live, reopening GoTo in the same folder reuses the warm index instead of rescanning.
- Headless (tests), `watch` is off and `frecency_dir` is empty so tests never touch the person's database and shut down
  deterministically; reopening GoTo resets the index so newly created fixture files are picked up.
- Only one match is in flight; stale answers are dropped (`serial`). While the initial scan runs, a short timer wakes
  the frame to re-query as entries arrive.

Refused: a custom `fs.walk` + per-keystroke linear fuzzy scan over 400 000 entries (no typo tolerance, no frecency, no
live watcher, full re-walk on every GoTo open).
