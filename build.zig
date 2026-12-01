const std = @import("std");
const build_zon = @import("build.zig.zon");

const getJanetLibrary = @import("build/janet.zig").getJanetLibrary;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const version = std.SemanticVersion.parse(build_zon.version) catch @panic("Failed to parse version");

    const mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const options = b.addOptions();
    options.addOption(std.SemanticVersion, "version", version);
    mod.addOptions("build_options", options);

    // Setup dependencies
    const janet = getJanetLibrary(b, .{
        .target = target,
        .optimize = optimize,
    });
    mod.addImport("c_janet", janet.root_module);
    mod.linkLibrary(janet);

    // finish wtf setup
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
}
