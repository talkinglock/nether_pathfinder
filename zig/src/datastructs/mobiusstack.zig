const err = @import("../err.zig");
const std = @import("std");

pub fn MobiusStack(
    comptime T: type,
    info: struct {
        capacity: u8,
    },
) type {
    return struct {
        mem: []T,
        free_list: [info.capacity]u8 = undefined,
        indices: [info.capacity]?u8 = @splat(null),
        free_list_len: u8 = 0,
        len: u8 = 0,
        indice_offset: u8 = 0,

        pub fn isFull(self: *@This()) bool {
            return self.len >= info.capacity;
        }
        fn allocate(self: *@This(), item: T) u8 {
            var index: u8 = undefined;
            if (self.free_list_len != 0) {
                index = self.free_list[self.free_list_len - 1];
                self.free_list_len -= 1;
            } else {
                index = self.len;
            }
            self.mem[index] = item;
            return index;
        }

        fn getItemIndex(self: *@This(), index: u8) u8 {
            const i = (index + self.indice_offset) % info.capacity;
            return i;
        }

        pub fn killBottom(self: *@This(), amount: u8) void {
            self.len -= amount;
            self.newOffset(@intCast(amount));
        }

        fn newOffset(self: *@This(), amount: i8) void {
            var wrapped: u8 = undefined;
            const casted: u8 = @intCast(@abs(amount));
            if (amount >= 0) {
                wrapped = @mod(@addWithOverflow(
                    self.indice_offset,
                    casted,
                )[0], info.capacity);
            } else {
                wrapped = @mod(@subWithOverflow(
                    self.indice_offset,
                    casted,
                )[0], info.capacity);
            }
            self.indice_offset = wrapped;
        }

        pub fn pushBottom(self: *@This(), item: T) ?*T {
            if (self.len >= (info.capacity - 1)) {
                return null;
            }
            self.len += 1;
            const mem_index = self.allocate(item);
            self.newOffset(-1);
            const item_index = self.getItemIndex(0);
            self.indices[item_index] = mem_index;
            return &self.mem[mem_index];
        }

        pub fn pushTop(self: *@This(), item: T) ?*T {
            if (self.len >= (info.capacity - 1)) {
                return null;
            }
            self.len += 1;
            const mem_index = self.allocate(item);
            const item_index = self.getItemIndex(self.len);

            self.indices[item_index] = mem_index;

            return &self.mem[mem_index];
        }

        pub fn botPtr(self: *@This()) ?*T {
            if (self.len == 0) {
                return null;
            }
            const mem_index_opt = self.indices[self.getItemIndex(0)];
            if (mem_index_opt) |mem_index| {
                return &self.mem[mem_index];
            } else {
                return null;
            }
        }

        pub fn topPtr(self: *@This()) ?*T {
            if (self.len == 0) {
                return null;
            }
            const mem_index_opt = self.indices[self.getItemIndex(self.len - 1)];
            if (mem_index_opt) |mem_index| {
                return &self.mem[mem_index];
            } else {
                return null;
            }
        }

        pub fn init(alloc: std.mem.Allocator) error{OutOfMemory}!@This() {
            return .{
                .mem = try alloc.alloc(T, info.capacity),
            };
        }

        pub fn free(self: *@This(), alloc: std.mem.Allocator) void {
            alloc.free(self.mem);
        }
    };
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=MobiusStack;;
test {
    @import("std").testing.refAllDecls(MobiusStack(u8, .{
        .capacity = 60,
    }));
}
//LUAENDDONOTDELETE
