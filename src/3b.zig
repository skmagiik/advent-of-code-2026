const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("Day 3 Part B\n", .{});
    try stdout_writer.flush();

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

    pub fn doubledRows(self: Grid) isize {
        return 2 * (@as(isize, @intCast(self.rows)) - 1);
    }

    pub fn doubledCols(self: Grid) isize {
        return 2 * (@as(isize, @intCast(self.cols)) - 1);
    }

    pub fn isTree(self: Grid, r2: isize, c2: isize) bool {
        if (@rem(r2, 2) != 0 or @rem(c2, 2) != 0) return false;
        const r = @divExact(r2, 2);
        const c = @divExact(c2, 2);
        if (r < 0 or c < 0 or r >= self.rows or c >= self.cols) return false;
        return self.get(@intCast(r), @intCast(c)) == '#';
    }

    pub fn countSquaresFromCenter(self: Grid, cr: isize, cc: isize) usize {
        // Distance to closes edge/wall
        const max_offset = @min(
            @min(cr, self.doubledRows() - cr),
            @min(cc, self.doubledCols() - cc),
        );

        var squares: usize = 0;
        // only south-west quadrant is searched (dr < 0 && dc >= 0)
        var dr: isize = -max_offset;
        while (dr < 0) : (dr += 1) {
            var dc: isize = 0;
            while (dc <= max_offset) : (dc += 1) {
                // The four corners are v, rot(v), -v and -rot(v)
                // Rotate 90 degrees about the center three times: (dr, dc) -> (dc, -dr)
                if (!self.isTree(cr + dr, cc + dc)) continue;
                if (!self.isTree(cr + dc, cc - dr)) continue;
                if (!self.isTree(cr - dr, cc - dc)) continue;
                if (!self.isTree(cr - dc, cc + dr)) continue;
                squares += 1;
            }
        }
        return squares;
    }
};

fn solve(allocator: std.mem.Allocator, input: std.ArrayList([]u8)) !usize {
    var grid = try Grid.initFromLines(allocator, input);
    defer grid.deinit(allocator);
    var total_squares: usize = 0;

    // Double the row/col to account for rotated squares

    // The center is the average of the four corners. Take the smallest square there is:
    // ##
    // ##
    // Corners (0,0) (0,1) (1,0) (1,1), the center is at (0.5, 0.5)
    // There is no cell at (0.5, 0.5), so a loop over integer (row, col) never visits that center and never finds that square.

    const max_row = grid.doubledRows();
    const max_col = grid.doubledCols();

    var cr: isize = 0;
    while (cr <= max_row) : (cr += 1) {
        // Maintain parity for odd row, odd columns or even row, even columns
        var cc: isize = @rem(cr, 2);
        while (cc <= max_col) : (cc += 2) {
            total_squares += grid.countSquaresFromCenter(cr, cc);
        }
    }
    return total_squares;
}

test "single_square" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;

    var file_path = "test-cases/3b-1";
    var lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    file_path = "test-cases/3b-2";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    file_path = "test-cases/3b-3";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    file_path = "test-cases/3b-4";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(1, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);
}

test "six_squares" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;

    var file_path = "test-cases/3b-5";
    var lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(6, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    file_path = "test-cases/3b-6";
    lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(6, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);
}

test "large_cases" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;

    const file_path = "test-cases/3b-7";
    var lines = try aoc.readLines(file_path, gpa, io);
    try std.testing.expectEqual(5, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);

    const file_path_8 = "test-cases/3b-8";
    lines = try aoc.readLines(file_path_8, gpa, io);
    try std.testing.expectEqual(196, try solve(gpa, lines));
    aoc.deinitLines(&lines, gpa);
}
