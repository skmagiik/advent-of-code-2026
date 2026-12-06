const std = @import("std");
const Io = std.Io;

pub fn readLines(file_path: []const u8, alloc: std.mem.Allocator, io: std.Io) !std.ArrayList([]u8) {
    const max_bytes = 4 * 1024 * 1024; // 4 MiB
    const raw = try std.Io.Dir.cwd().readFileAlloc(io, file_path, alloc, .limited(max_bytes));
    defer alloc.free(raw);

    const trimmed = std.mem.trimEnd(u8, raw, "\r\n");

    var lines: std.ArrayList([]u8) = .empty;
    errdefer {
        for (lines.items) |line| alloc.free(line);
        lines.deinit(alloc);
    }

    var it = std.mem.splitScalar(u8, trimmed, '\n');
    while (it.next()) |line| {
        const clean = std.mem.trimEnd(u8, line, "\r");
        try lines.append(alloc, try alloc.dupe(u8, clean));
    }
    return lines;
}

pub fn deinitLines(lines: *std.ArrayList([]u8), alloc: std.mem.Allocator) void {
    for (lines.items) |line| {
        alloc.free(line);
    }
    lines.deinit(alloc);
}

pub fn readAll(file_path: []const u8, alloc: std.mem.Allocator, io: std.Io) ![]u8 {
    var input_file = try std.Io.Dir.cwd().openFile(io, file_path, .{ .mode = .read_only });
    defer input_file.close(io);

    var input_read_buf: [1024]u8 = undefined;
    var input_reader = input_file.reader(io, &input_read_buf);
    const reader = &input_reader.interface;
    return reader.readAllocAll(alloc, 1024);
}

pub fn readLinesAsInt(file_path: []const u8, int_type: type, list: *std.ArrayList(int_type), alloc: std.mem.Allocator, io: std.Io) !void {
    var input_file = try std.Io.Dir.cwd().openFile(io, file_path, .{ .mode = .read_only });
    defer input_file.close(io);

    var input_read_buf: [1024]u8 = undefined;
    var input_reader = input_file.reader(io, &input_read_buf);
    const reader = &input_reader.interface;

    while (try reader.takeDelimiter('\n')) |line| {
        const value = try std.fmt.parseInt(int_type, line, 10);
        std.debug.print("{s}\n", .{line});
        try list.append(alloc, value);
    }
}

pub fn getExtremeNValues(map: anytype, comptime N: usize, comptime order: std.math.Order) TopNResult(N, @TypeOf(map)) {
    comptime {
        if (order == .eq) {
            @compileError("getExtremeNValues requires order to be .gt or .lt");
        }
    }

    const Result = TopNResult(N, @TypeOf(map));
    const v_type = @typeInfo(@FieldType(Result, "values")).array.child;

    comptime {
        if (@typeInfo(v_type) != .int and @typeInfo(v_type) != .comptime_int) {
            @compileError("getTopNValues requires integer map values, found " ++ @typeName(v_type));
        }
    }

    var res: Result = .{
        .keys = undefined,
        .values = undefined,
        .len = 0,
    };

    if (N == 0) return res;

    var it = map.iterator();
    while (it.next()) |entry| {
        const k = entry.key_ptr.*;
        const v = entry.value_ptr.*;

        var i: usize = 0;
        while (i < N) : (i += 1) {
            if (i >= res.len or std.math.order(v, res.values[i]) == order) {
                var j: usize = N - 1;
                while (j > i) : (j -= 1) {
                    res.values[j] = res.values[j - 1];
                    res.keys[j] = res.keys[j - 1];
                }
                res.values[i] = v;
                res.keys[i] = k;
                if (res.len < N) res.len += 1;
                break;
            }
        }
    }

    return res;
}

pub fn getLargestNValues(map: anytype, comptime N: usize) TopNResult(N, @TypeOf(map)) {
    return getExtremeNValues(map, N, .gt);
}
pub fn getSmallestNValues(map: anytype, comptime N: usize) TopNResult(N, @TypeOf(map)) {
    return getExtremeNValues(map, N, .lt);
}

fn TopNResult(comptime N: usize, comptime MapType: type) type {
    const IterReturn = @typeInfo(@TypeOf(MapType.iterator)).@"fn".return_type.?;
    const NextReturn = @typeInfo(@TypeOf(IterReturn.next)).@"fn".return_type.?;
    const EntryType = @typeInfo(NextReturn).optional.child;

    const K = @typeInfo(@FieldType(EntryType, "key_ptr")).pointer.child;
    const V = @typeInfo(@FieldType(EntryType, "value_ptr")).pointer.child;

    return struct {
        keys: [N]K,
        values: [N]V,
        len: usize,
    };
}
