const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("Day 6 Part A\n", .{});
    try stdout_writer.flush();

    const file_path = "test-cases/6";
    var lines = try aoc.readLines(file_path, arena, io);
    defer aoc.deinitLines(&lines, arena);
    const result = try solve(arena, lines);

    try stdout_writer.print("Result: {}\n", .{result});
    try stdout_writer.flush();
}

const Light = struct {
    id: u32,
    connections: std.ArrayList(u32),

    pub fn parse(line: []u8, allocator: std.mem.Allocator) !Light {
        var splitter = std.mem.splitScalar(u8, line, '-');
        const id_str = splitter.next() orelse return error.InvalidLightFormat;
        const id = try std.fmt.parseInt(u32, id_str, 10);

        const connections_str = splitter.next() orelse return error.InvalidLightFormat;
        var connections: std.ArrayList(u32) = .empty;
        errdefer connections.deinit(allocator);

        var it = std.mem.splitScalar(u8, connections_str, ',');
        while (it.next()) |connection_id_str| {
            try connections.append(allocator, try std.fmt.parseInt(u32, connection_id_str, 10));
        }
        return .{ .id = id, .connections = connections };
    }
};

fn addConnection(
    connections: *std.AutoHashMap(u32, std.ArrayList(u32)),
    allocator: std.mem.Allocator,
    from: u32,
    to: u32,
) !void {
    if (connections.getPtr(from)) |existing_connections| {
        for (existing_connections.items) |existing| {
            if (existing == to) return;
        }
        try existing_connections.append(allocator, to);
    } else {
        var new_connection_list: std.ArrayList(u32) = .empty;
        try new_connection_list.append(allocator, to);
        try connections.put(from, new_connection_list);
    }
}

fn buildConnections(
    allocator: std.mem.Allocator,
    input: std.ArrayList([]u8),
) !std.AutoHashMap(u32, std.ArrayList(u32)) {
    var connections = std.AutoHashMap(u32, std.ArrayList(u32)).init(allocator);
    errdefer {
        var conn_iter = connections.valueIterator();
        while (conn_iter.next()) |list_ptr| {
            list_ptr.deinit(allocator);
        }
        connections.deinit();
    }

    for (input.items) |line| {
        var light: Light = try Light.parse(line, allocator);
        defer light.connections.deinit(allocator);

        for (light.connections.items) |dst| {
            try addConnection(&connections, allocator, light.id, dst);
            try addConnection(&connections, allocator, dst, light.id);
        }
    }
    return connections;
}

fn getCommonNeighbor(
    connections: *std.AutoHashMap(u32, std.ArrayList(u32)),
    a: u32,
    b: u32,
    exclude: u32,
) !?u32 {
    const neighbors_a = connections.get(a) orelse return null;
    const neighbors_b = connections.get(b) orelse return null;

    var found: ?u32 = null;
    for (neighbors_a.items) |na| {
        if (na == exclude) continue;
        for (neighbors_b.items) |nb| {
            if (na == nb) {
                if (found != null) return error.AmbiguousDiagonal;
                found = na;
                break;
            }
        }
    }
    return found;
}

fn walkDiagonal(
    connections: *std.AutoHashMap(u32, std.ArrayList(u32)),
    corner: u32,
    half_steps: u32,
) !u32 {
    const corner_neighbors = connections.get(corner) orelse return error.MissingCorner;
    if (corner_neighbors.items.len != 2) return error.InvalidCorner;
    var connection_0 = corner_neighbors.items[0];
    var connection_1 = corner_neighbors.items[1];

    // First diagonal light: the unique common neighbor of connection_0 and connection_1, other than the corner itself.
    var diag = (try getCommonNeighbor(connections, connection_0, connection_1, corner)) orelse return error.MissingFirstDiagonal;
    var steps: u32 = 1;

    while (steps < half_steps) : (steps += 1) {
        const d_neighbors = connections.get(diag) orelse return error.MissingDiagonal;
        var front: [2]u32 = undefined;
        var front_len: usize = 0;
        for (d_neighbors.items) |neighbor| {
            if (neighbor == connection_0 or neighbor == connection_1) continue;
            if (front_len >= 2) return error.TooManyForwardNeighbors;
            front[front_len] = neighbor;
            front_len += 1;
        }
        if (front_len != 2) return error.ExpectedTwoForwardNeighbors;

        // Next diagonal light: the unique common neighbor of the two forward
        // lights, other than the current diagonal light.
        const next = (try getCommonNeighbor(connections, front[0], front[1], diag)) orelse return error.MissingDiagonal;
        diag = next;
        connection_0 = front[0];
        connection_1 = front[1];
    }

    return diag;
}

fn solve(allocator: std.mem.Allocator, input: std.ArrayList([]u8)) !u32 {
    var connections = try buildConnections(allocator, input);
    defer {
        var conn_iter = connections.valueIterator();
        while (conn_iter.next()) |list_ptr| {
            list_ptr.deinit(allocator);
        }
        connections.deinit();
    }

    var corners: [4]u32 = undefined;
    var corners_found: usize = 0;

    var corner_iter = connections.iterator();
    while (corner_iter.next()) |entry| {
        if (entry.value_ptr.items.len == 2) {
            corners[corners_found] = entry.key_ptr.*;
            corners_found += 1;
            if (corners_found == 4) break;
        }
    }
    if (corners_found != 4) return error.ExpectedFourCorners;

    const n_lights: u32 = @intCast(connections.count());
    const side: u32 = @intFromFloat(std.math.sqrt(@as(f64, @floatFromInt(n_lights))));
    if (@as(u64, side) * side != n_lights) return error.NotSquareGrid;
    if (side % 2 == 0) return error.EvenGrid;
    const half_steps = (side - 1) / 2;

    return walkDiagonal(&connections, corners[0], half_steps);
}

test "load_file" {
    const gpa = std.testing.allocator;

    const io = std.testing.io;

    const file_path = "test-cases/6a";
    var lines = try aoc.readLines(file_path, gpa, io);
    defer aoc.deinitLines(&lines, gpa);

    try std.testing.expectEqual(6, try solve(gpa, lines));
}
