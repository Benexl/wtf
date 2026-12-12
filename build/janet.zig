// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");

const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    strip: bool,
};

pub fn addLibrary(b: *std.Build, options: Options) *std.Build.Module {
    if (b.systemIntegrationOption("janet", .{})) {
        const janet_h = b.addWriteFiles().add("janet.h", "#include <janet.h>\n");
        const translation = b.addTranslateC(.{
            .root_source_file = janet_h,
            .target = options.target,
            .optimize = options.optimize,
            .link_libc = true,
        });
        const mod = translation.createModule();

        mod.linkSystemLibrary("janet", .{});

        return mod;
    } else {
        const upstream = b.dependency("janet", .{});

        const bootstrap_exe = b.addExecutable(.{
            .name = "janet-bootstrap",
            .root_module = b.createModule(.{
                .optimize = .debug,
                .target = b.graph.host,
                .link_libc = true,
            }),
        });
        bootstrap_exe.root_module.addIncludePath(upstream.path("src/conf"));
        bootstrap_exe.root_module.addIncludePath(upstream.path("src/include"));
        bootstrap_exe.root_module.addCSourceFiles(.{
            .root = upstream.path(""),
            .files = bootstrap_files,
            .flags = cflags ++ .{"-DJANET_BOOTSTRAP"},
        });
        const bootstrap_run = b.addRunArtifact(bootstrap_exe);
        bootstrap_run.addDirectoryArg2(upstream.path(""), .{});
        const janet_c = bootstrap_run.captureStdOut(.{ .basename = "janet.c" });
        _ = bootstrap_run.captureStdErr(.{});

        const translation = b.addTranslateC(.{
            .root_source_file = upstream.path("src/include/janet.h"),
            .target = options.target,
            .optimize = options.optimize,
            .link_libc = true,
        });
        translation.addIncludePath(upstream.path("src/conf"));
        translation.addIncludePath(upstream.path("src/include"));
        const mod = translation.createModule();

        const lib = b.addLibrary(.{
            .name = "janet",
            .linkage = .static,
            .root_module = b.createModule(.{
                .target = options.target,
                .optimize = options.optimize,
                .strip = options.strip,
                .link_libc = true,
            }),
        });
        lib.root_module.addIncludePath(upstream.path("src/conf"));
        lib.root_module.addIncludePath(upstream.path("src/include"));
        lib.root_module.addCSourceFile(.{
            .file = janet_c,
            .language = .c,
            .flags = cflags,
        });
        mod.linkLibrary(lib);

        return mod;
    }
}

pub fn parseVersion(url: []const u8) std.SemanticVersion {
    const tag_marker = "/tags/v";
    const idx = std.mem.indexOf(u8, url, tag_marker) orelse @panic("Failed to parse Janet url");
    var rest = url[idx + tag_marker.len ..];

    const suffix = ".tar.gz";
    rest = rest[0 .. rest.len - suffix.len];

    return std.SemanticVersion.parse(rest) catch @panic("Failed to parse Janet version");
}

const cflags: []const []const u8 = &.{ "-std=c99", "-fvisibility=hidden" };

const bootstrap_files: []const []const u8 = &.{
    "src/core/abstract.c",
    "src/core/array.c",
    "src/core/asm.c",
    "src/core/buffer.c",
    "src/core/bytecode.c",
    "src/core/capi.c",
    "src/core/cfuns.c",
    "src/core/compile.c",
    "src/core/corelib.c",
    "src/core/debug.c",
    "src/core/emit.c",
    "src/core/ev.c",
    "src/core/ffi.c",
    "src/core/fiber.c",
    "src/core/filewatch.c",
    "src/core/gc.c",
    "src/core/inttypes.c",
    "src/core/io.c",
    "src/core/marsh.c",
    "src/core/math.c",
    "src/core/net.c",
    "src/core/os.c",
    "src/core/parse.c",
    "src/core/peg.c",
    "src/core/pp.c",
    "src/core/regalloc.c",
    "src/core/run.c",
    "src/core/specials.c",
    "src/core/state.c",
    "src/core/string.c",
    "src/core/strtod.c",
    "src/core/struct.c",
    "src/core/symcache.c",
    "src/core/table.c",
    "src/core/tuple.c",
    "src/core/util.c",
    "src/core/value.c",
    "src/core/vector.c",
    "src/core/vm.c",
    "src/core/wrap.c",
    "src/boot/array_test.c",
    "src/boot/boot.c",
    "src/boot/buffer_test.c",
    "src/boot/number_test.c",
    "src/boot/system_test.c",
    "src/boot/table_test.c",
};
