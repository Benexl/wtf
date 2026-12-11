// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");
const ansi = @import("ansi.zig");

pub fn main(init: std.process.Init) !u8 {
    const io = init.io;
    const gpa = init.gpa;
    _ = gpa;
    const arena = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    var config: Config = .{};

    if (args.len > 1) {
        if (std.meta.stringToEnum(CmdlineOpts, args[1])) |option| {
            switch (option) {
                .@"-h", .@"--help" => printHelp(io),
                .@"--version" => printVersion(io),
                .@"--verbose" => config.verbose = true,
            }
        } else {
            return @backingInt(ExitCode.unknown_option);
        }
    }
    return @backingInt(ExitCode.ok);
}

const Config = struct {
    verbose: bool = false,
};

fn printHelp(io: std.Io) void {
    var stdout: std.Io.File = .stdout();
    var buffer: [4096]u8 = undefined;
    var stdout_writer = stdout.writer(io, &buffer);
    var writer = &stdout_writer.interface;

    writer.print(helpMsg, .{}) catch @panic("Failed to write");

    writer.flush() catch @panic("Failed to flush");
}

const helpMsg =
    \\usage: wtf
;

fn printVersion(io: std.Io) void {
    const version_txt =
        \\{[bold]s}wtf{[reset]s}    v{[wtf_major]}.{[wtf_minor]}.{[wtf_patch]} GPL 3.0 Copyright © 30th, November 2026 Benexl Projects
        \\{[bold]s}Dependencies:{[reset]s}
        \\{[bold]s}Zig{[reset]s}    v{[zig_major]}.{[zig_minor]}.{[zig_patch]} MIT Copyright © Zig contributors
        \\{[bold]s}Janet{[reset]s}  v{[janet_major]}.{[janet_minor]}.{[janet_patch]} MIT Copyright © Calvin Rose and contributors
    ;
    var stdout: std.Io.File = .stdout();
    var buffer: [512]u8 = undefined;
    var stdout_writer = stdout.writer(io, &buffer);
    var writer = &stdout_writer.interface;

    writer.print(version_txt ++ "\n", .{
        .wtf_major = version.major,
        .wtf_minor = version.minor,
        .wtf_patch = version.patch,
        .zig_major = zig_version.major,
        .zig_minor = zig_version.minor,
        .zig_patch = zig_version.patch,
        .janet_major = janet_version.major,
        .janet_minor = janet_version.minor,
        .janet_patch = janet_version.patch,
        .bold = ansi.bold,
        .reset = ansi.reset,
    }) catch @panic("Failed to write");

    writer.flush() catch @panic("Failed to flush");
}

const version = @import("build_options").version;
const zig_version = @import("build_options").zig_version;
const janet_version = @import("build_options").janet_version;

const CmdlineOpts = enum {
    @"-h",
    @"--help",
    @"--verbose",
    @"--version",
};

const ExitCode = enum(u8) {
    ok = 0,
    unknown_option = 1,
};

test {
    _ = @import("fuzzy_matcher.zig");
    _ = @import("ansi.zig");
    _ = @import("janet.zig");
}
