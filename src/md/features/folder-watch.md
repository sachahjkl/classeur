# Live folder watch

Each window owns a Trame folder watch. Include background tabs and both panes of a split.
Settings and group pages have no native folder to watch. Navigation and changes in tab
ownership invalidate the request. Batch these changes before sending the set so that focus,
tab order and idle frames do not replace the request.

The first native report also means that the watch is active. Treat it as a change: the
first listing can predate activation, and a read already in flight can miss that change.
A cached view rebuild does not satisfy this refresh. Carry staged reveals into the fresh
read so that an older listing does not consume them. Discard reports for locations that the
window no longer owns. A moved tab can miss reports while detached. If the destination
already watches its folder, refresh the moved tab because no new activation will report it.

If a refresh is refused or dropped, keep it due for the next report or explicit read.
Idle frames do not retry it.

A refused replacement leaves the previous request active. Retry on the next location change.
After a native failure, stop and replace the watch once per location change. A replacement
that reports activation and then fails cannot start a retry loop. Detach the callback on
the interface thread before closing posts. Trame owns native shutdown and the reserved
replies from its watch worker.
