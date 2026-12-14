# ZIP operations

A ZIP is a folder for navigation and a file for the job queue. Its virtual children are never local sources.
Capture the archive path and member names before opening a picker. The job owns the snapshot, including on retry.
Opening a folder in the ZIP sets the base for extracting selected children. Keep descendants and empty folders.
Extract all always refers to the whole archive. Test the original archive, not a temporary copy of a member.

Use the same queue, conflict policy, cancellation and staging guards for quick actions and the integrated editor.
Compression options belong to the job. Never launch another archive manager to ask for them.
Only the worker reads files. Do not let a destination inside a selected tree become its own input.

Every accepted operation needs immediate feedback. Keep a short completion state if the worker finishes before
the next frame. Show actual progress only when the worker reports it. Do not delay the worker to show an animation.
