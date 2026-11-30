const std = @import("std");
const janet = @import("./janet.zig");

pub fn main(init: std.process.Init) !u8 {
    _ = janet.init();
    defer janet.deinit();

    const env = janet.coreEnv(null);

    janet.cfunsPrefix(env, "foo", &janet.cfuns);

    _ = janet.dostring(env,
        \\(do
        \\  (print "hello world")
        \\  (print (foo/add 40 2)))
    , "main", null);

    const io = init.io;
    const gpa = init.gpa;
    _ = gpa;
    const arena = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    var wtf_config: Config = .{};

    if (args.len > 1) {
        if (std.meta.stringToEnum(CmdlineOpts, args[1])) |option| {
            switch (option) {
                .@"-h", .@"--help" => printHelp(io),
                .@"--version" => printVersion(io),
                .@"--verbose" => wtf_config.verbose = true,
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
    _ = io;
    std.debug.print("{s}\n", .{helpMsg});
}

const helpMsg =
    \\usage: wtf
;

fn printVersion(io: std.Io) void {
    _ = io;
    std.debug.print("wtf {}.{}.{} GPL Copyright © 30th, November 2026 ", .{ version.major, version.patch, version.minor });
}

const version = std.SemanticVersion{
    .major = 0,
    .patch = 0,
    .minor = 1,
};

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
