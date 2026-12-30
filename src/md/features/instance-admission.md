# Instance admission

Finder documents use the native document queue. A second command line uses the process's instance queue.
A reply means that the launch entered this queue, not that a folder read finished.

On Linux, give the transport test a short private runtime path. A build's temporary directory can already
exceed the kernel's Unix socket address limit before the instance service appends its own name.

The listener validates the launch and prepares selection names by parent before publishing it.
It cannot borrow a window or choose a destination. A counted UI link only signals that work is ready.
The interface resolves the destination from the hub when it dispatches the request. If the original
window closes, the surviving window can still receive the request. The queue retains its order
across a change of window or tab.

The first macOS launch uses the same plan. Open its first folder while the session loads.
Give the session read a short grace period before dispatching the remaining work. A slow profile
must not block explicit launches. Pass each parent's prepared names to the folder read as one unit.

A full queue refuses a launch. A queued Quit refuses later launches and follows requests already
in the queue. Closing the last window also ends admission; the hub keeps its last window state
until every accepted request reaches the interface. Read results can still fail or be cancelled.
The transport can wait for an endpoint before sending. It does not resend a rejected launch.
Keep ownership of the profile through the final writes. On macOS, close admission before retiring
the last window. Hide the window and detach its views on the interface thread. Join its workers and
flush its files on a shutdown worker before destroying the native host. Release the listener and
its allocations on the worker after the last handler returns.
Keep the AppKit event loop alive during both joins. Each phase has a five-second limit, even if a native callback stalls.
When the final window closes with other windows still retiring, keep the earliest outstanding window deadline.
On the other systems, the last window pumps events until its worker finishes. After the last host closes, a semaphore
reports the end of the listener and profile work without a polling loop.

On macOS, a failed handoff returns a failure to the launcher. It does not open a second writer.
An explicit `--window` still opens a separate window without joining the instance queue or session.
Its preferences can read the usual profile, but its changes stay in memory.
Its log, archive extractions, custom themes and search database use a private temporary directory.
Retire the search index and drain its workers before removing that directory.
