# ZIP operations

A ZIP is a folder for navigation and a file for the job queue. Its virtual children are never local sources.
Capture the archive path and member names before opening a picker. The job owns the snapshot, including on retry.
Opening a folder in the ZIP sets the base for extracting selected children. Keep descendants and empty folders.
Extract all always refers to the whole archive. Test the original archive, not a temporary copy of a member.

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

Use the existing Jobs cell in the focused footer. Its icon, short label and measured progress share one hit target.
A second floating surface obscures the list and duplicates the operation controls.
In a compact ZIP footer, give the extraction commands the space of the filter's search icon and the zoom margins
while Jobs shows feedback. The job message can change width while the toolbar still uses the previous layout.

Every accepted operation needs immediate feedback. Keep a short completion state if the worker finishes before
the next frame. Show actual progress only when the worker reports it. Do not delay the worker to show an animation.
