# Folder groups

A group is an ordered list of shortcuts. It owns no files. Removing a shortcut or its group changes only the profile.
Shortcuts use the folder views and zoom steps. Their targets are absolute paths, not children of the group URI.
Resolve only visible rows. Two shortcuts can have the same display name.
Keep paths even when a share is offline. Opening the shortcut uses the same folder loader as any other navigation.

Sidebar rows with folder paths use the same native icon cache as the folder views. This includes known places, mounted volumes and the trash.
Section headings, discovered devices and unmounted volumes keep glyphs because they do not represent folder paths.
Rows share an icon column and gap. The volume bar starts at the label, and the icon rests beside the label.

Tabs and history use `group://custom/<id>`. The profile retains the highest ID even after the last group disappears.
Reusing a name must never redirect an old tab to an unrelated group.

Every window can write the whole profile. Copy changes to all windows with the same profile before the next save.
A new window reads the live value because the writer can still have a pending change.
Menus and dialogs retain the ID, not an array index or a pointer. Another window can reorder or remove the target.
