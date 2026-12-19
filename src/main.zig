// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");
const ansi = @import("ansi.zig");

const CmdlineOpts = enum {
    @"-h",
    @"--help",
    @"--verbose",
    @"--version",
};

pub fn main(init: std.process.Init) !u8 {
    const io = init.io;
    const arena = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    var config: Config = .{};

    if (args.len > 1) {
        if (std.meta.stringToEnum(CmdlineOpts, args[1])) |option| {
            switch (option) {
                .@"-h", .@"--help" => try printHelp(io),
                .@"--version" => try printVersion(io),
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

fn printHelp(io: std.Io) std.Io.Writer.Error!void {
    var stdout: std.Io.File = .stdout();
    var buffer: [4096]u8 = undefined;
    var stdout_writer = stdout.writer(io, &buffer);
    const writer = &stdout_writer.interface;

    try writer.print(helpMsg, .{});

    try writer.flush();
}

const helpMsg =
    \\usage: wtf
;

fn printVersion(io: std.Io) std.Io.Writer.Error!void {
    const version_txt =
        \\{[bold]s}wtf{[/]s}    v{[wtf_version]f} GPL 3.0 Copyright © 30th, November 2026 Benexl and Contributors
        \\{[bold]s}Dependencies:{[/]s}
        \\{[bold]s}Zig{[/]s}    v{[zig_version]f} MIT Copyright © Zig contributors
        \\{[bold]s}Janet{[/]s}  v{[janet_version]f} MIT Copyright © Calvin Rose and contributors
    ;
    var stdout: std.Io.File = .stdout();
    var buffer: [4096]u8 = undefined;
    var stdout_writer = stdout.writer(io, &buffer);
    const writer = &stdout_writer.interface;

    try writer.print(version_txt ++ "\n", .{
        .wtf_version = version,
        .zig_version = zig_version,
        .janet_version = janet_version,
        .bold = ansi.bold,
        .@"/" = ansi.reset,
    });

    try writer.flush();
}

const version = @import("build_options").version;
const zig_version = @import("build_options").zig_version;
const janet_version = @import("build_options").janet_version;

const ExitCode = enum(u8) {
    ok = 0,
    unknown_option = 1,
};

test {
    _ = @import("fuzzy_matcher.zig");
    _ = @import("ansi.zig");
    _ = @import("janet.zig");
}
