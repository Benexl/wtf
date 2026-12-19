// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const std = @import("std");

const esc: []const u8 = "\x1b";

pub const reset: []const u8 = esc ++ "[0m";
pub const fg_color_fmt: []const u8 = esc ++ "[38;2;{[r]};{[g]};{[b]}m";
pub const bg_color_fmt: []const u8 = esc ++ "[48;2;{[r]};{[g]};{[b]}m";
pub const bold: []const u8 = esc ++ "[1m";
pub const underline: []const u8 = esc ++ "[4m";
pub const strikethrough: []const u8 = esc ++ "[9m";

pub const Options = struct {
    fg_color: ?Color = null,
    bg_color: ?Color = null,
    bold: bool = false,
    underline: bool = false,
    strikethrough: bool = false,
};

pub const Color = struct {
    r: u8,
    g: u8,
    b: u8,

    const Mode = enum { fg, bg };
    pub const red: Color = .init(255, 0, 0);
    pub const green: Color = .init(0, 255, 0);
    pub const blue: Color = .init(0, 0, 255);
    pub const white: Color = .init(255, 255, 255);
    pub const black: Color = .init(0, 0, 0);

    pub fn init(r: u8, g: u8, b: u8) Color {
        return .{
            .r = r,
            .g = g,
            .b = b,
        };
    }

    pub fn fmt(color: Color, comptime mode: Mode) Color.Formatter(mode) {
        return Color.Formatter(mode){
            .value = color,
        };
    }

    pub fn Formatter(comptime mode: Mode) type {
        return switch (mode) {
            .fg => struct {
                value: Color,

                pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
                    try writer.print(fg_color_fmt, .{
                        .r = self.value.r,
                        .g = self.value.g,
                        .b = self.value.b,
                    });
                }
            },
            .bg => struct {
                value: Color,

                pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
                    try writer.print(bg_color_fmt, .{
                        .r = self.value.r,
                        .g = self.value.g,
                        .b = self.value.b,
                    });
                }
            },
        };
    }
};

pub fn fmt(value: []const u8, options: Options) Formatter() {
    return Formatter(){ .value = value, .options = options };
}

pub fn Formatter() type {
    return struct {
        value: []const u8,
        options: Options,

        pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
            if (self.options.fg_color) |color| try writer.print("{f}", .{color.fmt(.fg)});
            if (self.options.bg_color) |color| try writer.print("{f}", .{color.fmt(.bg)});

            try writer.print("{[bold]s}{[underline]s}{[strikethrough]s}{[value]s}{[/]s}", .{
                .bold = if (self.options.bold) bold else "",
                .underline = if (self.options.underline) underline else "",
                .strikethrough = if (self.options.strikethrough) strikethrough else "",
                .value = self.value,
                .@"/" = if (self.options.fg_color != null or self.options.bg_color != null or self.options.bold or self.options.underline or self.options.strikethrough) reset else "",
            });
        }
    };
}
