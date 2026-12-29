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
- Tearing off a tab (`tab_window`) detaches the `^Tab` from its panel and opens a new `^App` on `hub.shared`, moving the `^Tab` directly into the new window's panel. The new window keeps the tab's loaded listing, selection, scroll, history, filter, sort, and zoom without re-reading the disk.
- `New window` (`Ctrl+N`) opens a new `^App` on `hub.shared` at the home folder.
- `app_run` drives every open window in one loop (`host.hosts_wait` and `app_frame`). When the first window closes while another stays open, `host.host_close` hands the renderer to the remaining window (`trame`'s `first-window.md`).
- A system drop can run inside the source's drag call or after it returns. While the call runs, the hub
  identifies the source window and the one tab it offers. The target can take that live tab immediately.
  After the call, the target can claim the detached tab from the hub for a bounded number of rounds.
  Match both window and tab identifiers. A path alone loses the selection and history.

### Finder and file drops on macOS

Finder opens folders in tabs and reveals files in their parent folders. Handle the document batch separately from drops.
Copy borrowed paths before returning to the host. Resolve the file type on a worker and apply each batch in delivery order.
A Finder request takes precedence over a pending session restore.

Finder can spell an accent differently from the directory listing. Match the name on the volume before looking up a tab or a row.
Ask the file system on the worker. A fixed Unicode normalization can identify the wrong entry on a mounted volume.
Keep a symbolic link as the requested entry. Resolving the link target can reveal a different folder.
Read the stored name of each component without following the last link. Keep a changed spelling only for the same entry.
This keeps `/var` in an existing tab even when the volume links it to `/private/var`.
`realpath` loses that distinction and opens a second tab for a folder already in view.

Register the native file drop target with a copy-only mask. AppKit intersects the mask with the source's offer
on entry, on hover and at release. A move-only offer is refused before the source can act on a provisional move.
Use the folder under the pointer at release for the copy job. Keep Classeur's tab exchange on its separate path.
The installer is the disk image. Leave bundle replacement to the person; the application does not replace its executable.
Use Trame's Apple Silicon build and disk image tools so the compiler, native archive and deployment target agree.
Keep Finder document registration in the bundle. Keep the executable's version command independent of the bundle so
packaging can read the version without opening a window. A Linux cross-check covers the Darwin source before the
native macOS build links and packages it.

The native Finder test opens a folder at cold start and reveals a file in a different folder in the same process.
Give the folders different entry counts to distinguish a completed read from a tab that only changed its path.
Put a decoy before the requested file so selecting the first row cannot pass.
Use one debug snapshot per check. After revealing the file, require the cursor's row to be in the selection.

Use the native Trash. Keep the original paths of items Classeur trashes for undo during this run.
Browse and test ZIP archives. Disable ZIP writes until the archive jobs can publish through open directories on macOS.

### macOS menus

AppKit owns About, standard editing, window controls, Hide and Quit.
The window publishes its file, navigation and view commands from the same table as the palette.
Read only cached folder state to build the menu. Publish again only when labels, shortcuts or item states change.
Use the window that received the choice. After the event poll, discard choices for a closed or unfocused window
or a tab whose location or selection changed. Recheck availability before running the command.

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

- `app_run` calls `render.preload_device()` as soon as the single-instance check confirms that this process will open a window (or when started with `--window`). The graphics driver loads on a background thread while `user_dirs_move`, `host.program_start`, time-zone loading, and Wayland/Win32 window setup run in parallel.
- Before the first host opens, a startup worker reads the profile and view state into the new window's final
  storage. The view store's writer keeps an address in that storage, so the interface must not move it after
  initialization. Register views and preference observers on the interface thread after the worker finishes.
- When a hub already has a window, skip the startup join. Initialize views in memory and rebuild the new registry
  from the source window's user layer, including values that the writer has not saved yet. This preserves
  the last saved view positions for the primary window and keeps each window's command-line overrides separate.

### Instant close

The process owns the session, not a window. End it explicitly after the window loop returns, including a failed first open.
Formula 0.16 omitted the deferred block on the normal return after an earlier error return.
A clean exit then left a live session marker. The next launch reported a crash despite exit status zero.

- When a window closes, `app_run` records its placement while the window still exists, then calls `host.host_hide` immediately. On Wayland and Windows the window leaves the screen before any worker stops or any file flushes.
- When the last window closes, `instance.serve_stop` runs before `updates_stop` and `app_close`, so an immediate relaunch does not forward into a closing process.
- `fs.network_devices` takes an atomic `cancel: ^bool` and polls its UDP sockets with a short timeout (20 ms) instead of blocking for 1500 ms uninterruptibly. `app_close` sets `app.network_cancel` so closing right after startup never waits for `QUIT_WAIT_MS` (500 ms).
- `app_close` stops its four task pools with `tasks.stop(..., bound)` (condition-variable wait) instead of spawning four extra stopper threads with 2 ms sleep loops.

## Subtleties

- Only the primary window (`!standalone`) owns the session file, the views file, the palette memory file, and the updater. Secondary windows opened by tab tear-off or `Ctrl+N` run with `standalone = true`.
- `instance.MESSAGE_QUIT` (`--quit`) closes every open window in `hub.windows` so an installer or update can exit the whole process cleanly.
- If a window was hidden with `host.host_hide` before `app_close`, `app_close` skips `placement_keep` so the hidden window does not overwrite the saved placement.
