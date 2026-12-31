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

Keep the existing text format and initial read. Applied and Dropped allow writes; Reading and Unavailable leave the files alone.
After frames stop, the shutdown worker exports the final eligible session without a revision or fingerprint comparison.
It replaces pending work before closing the writer. Do the same for layouts changed since startup.
The joined writer reports whether the final write succeeded. Preserve that result across window retirement.
Only the last window attached to a preference profile closes its writer. Include that result in the window's close result.
The runtime failure notification can already be consumed. A later successful write clears an earlier failure.
If any required final write fails, the process starts neither the normal restart nor the installed copy.
Cleanup and the last writes share the process shutdown deadline.
