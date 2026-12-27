const std = @import("std");
const ArenaAllocator = std.heap.ArenaAllocator;
const World = @import("../ffi/world.zig").World;
const RRT = @import("rrt.zig").RRT;
const rrt_mod = @import("rrt.zig");
const Stack = @import("mobiusstack.zig").Stack;
const pos = @import("../common/util/pos.zig");

pub const SprintCreationConfig = struct {
    world_pregen_x: i32,
    distance_between_sprints_z: i32,
    world_pregen_z: i32,
    regen_x: i32,
    regen_z: i32,
    rrt_conf: rrt_mod.RRTConfig,
    pub const default: SprintCreationConfig = .{
        .world_pregen_x = 16,
        .distance_between_sprints_z = 32,
        .world_pregen_z = 16,
        .regen_x = 2,
        .regen_z = 2,
        .rrt_conf = .{
            .MoveAmount = 12,
            .neighborhood_squared = 100,
            .ship_radius = 5,
        },
    };
};

pub const SprintFinishedStatus = enum { Unfinished, Finished };

pub const BlockClearError = error{ OutOfBounds, ChunkNotGenerated };

/// A 'section' of The Nether
/// Pathfinding and generation all get called here
/// with the SprintMaster file "glueing" them all together
pub const Sprint = struct {
    world: World,
    rrt: ?RRT,
    alloc: ArenaAllocator,
    config: SprintCreationConfig,
    origin: pos.Chunk,
    end_node: ?*rrt_mod.KNode,

    working_list: std.ArrayList(*rrt_mod.KNode),
    pub fn step(self: *@This()) error{OutOfMemory}!SprintFinishedStatus {
        const rrt_result = try self.rrt.?.step(
            self.alloc.allocator(),
            &self.working_list,
        );
        const return_item = switch (rrt_result) {
            rrt_mod.RRTStepStatus.Unfinished => SprintFinishedStatus.Unfinished,
            rrt_mod.RRTStepStatus.Finished => |node| blk: {
                self.end_node = node;
                break :blk SprintFinishedStatus.Finished;
            },
        };
        return return_item;
    }

    pub fn isBlockInBounds(self: *const @This(), position: pos.Block) bool {
        const blockOrigin: pos.Block = self.origin.toBlock();
        if (position.vec.z > blockOrigin.vec.z + self.config.distance_between_sprints_z >> 1) {
            return false;
        }
        if (position.vec.z < blockOrigin.vec.z - self.config.distance_between_sprints_z >> 1) {
            return false;
        }
        return true;
    }

    pub fn isBlockClearOrGenerate(self: *@This(), position: pos.Block) error{OutOfBounds}!bool {
        const block = self.isBlockClear(position) catch |err| {
            switch (err) {
                BlockClearError.OutOfBounds => {
                    return error.OutOfBounds;
                },
                BlockClearError.ChunkNotGenerated => {
                    self.world.rangedAlloc(&position.toChunk(), self.config.regen_x, self.config.regen_z);
                    return self.isBlockClearOrGenerate(position);
                },
            }
        };
        return block;
    }

    pub fn isBlockClear(self: *@This(), position: pos.Block) BlockClearError!bool {
        if (self.isBlockInBounds(position)) {
            const pot_chunk = self.world.getChunk(position.toChunk());
            if (pot_chunk) |*chunk| {
                return chunk.*.getBlock(&position) == null;
            } else {
                return BlockClearError.ChunkNotGenerated;
            }
        } else {
            return BlockClearError.OutOfBounds;
        }
    }

    pub fn createExpensive(
        config: SprintCreationConfig,
        origin: pos.Chunk,
        stack: *Stack,
        central_alloc: std.mem.Allocator,
        rng: *std.Random.Xoroshiro128,
    ) error{NoSprintSpace}!*Sprint {
        const this_alloc = ArenaAllocator.init(central_alloc);
        var new_world = World.new();
        new_world.rangedAlloc(&origin, config.world_pregen_x, config.world_pregen_z);
        const data = Sprint{
            .rrt = null,
            .config = config,
            .world = new_world,
            .origin = origin,
            .alloc = this_alloc,
            .end_node = null,
            .working_list = .empty,
        };
        const pushed_pot = stack.pushTop(data);
        if (pushed_pot) |ptr| {
            const rrt = RRT.new(ptr.*.alloc.allocator(), ptr, rng.*.next(), config.rrt_conf);
            ptr.*.rrt = rrt;
            return ptr;
        } else {
            return error.NoSprintSpace;
        }
    }
    pub fn free(self: *Sprint) void {
        self.world.free();
        self.working_list.deinit(self.alloc.allocator());
        self.alloc.deinit();
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=SprintCreationConfigSprintFinishedStatusSprint;;
test {
    @import("std").testing.refAllDecls(SprintCreationConfig);
    @import("std").testing.refAllDecls(SprintFinishedStatus);
    @import("std").testing.refAllDecls(Sprint);
}
//LUAENDDONOTDELETE
