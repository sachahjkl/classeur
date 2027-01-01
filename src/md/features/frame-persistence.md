# Session and layout persistence

A window records changes at the mutation: panel and tab structure, active location, tab view options, bookmarks,
recent folders, and saved layouts. A frame with an accepted revision does not visit the profile for persistence.
Session changes still settle before capture, and a held control postpones capture. Layouts do not debounce.

Copy a changed revision into a reusable snapshot with a fixed budget in records and bytes per frame.
If a mutation interrupts capture, restart at the new revision. Copy only persistence fields.
No pointer into the window crosses to the saver. A busy saver or a request for more storage keeps that revision pending.
The saver owns storage growth and text formatting. Each file keeps one saver, so an older write cannot finish after a newer write.
Saving a named layout is an explicit capture of the panels at the time of the command; autosaving the layout file does not recapture them.
Revisions skip unchanged frames without comparing hashes. A series of edits can return to the same bytes and still write once.

Keep the existing text format and initial read. Do not write either file until the startup request returns.
After the reply, each file allows writes only if the worker read it or confirmed it absent. A failed read protects
that file for the rest of the window's life. The other file can still load and save independently. The final save
uses the same rule, even if the unread file becomes writable before close.
The read signals completion after posting its reply or after an admitted job is discarded. The close can
wait outside the interface for that publication when it must finish an accepted launch. Keep the completion
word and both paths alive until the read pool joins.
Resolve both paths on the first window's file worker. Use those same paths for the startup read and the writers.
The first host does not have to open for a writer to exist. Closing that prepared state only joins and frees its writers.
After frames stop, the shutdown worker exports the final eligible session without a revision or fingerprint comparison.
It replaces pending work before closing the writer. Do the same for layouts changed since startup.
The joined writer reports whether the final write succeeded. Preserve that result across window retirement.
Only the last window attached to a preference profile closes its writer. Include that result in the window's close result.
Publish the changed name on each user-layer edit. An edit under `--pref open.single_click=true` stays hidden in
that window and reaches other windows before their next frame. The order of edits decides the saved value.
Project the same name to each registry. The process profile alone owns a writer journal.
Bind the writer once, on the interface thread, after the first Host opens and before the first save.
The writer signals a retained native wake target. Replace the target before destroying its window.
A native wake target kept past window destruction does not always wake a peer's event loop.
If no target can serve the wait, bound it only while a publication remains unaccepted.
The saver wakes its bound window when a refused batch can be retried. A close without another frame can still save the profile.
The runtime failure notification can already be consumed. A later successful write clears an earlier failure.
If any required final write fails, the process starts neither the normal restart nor the installed copy.
Cleanup and the last writes share the process shutdown deadline.

A sidebar group projection replaces its list only after the worker parses the entire latest revision. Retain the
last complete list after malformed input, a failed allocation or refused admission. Do not edit a stale list.
Retry a temporary failure once after a timer. If that fails, a new value or a group edit can request another attempt.
Malformed input waits for a new value. The worker owns its input copy and never reads the live registry.

The secondary window reserve uses the canonical user registry as its only source. A current reserve can
accept a single ordinary edit in memory if replay preserves its exact user value. A group edit or a refused
replay invalidates admission. Retain the previous reserve until a complete candidate replaces it.
Capture the canonical registry in Trame's bounded export batches and prepare the candidate on the worker.
Check the loaded user layer and parse all groups before publication. Discard a superseded candidate.
A current failure refuses the window instead of opening with defaults or stale groups. A correction starts
a new preparation. A later request can retry a temporary failure without a polling loop.
