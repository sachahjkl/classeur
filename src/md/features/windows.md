# Windows, fast start, and instant close

One process owns every window that it opens, whether started normally, opened by `New window` (`Ctrl+N`), or torn off from a tab. Every window shares one `host.Shared` (one graphics device, one set of shaders, one font atlas, one theme).

## Decisions

On Wayland, start the system file drag at the drag threshold. If we wait for the edge, a fast
motion can already end over the other window. ShojiWM then waits for another motion before it
sends the offer. Keep the local preview, folder hover and spring opening during the system drag.
Only the drop handler can queue a transfer once the compositor owns the gesture.

A file drag needs a preview even over another application. Give the system a compact image
at the drag threshold. A frame capture can arrive too late for a fast drag. Show the name and icon
of the item under the initial press, with the selection count for a batch. Keep the image alive across
nested frames. Once the compositor has the image, it alone draws the name, icon and count.
Hiding it as a local frame appears can show two images for one frame. A local destination
can still show the copy or move action separately.

A second press can start a drag immediately after Ctrl-click adds the last item. Wait for the
second release before opening the item. Opening on press would discard the other selected paths.

The sidebar and inspector use Trame's default menu for a single docked view. The sidebar filter starts at the top.
Its magnifier and left margin leave room for the panel menu. The text field keeps its own context menu.

Keep one tab menu beside the window controls so tab switching does not depend on strip width.
List the tabs in panel order, including panels below other panels. Mark only the tab shown in the focused panel.
Selecting a tab gives its panel the keyboard. The strips keep their scroll controls when tabs do not fit.

On macOS, the tab bar is the unified caption unless the person chooses the system title bar.
Trame reserves space for the native buttons on the left. Keep the sidebar toggle and tab menu usable
when the tab strips shrink. Offscreen windows keep their own chrome.
Use Trame's direct Metal drawing for both the tab strip and the file list. Keep the native buttons outside that drawing.

Use the unshifted layout for drop decisions. Slide neighbouring tabs with Trame's strip offsets.
The dragged tab leaves one gap. Another window reserves room for one incoming tab, without a second title.
When the pointer enters the strip, replace the floating card with a tinted tab in the exact slot.
Show the title from the live tab when both windows share a hub. Other processes supply the path only on drop.
Outside the strip the pointer carries the card again.
Returning to the source strip is a reorder, even after the compositor took the drag.
Use the existing slot rather than reserving a second copy of the source tab.
Nested repaints can still see the original press. Ignore its drag signal until the system releases it,
or the same press starts a second drag and opens an unwanted window.
During a system drag the outer window loop stops. Draw the target from the drag callback, including
one last repaint on leave. Keep the source tab dimmed until the drag ends, including the handoff
to the compositor. The synchronous drop still owns the transfer.

Capture the opaque preview itself, not the source tab. It carries the folder icon and title but no close
button. Map the original press proportionally onto the compact card. Keep that point under the pointer
through the system handoff. The shadow margin belongs to the capture, not the visible tab.

### In-process multi-window (`App_Hub`)

- `App_Hub` holds the process's `host.Shared`, its loaded icon and monospace font IDs, and the list of open `^App` windows.
- `App.shared` points to `hub.shared` (or to `App.shared_own` when a test opens one window without a hub).
- Tearing off a tab (`tab_window`) moves the `^Tab` directly into a new window on `hub.shared`. The new window shows the tab's loaded listing at once and keeps its selection, scroll, history, filter, sort, and zoom. The [folder watch](folder-watch.md) refreshes the listing after the move.
- Keep the source panel and tab intact until the destination host accepts the open. A deferred, refused or
  cancelled open leaves the source focus, selection and pending reads in place. A panel index cannot restore
  ownership after a split closes because another panel can already occupy that index.
- Use the source window's preference profile. After the host accepts, adopt the tab with the destination's
  read and watch state, then remove the source slot before showing the window. Closing an empty source panel
  keeps focus on the same surviving panel when possible.
- `New window` (`Ctrl+N`) opens a new `^App` on `hub.shared` at the home folder.
- On systems with a built-in installer, keep an explicit Setup request on its window until the next build.
  Opening the dialog needs that window's active UI state. A launch or a test can run outside any build.
- `app_run` drives every open window in one loop (`host.hosts_wait` and `app_frame`). When the first window closes while another stays open, `host.host_close` hands the renderer to the remaining window (`trame`'s `first-window.md`).
- Let Trame classify the wait for each live window. A pending Metal drawable or Wayland frame callback
  keeps its animation clock active while another window retires.
- A system drop can run inside the source's drag call or after it returns. While the call runs, the hub
  identifies the source window and the one tab it offers. The target can take that live tab immediately.
  After the call, the target can claim the detached tab from the hub for a bounded number of rounds.
  Match both window and tab identifiers. A path alone loses the selection and history.

### Finder and file drops on macOS

Finder opens folders in tabs and reveals files in their parent folders. Handle the document batch separately from drops.
Copy borrowed paths before returning to the host. Resolve the file type on a worker and apply each batch in delivery order.
A Finder request takes precedence over a pending session restore.

The installed window proves that the visible folder has a listing. A first Metal frame can still show a pending
launch or the previous folder. Report readiness after building the active tab, once its path matches a successful
read and no launch or document batch can still replace it. The separate Finder test checks the selected row by name.

Trame removes one leading LaunchServices process serial number before Classeur reads any options.
After `--`, Classeur reads paths without interpreting flags.

Finder can spell an accent differently from the directory listing. Match the name on the volume before looking up a tab or a row.
Ask the file system on the worker. A fixed Unicode normalization can identify the wrong entry on a mounted volume.
Keep a symbolic link as the requested entry. Resolving the link target can reveal a different folder.
Read the stored name of each component without following the last link. Keep a changed spelling only for the same entry.
This keeps `/var` in an existing tab even when the volume links it to `/private/var`.
`realpath` loses that distinction and opens a second tab for a folder already in view.

Register the native file drop target with a copy-only mask. AppKit intersects the mask with the source's offer
on entry, on hover and at release. A move-only offer is refused before the source can act on a provisional move.
Use the folder under the pointer at release for the copy job. Keep Classeur's tab exchange on its separate path.

Enable the drop target when each window opens, including offscreen windows. Offscreen drops exercise the same target state.
Use the offer on each event to read its data and release it on drop or leave. One poll can end an offer and start another.
Send hover effects only to their own offer, including effects computed during a later frame.
Ignore events without an offer identifier, including synchronous callbacks.
Use the offered file type for hover. On release, move the external file batch into the copy job without copying its paths.
Validate the whole batch on the serial job worker before counting files or touching the destination.
If validation rejects the batch, cancel the job without refreshing the folder or changing its selection.
Keep the batch with the job. A successful retry request moves it to the new attempt.
Publish touched-folder membership and successful paths together at completion. The folder reader selects the
successful outputs it can show, in the order the job produced them. History and in-flight reads keep their
own references when the job expires. The serial worker disposes of a retired job's input and error storage.

The installer is the disk image. Leave bundle replacement to the person; the application does not replace its executable.
Use Trame's Apple Silicon build and disk image tools so the compiler, native archive and deployment target agree.
Keep Finder document registration in the bundle. Keep the executable's version command independent of the bundle so
packaging can read the version without opening a window. A Linux cross-check covers the Darwin source before the
native macOS build links and packages it.

The native Finder test opens a folder at cold start and reveals a file in a different folder in the same process.
The offscreen tests inject document batches through Trame's macOS queue. Only the test executable enables this API.
Give the folders different entry counts to distinguish a completed read from a tab that only changed its path.
Put a decoy before the requested file so selecting the first row cannot pass.
Use one debug snapshot per check. After revealing the file, require the cursor's row to be in the selection.

Use the native Trash. Keep the original paths of items Classeur trashes for undo during this run.
Browse and test ZIP archives. Disable ZIP writes until the archive jobs can publish through open directories on macOS.

### macOS menus

AppKit owns About, standard editing, window controls, Hide and Quit.
The window publishes its file, navigation and view commands from the same table as the palette.
Read only cached folder state to build the menu. Publish again only when labels, shortcuts or item states change.
Trame delivers each choice to its window between complete builds, after earlier input and before later input.
Check the focused window, panel, tab, and selection against the menu target. Recheck command availability.
A refused choice leaves the rest of the window's queue intact. A close ends delivery before the hub retires the window.
Native Edit actions use the same input order. Copy retains the files selected at its gesture even if later input moves focus.

### Refused alternatives

- **Spawning a new OS process (`classeur --window <path>`) on tab tear-off or `Ctrl+N`**: each process paid full dynamic linking, Vulkan/D3D device creation, shader compilation, font loading, preference loading, worker startup, and a fresh folder read (~250–350 ms), and discarded the tab's listing, selection, scroll, and history. `--window` stays on the CLI for external launches only.
- **Pre-warming a hidden window per tab**: keeps idle swap chains and UI states per tab, and on Wayland (`can_hide_windows() == false`) an unmapped window cannot hold a configured toplevel or swap chain until shown anyway. Sharing `host.Shared` already opens a second window in a few milliseconds (surface creation plus one compositor configure).

### Terminal activation

F4 and Shift+F4 start a terminal on a worker. On Wayland, the focused Classeur window owns the input serial.
Ask Trame for a fresh activation token there before scheduling the launch. Ardoise can then forward the token
to its existing window with the folder. A background window cannot reliably request focus on its own.
Keep the token local to one launch so concurrent requests cannot inherit each other's focus.
An unavailable token must not prevent opening the folder.

### Faster cold start

- After claiming the profile, the startup worker opens the log and installs the process restrictions.
  Start loading the driver after those restrictions apply. Overlap it with task pool and first-window preparation.
- Prepare DevTools once, on that worker. Only the first window can claim it. If no host opens,
  the shutdown worker releases the unused server. Secondary windows never compete for the same port.
- Before the first host opens, its file worker reads the profile and view state and resolves the session and layout paths.
  The worker starts the writers in their final storage. The writers borrow the profile or window at a stable address.
  Register views and preference observers on the interface thread after the worker finishes.
- The startup worker prepares one spare registry and its parsed groups. The spare does not count as a window.
  A secondary window takes them and initializes its views in memory. It does not read the file or rebuild the registry.
- The live profile owns the writer. Replay an ordinary edit into a ready spare and check the stored user value.
  If the copy fails, the groups change or the spare is missing, capture the canonical profile in bounded batches.
  A worker loads the capture, verifies its complete export and parses the groups. Only the current revision can replace the spare.
- Run spare preparation on the existing chores. A failed export cannot produce a window with default settings.
  Retire a refused window's registry on a worker. If no worker accepts it, keep it until the profile closes.
- When a request finds no spare, the source retains the request by tab identifier or as a new-window request.
  Keep the tab in place until the spare is ready. If another tab requests a window, report the refusal.
  Check admission once per request. A refusal ends that request. Only an explicit new request can retry a failed preparation.
  A completed preparation wakes a surviving window. A source cannot open a window once it accepts a close request,
  even before the next native poll reports the close.
  Closing a source drops its requests. Closing the last window joins preparation on the shutdown worker.
- Parse changes to sidebar groups on workers. A window takes the latest parsed list and keeps its fold state locally.
  A group edit cannot overwrite a newer list that is still being prepared.
  Consume the result after the Host frame, which can drain its wake. Check spare preparation there too.

### Worker admission

Only a full submission ring defers a request. Each pool has its own queue so a slow share cannot delay a rename.
Preserve the order within each queue. Bound the number of transfers to the rings per frame.
An invalid request or an unavailable pool leaves the request with its caller. Do not mark the interface busy on refusal.
When a queue already holds work, offer its oldest request before appending. A stopped pool must still refuse new work.

Reserve a reply before accepting work that needs to update the interface. An accepted request owns its inputs and reply.
Either its worker consumes them or its discard callback releases them. A closed window can also discard a completed reply.
An empty callback is safe only when the window already holds the data in a separate mailbox or pending map.
On close, discard queued reads. Finish admitted edits in order, including edits still in the window's queue.
Close read admission before draining edits. Finish the edit ring before running its overflow queue.
Cancel serial file jobs first, but join them after the edit drain. A blocked file job cannot prevent an accepted edit.

### Instant close

The process owns the session, not a window. End it explicitly after the window loop returns, including a failed first open.
Formula 0.16 omitted the deferred block on the normal return after an earlier error return.
A clean exit then left a live session marker. The next launch reported a crash despite exit status zero.

- When the primary window closes, `app_run` records its placement while it still exists. Hide each window before waiting for its workers or files.
- Retire closed windows independently. A blocked window must not delay the final writes of another window.
  Windows that remain open continue to handle input. Retain the close record if a worker fails to start.
  Retry without waiting on the interface thread. The final shutdown worker can drain an unstarted close.
  Begin host retirement after detaching views and closing application admission. Check host readiness between survivor
  frames, after direct post producers stop. A detached view can still hold a font borrow after its window disappears.
  Keep the app and renderer alive until Trame releases those borrows. Keep the renderer owner until a surviving host
  can take it or the remaining hosts have retired.
- Close admission before retiring the last window. Drain accepted launches, then hold the profile claim until the final writes finish.
  A private window has its own files and cannot offer or launch an installation.
- Detach walks and selection requests before closing their reply queues. Apply partial listings only for visible tabs between builds.
  A hidden tab keeps one partial listing until it becomes visible or its final answer arrives.
  A refused submission leaves the job with the caller. An accepted job runs once or releases its reserved reply on the worker.
- Stop direct producers before discarding closed posts or freeing their dependencies. Save the frozen session and layouts
  while those dependencies remain alive. Flush the profile only after its last window detaches. Destroy it after the joins.
- If the first host refuses to open, keep the prepared window and its profile until the shutdown worker joins the
  writers under the same deadline. No view or startup read ran, so close the writers without exporting window state.
- Detach DevTools after the last build while the window still owns its state. Keep the server for the shutdown worker.
  The worker can join its clients without holding up input in the other windows.
- Close all read pools with a short, shared first pass. Join any remaining workers again before cleanup.
  The outer window deadline still bounds both passes. A late read keeps its resources until it returns or the process exits.
- Close native panels and detach Setup before destroying views. The setup worker holds the address of the dialog.
  Keep the installation at that address through the final join. Release the profile before launching an installed copy.
- Arm Trame's shutdown watchdog before hiding or retiring the last group of windows. The native pump
  inherits that deadline for both the window workers and the instance cleanup. The same watchdog
  covers native host destruction between those phases. No retiring host starts another build.
  The final worker waits for the remaining host and detached view borrows after the application workers stop.
  The interface does not reap hosts during that wait. Destroy native hosts on the interface thread after it returns.
  If Trame refuses a worker, the caller still owns the shutdown data. Exit with failure before unwinding the process.
- `fs.network_devices` takes an atomic `cancel: ^bool` and polls its UDP sockets with a short timeout (20 ms).
  Cancelling it avoids waiting for the full multicast query.

## Subtleties

- Only the primary window (`!standalone`) owns the session file, the views file and the palette memory file.
  Secondary windows opened by tab tear-off or `Ctrl+N` run with `standalone = true`.
- The hub owns the updater. Bind its preferences, install facts and counted wake link to a surviving window
  before detaching the old window. Keep the command-line update choice for the process.
- Follow updates on the interface thread without taking the updater's mutex. Trame publishes the automatic update choice
  and returns a status snapshot. The worker borrows only the hub's wake route. Free it after stopping news on the final worker.
- `instance.MESSAGE_QUIT` (`--quit`) closes every open window in `hub.windows` so an installer or update can exit the whole process cleanly.
- If a window was hidden with `host.host_hide` before `app_close`, `app_close` skips `placement_keep` so the hidden window does not overwrite the saved placement.
