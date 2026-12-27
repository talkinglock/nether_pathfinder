const std = @import("std");
const math = std.math;
const MemPoolRRT = @import("rrt.zig").MemPoolRRT;
const ArenaAllocator = std.heap.ArenaAllocator;
const Allocator = std.mem.Allocator;
const IVec3 = @import("../common/util/pos.zig").I3;

pub const NNOptions = struct { is_radius: bool = false, radius: f64 = 0 };
fn NNInfo(comptime T: type) type {
    return struct {
        alloc: ?std.mem.Allocator,
        options: *NNOptions,
        best_distance: f64 = math.floatMax(f64),
        best_node_array: ?*std.ArrayList(*NodeBase(T)),
        best_node: ?*NodeBase(T),
    };
}

const Side = enum { Left, Right };
const SearchType = enum {
    X,
    Y,
    Z,
    pub fn compare(self: SearchType, pos: *const IVec3) i32 {
        return switch (self) {
            .X => pos.*.x,
            .Y => pos.*.y,
            .Z => pos.*.z,
        };
    }
    pub fn from_depth(depth: usize) SearchType {
        if (depth % 3 == 0) {
            return SearchType.X;
        } else if (depth % 3 == 1) {
            return SearchType.Y;
        } else {
            return SearchType.Z;
        }
    }
};

pub fn NodeBase(comptime T: type) type {
    return struct {
        data: T,
        pos: IVec3,
        parent: ?*NodeBase(T),
        depth: usize,
        child_left: ?*NodeBase(T),
        child_right: ?*NodeBase(T),
        pub fn init(obj: T, pos: IVec3, parent: ?*NodeBase(T), depth: usize) NodeBase(T) {
            return .{ .data = obj, .pos = pos, .parent = parent, .depth = depth, .child_left = null, .child_right = null };
        }
        pub fn getFarChild(self: *const NodeBase(T), side: Side) ?*NodeBase(T) {
            return switch (side) {
                .Right => self.child_left,
                .Left => self.child_right,
            };
        }
        pub fn getNearChild(self: *const NodeBase(T), side: Side) ?*NodeBase(T) {
            return switch (side) {
                .Left => self.child_left,
                .Right => self.child_right,
            };
        }
    };
}

// A K-Dimension Tree. See :https://en.wikipedia.org/wiki/K-d_tree
// Arena Allocator recommended
pub fn KDTree(comptime T: type) type {
    const Node = NodeBase(T);
    return struct {
        allocator: Allocator,
        root: ?*Node,

        fn insert_search(self: *KDTree(T), data: T, pos: IVec3, inspecting: *Node) Allocator.Error!*Node {
            const comparator = SearchType.from_depth(inspecting.depth);
            const this_dim = comparator.compare(&pos);
            const inspecting_dim = comparator.compare(&inspecting.*.pos);
            if (inspecting_dim >= this_dim) {
                // right
                if (inspecting.child_right) |child| {
                    return try insert_search(self, data, pos, child);
                } else {
                    const node = try self.allocator.create(Node);
                    node.* = Node.init(data, pos, inspecting, inspecting.depth + 1);

                    inspecting.child_right = node;
                    return inspecting.child_right.?;
                }
            } else {
                // left
                if (inspecting.child_left) |child| {
                    return try insert_search(self, data, pos, child);
                } else {
                    const node = try self.allocator.create(Node);
                    node.* = Node.init(data, pos, inspecting, inspecting.depth + 1);

                    inspecting.child_left = node;
                    return inspecting.child_left.?;
                }
            }
        }
        fn nn_search(self: *const KDTree(T), pos: IVec3, node: *Node, info: *NNInfo(T)) Allocator.Error!void {
            const comparator = SearchType.from_depth(node.depth);
            const this_dim = comparator.compare(&pos);
            const node_dim = comparator.compare(&node.*.pos);

            const hyperplane_distance: f32 = @floatFromInt(@abs(this_dim - node_dim));

            const distance = pos.sub(&node.*.pos).lengthSquared(f64);
            if (info.*.options.*.is_radius) {
                if (distance <= info.*.options.*.radius) {
                    _ = try info.*.best_node_array.?.append(info.*.alloc.?, node);
                }
            } else {
                if (distance < info.*.best_distance) {
                    info.*.best_distance = distance;
                    info.best_node = node;
                }
            }

            const path: Side = if (this_dim > node_dim)
                Side.Right
            else
                Side.Left;

            const nearChild = node.getNearChild(path);
            const farChild = node.getFarChild(path);

            if (nearChild) |child| {
                _ = try self.nn_search(pos, child, info);
            }

            if (hyperplane_distance <= info.*.options.*.radius) {
                if (farChild) |child| {
                    _ = try self.nn_search(pos, child, info);
                }
            }
        }

        pub fn nearestNeighbor(self: *const KDTree(T), pos: IVec3) ?*Node {
            var options = NNOptions{ .is_radius = false, .radius = 0 };
            var info = NNInfo(T){ .best_node_array = null, .best_node = null, .options = &options, .alloc = null };
            if (self.root) |root| {
                _ = self.nn_search(pos, root, &info) catch {};
            }
            if (info.best_node) |node| {
                return node;
            } else {
                return null;
            }
        }
        pub fn nearestNeighborRadius(
            self: *const KDTree(T),
            pos: IVec3,
            radius_squared: i32,
            alloc: std.mem.Allocator,
            array: *std.ArrayList(*Node),
        ) Allocator.Error!void {
            var options = NNOptions{ .is_radius = true, .radius = radius_squared };
            var info = NNInfo(T){ .best_node = null, .best_node_array = array, .options = &options, .alloc = alloc };
            if (self.root) |root| {
                _ = try self.nn_search(pos, root, &info);
            }
        }
        pub fn insert(self: *KDTree(T), data: T, pos: IVec3) Allocator.Error!*Node {
            if (self.root) |root| {
                return try insert_search(self, data, pos, root);
            } else {
                const node = try self.allocator.create(Node);
                node.* = Node.init(data, pos, null, 0);
                self.root = node;
                return self.root.?;
            }
        }
        pub fn new(alloc: Allocator) KDTree(T) {
            return .{ .allocator = alloc, .root = null };
        }
    };
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=NNOptionsNNInfoSideSearchTypeNodeBaseKDTree;;
test {
    @import("std").testing.refAllDecls(NNOptions);
    @import("std").testing.refAllDecls(NNInfo(u32));
    @import("std").testing.refAllDecls(Side);
    @import("std").testing.refAllDecls(SearchType);
    @import("std").testing.refAllDecls(NodeBase(u32));
    @import("std").testing.refAllDecls(KDTree(u32));
}
//LUAENDDONOTDELETE
