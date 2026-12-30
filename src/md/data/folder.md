# A folder as a panel shows it

`Folder` (`src/folder.fm`) holds a listing, its order, the rows shown (filter, hidden files) and the selection with
its cursor. It has no interface.

## Decisions

- **One listing, one arena.** `fs.list` gives one array of `Entry` with the names in one arena.
- **Selection uses Trame's virtual selection.** The active generation stores selection as spans over selectable ranks.
  Lists, columns and grids share one selection. A selection snapshot retains its spans and borrows immutable row
  storage. Retain the row generation until the worker has materialized the selected IDs.
- **Selection follows identities.** Project the selection, cursor, Shift anchor and Ctrl+Shift base on the worker.
  Run standalone model tests on workers too. A previous headless window can mark the test runner as an interface
  thread for its lifetime. Trame refuses a projection there even after that window closes.
  A stale projection leaves the visible generation intact. Reproject against the current selection without rereading
  the disk.
- **Batch merges use the same projection.** Keep the cursor in the old row coordinates until projection resolves
  its identity. Rebuild the reverse row index from the merged order before publishing the new generation.
- **A folded group's title cannot be selected.** The row index excludes it from selectable ranks.
- **Tree topology is derived once per refilter** (`tree_depths`, `tree_parents`, `tree_ends`, `tree_places`,
  `tree_kids`, `tree_roots`), matching `ui.tree_derive`. A frame reads them in O(1) for indent guides, active-branch
  highlighting, WAI-ARIA `Right` / `Left` navigation, and `Tree_Item` accessibility without scanning names per frame.
- **The rectangle feeds the same model.** Its base is the set of ids at the press; it sets the rows it touches and
  moves the cursor. When it ends, the anchor is dropped: a Shift range after it starts from the cursor, over what the
  rectangle selected.
- **The worker prepares, the interface swaps.** The worker sorts and filters the listing with a copy of the tab's
  settings (`folder_view_copy`, `folder_prepare`). `load_done` swaps the prepared arrays in (`folder_take`) and only puts
  the cursor back by name; the selection is ids and stays. The interface's thread never sorts 100 000 entries.
- **A serial per read.** `tab_load` gives a task to the workers; `load_done` gives the listing to the tab only if it is
  the read the tab waits for (`serial`). A new search filter cancels the old walk at its next cancellation check.
  A blocked system read can still finish later; its result is dropped.
- **Reserve final delivery before starting work.** A full interface queue cannot strand a folder read, selection
  calculation or batch dialog. If admission fails, retire the request and its staged selection. Detach the
  interface's references before closing the queue or dropping queued work.
- **One fixed-row source for both layouts.** Prepare the row identities, selection flags and reverse index with the
  listing. Keep the last accepted source if preparation fails. The list adopts the source outside its build scope.
  The grid groups those same identities by its current width, so resizing cannot rebuild a row index. The folder
  keeps the selection and hands the list only its cursor. Keep folded group titles non-selectable.
- **Details use separate heights for group titles and file rows.** The worker prepares the groups. Details reserve
  title space only at a group boundary, and reserve no file space for a folded group. Grids omit folded titles while
  keeping the same item IDs and uniform card heights.
- **Keep the visible generation alive.** A prepared folder owns its immutable row generation. The list borrows it
  until replacement. Readers and selection workers retain it independently of the visible folder.
- **View changes reuse the listing.** The worker borrows the immutable input of the accepted read. Typing, sorting,
  grouping and folding prepare rows without walking the disk again. A new read takes precedence over old data.
- **Publish search progress as prepared snapshots.** Publish the first batch and then wait until the accumulated
  entry count doubles. Each walk has one slot for a prepared snapshot with fixed rows. A wake tells the interface
  to check the slot. The worker does not need queue space to continue walking. Keep a live selection or Shift base
  on the current generation until the final result, so missing entries in an incomplete walk do not prune it.
- **Job results follow the listing.** The serial job worker indexes the folders a job touched and packs its successful
  paths for shared use by history and destination reads. The folder reader resolves the paths against its prepared
  rows, in job order. It hands over the selection, cursor and summary with the listing. A newer read can use the same
  request, but only the accepted read consumes it. Navigation discards the request. The serial worker disposes of
  prepared listings that a read replaced or that the tab no longer needs.
- **Refresh keeps the selected subset.** The reader captures the live selection in constant time. Job results can
  supply a new selection; a read uses the live subset if the request has no visible result. Command-line reveals
  use the same worker path, with an ordered batch of names retained until an accepted read.
  A selection gesture after submission takes precedence over staged names and job results.
- **Repeated inversions cancel in pairs.** One worker computes the complement for a given row generation and selection version.
  Until the reply arrives, the tab records whether the number of commands is odd. An even count preserves the cursor,
  anchor and selection. A selection change, a new listing or a move to another window invalidates the old request.
- **Large actions use retained snapshots.** File jobs materialize paths on the serial worker. Confirmation retains the
  original selection. A selection change or tab closure cannot retarget the operation. Worker summaries and facet
  counts feed the inspector, footer and filters. Commands whose UI or platform interface still processes every item
  are limited to a fixed number of targets.
- **Emptying the trash.** Take display names from the retained listing. On Windows, the storage name does not identify
  the file to the user. Trame lists multiple targets, but omits a list for a single target. Include that name in
  the confirmation text. The delete job uses the same snapshot after confirmation.
- **Edits in order.** The changes the interface makes itself (a rename, a new folder or file, a batch rename, their undo
  and redo) go to one worker of their own (`app.edit_pool`, one thread), so they are done in the order asked. The
  interface keeps what it shows until the answer: the rename's field stays open.
- **An archive.** Whether the folder is in an archive (`Tab.in_archive`) is read on a worker: what writes is refused at
  once.
