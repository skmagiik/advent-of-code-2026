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

    const file_path = "test-cases/1";
    try aoc.readLinesAsInt(file_path, u32, &list, arena, io);
    const result = try solve(arena, list);

    try stdout_writer.print("Result: {}\n", .{result});
    try stdout_writer.flush();
}

fn solve(allocator: std.mem.Allocator, input: std.ArrayList(u32)) !usize {
    var instances = std.AutoHashMap(u32, u32).init(allocator);
    defer instances.deinit();

    for (input.items) |value| {
        var count = instances.get(value) orelse 0;
        count += 1;
        try instances.put(value, count);
    }

    const smallest_3 = aoc.getSmallestNValues(instances, 3);
    return smallest_3.keys[0] * smallest_3.keys[1] * smallest_3.keys[2];
}

test "load_file" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(gpa); // Try commenting this out and see if zig detects the memory leak!

    const io = std.testing.io;

    const file_path = "test-cases/example-1";
    try aoc.readLinesAsInt(file_path, u32, &list, gpa, io);
    try std.testing.expectEqual(193050, try solve(gpa, list));
}
