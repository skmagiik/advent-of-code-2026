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

fn getDistance(source: i8, destination: i8) i8 {
    return @mod(destination - source + 5, 6) + 1;
}

fn solve(allocator: std.mem.Allocator, input: []const u8) !usize {
    var map = std.AutoHashMap(u8, i8).init(allocator);
    defer map.deinit();

    try map.put('r', 0);
    try map.put('o', 1);
    try map.put('y', 2);
    try map.put('g', 3);
    try map.put('b', 4);
    try map.put('v', 5);

    var source: i8 = 0;
    var total_distance: usize = 0;

    for (0..input.len) |i| {
        const dest = map.get(input[i]) orelse return total_distance;
        const distance = getDistance(source, dest);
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
        .{ .program = "obbvb", .expected = 16 },
        .{ .program = "roygbv", .expected = 11 },
        .{ .program = "vbgyor", .expected = 30 },
        .{ .program = "vvvvvv", .expected = 35 },
    };

    const gpa = std.testing.allocator;

    inline for (cases) |tc| {
        errdefer std.debug.print("Failed on program: \"{s}\"\n", .{tc.program});
        try std.testing.expectEqual(tc.expected, try solve(gpa, tc.program));
    }
}
