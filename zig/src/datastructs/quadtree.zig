const std = @import("std");
const err = @import("../err.zig");
const pos = @import("../common/util/pos.zig");

const CHILD_NULL = 65535;

// 2 bytes
const Tree = struct {
    // Child order in memory is
    // 0 = NE
    // 1 = SE
    // 2 = NW
    // 3 = SW
    //
    // Index to the start of the contiguous series of trees
    // or null, of course
    children: u16,
    const Bitset = struct {
        fn getMask(first: Quadrant, second: Quadrant) u16 {
            const mask: u16 = switch (first) {
                .NW => switch (second) {
                    .NW => 0b10000000_00000000,
                    .NE => 0b01000000_00000000,
                    .SW => 0b00001000_00000000,
                    .SE => 0b00000100_00000000,
                },
                .NE => switch (second) {
                    .NW => 0b00100000_00000000,
                    .NE => 0b00010000_00000000,
                    .SW => 0b00000010_00000000,
                    .SE => 0b00000001_00000000,
                },
                .SW => switch (second) {
                    .NW => 0b00000000_10000000,
                    .NE => 0b00000000_01000000,
                    .SW => 0b00000000_00001000,
                    .SE => 0b00000000_00000100,
                },
                .SE => switch (second) {
                    .NW => 0b00000000_00100000,
                    .NE => 0b00000000_00010000,
                    .SW => 0b00000000_00000010,
                    .SE => 0b00000000_00000001,
                },
            };
            return mask;
        }
        pub fn get(first: Quadrant, second: Quadrant, data: u16) bool {
            // 0|0|0|0
            // -+-+-+-
            // 0|0|0|0
            // -+-+-+-
            // 0|0|0|0
            // -+-+-+-
            // 0|0|0|0
            // Seperated like this
            const mask = getMask(first, second);
            return (data & mask) != 0;
        }
        pub fn set(first: Quadrant, second: Quadrant, data: u16) u16 {
            // 0|0|0|0
            // -+-+-+-
            // 0|0|0|0
            // -+-+-+-
            // 0|0|0|0
            // -+-+-+-
            // 0|0|0|0
            // Seperated like this
            const mask = getMask(first, second);
            return data | mask;
        }
    };

    // Surrogate used at 65535 to indicate null
    // I payed for all my ram god dammit!
    const Index = struct {
        pub fn set(item_pot: ?u16) u16 {
            const index = if (item_pot) |item|
                item
            else
                CHILD_NULL;
            return index;
        }
        pub fn get(index: u16) ?u16 {
            if (index == CHILD_NULL) {
                return null;
            }
            return index;
        }
    };

    const SearchPacket = struct {
        transform: SizePos,
        look_pos: pos.I2,
        recursion: u8 = 0,
        max_recursion: u8,
        list: *std.ArrayList(Tree),
    };

    const Quadrant = enum(u2) {
        NE,
        SE,
        NW,
        SW,
    };

    const SizePos = struct {
        size: u16,
        position: pos.I2,
    };

    pub fn getChild(
        self: *@This(),
        quad: Quadrant,
    ) ?u16 {
        if (self.children != CHILD_NULL) {
            return (self.children + @backingInt(quad));
        }
        return null;
    }
    pub fn getSizeAndPos(previous: SizePos, quadrant: Quadrant) SizePos {
        const size = previous.size >> 1;
        const movement: i32 = @intCast(size >> 1);
        const offset: pos.I2 = switch (quadrant) {
            .NE => pos.I2.new(
                movement,
                -movement,
            ),
            .SE => pos.I2.new(
                movement,
                movement,
            ),
            .NW => pos.I2.new(
                -movement,
                -movement,
            ),
            .SW => pos.I2.new(
                -movement,
                movement,
            ),
        };
        return .{
            .size = size,
            .position = previous.position.add(offset),
        };
    }

    pub fn getQuadrant(info: *SearchPacket) Quadrant {
        const relative_x = info.look_pos.x - info.transform.position.x;
        const relative_z = info.look_pos.z - info.transform.position.z;
        if (relative_x >= 0) {
            if (relative_z <= 0) {
                return .NE;
            } else {
                return .SE;
            }
        } else {
            if (relative_z <= 0) {
                return .NW;
            } else {
                return .SW;
            }
        }
    }

    // It is more memory efficient to fully split at every instance (rather then memoizing our child indices) assuming
    // each node has more than 2 children, which is the result.
    pub fn split(
        index: u16,
        allocator: std.mem.Allocator,
        list: *std.ArrayList(Tree),
        typeof: TreeType,
    ) !void {
        var self = &list.items[index];
        if (self.children != CHILD_NULL) {
            err.ancillary.addLog("! QUADTREE ! Attempt to split node that has children!", .Err);
            return;
        }
        const len = list.items.len;
        if (len + 4 > 65534) {
            return error.TreeFull;
        }
        for (0..4) |_| {
            list.append(allocator, .new(typeof)) catch {
                err.backupPrint("!! OOM !! Trace in quadtree split");
                err.CrisisAvert(true);
            };
        }
        self = &list.items[index];
        self.children = @intCast(len);
    }
    pub fn addPoint(
        index: u16,
        packet: *SearchPacket,
        alloc: std.mem.Allocator,
    ) !void {
        var self = &packet.list.items[index];
        if (packet.recursion == packet.max_recursion) {
            packet.recursion += 1;
            const first_quadrant = getQuadrant(packet);
            packet.transform = getSizeAndPos(packet.transform, first_quadrant);
            packet.recursion += 1;
            const second_quadrant = getQuadrant(packet);
            self.children = Bitset.set(first_quadrant, second_quadrant, self.children);
            return;
        }
        packet.recursion += 1;

        if (self.children == CHILD_NULL) {
            try split(
                index,
                alloc,
                packet.list,
                if (packet.recursion == packet.max_recursion) .Bitset else .Children,
            );
        }
        self = &packet.list.items[index];

        const quadrant = getQuadrant(packet);
        const raw_index = self.getChild(quadrant);
        const tree_index = raw_index.?;
        packet.transform = getSizeAndPos(packet.transform, quadrant);
        return addPoint(tree_index, packet, alloc);
    }

    pub fn pointSearch(
        self: *@This(),
        info: *SearchPacket,
    ) bool {
        if (info.recursion == info.max_recursion) {
            info.recursion += 1;
            const first_quadrant = getQuadrant(info);
            info.transform = getSizeAndPos(info.transform, first_quadrant);
            info.recursion += 1;
            const second_quadrant = getQuadrant(info);
            return Bitset.get(first_quadrant, second_quadrant, self.children);
        }
        if (self.children == CHILD_NULL) return false;
        info.recursion += 1;
        const quadrant = getQuadrant(info);
        const raw_index = self.getChild(quadrant);
        const tree = &info.list.items[raw_index.?];
        info.transform = getSizeAndPos(info.transform, quadrant);
        return tree.pointSearch(info);
    }

    const TreeType = enum {
        Children,
        Bitset,
    };
    pub fn new(
        typeof: TreeType,
    ) Tree {
        return .{
            .children = if (typeof == .Children) CHILD_NULL else 0,
        };
    }
};
pub const QuadTreeBool = struct {
    origin: pos.I2,
    size: u16,
    max_recursion: u8,
    list: *std.ArrayList(Tree),
    pub fn pointSearch(self: *@This(), position: pos.I2) bool {
        var structure = Tree.SearchPacket{
            .max_recursion = self.max_recursion,
            .list = self.list,
            .look_pos = position,
            .transform = .{
                .position = self.origin,
                .size = self.size,
            },
        };
        return (&self.list.items[0]).pointSearch(&structure);
    }
    pub fn addPoint(
        self: *@This(),
        position: pos.I2,
        allocator: std.mem.Allocator,
    ) !void {
        var structure = Tree.SearchPacket{
            .max_recursion = self.max_recursion,
            .list = self.list,
            .look_pos = position,
            .transform = .{
                .position = self.origin,
                .size = self.size,
            },
        };
        return Tree.addPoint(0, &structure, allocator);
    }
    /// Clears the working list,
    /// accessing the tree is now illegal
    pub fn clear(self: *@This()) void {
        self.list.clearRetainingCapacity();
    }
    // Size is diameter
    pub fn new(
        list: *std.ArrayList(Tree),
        alloc: std.mem.Allocator,
        info: struct {
            size: u16,
            block_origin: pos.I2,
        },
    ) !@This() {
        if (!std.math.isPowerOfTwo(info.size)) @panic("Quadtree Size must be a power by 2!");
        var accum = info.size;
        var i: u8 = 0;
        while (accum != 1) : (accum >>= 1) {
            i += 1;
        }
        if (i < 2) {
            return error.QuadtreeTooSmall;
        } else {
            i -= 2;
        }
        list.append(alloc, .new(if (i != 0) .Children else .Bitset)) catch {
            err.backupPrint("!! OOM !! Trace in quadtree .new");
            err.CrisisAvert(true);
        };
        return .{
            .list = list,
            .size = info.size,
            .origin = info.block_origin,
            .max_recursion = i,
        };
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=TreeBitsetIndexSearchPacketQuadrantSizePosTreeTypeQuadTreeBool;;
test {
    @import("std").testing.refAllDecls(Tree);
    @import("std").testing.refAllDecls(QuadTreeBool);
}
//LUAENDDONOTDELETE

