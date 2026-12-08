const std = @import("std");

const Button = union(enum) {
    append: u32,
    mul: u32,
    div: u32,
    replace: struct { from: u32, to: u32 },
    oct,
    bksp,

    fn parse(token: []const u8) !Button {
        if (std.mem.eql(u8, token, "oct")) return .oct;
        if (std.mem.eql(u8, token, "bksp")) return .bksp;
        if (token[0] == '*') return .{ .mul = try std.fmt.parseInt(u32, token[1..], 10) };
        if (token[0] == '/') return .{ .div = try std.fmt.parseInt(u32, token[1..], 10) };
        if (std.mem.indexOf(u8, token, "->")) |arrow| {
            return .{ .replace = .{
                .from = try std.fmt.parseInt(u32, token[0..arrow], 10),
                .to = try std.fmt.parseInt(u32, token[arrow + 2 ..], 10),
            } };
        }
        return .{ .append = try std.fmt.parseInt(u32, token, 10) };
    }

    fn press(self: Button, val: u32) u32 {
        return switch (self) {
            .append => |a| (val * 10) + a,
            .mul => |a| val * a,
            .div => |a| val / a,
            .replace => |r| {
                if (val == 0) return if (r.from == 0) r.to else 0;
                var out: u32 = 0;
                var place: u32 = 1;
                var n = val;
                while (n > 0) : ({
                    n /= 10;
                    place *= 10;
                }) {
                    const digit = n % 10;
                    out += (if (digit == r.from) r.to else digit) * place;
                }
                return out;
            },
            .oct => {
                var buf: [16]u8 = undefined;
                const oct_str = std.fmt.bufPrint(&buf, "{o}", .{val}) catch unreachable;
                return std.fmt.parseInt(u32, oct_str, 10) catch 0;
            },
            .bksp => val / 10,
        };
    }
};

fn search(buttons: []const Button, val: u32, presses_left: u8, seen: *[10000]bool) void {
    if (val >= 10000) return;
    seen[val] = true;
    if (presses_left == 0) return;

    for (buttons) |btn| {
        const next = btn.press(val);
        if (next != val) {
            search(buttons, next, presses_left - 1, seen);
        }
    }
}

pub fn solve(input: []const u8) !usize {
    var buttons: [16]Button = undefined;
    var count: usize = 0;

    var it = std.mem.tokenizeAny(u8, input, "[] \r\n\t");
    while (it.next()) |token| {
        buttons[count] = try Button.parse(token);
        count += 1;
    }

    var seen = std.mem.zeroes([10000]bool);
    search(buttons[0..count], 0, 3, &seen);

    var total: usize = 0;
    for (seen, 0..) |reached, val| {
        if (reached) total += val;
    }
    return total;
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;

    const file_contents = try std.Io.Dir.cwd().readFileAlloc(io, "test-cases/5", arena, .limited(1024 * 1024));
    const result = try solve(file_contents);

    var stdout_buffer: [256]u8 = undefined;
    var stdout_writer: std.Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    try stdout_writer.interface.print("{d}\n", .{result});
    try stdout_writer.interface.flush();
}

test "button operations" {
    const b_append = try Button.parse("3");
    try std.testing.expectEqual(@as(u32, 3), b_append.press(0));
    try std.testing.expectEqual(@as(u32, 33), b_append.press(3));

    const b_mul = try Button.parse("*11");
    try std.testing.expectEqual(@as(u32, 0), b_mul.press(0));
    try std.testing.expectEqual(@as(u32, 1353), b_mul.press(123));

    const b_div = try Button.parse("/7");
    try std.testing.expectEqual(@as(u32, 16), b_div.press(118));
    try std.testing.expectEqual(@as(u32, 2), b_div.press(16));

    const b_rep = try Button.parse("1->8");
    try std.testing.expectEqual(@as(u32, 808), b_rep.press(101));
    const b_rep0 = try Button.parse("0->8");
    try std.testing.expectEqual(@as(u32, 8), b_rep0.press(0));

    const b_oct = try Button.parse("oct");
    try std.testing.expectEqual(@as(u32, 173), b_oct.press(123));
    try std.testing.expectEqual(@as(u32, 255), b_oct.press(173));

    const b_bksp = try Button.parse("bksp");
    try std.testing.expectEqual(@as(u32, 2), b_bksp.press(26));
    try std.testing.expectEqual(@as(u32, 0), b_bksp.press(2));
    try std.testing.expectEqual(@as(u32, 0), b_bksp.press(0));
}

test "example input" {
    const example = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    try std.testing.expectEqual(@as(usize, 4268), try solve(example));
}
