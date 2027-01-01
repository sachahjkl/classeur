# Prepared file transfers

Capture the selection when Copy, Cut or a file drag starts. A worker resolves the paths from the retained rows and prepares the native payload.
Copy keeps the captured files when the person selects a destination or navigates. A paste can follow immediately and waits for that snapshot.
Accept the result only in the original window while the original tab is live there. Closing or detaching the tab retires its identity.
Cut and drag also require the original navigation, rows and selection. A newer clipboard command supersedes an earlier request, including requests from another Classeur window.

Each window keeps separate preparation slots for the clipboard and the drag. A slot has one worker request in flight and keeps only the newest waiting request. Closing the window takes any results that the workers have already posted. A worker that finishes later disposes of its own result. The file job worker retires discarded batches and cut markers.

Joining the window's workers releases the transfer snapshots and the list's reference to the rows.
The tab's folder keeps its own reference until Trame allows the host to be destroyed.
The busy-close test checks both points separately. One reaper pass does not guarantee that the host is ready.

The drag must still belong to the same press when its payload arrives. After it starts, spring-open can change tabs without changing the files. A path index built with the payload validates each destination without scanning the selection. A local drop offers the retained selection to the file job. The drag keeps its prepared paths alive until the native loop returns.

A paste waits for an earlier file clipboard write. A paste queued behind a superseded or rejected write is discarded.
On macOS, take the last observed pasteboard change count at the Copy or Cut gesture.
Check this count again when submitting the prepared files and when AppKit publishes them.
The pasteboard cannot compare and replace its contents atomically. Reject a stale count even when the change came from Classeur.
Only a confirmed write can replace the cut markers or announce success. A rejected write requires a new gesture.
While a write awaits confirmation, its window retains the markers and blocks dependent paste requests in all windows.
Only the latest request can publish its markers. Closing its window cancels those paste requests and releases the publisher.
If another window already owns a newer request, closing the old publisher must leave that request intact.
Keep the cut token from the same read as the file paths. Transfer the paths to the job before requesting a clear.
If another application has changed the pasteboard, leave its contents alone. Queuing this check does not confirm a clear.
Offscreen tests use Trame's private clipboard and never read the desktop pasteboard.

Take the file reply during its clipboard event on Linux and macOS. Windows sends an owned reply from its clipboard
worker. The interface transfers the batch in constant time and never changes the paths. The Windows request and
worker settle ownership even if the window closes before delivery. A rejected batch goes to the job worker for
disposal. An admitted batch stays with the job as its input for display and retry. The job worker releases it when
that input is no longer needed. No clipboard write is cleared on failed admission.
The job carries its queue link. Once admitted, handing it to the worker needs no allocation.

The job worker preserves clipboard order. It finds each same-folder copy's free name after the previous copy, so each
new name is visible to the next search. Resolve folder aliases before treating a copy as a conflict. A same-folder
move does nothing. An existing directory link is a conflict, since merging through it can change the source.
Result paths record the actual names for refresh, selection and undo.

On macOS, the native target advertises Copy only. The local drag inside a window can still move files. Trame supplies the
AppKit drag icon for a native batch; the local drag keeps Classeur's preview. Archive members must be extracted
before a file transfer can offer them to the system. Only a drag can request this preparation.
The worker expands the selection into a private folder for this gesture. The native offer contains
only complete, real paths. Offer Copy alone so a drop can never move an archive member.
Classeur windows in the same process copy from the retained selection. Other processes can read
the temporary files after the native drag returns, so keep accepted exports until archive cleanup
at shutdown. Retire cancelled and rejected exports on a worker.
