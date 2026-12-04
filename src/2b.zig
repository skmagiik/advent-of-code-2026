const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(arena);

    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("Day 1 Part A\n", .{});
    try stdout_writer.flush();

    const file_path = "test-cases/2";

    const max_bytes = 1 * 1024 * 1024; // 1 MiB
    const program = try std.Io.Dir.cwd().readFileAlloc(io, file_path, arena, .limited(max_bytes));

    const result = try solve(arena, program);

    try stdout_writer.print("Result: {}\n", .{result});
    try stdout_writer.flush();
}

fn sorted_rank(c: u8) !u8 {
    return switch (c) {
        'r' => 0,
        'v' => 1,
        'b' => 2,
        'g' => 3,
        'y' => 4,
        'o' => 5,
        else => error.InvalidProgramInput,
    };
}

fn lessThan(_: void, lhs: u8, rhs: u8) bool {
    return (sorted_rank(lhs) catch unreachable) < (sorted_rank(rhs) catch unreachable);
}

pub fn sortColors(buf: []u8) !void {
    for (buf) |c| {
        _ = try sorted_rank(c);
    }
    std.mem.sort(u8, buf, {}, lessThan);
}

fn getDistance(source: i8, destination: i8) i8 {
    return @mod(destination - source + 5, 6) + 1;
}

fn solve(allocator: std.mem.Allocator, input: []const u8) !usize {
    const trimmed = std.mem.trim(u8, input, " \r\n\t");
    const prog_str = try allocator.dupe(u8, trimmed);

    defer allocator.free(prog_str);
    var map = std.AutoHashMap(u8, i8).init(allocator);
    defer map.deinit();

    try map.put('r', 0);
    try map.put('o', 1);
    try map.put('y', 2);
    try map.put('g', 3);
    try map.put('b', 4);
    try map.put('v', 5);

    try sortColors(prog_str);

    var source: i8 = 0;
    var total_distance: usize = 0;

    for (0..prog_str.len) |i| {
        const dest = map.get(prog_str[i]) orelse return total_distance;
        const distance = getDistance(source, dest);
        //std.debug.print("{} (program: {}) distance {}\n", .{ source, dest, distance });
        source = dest;
        total_distance += @intCast(distance);
    }

    return total_distance;
}

const TestCase = struct {
    program: []const u8,
    expected: u32,
};

test "generated_tests" {
    const cases = [_]TestCase{
        .{ .program = "rybryb", .expected = 32 },
        .{ .program = "vrvbvg", .expected = 33 },
        .{ .program = "groovyyoyo", .expected = 55 },
        .{ .program = "roygbvroygbvroygbv", .expected = 103 },
    };

    const gpa = std.testing.allocator;

    inline for (cases) |tc| {
        errdefer std.debug.print("Failed on program: \"{s}\"\n", .{tc.program});
        try std.testing.expectEqual(tc.expected, try solve(gpa, tc.program));
    }
}
