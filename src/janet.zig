// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");

const c = @import("c_janet");

pub const init = c.janet_init;
pub const deinit = c.janet_deinit;
pub const coreEnv = c.janet_core_env;
pub const cfunsPrefix = c.janet_cfuns_prefix;

pub fn add(argc: i32, argv: [*c]c.Janet) callconv(.c) c.Janet {
    c.janet_fixarity(argc, 2);

    const a = c.janet_getnumber(argv, 0);
    const b = c.janet_getnumber(argv, 1);

    return c.janet_wrap_number(a + b);
}

pub const dostring = c.janet_dostring;
pub const cfuns = [_]c.JanetReg{
    .{ .name = "add", .cfun = add, .documentation = "" },
    .{ .name = null, .cfun = null, .documentation = null },
};

comptime {
    const expected_version = @import("build_options").janet_version;
    const version = std.SemanticVersion{
        .major = c.JANET_VERSION_MAJOR,
        .minor = c.JANET_VERSION_MINOR,
        .patch = c.JANET_VERSION_PATCH,
    };

    if (version.major != expected_version.major) {
        @compileError(std.fmt.comptimePrint("Janet version mismatch. Expected {f} but found {f}", .{ expected_version, version }));
    }
}
