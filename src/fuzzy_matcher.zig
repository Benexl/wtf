const std = @import("std");


/// a naive implementation of edit distance using recursion (requires no allocations)
pub fn naiveEditDistance(source: []const u8, target: []const u8) usize {
    if (source.len == 0) return target.len;
    if (target.len == 0) return source.len;

    const delta = @intFromBool(source[source.len - 1] != target[target.len - 1]);

    return @min(
        naiveEditDistance(source[0 .. source.len - 1], target[0 .. target.len - 1]) + delta,
        naiveEditDistance(source, target[0 .. target.len - 1]) + 1,
        naiveEditDistance(source[0 .. source.len - 1], target) + 1,
    );
}

test naiveEditDistance {
    const expectEql = std.testing.expectEqual;

    try expectEql(1, naiveEditDistance("j", "jk"));
    try expectEql(1, naiveEditDistance("cat", "cart"));
    try expectEql(2, naiveEditDistance("acb", "abc"));
    try expectEql(2, naiveEditDistance("hukl", "hulk"));
    try expectEql(3, naiveEditDistance("change", "haneg"));
}

/// a naive implementation of damerau edit distance, OSA, using recursion (requires no allocations)
pub fn naiveDamerauEditDistance(source: []const u8, target: []const u8) usize {
    if (source.len == 0) return target.len;
    if (target.len == 0) return source.len;

    const delta = @intFromBool(source[source.len - 1] != target[target.len - 1]);

    var best = @min(
        naiveDamerauEditDistance(source[0 .. source.len - 1], target[0 .. target.len - 1]) + delta,
        naiveDamerauEditDistance(source, target[0 .. target.len - 1]) + 1,
        naiveDamerauEditDistance(source[0 .. source.len - 1], target) + 1,
    );

    if (source.len >= 2 and
        target.len >= 2 and
        source[source.len - 2] == target[target.len - 1] and
        source[source.len - 1] == target[target.len - 2])
    {
        best = @min(
            best,
            naiveDamerauEditDistance(source[0 .. source.len - 2], target[0 .. target.len - 2]) + 1,
        );
    }

    return best;
}

test naiveDamerauEditDistance {
    const expectEql = std.testing.expectEqual;

    try expectEql(1, naiveDamerauEditDistance("j", "jk"));
    try expectEql(1, naiveDamerauEditDistance("cat", "cart"));
    try expectEql(1, naiveDamerauEditDistance("ab", "ba"));
    try expectEql(1, naiveDamerauEditDistance("hukl", "hulk"));
    try expectEql(2, naiveDamerauEditDistance("change", "haneg"));
}
