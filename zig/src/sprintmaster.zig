const std = @import("std");
const Sprint = @import("datastructs/sprint.zig").Sprint;
const Stack = @import("datastructs/stack.zig").Stack(Sprint);
const pos = @import("common/util/pos.zig");
const ArenaAllocator = std.heap.ArenaAllocator;

const INITIAL_SEED: u64 = 1;
const OOMCooldown = 100;

const SprintMaster = struct {
    sprints: Stack,
    allocator: ArenaAllocator,
    rng: std.Random.Xoroshiro128,
    pub fn free(self: *SprintMaster) void {
        self.allocator.deinit();
        self.sprints.free();
    }
};

fn update(info: *SprintMaster) !void {}

pub fn begin(start_pos: pos.Chunk, init: std.process.Init) void {
    const central_allocator = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    const rng = std.Random.Xoroshiro128.init(INITIAL_SEED);
    var info: SprintMaster = .{ .sprints = Stack.new(), .allocator = central_allocator, .rng = rng };
    defer info.free();
    while (true) {
        _ = update(&info) catch |err| {
            switch (err) {
                error.OutOfMemory => {
                    stderr("[SPRINT-MASTER] Out of Memory! Cooling down...", init);
                    std.Thread.sleep(1e9 * OOMCooldown);
                    stderr("[SPRINT-MASTER] Memory cooldown complete", init);
                },
                else => stderr(err, init),
            }
        };
    }
}

fn stderr(txt: *const []u8, io: std.process.Init) void {
    std.Io.File.stderr().writeStreamingAll(io, txt);
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=SprintMaster;;
test {
    @import("std").testing.refAllDecls(SprintMaster);
}
//LUAENDDONOTDELETE
