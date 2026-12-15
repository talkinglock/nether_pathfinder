// Stack structure, not to be confused with *THE* stack
const std = @import("std");
const ArenaAllocator = std.heap.ArenaAllocator;

pub const StackError = error{};

pub fn Stack(comptime T: type) type {
    return struct {
        allocator: ArenaAllocator,
        array: std.ArrayList(T),
        pub fn pop_ptrmut(self: *const Stack(T)) ?(*T) {
            return self.array.lastPtr();
        }
        pub fn pop_ptr(self: *const Stack(T)) ?(*const T) {
            return self.array.lastPtr();
        }
        pub fn pop(self: *Stack(T)) ?T {
            return self.array.pop();
        }
        pub fn push(self: *Stack(T), obj: T) !void {
            return self.array.append(self.allocator.allocator(), obj);
        }
        pub fn new(parentAlloc: std.mem.Allocator) Stack(T) {
            const base = ArenaAllocator.init(parentAlloc);
            return Stack(T){ .allocator = base, .array = .empty };
        }
        pub fn free(self: *Stack(T)) void {
            self.array.deinit(self.allocator.allocator());
            self.allocator.deinit();
        }
    };
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=Stack;;
test {
    @import("std").testing.refAllDecls(Stack(u32));
}
//LUAENDDONOTDELETE

