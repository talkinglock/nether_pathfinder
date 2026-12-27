const std = @import("std");
const config = @import("../config.zig");
const thread = std.Thread;
const err = @import("../err.zig");
const Atomic = std.atomic.Value;

const THIS_CONFIG = config.THREAD_MANAGER_CONFIG;

var ancil = &err.ancillary;
var logical_processors: u8 = undefined;
var available_processors: u8 = undefined;

/// This is the shared part of a thread pool
/// Every single operation on any piece of memory contained here
/// must be thread safe
const Shared = struct {
    up_threads: u8 = 0,
    pub fn markAlive(self: *@This()) void {
        _ = @atomicRmw(u8, &self.up_threads, .Add, 1, .acq_rel);
    }
};

pub const ThreadInfo = struct {
    thread_id: u8,
};

pub const ThreadPool = struct {
    list: []std.Thread,
    shared: Shared,
    comptime tag: []const u8 = "UNKNOWN",

    pub fn getThreadCount(self: *@This()) u8 {
        return @intCast(self.list.len);
    }

    pub fn threadCallback(
        self: *@This(),
        id: u8,
        comptime func: anytype,
        args: anytype,
    ) void {
        ancil.tryFormattedLog(
            "|TMU| Pool: '{s}', Thread {d} initialized",
            .{
                self.tag,
                id,
            },
            .Info,
        ) catch {
            ancil.addLog("|TMU| Pool: " ++ self.tag ++ " new thread intialized", .Info);
        };

        self.shared.markAlive();
        while (@atomicLoad(u8, &self.shared.up_threads, .acq_rel) < self.list.len) {
            std.Io.sleep();
        }
        const info: ThreadInfo = .{
            .thread_id = id,
        };
        func(info, args);
    }
};

pub const AllocateError = thread.SpawnError || error{
    NoThreadsLeft,
};

pub fn allocateThreadPool(
    comptime name: []const u8,
    allocator: std.mem.Allocator,
    count: u8,
    comptime func: anytype,
    args: anytype,
) thread.SpawnError!ThreadPool {
    if (available_processors < count) {
        return AllocateError.NoThreadsLeft;
    }
    available_processors -= count;
    const list = allocator.alloc(std.Thread, count) catch {
        return thread.SpawnError.OutOfMemory;
    };
    var i = 0;
    while (i < count) : (i += 1) {
        const thread_new = thread.spawn(func, args) catch |err_a| {
            var x = 0;
            while (x <= i) : (x += 1) {
                list[x].detach();
            }
            allocator.free(list);
            return err_a;
        };
        list[i] = thread_new;
    }
    return ThreadPool{
        .shared = .{},
        .tag = name,
        .list = list,
    };
}

pub fn allocateThread(
    comptime func: anytype,
    args: anytype,
    comptime caller: []const u8,
) AllocateError!std.Thread {
    if (available_processors == 0) {
        return error.NoThreadsLeft;
    }
    const thread_new = try thread.spawn(func, args);
    available_processors -= 1;
    ancil.tryFormattedLog(
        "|TMU| Allocate single logical processor to {s}",
        .{caller},
        .Info,
    );
    return thread_new;
}
pub fn getAvailableThreads() u8 {
    return available_processors;
}

pub fn init() void {
    logical_processors = @intCast(thread.getCpuCount() catch {
        err.initPanic("Failed to get logical_processors count", "Thread Management System");
    });

    ancil.tryFormattedLog(
        "|TMU| {d} logical processors detected",
        .{logical_processors},
        .Info,
    ) catch {};

    // One for master, one for render, 1+ for generation
    if (logical_processors < 3) {
        err.initPanic(
            "Insufficient logical processors",
            "Thread Management System",
        );
    }
    // We are one of the threads
    available_processors -= 1;
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=SharedThreadInfoThreadPool;;
test {
    @import("std").testing.refAllDecls(Shared);
    @import("std").testing.refAllDecls(ThreadInfo);
    @import("std").testing.refAllDecls(ThreadPool);
}
//LUAENDDONOTDELETE

