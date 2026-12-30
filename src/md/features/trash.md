# Trash on macOS

Foundation owns the move to the Trash and chooses the destination, including for files on other volumes.
A successful move can return no path. Do not retry the move or infer its destination from the name.
Report success without an undo path if Classeur cannot establish or keep the origin.

The process owns the origin and Trash path in memory. Keep an origin only if the device, inode and birth time
match before and after the move. Read the directory entry itself, including for symbolic links.
Replace any old record for a returned path before registering the new item. Assign a new ticket to each registration,
even when the same object returns to the same path. Undo keeps the ticket from the move, beside its path.
An explicit restore captures tickets on the worker before asking any conflict questions. A retry keeps those tickets.
An old ticket cannot invalidate a new record at the same path.
The registry removes a record when it detects that the item is gone or has changed.
Successful restoration and permanent deletion also remove the record.
No Finder metadata or persistent record lets Classeur recover origins after a restart.

Restoration checks the ticket and identity after a conflict dialog and again before renaming. A conflict offers Skip
and Keep both. A replacement policy cannot remove the destination. An exclusive rename closes the destination race.
A failed rename or an abandoned conflict leaves a valid record available for retry.
Prepare the return path before renaming, so a failed allocation leaves the item in the Trash.
The registry lock serializes Classeur's trash, restore and permanent delete calls. macOS does not provide an
identity-conditional rename that can also exclude a concurrent move by another process.

The worker counts successful moves independently of the undo paths. A move without a usable path creates no undo
entry and leaves earlier undo entries in order. Trash redo uses the items that the completed undo actually restored,
at the paths it chose. Skipped items never become redo sources.

Resolve `trash:///` from the home directory that Foundation reports. If it does not supply an absolute home,
the Trash path is unavailable. Refuse parent components after URI decoding, before joining the path.
