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

    try stdout_writer.print("Day 4 Part A\n", .{});
    try stdout_writer.flush();

    const file_path = "test-cases/4";
    var file_lines = try aoc.readLines(file_path, arena, io);
    defer aoc.deinitLines(&file_lines, arena);

    const result = try solve(arena, file_lines);

    try stdout_writer.print("Result: {}\n", .{result});
    try stdout_writer.flush();
}

fn isValidPeriod(allocator: std.mem.Allocator, line: []const u8, checked_len: usize) !bool {
    const buf = try allocator.alloc(u8, checked_len);
    defer allocator.free(buf);
    @memset(buf, '?');

    for (line, 0..) |input_value, i| {
        if (input_value == '?') continue;

        const offset = i % checked_len;
        if (buf[offset] == '?') {
            buf[offset] = input_value;
        } else if (buf[offset] != input_value) {
            return false;
        }
    }
    return true;
}

fn calcLine(allocator: std.mem.Allocator, line: []u8) !usize {
    //std.debug.print("{s}\n", .{line});
    // overlap and check for collisions for bytes (roygbv collide with each other, ? doesn't collide with anything)
    for (1..line.len) |checked_len| {
        if (try isValidPeriod(allocator, line, checked_len)) {
            return checked_len;
        }
    }
    return line.len;
}

fn solve(allocator: std.mem.Allocator, lines: std.ArrayList([]u8)) !usize {
    const giant_barcode = try std.mem.concat(allocator, u8, lines.items);
    defer allocator.free(giant_barcode);

    return try calcLine(allocator, giant_barcode);
}

// For tests, we only rely on 4a testing, only difference for this challenge is the big concatination
