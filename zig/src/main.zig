pub const rl = @import("raylib");
const std = @import("std");
const World = @import("./ffi/world.zig").World;
const Chunk = @import("./ffi/chunk.zig").Chunk;
const sprint = @import("./datastructs/sprint.zig");
const pos = @import("./common/util/pos.zig");
const rrt = @import("./datastructs/rrt.zig");
const kdtree = @import("./datastructs/kdtree.zig");
const pre = @import("datastructs/preallocator.zig");

pub var IO: std.process.Init = undefined;

pub fn main(init: std.process.Init) !void {
    // Entry point of the entirety of everything
    IO = init;
    @import("systems/bootstrapper.zig").letThereBeLight();
}

test {
    std.testing.refAllDecls(@import("ZIGSITTER_testers.zig"));
}
