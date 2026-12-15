const std = @import("std");
///Say struct Foo has many small items in it, of Type Bar.
///It uses a Arena allocator, but it still needs to do many allocations to fill up the Arena.
///So why not just preallocate with the number of Bar's needed? Because it is unknown.
///
///Instead, it records how many bars it allocated *last time*, and uses that to predict how many it will have this time
///It preallocates with that number
///
pub const PreallocationPredictor = struct {
    last_bytes: usize = 0,
    max_bytes: usize = 4096, // Default page size on Linux systems
    pub fn init(max_amount: usize) @This() {
        return .{ .max_bytes = max_amount };
    }
    pub fn recordItem(self: *@This(), comptime T: type) void {
        self.last_bytes += @sizeOf(T);
    }
    pub fn reset(self: *@This()) void {
        self.last_bytes = 0;
    }
    pub fn predict(self: *const @This()) usize {
        return @min(self.last_bytes, self.max_bytes);
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=PreallocationPredictor;;
test {
    @import("std").testing.refAllDecls(PreallocationPredictor);
}
//LUAENDDONOTDELETE

