// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");
const build_zon = @import("build.zig.zon");

const addJanetLibrary = @import("build/janet.zig").addLibrary;
const parseJanetVersion = @import("build/janet.zig").parseVersion;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const strip = switch (optimize) {
        .fast, .small, .safe => true,
        else => false,
    };

    const version = std.SemanticVersion.parse(build_zon.version) catch @panic("Failed to parse wtf version");
    const zig_version = std.SemanticVersion.parse(build_zon.minimum_zig_version) catch @panic("Failed to parse Zig version");
    const janet_version = parseJanetVersion(build_zon.dependencies.janet.url);

    const mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .strip = strip,
    });

    const options = b.addOptions();
    options.addOption(std.SemanticVersion, "version", version);
    options.addOption(std.SemanticVersion, "zig_version", zig_version);
    options.addOption(std.SemanticVersion, "janet_version", janet_version);
    mod.addOptions("build_options", options);

    const janet = addJanetLibrary(b, .{
        .target = target,
        .optimize = optimize,
        .strip = strip,
    });
    mod.addImport("c_janet", janet);

    const exe = b.addExecutable(.{
        .name = "wtf",
        .root_module = mod,
    });
    b.installArtifact(exe);

    const run_step = b.step("run", "Run wtf");
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();

    const test_step = b.step("test", "Run wtf tests");
    const test_exe = b.addTest(.{
        .root_module = mod,
    });
    const test_cmd = b.addRunArtifact(test_exe);
    test_step.dependOn(&test_cmd.step);

    const check_step = b.step("check", "Check if wtf compiles");
    const check_exe = b.addExecutable(.{
        .name = "wtf",
        .root_module = mod,
    });
    check_step.dependOn(&check_exe.step);

    // tools
    addToolLicense(b);
}

fn addToolLicense(b: *std.Build) void {
    const license_step = b.step("license", "Check wtf licensing");
    const license_exe = b.addExecutable(.{
        .name = "license",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/license.zig"),
            .target = b.graph.host,
            .optimize = .debug,
        }),
    });
    license_exe.root_module.addAnonymousImport("reuse_toml", .{
        .root_source_file = b.path("REUSE.toml"),
    });
    const license_cmd = b.addRunArtifact(license_exe);
    license_cmd.addPassthruArgs();
    license_step.dependOn(&license_cmd.step);
}
