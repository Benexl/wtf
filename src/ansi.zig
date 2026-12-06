// SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
// SPDX-License-Identifier: GPL-3.0-or-later
const esc: []const u8 = "\x1b";

pub const reset: []const u8 = esc ++ "[0m";
pub const bold: []const u8 = esc ++ "[1m";
