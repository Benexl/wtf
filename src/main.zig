// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");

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

fn printHelp(io: std.Io) PrintError!void {
    var stdout: std.Io.File = .stdout();
    var buffer: [4096]u8 = undefined;
    var stdout_writer = stdout.writer(io, &buffer);

    const t: std.Io.Terminal = .{
        .writer = &stdout_writer.interface,
        .mode = try .detect(io, stdout, false, true),
    };

    try t.setColor(.bold);
    try t.setColor(.green);
    try t.writer.writeAll("Usage: ");
    try t.setColor(.reset);

    try t.writer.writeAll("wtf [OPTIONS]\n");

    try t.writer.flush();
}

fn printVersion(io: std.Io) PrintError!void {
    var stdout: std.Io.File = .stdout();
    var buffer: [4096]u8 = undefined;
    var stdout_writer = stdout.writer(io, &buffer);

    const t: std.Io.Terminal = .{
        .writer = &stdout_writer.interface,
        .mode = try .detect(io, stdout, false, true),
    };

    try t.setColor(.bold);
    try t.writer.print("wtf", .{});
    try t.setColor(.reset);
    try t.writer.splatByteAll(' ', 4);
    try t.writer.print("v{f} GPL 3.0 Copyright © 30th, November 2026 Benexl and Contributors\n", .{version});

    try t.setColor(.bold);
    try t.writer.writeAll("Dependencies:\n");
    try t.setColor(.reset);

    try t.setColor(.bold);
    try t.writer.print("Zig", .{});
    try t.setColor(.reset);
    try t.writer.splatByteAll(' ', 4);
    try t.writer.print("v{f} MIT Copyright © Zig contributors\n", .{zig_version});

    try t.setColor(.bold);
    try t.writer.print("Janet", .{});
    try t.setColor(.reset);
    try t.writer.splatByteAll(' ', 2);
    try t.writer.print("v{f} MIT Copyright © Calvin Rose and contributors\n", .{janet_version});

    try t.writer.flush();
}

const version = @import("build_options").version;
const zig_version = @import("build_options").zig_version;
const janet_version = @import("build_options").janet_version;

const PrintError = std.Io.Writer.Error || std.Io.Cancelable || std.Io.UnexpectedError;

const ExitCode = enum(u8) {
    ok = 0,
    unknown_option = 1,
};

test {
    _ = @import("fuzzy_matcher.zig");
    _ = @import("janet.zig");
}
