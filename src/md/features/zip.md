# ZIP operations

A ZIP is a folder for navigation and a file for the job queue. Its virtual children are never local sources.
Capture the archive path and member names before opening a picker. The job owns the snapshot, including on retry.
Validate the chosen folder with the worker's path rules before queuing extraction. The callback only inspects text.
On macOS, the picker and the temporary directory can use `/var` or `/tmp`. Open their fixed targets under
`/private` from the root descriptor. Keep the chosen spelling for feedback. Never resolve arbitrary links:
an entry below the chosen folder can change while the job waits.
For a batch, each attempt retains the shared archive paths. A retry retains them while its previous attempt is live.
The serial worker can release a sibling at the same time. Only the last atomic release frees the batch.
The alias index remains private to the serial worker.
Opening a folder in the ZIP sets the base for extracting selected children. Keep descendants and empty folders.
Extract all always refers to the whole archive. Test the original archive, not a temporary copy of a member.

An explicit selection takes precedence over the cursor. A singleton in a short list needs no worker summary.
In a longer list, resolve an off-cursor singleton from the summary for the current selection and row generation.

Use the same queue, conflict policy, cancellation and staging guards for quick actions and the integrated editor.
Compression options belong to the job. Never launch another archive manager to ask for them.
Only the worker reads files. Do not let a destination inside a selected tree become its own input.

Keep separate destinations for creation and updates. Creation picks a folder and name. An update picks an existing
ZIP, so changing the mode cannot target an unrelated file by reusing the last typed name.
A new archive can include a UTF-8 comment. Preserve the original comment bytes on update, even for legacy encodings.

Creation uses the normal conflict question. Add or replace keeps unrelated members. Refresh replaces only existing
names. Never replace an unreadable archive or silently drop a member. Rebuild in staging and publish only after
the worker confirms the original still matches. Archive paths and exclusions apply to incoming files only.
Reject duplicate paths rather than letting input order decide which file survives.

Resolve each ZIP child by one validated name in an open directory. Keep display paths for conflict prompts and
job history. A parent rename cannot send writes or cleanup to the new occupant of its old path. A new
destination uses an exclusive rename, even when the name was free at the conflict check.

Keep the staging directory open through publication and cleanup. Remove only entries recorded when the job created them.

On macOS, exchange an existing destination with the draft. Check the displaced file before discarding it.
An update also compares the displaced archive with its snapshot. If the check or cancellation stops publication,
move the draft aside and restore the displaced entry into a free name. Never exchange back blindly: the destination
can have changed again. If recovery cannot complete, retain the displaced entry and report its location.
If the volume does not support exchange, fail the replacement without falling back to an overwriting rename.

On macOS, cleanup first moves each candidate to a fresh name and checks the moved entry. Restore a substituted entry
without overwriting an occupied name. A recovery message takes precedence over cancellation. Cleanup stays inside
private staging except when moving the stage directory itself. The last removal there only removes an empty
directory at a fresh name. The file system cannot compare an
inode and remove it in one operation. Private staging and fresh names limit exposure; neither locks out another
process with the same permissions. If a parent moves, report recovery paths through the open directory handles.
An archive creation or update publishes one file. Extraction publishes each complete file or new directory in order.
Cancellation stops further publication. It does not undo entries that a merge has already published.

Use the existing Jobs cell in the focused footer. Its icon, short label and measured progress share one hit target.
A second floating surface obscures the list and duplicates the operation controls.
In a compact ZIP footer, give the extraction commands the space of the filter's search icon and the zoom margins
while Jobs shows feedback. The job message can change width while the toolbar still uses the previous layout.

Every accepted operation needs immediate feedback. Keep a short completion state if the worker finishes before
the next frame. Show actual progress only when the worker reports it. Do not delay the worker to show an animation.

An idle queue does not prove that a menu click started an extraction. In the menu test, identify the new attempt
before waiting for its completion. Check the terminal result before reading the destination on a fixture worker.
