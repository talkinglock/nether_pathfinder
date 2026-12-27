const std = @import("std");
const helper = @import("../common/util/helper.zig");
const kdmod = @import("kdtree.zig");
pub const KNode = kdmod.NodeBase(RRTNode);
const KDTree = @import("kdtree.zig").KDTree(RRTNode);
const ArenaAllocator = std.heap.ArenaAllocator;
const Allocator = std.mem.Allocator;
const World = @import("../ffi/world.zig").World;
const Array = std.ArrayList;
const pos = @import("../common/util/pos.zig");
const Sprint = @import("sprint.zig").Sprint;
const Stack = @import("mobiusstack.zig").Stack;

pub const RRTNode = struct {
    cost: f64,
    parent: ?*KNode,
    children: std.ArrayList(*KNode),
};

pub const RRTConfig = struct {
    MoveAmount: f64 = 5,
    ship_radius: i32 = 5,
    fake_map_radius: i32 = 10,
    neighborhood_squared: i64,
};

pub const RRTStepStatus = union(enum) {
    Unfinished,
    Finished: *KNode,
};
pub const RRTErr = error{
    OutOfMemory,
    Overflow,
};

pub const RRT = struct {
    tree: KDTree,
    rng: std.Random.Xoroshiro128,
    config: RRTConfig,
    sprint: *Sprint,

    fn isBlockClearWithRadius(self: *@This(), position: pos.Block, radius: i32) error{OutOfBounds}!bool {
        var x_raw = -radius;
        var y_raw = -radius;
        var z_raw = -radius;
        while (x_raw <= radius) : (x_raw += 1) {
            while (y_raw <= radius) : (y_raw += 1) {
                while (z_raw <= radius) : (z_raw += 1) {
                    const raw = pos.Block.new(x_raw, y_raw, z_raw);
                    const check = pos.Block.fromVec(raw.vec.add(position.vec));

                    const status = try self.sprint.isBlockClearOrGenerate(check);
                    if (!status) {
                        return false;
                    }
                }
            }
        }
        return true;
    }

    // https://www.geeksforgeeks.org/python/bresenhams-algorithm-for-3-d-line-drawing/
    fn isPathClear(self: *@This(), start: pos.I3, end: pos.I3, radius: i32) error{OutOfBounds}!bool {
        const dx = @abs(end.x - start.x);
        const dy = @abs(end.y - start.y);
        const dz = @abs(end.z - start.z);
        const xs: i32 = if (end.x > start.x)
            1
        else
            -1;
        const ys: i32 = if (end.y > start.y)
            1
        else
            -1;
        const zs: i32 = if (end.z > start.z)
            1
        else
            -1;

        var pos_ptr = start;
        if (dx >= dy and dx >= dz) {
            var p1 = 2 * dy - dx;
            var p2 = 2 * dz - dx;
            while (start.x != end.x) {
                pos_ptr.x += xs;
                if (p1 >= 0) {
                    pos_ptr.y += ys;
                    p1 -= 2 * dx;
                }
                if (p2 >= 0) {
                    pos_ptr.z += zs;
                    p2 -= 2 * dx;
                }
                p1 += 2 * dy;
                p2 += 2 * dz;
                if (!(try self.isBlockClearWithRadius(pos.Block.fromVec(pos_ptr), radius))) {
                    return false;
                }
            }
        } else if (dy >= dx and dy >= dz) {
            var p1 = 2 * dx - dy;
            var p2 = 2 * dz - dy;

            while (start.y != end.y) {
                pos_ptr.y += ys;
                if (p1 >= 0) {
                    pos_ptr.x += xs;
                    p1 -= 2 * dy;
                }
                if (p2 >= 0) {
                    pos_ptr.z += zs;
                    p2 -= 2 * dy;
                }
                p1 += 2 * dx;
                p2 += 2 * dz;
                if (!(try self.isBlockClearWithRadius(pos.Block.fromVec(pos_ptr), radius))) {
                    return false;
                }
            }
        } else {
            var p1 = 2 * dy - dz;
            var p2 = 2 * dx - dz;

            while (pos_ptr.z != end.z) {
                pos_ptr.z += zs;
                if (p1 >= 0) {
                    pos_ptr.y += ys;
                    p1 -= 2 * dz;
                }
                if (p2 >= 0) {
                    pos_ptr.x += xs;
                    p2 -= 2 * dz;
                }
                p1 += 2 * dy;
                p2 += 2 * dx;
                if (!(try self.isBlockClearWithRadius(pos.Block.fromVec(pos_ptr), radius))) {
                    return false;
                }
            }
        }
        return true;
    }

    pub fn getRandomPos(self: *@This()) pos.Block {
        const origin = self.sprint.origin.toBlock();
        const x = self.rng.random().intRangeAtMost(
            i32,
            origin.vec.x - self.config.fake_map_radius,
            origin.vec.x + self.config.fake_map_radius,
        );
        const z = self.rng.random().intRangeAtMost(
            i32,
            origin.vec.x - self.config.fake_map_radius,
            origin.vec.x + self.config.fake_map_radius,
        );
        const y = self.rng.random().intRangeAtMost(i32, 0, 127);
        return pos.Block.new(x, y, z);
    }

    pub fn getRandomDirection(self: *@This(), current_pos: pos.Block) error{VectorZero}!pos.F3 {
        const random_pos = self.getRandomPos();
        const difference = try random_pos.vec.sub(current_pos.vec).normalize(f64);
        return difference.mul_scalar(self.config.MoveAmount);
    }

    pub fn step(self: *@This(), alloc: Allocator, working_list: *std.ArrayList(*KNode)) Allocator.Error!RRTStepStatus {
        const random_pos = self.getRandomPos();
        const nearest_neighbor_pot = self.tree.nearestNeighbor(random_pos.vec);
        var nearest_neighbor = if (nearest_neighbor_pot) |n|
            n
        else
            return RRTStepStatus.Unfinished;

        const new_node_pos = blk: {
            const delta = random_pos.vec.sub(nearest_neighbor.pos);
            const delta_norm = delta.normalize(f64) catch {
                // delta is zero
                return RRTStepStatus.Unfinished;
            };
            break :blk nearest_neighbor.pos.add(delta_norm.mul_scalar(self.config.MoveAmount).toType(i32));
        };

        if (!self.sprint.isBlockInBounds(pos.Block.fromVec(new_node_pos))) {
            return RRTStepStatus.Unfinished;
        }
        const is_clear = self.isPathClear(nearest_neighbor.pos, new_node_pos, self.config.ship_radius) catch {
            // OutOfBounds
            std.debug.print("[WARN] [RRT] |Step| Path reached out of bounds", .{});
            return RRTStepStatus.Unfinished;
        };
        if (!is_clear) {
            return RRTStepStatus.Unfinished;
        }

        _ = try self.tree.nearestNeighborRadius(
            new_node_pos,
            self.config.ship_radius,
            alloc,
            working_list,
        );
        defer working_list.clearRetainingCapacity();

        var cheapest_neighbor: ?*KNode = null;
        var cheapest_neighbor_cost = std.math.floatMax(f64);
        for (working_list.items) |neighbor| {
            const is_neighbor_clear = self.isPathClear(neighbor.pos, new_node_pos, self.config.ship_radius) catch {
                // OutOfBounds
                std.debug.print("[WARN] [RRT] |Step| Path reached out of bounds", .{});
                return RRTStepStatus.Unfinished;
            };
            if (!is_neighbor_clear) {
                continue;
            }
            const dist = neighbor.pos.sub(new_node_pos).lengthSquared(f64);
            const cost = @This().calcCost(&neighbor.data, dist);
            if (cost < cheapest_neighbor_cost) {
                cheapest_neighbor_cost = dist;
                cheapest_neighbor = neighbor;
            }
        }
        var node = try self.tree.insert(
            RRTNode{
                .children = std.ArrayList(*KNode).empty,
                .cost = cheapest_neighbor_cost,
                .parent = cheapest_neighbor,
            },
            new_node_pos,
        );
        for (working_list.items) |neighbor| {
            if (cheapest_neighbor) |cheapest_neigh| {
                if (neighbor == cheapest_neigh) {
                    continue;
                }
            }

            const is_neighbor_clear = self.isPathClear(neighbor.pos, new_node_pos, self.config.ship_radius) catch {
                // OutOfBounds
                std.debug.print("[WARN] [RRT] |Step| Path reached out of bounds", .{});
                return RRTStepStatus.Unfinished;
            };
            if (!is_neighbor_clear) {
                continue;
            }
            const dist = neighbor.pos.sub(new_node_pos).lengthSquared(f64);
            const cost = @This().calcCost(&neighbor.data, dist);
            if (cost < neighbor.data.cost) {
                neighbor.data.parent = node;
                _ = try node.data.children.append(alloc, node);

                neighbor.data.cost = cost;

                for (neighbor.data.children.items) |child| {
                    const child_dist = child.pos.sub(neighbor.pos).lengthSquared(f64);
                    const child_cost = @This().calcCost(&neighbor.data, child_dist);
                    child.data.cost = child_cost;
                }
            }
        }
        if (new_node_pos.z >= self.sprint.origin.toBlock().vec.z + (self.sprint.config.distance_between_sprints_z << 1)) {
            return RRTStepStatus{ .Finished = node };
        } else {
            return RRTStepStatus.Unfinished;
        }
    }

    pub fn calcPath(end_node: *const KNode, alloc: Allocator) error{OutOfMemory}!std.mem.ReverseIterator([]pos.Block) {
        var list = std.ArrayList(pos.Block).empty;
        var node = end_node;
        while (node.data.parent != null) {
            _ = try list.append(alloc, pos.Block.fromVec(node.pos));
            node = node.data.parent.?;
        }
        const iter = std.mem.reverseIterator(list.items);
        // 'list' invalid
        return iter;
    }

    fn calcCost(neighbor: *RRTNode, dist: f64) f64 {
        const base = neighbor.cost;
        return base + dist;
    }

    pub fn new(sprintAlloc: Allocator, sprint: *Sprint, seed: u64, config: RRTConfig) RRT {
        const rng = std.Random.Xoroshiro128.init(seed);
        return .{ .tree = KDTree.new(sprintAlloc), .sprint = sprint, .rng = rng, .config = config };
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=RRTNodeRRTConfigRRT;;
test {
    @import("std").testing.refAllDecls(RRTNode);
    @import("std").testing.refAllDecls(RRTConfig);
    @import("std").testing.refAllDecls(RRT);
}
//LUAENDDONOTDELETE
