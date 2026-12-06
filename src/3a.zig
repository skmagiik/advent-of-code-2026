const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("Day 3 Part A\n", .{});
    try stdout_writer.flush();

    std.debug.print("\nTest case 3-1\n", .{});
    const file_path = "test-cases/3";
    var lines = try aoc.readLines(file_path, arena, io);
    defer aoc.deinitLines(&lines, arena);
    const result = try solve(arena, lines);

    try stdout_writer.print("Result: {}\n", .{result});
    try stdout_writer.flush();
}

pub const Grid = struct {
    rows: usize,
    cols: usize,
    data: []u8,

    pub fn initFromLines(alloc: std.mem.Allocator, lines: std.ArrayList([]u8)) !Grid {
        if (lines.items.len == 0) {
            return error.InputLinesEmpty;
        }
        const rows = lines.items.len;
        const cols = if (rows > 0) lines.items[0].len else 0;

        const data = try alloc.alloc(u8, rows * cols);
        errdefer alloc.free(data);

        for (lines.items, 0..) |line, r| {
            @memcpy(data[r * cols .. (r + 1) * cols], line[0..cols]);
        }

        return .{
            .rows = rows,
            .cols = cols,
            .data = data,
        };
    }

    pub fn deinit(self: *Grid, alloc: std.mem.Allocator) void {
        alloc.free(self.data);
    }

    pub fn get(self: Grid, r: usize, c: usize) u8 {
        return self.data[r * self.cols + c];
    }

    pub fn set(self: *Grid, r: usize, c: usize, val: u8) void {
        self.data[r * self.cols + c] = val;
    }

    pub fn checkForSquaresAt(self: *Grid, r: usize, c: usize) usize {
        if (self.get(r, c) != '#') {
            return 0;
        }

        const max_size = @min(self.rows - r, self.cols - c);
        var squares: usize = 0;
        for (1..max_size) |square_size| {
            if (self.get(r + square_size, c) != '#') {
                continue;
            }
            if (self.get(r, c + square_size) != '#') {
                continue;
            }
            if (self.get(r + square_size, c + square_size) != '#') {
                continue;
            }
            squares += 1;
        }
        return squares;
    }
};

fn solve(allocator: std.mem.Allocator, input: std.ArrayList([]u8)) !usize {
    var grid = try Grid.initFromLines(allocator, input);
    defer grid.deinit(allocator);
    var total_squares: usize = 0;

    for (0..grid.rows - 1) |row| {
        for (0..grid.cols - 1) |col| {
            const c = grid.get(row, col);
            //std.debug.print("Checking {c} @ {}, {}: ", .{ c, row, col });
            const squares: usize = grid.checkForSquaresAt(row, col);
            if (squares > 0) {
                std.debug.print("{d}", .{squares});
                total_squares += squares;
            } else {
                std.debug.print("{c}", .{c});
            }
        }
        std.debug.print("{c}\n", .{grid.get(row, grid.cols - 1)});
    }
    for (0..grid.cols) |col| {
        std.debug.print("{c}", .{grid.get(grid.rows - 1, col)});
    }
    std.debug.print("\n", .{});
    return total_squares;
}

test "single_square" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(gpa);

    const io = std.testing.io;

    std.debug.print("\nTest case 3-1\n", .{});
    var file_path = "test-cases/3-1";
    var lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-2\n", .{});
    file_path = "test-cases/3-2";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-3\n", .{});
    file_path = "test-cases/3-3";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-4\n", .{});
    file_path = "test-cases/3-4";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);
}

test "two_squares" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(gpa);

    const io = std.testing.io;

    std.debug.print("\nTest case 3-5\n", .{});
    var file_path = "test-cases/3-5";
    var lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(2, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-6\n", .{});
    file_path = "test-cases/3-6";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(2, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-7\n", .{});
    file_path = "test-cases/3-7";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(2, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-8\n", .{});
    file_path = "test-cases/3-8";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(2, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);
}

test "large_cases" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(gpa);

    const io = std.testing.io;

    std.debug.print("\nTest case 3-9\n", .{});
    const file_path = "test-cases/3-9";
    var lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(5, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    std.debug.print("\nTest case 3-10\n", .{});
    const file_path_10 = "test-cases/3-10";
    lines = try aoc.readLines(file_path_10, gpa, io);
    try std.testing.expectEqual(30, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);
}
