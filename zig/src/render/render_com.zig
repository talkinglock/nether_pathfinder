const std = @import("std");
const err = &@import("../err.zig").ancillary;
const IO = &@import("../main.zig").IO;

// Only one thread may push, only one thread may pull
pub const SprintStatusQueue = struct {
    bufferAlpha: std.ArrayList(RenderCommand) = .empty,
    bufferBravo: std.ArrayList(RenderCommand) = .empty,
    read_mutex: std.Io.Mutex = .init,
    write_mutex: std.Io.Mutex = .init,
    status: enum {
        BufferAlphaWrite,
        BufferBravoWrite,
    } = .BufferAlphaWrite,
    allocator: std.mem.Allocator,

    pub inline fn swapTry(self: *@This()) bool {
        const a = self.read_mutex.tryLock();
        if (!a) return false;
        defer self.read_mutex.unlock(IO.io);
        const b = self.write_mutex.tryLock();
        if (!b) return false;
        defer self.write_mutex.unlock(IO.io);
        const new = switch (self.status) {
            .BufferAlphaWrite => .BufferBravoWrite,
            .BufferBravoWrite => .BufferAlphaWrite,
        };
        self.status = new;
        return true;
    }

    // Gives you access to entire buffer in a function
    // Read Mutex is locked the entire time
    // Will not block writes while running
    pub fn batchBufReadTry(
        self: *@This(),
        comptime context: anytype,
        comptime closure: fn (*std.ArrayList(RenderCommand), context: context) void,
    ) error{ MutexLocked, BufferEmpty }!void {
        const lock = self.read_mutex.tryLock();
        if (!lock) return error.MutexLocked;
        defer self.read_mutex.unlock(IO.io);
        const read_queue = self.getReadQueue();
        if (read_queue.items.len == 0) return error.BufferEmpty;
        closure(read_queue, context);
    }

    // None if empty
    // Thread safe
    pub inline fn popReadTry(self: *@This()) error{ MutexLocked, BufferEmpty }!RenderCommand {
        const lock = self.read_mutex.tryLock();
        if (!lock) return error.MutexLocked;
        defer self.read_mutex.unlock(IO.io);
        const option = self.getReadQueue().pop();
        if (option) |item| {
            return item;
        }
        return error.BufferEmpty;
    }

    inline fn getReadQueue(self: *@This()) *std.ArrayList(RenderCommand) {
        return switch (self.status) {
            .BufferBravoWrite => &self.bufferAlpha,
            .BufferAlphaWrite => &self.bufferBravo,
        };
    }

    inline fn getWriteQueue(self: *@This()) *std.ArrayList(RenderCommand) {
        return switch (self.status) {
            .BufferAlphaWrite => &self.bufferAlpha,
            .BufferBravoWrite => &self.bufferBravo,
        };
    }

    // Adds to the cache. Thread safe.
    pub inline fn pushCommand(self: *@This(), command: RenderCommand) error{OutOfMemory}!void {
        self.write_mutex.lockUncancelable(IO.io);
        defer self.write_mutex.unlock(IO.io);
        try self.getWriteQueue().append(self.allocator, command);
    }

    pub fn free(self: *@This()) void {
        self.read_mutex.lockUncancelable(IO.io);
        self.write_mutex.lockUncancelable(IO.io);
        self.bufferAlpha.clearAndFree(self.allocator);
        self.bufferBravo.clearAndFree(self.allocator);
    }
};

pub const RenderCommand = union(enum) {
    SprintAdded,
    SprintRemoved,
    SprintUpdated,
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=SprintStatusQueue;;
test {
    @import("std").testing.refAllDecls(SprintStatusQueue);
}
//LUAENDDONOTDELETE

