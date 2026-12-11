const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("Day 6 Part B\n", .{});
    try stdout_writer.flush();

    const file_path = "test-cases/6";
    var lines = try aoc.readLines(file_path, arena, io);
    defer aoc.deinitLines(&lines, arena);
    const result = try solve(arena, lines);

    try stdout_writer.print("Result: {d},{d}\n", .{ result.x, result.y });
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

const Coord = struct { x: i32, y: i32 };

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

fn bfsDistances(
    connections: *std.AutoHashMap(u32, std.ArrayList(u32)),
    allocator: std.mem.Allocator,
    start: u32,
) !std.AutoHashMap(u32, u32) {
    var distances = std.AutoHashMap(u32, u32).init(allocator);
    errdefer distances.deinit();

    try distances.put(start, 0);

    var queue: std.ArrayList(u32) = .empty;
    defer queue.deinit(allocator);
    try queue.append(allocator, start);

    var head: usize = 0;
    while (head < queue.items.len) {
        const current = queue.items[head];
        head += 1;
        const current_distance = distances.get(current).?;

        const neighbors = connections.get(current) orelse continue;
        for (neighbors.items) |neighbor| {
            if (!distances.contains(neighbor)) {
                try distances.put(neighbor, current_distance + 1);
                try queue.append(allocator, neighbor);
            }
        }
    }
    return distances;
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

fn solve(allocator: std.mem.Allocator, input: std.ArrayList([]u8)) !Coord {
    var connections = try buildConnections(allocator, input);
    defer {
        var conn_iter = connections.valueIterator();
        while (conn_iter.next()) |list_ptr| {
            list_ptr.deinit(allocator);
        }
        connections.deinit();
    }

    // Find the 4 corners
    var corners: [4]u32 = undefined;
    var corners_found: usize = 0;

    var corner_iter = connections.iterator();
    while (corner_iter.next()) |entry| {
        if (entry.value_ptr.items.len == 2) {
            corners[corners_found] = entry.key_ptr.*;
            corners_found += 1;
        }
    }
    if (corners_found != 4) return error.ExpectedFourCorners;

    const n_lights: u32 = @intCast(connections.count());
    const side: u32 = @intFromFloat(std.math.sqrt(@as(f64, @floatFromInt(n_lights))));
    if (@as(u64, side) * side != n_lights) return error.NotSquareGrid;
    if (side % 2 == 0) return error.EvenGrid;

    // BFS from each corner to compute distances
    var corner_distances: [4]std.AutoHashMap(u32, u32) = undefined;
    for (0..4) |i| {
        corner_distances[i] = try bfsDistances(&connections, allocator, corners[i]);
    }
    defer {
        for (0..4) |idx| {
            corner_distances[idx].deinit();
        }
    }

    // Find the correct orientation by checking anchor constraints
    // Anchor: light 1 at (47,30), light 2 at (29,59), light 3 at (56,35)
    // The transform is: coord_x = r + ox, coord_y = c + oy
    // So: r2 - r1 = -18, c2 - c1 = 29, r3 - r1 = 9, c3 - c1 = 5

    const n_minus_1 = side - 1;

    for (0..4) |i| {
        for (0..4) |j| {
            if (i == j) continue;
            for (0..4) |k| {
                if (k == i or k == j) continue;
                for (0..4) |l| {
                    if (l == i or l == j or l == k) continue;

                    const B = corners[j];
                    const C = corners[k];
                    const D = corners[l];

                    // Check that A-D and B-C are opposite pairs (distance 2*(N-1))
                    if (corner_distances[i].get(D) != n_minus_1 * 2) continue;
                    if (corner_distances[j].get(C) != n_minus_1 * 2) continue;

                    // Check that A-B, A-C, B-D, C-D are adjacent (distance N-1)
                    if (corner_distances[i].get(B) != n_minus_1) continue;
                    if (corner_distances[i].get(C) != n_minus_1) continue;
                    if (corner_distances[j].get(D) != n_minus_1) continue;
                    if (corner_distances[k].get(D) != n_minus_1) continue;

                    // Compute grid positions of lights 1, 2, 3
                    const d1_A = corner_distances[i].get(1) orelse continue;
                    const d1_B = corner_distances[j].get(1) orelse continue;
                    const d1_C = corner_distances[k].get(1) orelse continue;
                    const r1 = @divTrunc(@as(i32, @intCast(d1_A + d1_C)) - @as(i32, @intCast(n_minus_1)), 2);
                    const c1 = @divTrunc(@as(i32, @intCast(d1_A + d1_B)) - @as(i32, @intCast(n_minus_1)), 2);

                    const d2_A = corner_distances[i].get(2) orelse continue;
                    const d2_B = corner_distances[j].get(2) orelse continue;
                    const d2_C = corner_distances[k].get(2) orelse continue;
                    const r2 = @divTrunc(@as(i32, @intCast(d2_A + d2_C)) - @as(i32, @intCast(n_minus_1)), 2);
                    const c2 = @divTrunc(@as(i32, @intCast(d2_A + d2_B)) - @as(i32, @intCast(n_minus_1)), 2);

                    const d3_A = corner_distances[i].get(3) orelse continue;
                    const d3_B = corner_distances[j].get(3) orelse continue;
                    const d3_C = corner_distances[k].get(3) orelse continue;
                    const r3 = @divTrunc(@as(i32, @intCast(d3_A + d3_C)) - @as(i32, @intCast(n_minus_1)), 2);
                    const c3 = @divTrunc(@as(i32, @intCast(d3_A + d3_B)) - @as(i32, @intCast(n_minus_1)), 2);

                    // Check anchor constraints
                    if (r2 - r1 != -18) continue;
                    if (c2 - c1 != 29) continue;
                    if (r3 - r1 != 9) continue;
                    if (c3 - c1 != 5) continue;

                    // Found the correct orientation!
                    // Compute grid position of light 2026
                    const d2026_A = corner_distances[i].get(2026) orelse return error.LightNotFound;
                    const d2026_B = corner_distances[j].get(2026) orelse return error.LightNotFound;
                    const d2026_C = corner_distances[k].get(2026) orelse return error.LightNotFound;
                    const r2026 = @divTrunc(@as(i32, @intCast(d2026_A + d2026_C)) - @as(i32, @intCast(n_minus_1)), 2);
                    const c2026 = @divTrunc(@as(i32, @intCast(d2026_A + d2026_B)) - @as(i32, @intCast(n_minus_1)), 2);

                    // Compute final coordinates
                    const ox = 47 - r1;
                    const oy = 30 - c1;
                    const coord_x = r2026 + ox;
                    const coord_y = c2026 + oy;

                    return .{ .x = coord_x, .y = coord_y };
                }
            }
        }
    }

    return error.NoValidOrientation;
}

test "load_file" {
    const gpa = std.testing.allocator;

    const io = std.testing.io;

    const file_path = "test-cases/6";
    var lines = try aoc.readLines(file_path, gpa, io);
    defer aoc.deinitLines(&lines, gpa);

    const result = try solve(gpa, lines);
    try std.testing.expectEqual(@as(i32, 46), result.x);
    try std.testing.expectEqual(@as(i32, 56), result.y);
}
