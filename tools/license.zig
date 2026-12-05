const std = @import("std");

const reuse_toml = @embedFile("reuse_toml");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const reuse_table: ReuseTable = .fromToml(arena, reuse_toml);
    const reuse_json = try std.json.Stringify.valueAlloc(arena, reuse_table, .{ .whitespace = .indent_2 });
    std.debug.print("{s}", .{reuse_json});
}

const ReuseTable = struct {
    version: u8,
    annotations: []Annotation = &.{},
    const Annotation = struct {
        path: []const u8 = "",
        precedence: []const u8 = "",
        spdx_file_copyright_text: []const u8 = "",
        spdx_license_identifier: []const u8 = "",
    };

    pub fn fromToml(arena: std.mem.Allocator, toml: []const u8) ReuseTable {
        var toml_iterator = std.mem.tokenizeAny(u8, toml, "\n");

        // Parse the reuse version
        var version: u8 = undefined;
        if (toml_iterator.next()) |version_line| {
            const version_start = "version = ";
            if (!std.mem.startsWith(u8, version_line, version_start)) {
                @panic("Reuse Version unspecified");
            }
            version = std.fmt.parseInt(u8, version_line[version_start.len..], 10) catch @panic("Invalid integer for reuse version");
        } else {
            @panic("Missing version line at top level");
        }

        // Parse the annotations
        var annotations_array = std.ArrayList(Annotation).initCapacity(arena, 10) catch @panic("Failed to initialize annotations_array OOM");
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
            } else if (std.mem.startsWith(u8, line, path_start)) {
                annotations_array.items[annotation_current_index].path = line[path_start.len .. line.len - 1];
            } else if (std.mem.startsWith(u8, line, precedence_start)) {
                annotations_array.items[annotation_current_index].precedence = line[precedence_start.len .. line.len - 1];
            } else if (std.mem.startsWith(u8, line, spdx_file_copyright_text_start)) {
                annotations_array.items[annotation_current_index].spdx_file_copyright_text = line[spdx_file_copyright_text_start.len .. line.len - 1];
            } else if (std.mem.startsWith(u8, line, spdx_license_identifier_start)) {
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
};
