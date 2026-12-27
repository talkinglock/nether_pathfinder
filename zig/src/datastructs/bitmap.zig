const std = @import("std");
const err = @import("../err.zig");
const sprint = @import("sprint.zig");
const builtin = @import("builtin");
const pos = @import("../common/util/pos.zig");

pub const BitMap = struct {
    size: u16,
    mem: []u8,
    pub fn pack(self: *@This(), position: pos.I2) u32 {
        switch (builtin.mode) {
            .fast, .small => {},
            else => {
                if (@abs(position.x) > self.size) {
                    @panic("Attempt to access bitmap oob");
                }
                if (@abs(position.z) > self.size) {
                    @panic("Attempt to access bitmap oob");
                }
            },
        }
        const x: u32 = @intCast(position.x);
        const z: u32 = (@as(u32, @intCast(position.z))) << 16;
        const packed_pos = x | z;
        return packed_pos;
    }
    pub fn set(self: *@This(), position: pos.I2) void {
        const byte = self.pack(position);
        const index = (byte >> 3) - 1;
        const bit: u3 = @intCast(byte & 7);
        const mask = @as(u8, 1) << bit;
        self.mem[index] |= mask;
    }
    pub fn get(self: *@This(), position: pos.I2) bool {
        const byte = self.pack(position);
        const index = (byte >> 3) - 1;
        const bit: u3 = @intCast(byte & 7);
        const mask = @as(u8, 1) << bit;
        return self.mem[index] & mask != 0;
    }
    pub fn reset(self: *@This()) void {
        @memset(self.mem, 0);
    }
    pub fn new(
        allocator: std.mem.Allocator,
        size: u16,
    ) @This() {
        const memory = allocator.alloc(u8, (size >> 3) * size) catch {
            err.backupPrint("!! OOM !! Trace in BitMap .new");
            err.CrisisAvert(true);
        };
        @memset(memory, 0);
        return .{
            .size = size,
            .mem = memory,
        };
    }
    pub fn free(self: *@This(), alloctor: std.mem.Allocator) void {
        alloctor.free(self.mem);
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=BitMap;;
test {
    @import("std").testing.refAllDecls(BitMap);
}
//LUAENDDONOTDELETE
