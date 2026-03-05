const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Compila raylib como biblioteca estatica a partir do codigo-fonte local
    const raylib = b.addStaticLibrary(.{
        .name = "raylib",
        .target = target,
        .optimize = optimize,
    });

    raylib.linkLibC();

    const c_flags = &.{
        "-std=gnu99",
        "-DGL_SILENCE_DEPRECATION=199309L",
        "-DPLATFORM_DESKTOP",
        "-DPLATFORM_DESKTOP_GLFW",
        "-D_GLFW_X11",
        "-fno-sanitize=undefined",
    };

    raylib.addCSourceFiles(.{
        .root = b.path("raylib"),
        .files = &.{
            "rcore.c",
            "rshapes.c",
            "rtextures.c",
            "rtext.c",
            "rmodels.c",
            "utils.c",
            "raudio.c",
            "rglfw.c",
        },
        .flags = c_flags,
    });

    raylib.addIncludePath(b.path("raylib"));
    raylib.addIncludePath(b.path("raylib/external/glfw/include"));
    raylib.addSystemIncludePath(b.path("sysinclude"));

    // Path local com symlinks das bibliotecas do sistema
    raylib.addLibraryPath(b.path("syslibs"));

    // Bibliotecas do sistema Linux
    raylib.linkSystemLibrary("GL");
    raylib.linkSystemLibrary("rt");
    raylib.linkSystemLibrary("dl");
    raylib.linkSystemLibrary("m");
    raylib.linkSystemLibrary("X11");

    // Executavel principal
    const exe = b.addExecutable(.{
        .name = "grafico",
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    exe.addIncludePath(b.path("raylib"));
    exe.addLibraryPath(b.path("syslibs"));
    exe.linkLibrary(raylib);
    exe.linkLibC();

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    const run_step = b.step("run", "Executar o demo 3D");
    run_step.dependOn(&run_cmd.step);
}
