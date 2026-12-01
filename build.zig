const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const aoc_mod = b.addModule("aoc", .{
        .root_source_file = b.path("src/aoc.zig"),
        .target = target,
    });

    const day_1a_exe = b.addExecutable(.{
        .name = "day_1a",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/1a.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "aoc", .module = aoc_mod },
            },
        }),
    });

    const day_1b_exe = b.addExecutable(.{
        .name = "day_1b",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/1b.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "aoc", .module = aoc_mod },
            },
        }),
    });

    b.installArtifact(day_1a_exe);
    b.installArtifact(day_1b_exe);

    const day1a_step = b.step("run-1a", "Run day 1 a solution");
    const day1b_step = b.step("run-1b", "Run day 1 b solution");

    const day1a_run_cmd = b.addRunArtifact(day_1a_exe);
    day1a_step.dependOn(&day1a_run_cmd.step);
    const day1b_run_cmd = b.addRunArtifact(day_1b_exe);
    day1b_step.dependOn(&day1b_run_cmd.step);

    day1a_run_cmd.step.dependOn(b.getInstallStep());
    day1b_run_cmd.step.dependOn(b.getInstallStep());

    day1a_run_cmd.addPassthruArgs();
    day1b_run_cmd.addPassthruArgs();

    const mod_tests = b.addTest(.{
        .root_module = aoc_mod,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const day1a_exe_tests = b.addTest(.{
        .root_module = day_1a_exe.root_module,
    });
    const day1b_exe_tests = b.addTest(.{
        .root_module = day_1b_exe.root_module,
    });

    const run_1a_tests = b.addRunArtifact(day1a_exe_tests);
    const run_1b_tests = b.addRunArtifact(day1b_exe_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
    test_step.dependOn(&run_1a_tests.step);
    test_step.dependOn(&run_1b_tests.step);
}
