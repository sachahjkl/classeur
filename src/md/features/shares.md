# Folder addresses and shares

A tab keeps a local path. On macOS, a file URL with an empty authority or `localhost` names a local path.
An SMB or NFS address names a Finder mount. Trame resolves it against the cached mount table on a worker.
It distinguishes a missing mount from an ambiguous identity. Classeur does not guess another account or mount point.

On macOS, only an explicit navigation can ask Trame to mount. Startup, session and layout restore only
resolve existing mounts. History goes back to the saved local path. No frame or folder refresh can request a mount.
After a successful mount, resolve the original address again. A refusal, cancellation or empty result leaves the
tab and its history at their current location.

Identical in-flight requests in one window can share a worker if they have the same permission to mount.
Each target keeps its own tab identity, navigation revision and history policy.
The interface accepts a reply only for the navigation that requested it. Refused admission adds no pending work.

A share account identifies a mount. It does not belong in a message, title or breadcrumb.
On macOS the address field keeps the local path. The mount root uses the validated share label.
If there is no validated label, show a generic message. Never use the supplied address as a fallback label.
Tab details show the exact local path for these shares, even when Home contains the mount point.
If Home is unknown, no path can use `~`. An empty prefix otherwise matches every absolute POSIX path.

On macOS, `trash:///` has no authority. Validate the original spelling before resolving the decoded path.
Reject a host, user or port even when the path is valid. The cached and worker paths must report the same refusal.
