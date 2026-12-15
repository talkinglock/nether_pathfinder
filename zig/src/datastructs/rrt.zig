const std = @import("std");
const KDTree = @import("kdtree.zig").KDTree(Node);
const ArenaAllocator = std.heap.ArenaAllocator;
const Allocator = std.mem.Allocator;
const World = @import("../ffi/world.zig").World;
const Sprint = @import("sprint.zig").Sprint;
const Array = std.ArrayList;
const pos = @import("../common/util/pos.zig");

const Node = struct { parent: ?*Node, children: Array(*Node), cost: u8, position: pos.Block };

pub const RRTConfig = struct {
    MoveAmount: f32 = 5,
};

pub const RRTStepStatus = enum {
    Unfinished,
    Finished,
};
pub const RRTErr = error{};

pub const RRT = struct {
    tree: KDTree,
    rng: std.Random.Xoroshiro128,
    config: RRTConfig,
    sprint: *const Sprint,

    fn isBlockClearWithRadius(self: *@This(), position: pos.Block, radius: i32) !bool {
        for (-radius..radius) |x_raw| {
            for (-radius..radius) |y_raw| {
                for (-radius..radius) |z_raw| {
                    const raw = pos.Block.new(x_raw, y_raw, z_raw);
                    const check = raw.vec.add(position.vec);

                    const status = try self.sprint.isBlockClearOrGenerate(check);
                    if (!status) {
                        return false;
                    }
                }
            }
        }
    }

    // https://www.geeksforgeeks.org/python/bresenhams-algorithm-for-3-d-line-drawing/
    fn isPathClear(self: *@This(), start: pos.I3, end: pos.I3, radius: i64) bool {
        const dx = @abs(end.x - start.x);
        const dy = @abs(end.y - start.y);
        const dz = @abs(end.z - start.z);
        const xs = if (end.x > start.x)
            1
        else
            -1;
        const ys = if (end.y > start.y)
            1
        else
            -1;
        const zs = if (end.z > start.z)
            1
        else
            -1;

        if (dx >= dy and dx >= dz) {
            var p1 = 2 * dy - dx;
            var p2 = 2 * dz - dx;
            while (start.x != end.x) {
                start.x += xs;
                if (p1 >= 0) {
                    start.y += ys;
                    p1 -= 2 * dx;
                }
                if (p2 >= 0) {
                    start.z += zs;
                    p2 -= 2 * dx;
                }
                p1 += 2 * dy;
                p2 += 2 * dz;
                if (!(try self.sprint.isBlockClearOrGenerate(start))) {
                    return false;
                }
            }
        } else if (dy >= dx and dy >= dz) {
            var p1 = 2 * dx - dy;
            var p2 = 2 * dz - dy;

            while (start.y != end.y) {
                start.y += ys;
                if (p1 >= 0) {
                    start.x += xs;
                    p1 -= 2 * dy;
                }
                if (p2 >= 0) {
                    start.z += zs;
                    p2 -= 2 * dy;
                }
                p1 += 2 * dx;
                p2 += 2 * dz;
            }
        } else {
            var p1 = 2 * dy - dz;
            var p2 = 2 * dx - dz;

            while (start.z != end.z) {
                start.z += zs;
                if (p1 >= 0) {
                    start.y += ys;
                    p1 -= 2 * dz;
                }
                if (p2 >= 0) {
                    start.x += xs;
                    p2 -= 2 * dz;
                }
                p1 += 2 * dy;
                p2 += 2 * dx;
                if (!(try self.sprint.isBlockClearOrGenerate(start))) {
                    return false;
                }
            }
        }
        return true;
    }

    pub fn getRandomPos(self: *@This()) pos.Block {
        const uX = self.*.rng.next();
        const uY = self.*.rng.next();
        const uZ = self.*.rng.next();
        const x: i64 = @bitCast(uX);
        const y: i64 = @intCast(uY);
        const z: i64 = @bitCast(uZ);
        return pos.Block.new(@intCast(x), @intCast(y), @intCast(z));
    }

    pub fn getRandomDirection(self: *@This(), current_pos: pos.Block) error{VectorZero}!pos.F3 {
        const random_pos = self.getRandomPos();
        const difference = try random_pos.vec.sub(current_pos.vec).normalize(f64);
        return difference.mul_scalar(self.config.MoveAmount);
    }

    pub fn step(self: *@This()) RRTErr!RRTStepStatus {
        const random_pos = self.getRandomPos();
        const nearest_neighbor_pot = self.tree.nearestNeighbor(random_pos.vec);
        const nearest_neighbor = if (nearest_neighbor_pot) |n|
            n
        else
            return RRTStepStatus.Unfinished;

        const new_node_pos = blk: {
            const delta = random_pos.vec.sub(nearest_neighbor.position.vec);
            const delta_norm = delta.normalize(f64) catch {
                // delta is zero
                return RRTStepStatus.Unfinished;
            };
            break :blk nearest_neighbor.position.vec.add(delta_norm.mul_scalar(self.config.MoveAmount));
        };

        if (!self.sprint.isBlockInBounds(pos.Block.fromVec(new_node_pos))) {
            return RRTStepStatus.Unfinished;
        }
    }

    pub fn new(sprintAlloc: Allocator, sprint: *const Sprint, seed: u64, config: RRTConfig) RRT {
        const rng = std.Random.Xoroshiro128.init(seed);
        return .{ .tree = KDTree.new(sprintAlloc), .sprint = sprint, .rng = rng, .config = config };
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=NodeRRTConfigRRTStepStatusRRT;;
test {
    @import("std").testing.refAllDecls(Node);
    @import("std").testing.refAllDecls(RRTConfig);
    @import("std").testing.refAllDecls(RRTStepStatus);
    @import("std").testing.refAllDecls(RRT);
}
//LUAENDDONOTDELETE

