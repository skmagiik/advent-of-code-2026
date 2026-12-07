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
    // 1/2 width -> 1 byte
    // overlap and check for collisions for bytes (roygbv collide with each other, ? doesn't collide with anything)
    for (1..line.len) |checked_len| {
        if (try isValidPeriod(allocator, line, checked_len)) {
            return checked_len;
        }
    }
    return line.len;
}

fn solve(allocator: std.mem.Allocator, lines: std.ArrayList([]u8)) !usize {
    var total: usize = 0;

    for (lines.items) |line| {
        const val = try calcLine(allocator, line);
        //std.debug.print("val: {d}\n", .{val});
        total += val;
    }

    return total;
}

test "rgbrgbrgbr" {
    const gpa = std.testing.allocator;
    //const io = std.testing.io;

    //3:rgbrgbrgbr
    var lines: std.ArrayList([]u8) = .empty;
    defer {
        for (lines.items) |line| gpa.free(line);
        lines.deinit(gpa);
    }
    const test_str = try gpa.dupe(u8, "3:rgbrgbrgbr");
    defer gpa.free(test_str);
    var splitter = std.mem.splitScalar(u8, test_str, ':');
    const expected_result = try std.fmt.parseInt(u8, splitter.next().?, 10);
    const input_str = splitter.next().?;
    //std.debug.print("{d}: {s}\n", .{ expected_result, input_str });
    try lines.append(gpa, try gpa.dupe(u8, input_str));

    try std.testing.expectEqual(expected_result, try solve(gpa, lines));
}

test "?rv" {
    const gpa = std.testing.allocator;
    //const io = std.testing.io;

    //3:rgbrgbrgbr
    var lines: std.ArrayList([]u8) = .empty;
    defer {
        for (lines.items) |line| gpa.free(line);
        lines.deinit(gpa);
    }
    const test_str = try gpa.dupe(u8, "2:?rv");
    defer gpa.free(test_str);
    var splitter = std.mem.splitScalar(u8, test_str, ':');
    const expected_result = try std.fmt.parseInt(u8, splitter.next().?, 10);
    const input_str = splitter.next().?;
    //std.debug.print("{d}: {s}\n", .{ expected_result, input_str });
    try lines.append(gpa, try gpa.dupe(u8, input_str));

    try std.testing.expectEqual(expected_result, try solve(gpa, lines));
}

test "o??v???y" {
    const gpa = std.testing.allocator;
    //const io = std.testing.io;

    //3:rgbrgbrgbr
    var lines: std.ArrayList([]u8) = .empty;
    defer {
        for (lines.items) |line| gpa.free(line);
        lines.deinit(gpa);
    }
    const test_str = try gpa.dupe(u8, "5:o??v???y");
    defer gpa.free(test_str);
    var splitter = std.mem.splitScalar(u8, test_str, ':');
    const expected_result = try std.fmt.parseInt(u8, splitter.next().?, 10);
    const input_str = splitter.next().?;
    //std.debug.print("{d}: {s}\n", .{ expected_result, input_str });
    try lines.append(gpa, try gpa.dupe(u8, input_str));

    try std.testing.expectEqual(expected_result, try solve(gpa, lines));
}

test "??bg?v??" {
    const gpa = std.testing.allocator;
    //const io = std.testing.io;

    //3:rgbrgbrgbr
    var lines: std.ArrayList([]u8) = .empty;
    defer {
        for (lines.items) |line| gpa.free(line);
        lines.deinit(gpa);
    }
    const test_str = try gpa.dupe(u8, "4:??bg?v??");
    defer gpa.free(test_str);
    var splitter = std.mem.splitScalar(u8, test_str, ':');
    const expected_result = try std.fmt.parseInt(u8, splitter.next().?, 10);
    const input_str = splitter.next().?;
    //std.debug.print("{d}: {s}\n", .{ expected_result, input_str });
    try lines.append(gpa, try gpa.dupe(u8, input_str));

    try std.testing.expectEqual(expected_result, try solve(gpa, lines));
}

test "??b?????" {
    const gpa = std.testing.allocator;
    //const io = std.testing.io;

    //3:rgbrgbrgbr
    var lines: std.ArrayList([]u8) = .empty;
    defer {
        for (lines.items) |line| gpa.free(line);
        lines.deinit(gpa);
    }
    const test_str = try gpa.dupe(u8, "1:??b?????");
    defer gpa.free(test_str);
    var splitter = std.mem.splitScalar(u8, test_str, ':');
    const expected_result = try std.fmt.parseInt(u8, splitter.next().?, 10);
    const input_str = splitter.next().?;
    //std.debug.print("{d}: {s}\n", .{ expected_result, input_str });
    try lines.append(gpa, try gpa.dupe(u8, input_str));

    try std.testing.expectEqual(expected_result, try solve(gpa, lines));
}

test "load_file" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(gpa);

    const io = std.testing.io;

    //3:rgbrgbrgbr
    const file_path = "test-cases/4-1";
    var file_lines = try aoc.readLines(file_path, gpa, io);
    defer aoc.deinitLines(&file_lines, gpa);

    var lines: std.ArrayList([]u8) = .empty;
    defer {
        for (lines.items) |line| gpa.free(line);
        lines.deinit(gpa);
    }
    for (file_lines.items) |file_line| {
        var splitter = std.mem.splitScalar(u8, file_line, ':');
        _ = try std.fmt.parseInt(u8, splitter.next().?, 10);
        const input_str = splitter.next().?;
        // std.debug.print("{d}: {s}\n", .{ expected_result, input_str });
        try lines.append(gpa, try gpa.dupe(u8, input_str));
    }

    try std.testing.expectEqual(16, try solve(gpa, lines));
}
