const std = @import("std");
const World = @import("./ffi/world.zig").World;
const Chunk = @import("./ffi/chunk.zig").Chunk;
const Stack = @import("./datastructs/stack.zig").Stack;
const sprint = @import("./datastructs/sprint.zig");
const pos = @import("./common/util/pos.zig");
const rrt = @import("./datastructs/rrt.zig");
const kdtree = @import("./datastructs/kdtree.zig");
const pre = @import("datastructs/preallocator.zig");
pub fn main(init: std.process.Init) !void {
    // Entry point of the entirety of everything
    const alloc = std.heap.page_allocator;
    var stack = Stack(sprint.Sprint).new(alloc);
    var rng = std.Random.Xoroshiro128.init(1);
    _ = try sprint.Sprint.createExpensive(.default, pos.Chunk.new(0, 0), &stack, alloc, &rng);
    @import("./sprintmaster.zig").begin(pos.Chunk.new(0, 0), init);
}

test {
    std.testing.refAllDecls(@import("ZIGSITTER_testers.zig"));
}
