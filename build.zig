const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const io = b.graph.io;

    // Ensure build.zig re-scans src/ when new files are added
    b.graph.poisonCache();

    const aoc_mod = b.createModule(.{
        .root_source_file = b.path("src/aoc.zig"),
        .target = target,
        .optimize = optimize,
    });

    const test_step = b.step("test", "Run all day tests");

    var src_dir = std.Io.Dir.cwd().openDir(io, "src", .{ .iterate = true }) catch @panic("missing src/");
    defer src_dir.close(io);

    var imports: std.ArrayList(u8) = .empty;
    defer imports.deinit(b.allocator);

    var it = src_dir.iterate();
    while (it.next(io) catch @panic("dir iter error")) |entry| {
        if (entry.kind != .file) continue;
        if (isDayFile(entry.name)) {
            const stem = entry.name[0 .. entry.name.len - 4]; // e.g. "1a"

            // Create a dedicated module for this day file with `@import("aoc")` attached
            const day_mod = b.createModule(.{
                .root_source_file = b.path(b.allocator.print("src/{s}", .{entry.name}) catch @panic("OOM")),
                .target = target,
                .optimize = optimize,
            });
            day_mod.addImport("aoc", aoc_mod);

            // 1. Run tests directly from each file
            const day_tests = b.addTest(.{
                .name = stem,
                .root_module = day_mod,
            });
            const run_day_tests = b.addRunArtifact(day_tests);
            test_step.dependOn(&run_day_tests.step);

            // 2. Wire into `zig build run-<stem>` (e.g., `zig build run-1a`)
            const exe = b.addExecutable(.{
                .name = stem,
                .root_module = day_mod,
            });
            const run_cmd = b.addRunArtifact(exe);

            const step_name = b.allocator.print("run-{s}", .{stem}) catch @panic("OOM");
            const step_desc = b.allocator.print("Run day {s}", .{stem}) catch @panic("OOM");
            const run_step = b.step(step_name, step_desc);
            run_step.dependOn(&run_cmd.step);
        }
    }
}

fn isDayFile(name: []const u8) bool {
    if (!std.mem.endsWith(u8, name, ".zig")) return false;
    const stem = name[0 .. name.len - 4];
    if (stem.len < 2) return false;

    const last = stem[stem.len - 1];
    if (last != 'a' and last != 'b') return false;

    for (stem[0 .. stem.len - 1]) |c| {
        if (!std.ascii.isDigit(c)) return false;
    }
    return true;
}
