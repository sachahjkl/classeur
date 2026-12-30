# Mounted volumes on macOS

Trame reads the kernel's cached mount table with Formula's Darwin bindings. Mount points identify rows, even when two rows
have the same source. Keep the root and visible mounts under `/Volumes`. Omit hidden mounts and internal mounts.
If several records claim the same path, omit that path. A truncated path invalidates the entire snapshot.
Network rows use only the mount point for their name and identity. The kernel's network
source can contain credentials. Do not query network paths for metadata or storage space during enumeration.

Use the system's localized volume name for local disk mounts. Ask about the mount point, including `/` on a
signed APFS snapshot. The root's device and the last component of its path cannot give its Finder name.
An unavailable name leaves the row visible: the root uses a translated startup disk label, and other mounts
use their mount point's last component.

Only mounted local disk devices with a verified volume UUID can offer unmount. A repeated device, a hidden mount,
a pseudo-device, or the startup volume cannot be a target. Require one verified root and a unique mount point.
Check the UUID against every mounted local disk, including hidden disks. An unreadable identity or a repeated UUID
prevents the command. Compare UUIDs without regard to case. If the startup UUID matches the target's UUID, refuse the action.
For unmount, read two independent mount tables, one before and one after UUID lookup.
Recheck mount paths, sources, flags and file system IDs around the lookup.
Pass the volume UUID to Disk Utility so a reassigned BSD device name is not the target.
The CLI has a timeout and the process handle owns cleanup. The snapshot does not discover unmounted volumes.

Storage owns the startup disk row. Places has no second shortcut to the same root.
Read the mount table once for Storage and Network. Both projections receive those same records.
A second read can see a different owner for the same path.
Publish the storage rows and the recognized shares together so a mounted share appears only in Network.
Match shares by mount point. A remote mount without a recognized share remains in Storage.
Both sections still open their mount points and accept drops there.
Use free space from the same cached mount table. A path can change ownership before a second lookup.
Swap the complete snapshot on the interface thread. The jobs worker releases the old rows and share strings.
If Trame cannot read the table, clear both lists together and report the failure.
An old row can point to a different mount after the failure.
Tag drop zones for these rows with the mount table generation. A path alone cannot identify its current owner.
On publication, only zones from this table expire. Keep their rectangles until the next frame so a drop cannot
reach a target behind an expired row. An expired hover cannot keep a native drop effect.

Use the mount point to distinguish rows and the volume UUID to pin an actionable selection across refreshes.
If that selection disappears, wait for a new selection before offering to unmount a volume.
The worker checks the selected mount point along with the device and UUID before it issues the command.

The startup disk name in the path bar, tab and tooltip comes from the storage snapshot.
Keep the path unchanged for navigation, drops and the address field.
