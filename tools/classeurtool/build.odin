package classeurtool

// build, test, check: the toolkit's (toolbox.build_commands), with classeur's own checks.

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:time"
@(require) import base "gt:base"
import changelog "gt:changelog"
import cli "gt:cli"
import tk_process "gt:process"
import toolbox "gt:toolbox"

// (src/fs and tools/classeurtool run via toolbox.program_test; src runs sharded across processes by test_src_sharded)
@(rodata) FAST_TESTS := [?]toolbox.Test_Package{{path = "src/fs"}, {path = "tools/classeurtool"}}
@(rodata) ALL_TESTS  := [?]toolbox.Test_Package{{path = "src", one_thread = true}, {path = "src/fs"}, {path = "tools/classeurtool"}}
@(rodata) CHECKS     := [?]toolbox.Build_Check{check_systems, check_fs_other}

build_options :: proc() -> toolbox.Build_Options {
	p := project()
	return {project = p, changelog_command = changelog.command(p), tests = FAST_TESTS[:], catalogues = I18N, checks = CHECKS[:], prepare = prepare_warp}
}

all_tests_options :: proc() -> toolbox.Build_Options {
	p := project()
	return {project = p, changelog_command = changelog.command(p), tests = ALL_TESTS[:], catalogues = I18N, checks = CHECKS[:], prepare = prepare_warp}
}

// `prepare`: builds the native library (and Windows resource/launcher/Agility SDK/WARP) so CI can cache it right away.
run_prepare :: proc(args: []string) -> cli.Exit {
	if len(args) > 0 { fmt.eprintln("classeurtool prepare"); return .Usage }
	p := project()
	if !toolbox.build_native(p) { return .Failed }
	if !prepare_warp(p) { return .Failed }
	return .Done
}

// `test [names]`: with names, runs only those tests of src; else runs src sharded across processes, then src/fs and the tool.
run_test :: proc(args: []string) -> cli.Exit {
	if len(args) > 1 { fmt.eprintln("classeurtool test [pkg.test_a,pkg.test_b]"); return .Usage }
	if len(args) == 1 { return toolbox.ended(toolbox.program_test(all_tests_options(), args[0])) }
	if !test_src_sharded(project()) { return .Failed }
	return toolbox.ended(toolbox.program_test(build_options()))
}

// `check`: every check of toolbox.program_check (changelog, scopes, i18n, flake, odin check, cross-checks, tool,
// src/fs, classeurtool, release build, launcher) plus sharded src tests.
run_check :: proc(args: []string) -> cli.Exit {
	if len(args) > 0 { fmt.eprintln("classeurtool check"); return .Usage }
	return toolbox.ended(check_all())
}

check_all :: proc() -> bool {
	if !toolbox.program_check(build_options()) { return false }
	return test_src_sharded(project())
}

// Scans `dir` for every `@(test)` procedure that compiles on this OS (matching `#+build` tags and `_<os>.odin`
// suffixes) and returns their sorted `classeur.<name>` selectors for `-tests:`.
discover_src_tests :: proc(dir: string, allocator := context.temp_allocator) -> []string {
	entries, err := os.read_all_directory_by_path(dir, context.temp_allocator)
	if err != nil { return nil }
	names := make([dynamic]string, allocator)
	for e in entries {
		if e.type == .Directory || !strings.has_suffix(e.name, ".odin") { continue }
		if strings.has_suffix(e.name, "_linux.odin") && ODIN_OS != .Linux { continue }
		if strings.has_suffix(e.name, "_windows.odin") && ODIN_OS != .Windows { continue }
		if strings.has_suffix(e.name, "_darwin.odin") && ODIN_OS != .Darwin { continue }
		data, rerr := os.read_entire_file(e.fullpath, context.temp_allocator)
		if rerr != nil { continue }
		text := string(data)
		if !file_matches_os(text) { continue }
		saw_test := false
		for raw in strings.split_lines_iterator(&text) {
			line := strings.trim_space(raw)
			if line == "" || strings.has_prefix(line, "//") { continue }
			if strings.has_prefix(line, "@(test)") {
				saw_test = true
				rest := strings.trim_space(line[len("@(test)"):])
				if rest == "" { continue }
				line = rest
			}
			if saw_test {
				if idx := strings.index(line, "::"); idx > 0 && strings.contains(line[idx:], "proc") {
					ident := strings.trim_space(line[:idx])
					if ident != "" { append(&names, fmt.tprintf("classeur.%s", ident)) }
					saw_test = false
				} else if !strings.has_prefix(line, "@") {
					saw_test = false
				}
			}
		}
	}
	slice.sort(names[:])
	return names[:]
}

@(private = "file")
file_matches_os :: proc(text: string) -> bool {
	rest := text
	for raw in strings.split_lines_iterator(&rest) {
		line := strings.trim_space(raw)
		if line == "" || strings.has_prefix(line, "//") { continue }
		if !strings.has_prefix(line, "#+build ") { return true }
		tag := strings.trim_space(line[len("#+build "):])
		switch tag {
		case "linux":   return ODIN_OS == .Linux
		case "windows": return ODIN_OS == .Windows
		case "darwin":  return ODIN_OS == .Darwin
		}
		return true
	}
	return true
}

// Compiles `build/test_src` once and runs its tests in parallel across isolated child processes (each with
// ODIN_TEST_THREADS=1 so per-process env/session state never races, and separate XDG_CACHE_HOME per shard on Linux).
test_src_sharded :: proc(p: toolbox.Project) -> bool {
	if !toolbox.build_native(p) { return false }
	if !prepare_warp(p) { return false }
	_ = os.make_directory_all("build")

	exe := fmt.tprintf("build/test_src%s", toolbox.EXE_SUFFIX)
	extra := []string{
		"-build-mode:test",
		"-define:TOOLKIT_BLOCKING_CHECK=true",
		"-define:ODIN_TEST_THREADS=1",
		"-define:ODIN_TEST_LOG_STATE_CHANGES=true",
		fmt.tprintf("-out:%s", exe),
	}
	if !toolbox.run(toolbox.odin_command(p, "build", "src", extra), {echo = true}) { return false }

	tests := discover_src_tests("src")
	if len(tests) == 0 {
		fmt.eprintln("test_src_sharded: no @(test) procedures found in src/")
		return false
	}
	shards := clamp(os.get_processor_core_count(), 1, 4)
	if env_s := strings.trim_space(os.get_env("CLASSEUR_TEST_SHARDS", context.temp_allocator)); env_s != "" {
		if parsed, ok := strconv.parse_int(env_s); ok && parsed >= 1 { shards = parsed }
	}
	if len(tests) < 8 { shards = 1 }
	if shards > len(tests) { shards = len(tests) }

	Shard :: struct {
		proc_handle: os.Process,
		log_file:    ^os.File,
		log_path:    string,
		count:       int,
		started:     bool,
	}
	runs := make([]Shard, shards, context.temp_allocator)
	began := time.tick_now()
	fmt.printfln("> running %d src tests across %d shards (%s)", len(tests), shards, exe)

	when ODIN_OS == .Linux {
		abs_build, _ := os.get_absolute_path("build", context.temp_allocator)
		lvp := ""
		given, _ := os.lookup_env("VK_DRIVER_FILES", context.temp_allocator)
		if !strings.contains(given, "lvp_icd") {
			if found_lvp, ok := base.software_vulkan_driver(); ok { lvp = found_lvp }
		}
	}

	for i in 0 ..< shards {
		mine := make([dynamic]string, context.temp_allocator)
		for name, k in tests {
			if k % shards == i { append(&mine, name) }
		}
		log_path := fmt.tprintf("build/test_src_shard_%d.log", i + 1)
		f, ferr := os.open(log_path, {.Write, .Create, .Trunc, .Inheritable})
		if ferr != nil {
			fmt.eprintfln("%s: %v", log_path, ferr)
			return false
		}
		env: []string
		when ODIN_OS == .Linux {
			cache_dir := fmt.tprintf("%s/test_cache_%d", abs_build, i + 1)
			_ = os.make_directory_all(cache_dir)
			cache_env := fmt.tprintf("XDG_CACHE_HOME=%s", cache_dir)
			if lvp != "" {
				env = toolbox.env_with({"VK_ICD_FILENAMES"}, fmt.tprintf("VK_DRIVER_FILES=%s", lvp), cache_env)
			} else {
				env = toolbox.env_with(nil, cache_env)
			}
		}
		cmd := []string{exe, fmt.tprintf("-tests:%s", strings.join(mine[:], ",", context.temp_allocator))}
		desc := os.Process_Desc{command = cmd, env = env, stdout = f, stderr = f}
		ph, perr := tk_process.start(desc)
		if perr != nil {
			os.close(f)
			fmt.eprintfln("shard %d/%d cannot start: %v", i + 1, shards, perr)
			return false
		}
		runs[i] = {proc_handle = ph, log_file = f, log_path = log_path, count = len(mine), started = true}
	}

	all_ok := true
	for i in 0 ..< shards {
		r := &runs[i]
		if !r.started { all_ok = false; continue }
		state, werr := os.process_wait(r.proc_handle, os.TIMEOUT_INFINITE)
		os.close(r.log_file)
		data, _ := os.read_entire_file(r.log_path, context.temp_allocator)
		text := string(data)
		missing := strings.contains(text, "No test found for the name")
		ok := werr == nil && toolbox.succeeded(state) && !missing
		if ok {
			fmt.printfln("  shard %d/%d (%d tests): ok", i + 1, shards, r.count)
			_ = os.remove(r.log_path)
		} else {
			all_ok = false
			fmt.eprintfln("  shard %d/%d (%d tests): FAILED (exit %d)\n%s", i + 1, shards, r.count, toolbox.exit_code(state), text)
		}
	}
	if all_ok {
		_ = os.remove(exe)
		fmt.printfln("all %d src tests passed across %d shards in %.1fs", len(tests), shards, time.duration_seconds(time.tick_since(began)))
	}
	return all_ok
}

// Windows: keep WARP 1.0.22 (Shader Model 6.9, fetched by tk fetch_d3d12) beside build/test_*.exe so headless tests on
// GPU-less runners (whose system WARP stops at SM 6.8) initialize Direct3D 12. Never packaged in release archives.
prepare_warp :: proc(p: toolbox.Project) -> bool {
	when ODIN_OS == .Windows {
		src := fmt.tprintf("%s/build/d3d10warp.dll", toolbox.toolkit_dir(p))
		dst := "build/d3d10warp.dll"
		if !os.exists(src) { return true }
		_ = os.make_directory_all("build")
		if err := os.copy_file(dst, src); err != nil && !os.exists(dst) {
			fmt.eprintfln("prepare_warp: %s cannot be written: %v", dst, err)
			return false
		}
	}
	return true
}

// Windows: the file system's code of the other system (the program is written for both; Linux checks Windows itself).
check_fs_other :: proc(p: toolbox.Project) -> bool {
	when ODIN_OS == .Windows {
		return toolbox.run({"odin", "check", "src/fs", fmt.tprintf("-collection:gt=%s/src", toolbox.toolkit_dir(p)), "-vet", "-no-entry-point", "-target:linux_amd64"}, {echo = true})
	} else {
		return true
	}
}

// The system and the interface apart: the interface (src/*.odin) asks src/fs and the toolkit (platform, desktop) what
// differs between the systems, and says nothing of them itself. A difference of the program's own is a constant in a
// file of the system's name (system_windows.odin, system_other.odin), never a `when ODIN_OS` in the interface.
check_systems :: proc(_: toolbox.Project) -> bool {
	files, ok_files := source_files("src")
	if !ok_files { return false }
	ok := true
	for f in files {
		if !strings.has_suffix(f.name, ".odin") || strings.has_suffix(f.name, "_test.odin") || strings.has_prefix(f.name, "system_") { continue }
		data, rerr := os.read_entire_file(f.fullpath, context.temp_allocator)
		if rerr != nil { continue }
		text := string(data)
		n := 0
		for line in strings.split_lines_iterator(&text) {
			n += 1
			if strings.contains(line, "ODIN_OS") {
				fmt.eprintfln("%s:%d: the interface knows the system: ask src/fs or the toolkit, or put a constant in a system_<os>.odin", f.fullpath, n)
				ok = false
			}
		}
	}
	return ok
}

// The program's sources: src/*.odin and those of its packages below (src/update...), src/fs aside (the system's own,
// where ODIN_OS belongs; it builds no interface).
@(private = "file")
source_files :: proc(dir: string) -> (files: [dynamic]os.File_Info, ok: bool) {
	files.allocator = context.temp_allocator
	list, err := os.read_all_directory_by_path(dir, context.temp_allocator)
	if err != nil { return files, false }
	for f in list {
		if f.type == .Directory {
			if f.name == "fs" { continue }
			sub, sub_ok := source_files(f.fullpath)
			if !sub_ok { return files, false }
			append(&files, ..sub[:])
			continue
		}
		append(&files, f)
	}
	return files, true
}
