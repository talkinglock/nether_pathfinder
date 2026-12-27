const std = @import("std");

const IO = &@import("../main.zig").IO;
// Single buffer command queue for async operations

pub const CommandQueueCreationConfig = struct {
    buffer_size: usize = 32,
};

pub fn CommandQueue(
    comptime T: type,
    config: CommandQueueCreationConfig,
) type {
    return struct {
        buffer: []T,
        thread_occupancy_list: [config.thread_count]bool,
        start_offset: u16 = 0,
        len: u16 = 0,
        thread_count: u8,
        in_threads: u8 = 0,
        mutex: std.Io.Mutex = .init,

        fn moveDown(self: *@This()) void {
            self.len -= 1;
            self.start_offset = (self.start_offset + 1) % config.thread_count;
            self.thread_occupancy_list = @splat(false);
            self.in_threads = 0;
        }

        pub fn tryGetCommand(self: *@This(), thread_id: u8) ?*T {
            if (!self.mutex.tryLock()) return null;
            defer self.mutex.unlock(IO.io);

            if (self.in_threads >= (self.thread_count - 1)) {
                self.moveDown();
            }

            if (self.len == 0) {
                return null;
            }
            const is_taken = self.thread_occupancy_list[thread_id];

            if (is_taken) {
                return null;
            }

            @atomicStore(bool, &self.thread_occupancy_list[thread_id], true, .seq_cst);

            const data = &self.buffer[self.start_offset];

            return data;
        }

        pub fn push(self: *@This(), item: T) error{CommandQueueFull}!void {
            self.mutex.lockUncancelable(IO.io);
            defer self.mutex.unlock(IO.io);

            const index = (self.start_offset + self.len) % config.buffer_size;

            self.buffer[index] = item;
            self.len += 1;
        }

        pub fn free(self: *@This(), alloc: std.mem.Allocator) void {
            self.mutex.lockUncancelable(IO.io);
            alloc.free(self.buffer);
        }

        pub fn new(
            allocator: std.mem.Allocator,
            thread_count: u8,
        ) error{OutOfMemory}!@This() {
            const new_mem = allocator.alloc(T, config.buffer_size) catch {
                return error.OutOfMemory;
            };

            return .{
                .thread_occupancy_list = @splat(false),
                .thread_count = thread_count,
                .buffer = new_mem,
            };
        }
    };
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=CommandQueueCreationConfigCommandQueue;;
test {
    @import("std").testing.refAllDecls(CommandQueueCreationConfig);
    @import("std").testing.refAllDecls(CommandQueue(u32, .{
        .thread_count = 2,
    }));
}
//LUAENDDONOTDELETE

