package fs

// The trash of the freedesktop.org specification (Trash 1.0), which every Linux desktop reads: a file goes to the
// home trash ($XDG_DATA_HOME/Trash) when it is on the same volume, else to the trash at the top of its own volume
// (<top>/.Trash-<uid>). Beside it in info/ a <name>.trashinfo says where it was and when it went, so that the desktop's
// trash can put it back. The file is renamed, never copied: a trash is always on the file's volume.

import "gt:location"
import "core:fmt"
import "core:os"
import "core:strings"
import "core:sys/linux"
import "core:time"
import "core:time/timezone"
import "gt:platform"

// Moves `path` to the trash; `in_trash` is its path in the trash (files/<name>: what untrash puts back).
trash_native :: proc(path: string, allocator := context.allocator) -> (in_trash: string, e: Error) {
	dev, ok := device_of(path)
	if !ok { return "", .Not_Found }
	dir := home_trash(context.temp_allocator)
	_ = os.make_directory_all(parent(dir))   // (a new account may have no ~/.local/share yet)
	if hdev, hok := device_of(parent(dir)); !hok || hdev != dev {
		top := volume_top(path, dev)
		dir = join(top, fmt.tprintf(".Trash-%d", u32(linux.getuid())), context.temp_allocator)
	}
	files := join(dir, "files", context.temp_allocator)
	info := join(dir, "info", context.temp_allocator)
	for d in ([]string{dir, files, info}) {
		if err := linux.mkdir(cpath_t(d), {.IRUSR, .IWUSR, .IXUSR}); err != .NONE && err != .EEXIST { return "", .Denied }
	}

	// a name of its own in the trash, taken by making its .trashinfo (O_EXCL: two programs never take the same)
	name := base(path)
	info_file: linux.Fd = -1
	for n := 1; n < 10000; n += 1 {
		candidate := n == 1 ? name : numbered_name(name, n, context.temp_allocator)
		fd, err := linux.open(cpath_t(join(info, strings.concatenate({candidate, ".trashinfo"}, context.temp_allocator), context.temp_allocator)), {.WRONLY, .CREAT, .EXCL, .CLOEXEC}, {.IRUSR, .IWUSR})
		if err == .EEXIST { continue }
		if err != .NONE { return "", .Denied }
		info_file, name = fd, candidate
		break
	}
	if info_file < 0 { return "", .Exists }
	info_path := join(info, strings.concatenate({name, ".trashinfo"}, context.temp_allocator), context.temp_allocator)
	text := fmt.tprintf("[Trash Info]\nPath=%s\nDeletionDate=%s\n", url_path(path), local_date_time())
	_, werr := linux.write(info_file, transmute([]u8)text)
	linux.close(info_file)
	if werr != .NONE {
		linux.unlink(cpath_t(info_path))
		return "", .No_Space
	}
	to := join(files, name, allocator)
	if re := rename(path, to); re != .None {
		linux.unlink(cpath_t(info_path))
		delete(to, allocator)
		return "", re
	}
	return to, .None
}

// Puts back what trash moved to `in_trash` (<trash>/files/<name>): to the path its .trashinfo names (or to `to`, a name
// of its own beside it), which must be free (fs.rename never goes over a name). `original`: where it is again.
untrash :: proc(in_trash: string, allocator := context.allocator, to := "") -> (original: string, e: Error) {
	info_path := trash_record(in_trash)
	data, err := os.read_entire_file(info_path, context.temp_allocator)
	if err != nil { return "", .Not_Found }
	target := to != "" ? to : info_origin(string(data))
	if target == "" { return "", .Other }
	_ = os.make_directory_all(parent(target))
	if re := rename(in_trash, target); re != .None { return "", re }
	linux.unlink(cpath_t(info_path))
	return strings.clone(target, allocator), .None
}

// Where untrash puts `in_trash` back, as its .trashinfo says.
trash_origin :: proc(in_trash: string, allocator := context.temp_allocator) -> (original: string, ok: bool) {
	data, err := os.read_entire_file(trash_record(in_trash), context.temp_allocator)
	if err != nil { return }
	from := info_origin(string(data))
	if from == "" { return }
	return strings.clone(from, allocator), true
}

// The path a .trashinfo's Path= names ("" none; temp memory).
@(private = "file")
info_origin :: proc(text: string) -> string {
	text := text
	to := ""
	for line in strings.split_lines_iterator(&text) {
		if strings.has_prefix(line, "Path=") { to = location.percent_decode(strings.trim_space(line[len("Path="):])) }
	}
	return to
}

// The trash of Linux is a folder: read as any other.
list_trash :: proc(l: ^Listing, path: string) -> (e: Error, done: bool) { return .None, false }

// The trash's folder is named as a folder is.
trash_title :: proc(path: string) -> string { return "" }

// The record beside an item of the trash (<trash>/files/<name>): its info/<name>.trashinfo, which goes with the item
// when the trash is emptied.
trash_record :: proc(in_trash: string, allocator := context.temp_allocator) -> string {
	dir := parent(parent(in_trash))
	return join(join(dir, "info", context.temp_allocator), strings.concatenate({base(in_trash), ".trashinfo"}, context.temp_allocator), allocator)
}

@(private = "file")
cpath_t :: proc(path: string) -> cstring { return strings.clone_to_cstring(path, context.temp_allocator) }

home_trash :: proc(allocator := context.allocator) -> string {
	return join(platform.user_dir(.Data, "", context.temp_allocator), "Trash", allocator)
}

// The home trash's folder of the files in it.
trash_files_dir :: proc(allocator := context.temp_allocator) -> string {
	return join(home_trash(context.temp_allocator), "files", allocator)
}

// The folder trash:///<rest> stands for: `rest` under the trash's files.
trash_path :: proc(rest: string, allocator := context.allocator) -> string {
	r := strings.trim(rest, "/")
	if r == "" { return trash_files_dir(allocator) }
	return join(trash_files_dir(), r, allocator)
}

// The folder at the top of the volume that holds `path`: the last folder up the path still on device `dev`.
@(private = "file")
volume_top :: proc(path: string, dev: u64) -> string {
	at := path
	for {
		up := parent(at)
		if up == "" { return at }
		d, ok := device_of(up)
		if !ok || d != dev { return at }
		at = up
	}
}

// The path as the specification writes it: every byte but the unreserved ones and '/' as %XX.
@(private = "file")
url_path :: proc(path: string) -> string {
	b := strings.builder_make(context.temp_allocator)
	for i in 0 ..< len(path) {
		c := path[i]
		switch c {
		case 'a' ..= 'z', 'A' ..= 'Z', '0' ..= '9', '-', '_', '.', '~', '/':
			strings.write_byte(&b, c)
		case:
			fmt.sbprintf(&b, "%%%02X", c)
		}
	}
	return strings.to_string(b)
}

// "2026-11-09T21:40:05", the local time.
@(private = "file")
local_date_time :: proc() -> string {
	dt, _ := time.time_to_datetime(time.now())
	if tz, ok := timezone.region_load("local", context.temp_allocator); ok {
		if local, lok := timezone.datetime_to_tz(dt, tz); lok { dt = local }
	}
	return fmt.tprintf("%04d-%02d-%02dT%02d:%02d:%02d", dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second)
}
