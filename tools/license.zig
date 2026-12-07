// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");

const CmdlineOptions = enum {
    @"--check",
    @"--apply",
};

pub fn main(init: std.process.Init) !u8 {
    const arena = init.arena.allocator();
    const io = init.io;

    const reuse_toml = @embedFile("reuse_toml");
    const reuse_table = try ReuseTable.fromToml(arena, reuse_toml);

    const args = try init.minimal.args.toSlice(arena);

    if (args.len != 2) {
        std.debug.print("Expected an option. Please read tools/license.zig\n{s}\n", .{helpMessage});
        return 1;
    }

    const cmdline_option = if (std.meta.stringToEnum(CmdlineOptions, args[1])) |cmdline_option| cmdline_option else {
        std.debug.print("Unknown option: {s}\n{s}\n", .{ args[1], helpMessage });
        return 1;
    };

    const header_template =
        \\SPDX-FileCopyrightText: {[copyright_text]s}
        \\SPDX-License-Identifier: {[license_identifier]s}
    ;

    var return_code: u8 = 0;
    const cwd: std.Io.Dir = .cwd();
    switch (cmdline_option) {
        .@"--check" => {
            for (reuse_table.annotations) |annotation| {
                var header_aw: std.Io.Writer.Allocating = .init(arena);
                defer header_aw.deinit();

                const header_writer = &header_aw.writer;
                try header_writer.print(header_template, .{
                    .copyright_text = annotation.spdx_file_copyright_text,
                    .license_identifier = annotation.spdx_license_identifier,
                });

                const header_raw: []const u8 = header_writer.buffered();
                for (try annotation.parsePaths(arena, io)) |file_path| {
                    const header = try applyComment(arena, file_path, header_raw);

                    const first_bytes = init: {
                        const file_handle = try cwd.openFile(io, file_path, .{ .mode = .read_only });
                        defer file_handle.close(io);

                        var buffer: [4096]u8 = undefined;
                        var freader = file_handle.reader(io, &buffer);
                        const reader = &freader.interface;
                        break :init try reader.readAllocShort(arena, header.len);
                    };

                    if (!std.mem.eql(u8, header, first_bytes)) {
                        return_code = 1;
                        std.debug.print("Missing license: {s}\n", .{file_path});
                    }
                }
            }
        },
        .@"--apply" => {
            for (reuse_table.annotations) |annotation| {
                var header_aw: std.Io.Writer.Allocating = .init(arena);
                defer header_aw.deinit();

                const header_writer = &header_aw.writer;
                try header_writer.print(header_template, .{
                    .copyright_text = annotation.spdx_file_copyright_text,
                    .license_identifier = annotation.spdx_license_identifier,
                });

                const header_raw: []const u8 = header_writer.buffered();
                for (try annotation.parsePaths(arena, io)) |file_path| {
                    const header = try applyComment(arena, file_path, header_raw);

                    const file_content = init: {
                        const file_handle = try cwd.openFile(io, file_path, .{ .mode = .read_only });
                        defer file_handle.close(io);

                        var buffer: [4096]u8 = undefined;
                        var freader = file_handle.reader(io, &buffer);
                        const reader = &freader.interface;

                        break :init try reader.allocRemaining(arena, .unlimited);
                    };

                    if (!std.mem.startsWith(u8, file_content, header)) {
                        std.debug.print("Applying license to: {s}\n", .{file_path});

                        const temp_file_path = try std.mem.join(arena, "", &.{ file_path, ".tmp" });
                        {
                            const temp_file_handle = try cwd.createFile(io, temp_file_path, .{});
                            defer temp_file_handle.close(io);

                            var buffer: [4096]u8 = undefined;
                            var twriter = temp_file_handle.writer(io, &buffer);
                            const writer = &twriter.interface;

                            _ = try writer.write(header);
                            _ = try writer.write(file_content);

                            try writer.flush();
                        }

                        try cwd.rename(temp_file_path, cwd, file_path, io);
                    } else {
                        std.debug.print("Skipping: {s}\n", .{file_path});
                    }
                }
            }
        },
    }

    return return_code;
}

const helpMessage =
    \\Available options are:
    \\  --check: checks for license headers in all files
    \\  --apply: apply license headers in all files
;

/// Represents the reuse toml structure
const ReuseTable = struct {
    version: u8,
    annotations: []Annotation = &.{},

    pub const Annotation = struct {
        path: []const u8 = "",
        precedence: []const u8 = "",
        spdx_file_copyright_text: []const u8 = "",
        spdx_license_identifier: []const u8 = "",

        /// Returns a slice of paths relative to cwd that are caller owned
        pub fn parsePaths(annotation: *const Annotation, arena: std.mem.Allocator, io: std.Io) ![][]const u8 {
            var root_dir: std.Io.Dir = .cwd();
            const glob = "/**";
            const path = annotation.path;

            if (std.mem.endsWith(u8, path, glob)) {
                const dir_path = path[0 .. path.len - glob.len];
                var dir = try root_dir.openDir(io, dir_path, .{ .iterate = true });
                var dir_walker = try dir.walk(arena);
                var files: std.ArrayList([]const u8) = .empty;
                defer files.deinit(arena);

                while (try dir_walker.next(io)) |entry| {
                    if (entry.kind == .file) {
                        try files.append(arena, try std.Io.Dir.path.join(arena, &.{ dir_path, entry.basename }));
                    }
                }

                return files.toOwnedSlice(arena);
            } else {
                var files: std.ArrayList([]const u8) = try .initCapacity(arena, 1);
                defer files.deinit(arena);

                files.appendAssumeCapacity(path);

                return files.toOwnedSlice(arena);
            }
        }
    };

    /// Returns a ReuseTable thats caller owned
    pub fn fromToml(arena: std.mem.Allocator, toml: []const u8) !ReuseTable {
        var toml_iterator = std.mem.tokenizeAny(u8, toml, "\n");

        // Parse the reuse version
        var version: u8 = undefined;
        const version_start = "version = ";
        while (toml_iterator.next()) |line| {
            if (std.mem.startsWith(u8, line, version_start)) {
                version = std.fmt.parseInt(u8, line[version_start.len..], 10) catch @panic("Invalid integer for reuse version");
                break;
            }

            if (!std.mem.startsWith(u8, line, "#")) {
                @panic("Only comments are allowed before versionkv");
            }
        } else {
            @panic("Missing version line at top level");
        }

        // Parse the annotations
        var annotations_array = try std.ArrayList(Annotation).initCapacity(arena, 10);
        defer annotations_array.deinit(arena);

        var annotation_current_index: usize = undefined;

        const path_start = "path = \"";
        const precedence_start = "precedence = \"";
        const spdx_file_copyright_text_start = "SPDX-FileCopyrightText = \"";
        const spdx_license_identifier_start = "SPDX-License-Identifier = \"";

        while (toml_iterator.next()) |line| {
            if (std.mem.eql(u8, line, "[[annotations]]")) {
                if (annotations_array.items.len == 0) {
                    annotation_current_index = 0;
                } else {
                    annotation_current_index += 1;
                }

                annotations_array.appendAssumeCapacity(.{});
            } else if (std.mem.startsWith(u8, line, path_start) and std.mem.endsWith(u8, line, "\"")) {
                annotations_array.items[annotation_current_index].path = line[path_start.len .. line.len - 1];
            } else if (std.mem.startsWith(u8, line, precedence_start) and std.mem.endsWith(u8, line, "\"")) {
                annotations_array.items[annotation_current_index].precedence = line[precedence_start.len .. line.len - 1];
            } else if (std.mem.startsWith(u8, line, spdx_file_copyright_text_start) and std.mem.endsWith(u8, line, "\"")) {
                annotations_array.items[annotation_current_index].spdx_file_copyright_text = line[spdx_file_copyright_text_start.len .. line.len - 1];
            } else if (std.mem.startsWith(u8, line, spdx_license_identifier_start) and
                std.mem.endsWith(u8, line, "\""))
            {
                annotations_array.items[annotation_current_index].spdx_license_identifier = line[spdx_license_identifier_start.len .. line.len - 1];
            } else {
                std.debug.panic("Encountered an unexpected token during parsing: {s}", .{line});
            }
        }

        return .{
            .version = version,
            .annotations = annotations_array.toOwnedSliceAssert(),
        };
    }

    /// returns a json string slice thats caller owned
    pub fn toJson(reuse_table: *const ReuseTable, arena: std.mem.Allocator) ![]const u8 {
        return try std.json.Stringify.valueAlloc(arena, reuse_table, .{ .whitespace = .indent_2 });
    }

    /// returns a zon string slice thats caller owned
    pub fn toZon(reuse_table: *const ReuseTable, arena: std.mem.Allocator) ![]const u8 {
        var aw: std.Io.Writer.Allocating = .init(arena);
        defer aw.deinit();

        try std.zon.stringify.serialize(reuse_table, .{}, &aw.writer);
        return try aw.toOwnedSlice();
    }
};

/// Returns a commented string thats caller owned
fn applyComment(arena: std.mem.Allocator, file_path: []const u8, content: []const u8) ![]const u8 {
    const basename = std.Io.Dir.path.basename(file_path);
    const extension = std.Io.Dir.path.extension(basename);

    const eql = std.mem.eql;

    if (extension.len > 0) {
        if (eql(u8, ".zig", extension)) {
            return try applyLineComment(arena, content, "//");
        } else if (eql(u8, ".zon", extension)) {
            return try applyLineComment(arena, content, "//");
        } else if (eql(u8, ".toml", extension)) {
            return try applyLineComment(arena, content, "#");
        } else if (eql(u8, ".janet", extension)) {
            return try applyLineComment(arena, content, "//");
        } else if (eql(u8, ".md", extension)) {
            return try applyBlockComment(arena, content, "<!--", "-->");
        } else {
            std.debug.panic("Unexpected file extension: {s}", .{extension});
        }
    } else {
        if (eql(u8, ".gitignore", basename)) {
            return try applyLineComment(arena, content, "#");
        } else if (eql(u8, ".envrc", basename)) {
            return try applyLineComment(arena, content, "#");
        } else if (eql(u8, "justfile", basename)) {
            return try applyLineComment(arena, content, "#");
        } else {
            std.debug.panic("Unexpected file: {s}", .{extension});
        }
    }
}

/// Returns a line commented string thats caller owned
fn applyLineComment(arena: std.mem.Allocator, content: []const u8, comment_token: []const u8) ![]const u8 {
    var aw: std.Io.Writer.Allocating = .init(arena);
    defer aw.deinit();

    const writer = &aw.writer;

    var iterator = std.mem.splitAny(u8, content, "\n");
    while (iterator.next()) |line| {
        try writer.print("{s} {s}\n", .{ comment_token, line });
    }

    return try aw.toOwnedSlice();
}

/// Returns a block commented string thats caller owned
fn applyBlockComment(arena: std.mem.Allocator, content: []const u8, block_comment_start_token: []const u8, block_comment_end_token: []const u8) ![]const u8 {
    var aw: std.Io.Writer.Allocating = .init(arena);
    defer aw.deinit();

    const writer = &aw.writer;

    try writer.print("{s}\n{s}\n{s}\n", .{ block_comment_start_token, content, block_comment_end_token });

    return try aw.toOwnedSlice();
}
