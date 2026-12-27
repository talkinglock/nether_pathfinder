const std = @import("std");
const PathNode = @import("datastructs/pathnode.zig").PathNode;
const SprintMaster = @import("sprintmaster.zig").SprintMaster;
const sprint_master = @import("sprintmaster.zig");

const ANC_BUF_SIZE = 2048;
const ANC_DMP_RATIO = 0.25;
const ANC_DMP_SIZE: usize = (ANC_BUF_SIZE * ANC_DMP_RATIO);

var IO = &@import("main.zig").IO;

pub const Degrader = struct {};

pub const AncillaryLogType = enum {
    Info,
    Warn,
    Err,
    Fatal,

    pub fn getStr(comptime self: @This()) []const u8 {
        return switch (self) {
            .Info => "[INFO]",
            .Warn => "[WARN]",
            .Err => "[ERR]",
            .Fatal => "[FATAL]",
        };
    }
};

pub var ancillary: Ancillary = .{};

pub const Ancillary = struct {
    log_buf: [ANC_BUF_SIZE]u8 = undefined,
    point_buf: [ANC_BUF_SIZE]u8 = undefined,
    scratch_space: [ANC_BUF_SIZE]u8 = undefined,
    scratch_alloc: std.heap.FixedBufferAllocator = undefined,
    log_alloc: std.heap.FixedBufferAllocator = undefined,
    point_alloc: std.heap.FixedBufferAllocator = undefined,
    log_buf_taken: u16 = 0,
    point_buf_taken: u16 = 0,
    logs: std.ArrayList([]const u8) = .empty,
    points: std.ArrayList(PathNode) = .empty,
    mutex: std.Io.Mutex = .init,
    render_mutex: std.Io.Mutex = .init,
    sprint_master_mutex: std.Io.Mutex = .init,

    /// Formats string using a preallocated scratch space. will not always work, better on smaller strings
    /// Thread safe
    pub fn tryFormattedLog(
        self: *@This(),
        comptime str: []const u8,
        format: anytype,
        comptime log_type: AncillaryLogType,
    ) error{OutOfMemory}!void {
        self.mutex.lockUncancelable(IO.io);
        defer self.mutex.unlock(IO.io);
        const result = self.scratch_alloc.allocator().print(str, format) catch {
            return error.OutOfMemory;
        };
        self.addLog(result, log_type);
        self.scratch_alloc.allocator().free(result);
    }
    pub fn dumpPoints(self: *@This()) !void {
        const cwd = std.Io.Dir.cwd();
        const file = cwd.openFile(IO.io, "POINTS.txt", .{ .mode = .read_write }) catch |err| blk: {
            break :blk switch (err) {
                error.FileNotFound => try cwd.createFile(IO.io, "POINTS.txt", .{}),
                else => return err,
            };
        };
        defer file.close(IO.io);

        var buf: [ANC_BUF_SIZE]u8 = undefined;
        var file_writer = file.writer(IO.io, &buf);
        const w = &file_writer.interface;

        for (self.points.items) |*node| {
            try w.print("{s}", .{node.serialize()});
        }
        self.points.clearRetainingCapacity();
    }

    pub fn dumpLog(self: *@This()) !void {
        const cwd = std.Io.Dir.cwd();
        const file = cwd.openFile(IO.io, "LOG.txt", .{ .mode = .read_write }) catch |err| blk: {
            break :blk switch (err) {
                error.FileNotFound => try cwd.createFile(IO.io, "LOG.txt", .{}),
                else => return err,
            };
        };
        defer file.close(IO.io);

        var buf: [ANC_BUF_SIZE]u8 = undefined;
        var file_writer = file.writer(IO.io, &buf);
        try file_writer.seekTo(try file.length(IO.io));
        const w = &file_writer.interface;

        for (self.logs.items) |log| {
            try w.print("{s} \n", .{log});
        }
        try file_writer.flush();
        self.log_buf_taken = 0;
        self.logs.clearRetainingCapacity();
    }
    pub fn addPoint(self: *@This(), data: PathNode) void {
        self.mutex.lockUncancelable(IO.io);
        defer self.mutex.unlock(IO.io);
        if (self.points.items.len >= ANC_DMP_SIZE) {
            self.dumpPoints() catch {
                // We cannot afford to lose a single point
                self.addLog("!! TICKER !! Point dump failed! Unrecoverable!", .Fatal);
                CrisisAvert(false);
            };
        }
        self.points.append(self.point_alloc.allocator(), data) catch {
            unreachable;
        };
    }
    /// Thread safe
    pub fn addLog(self: *@This(), str: []const u8, comptime log_type: AncillaryLogType) void {
        self.mutex.lockUncancelable(IO.io);
        defer self.mutex.unlock(IO.io);
        self.log_buf_taken += @intCast(str.len);
        if (self.log_buf_taken >= ANC_DMP_SIZE) {
            std.debug.print("Dumping logs..\n", .{});
            self.dumpLog() catch |err| {
                std.debug.print("! ANCILLARY ! Log '{s}' failed to dump. Reason {}\n", .{ str, err });
                return;
            };
        }
        self.logs.append(self.log_alloc.allocator(), str) catch {
            std.debug.print("!! IMPOSSIBLE STATE !! Log push failed\n", .{});
            CrisisAvert(false);
        };
        std.debug.print("{s} {s}\n", .{
            log_type.getStr(),
            str,
        });
    }
    pub fn init(self: *@This()) void {
        self.point_alloc = .init(&self.scratch_space);
        self.log_alloc = .init(&self.log_buf);
        self.point_alloc = .init(&self.point_buf);
    }
};

pub inline fn initPanic(msg: []const u8, caller: []const u8) noreturn {
    @panic("!! INIT FAILED !! Caller: " ++ caller ++ " Reason: " ++ msg);
}

var avert_mutex: std.Io.Mutex = .init;

const MAX_AVERTER_UNLOCK_SECS = 10;

inline fn avertTryMutexLock(mutex: *std.Io.Mutex, timeout: u64) bool {
    const time = std.Io.Clock.awake.now(IO.io).toSeconds();
    while (std.Io.Clock.awake.now(IO.io).toSeconds() < (time + timeout)) {
        if (mutex.tryLock()) {
            return true;
        }
    }
    return false;
}

/// Backup printing mechanism that does not heap allocate.
/// Strings must be known at compile time
/// Silently errors if failed
pub inline fn backupPrint(comptime str: []const u8) void {
    std.Io.File.stderr().writeStreamingAll(IO.io, str) catch {};
}

/// # *** THIS WILL CRASH THE PROGRAM! ***
/// Called when we are truly, completely and utterly
/// ### FUCKED! ###
/// The program has reached a state where it can no longer trust its model of its world to be true,
/// An unbreakable barrier has been broken, or an unrecoverable state has been reached.
/// This functions only goal is by any and every means possible to save the pathfinding data
pub fn CrisisAvert(is_OOM: bool) noreturn {
    @branchHint(.cold);
    backupPrint("!! CRISIS AVERT !! Crisis Avertion Initiated!\n");

    var sprint_master_global: *SprintMaster = @constCast(@import("sprintmaster.zig").SprintMasterGlobal);
    const thread_name = @import("async/helper.zig").thread_name;
    backupPrint("!! CRISIS AVERT !! Unlocking thread mutex!\n");
    switch (thread_name) {
        .SprintMaster => {
            backupPrint("!! CRISIS AVERT !! Unlocking SprintMaster (this thread) Mutex!\n");
            sprint_master.ancillary.sprint_master_mutex.unlock(IO.io);
        },
        .Renderer => {
            backupPrint("!! CRISIS AVERT !! Unlocking Renderer (this thread) Mutex!\n");
            sprint_master.ancillary.render_mutex.unlock(IO.io);
        },
    }
    avert_mutex.lockUncancelable(IO.io); // Never let go
    backupPrint("!! CRISIS AVERT !! Locking Ancillary Thread!\n");
    if (!avertTryMutexLock(&ancillary.mutex, MAX_AVERTER_UNLOCK_SECS)) {
        @panic("!! CRISIS AVERT !! Failed to lock ancillary thread. Continuing may result in corrupted data. Crisis avertion has failed. A backup of point data is created frequently, however, so the program may be restarted with minimal data loss.\n");
    }
    backupPrint("!! CRISIS AVERT !! Ancillary Thread Locked\n");
    const mutex: *std.Io.Mutex = switch (thread_name) {
        // These mutex's run in the main loop of both threads, locking them freezes the thread
        .SprintMaster => &sprint_master.ancillary.render_mutex,
        .Renderer => &sprint_master.ancillary.sprint_master_mutex,
    };
    const other_thread_lock = avertTryMutexLock(mutex, MAX_AVERTER_UNLOCK_SECS);
    if (!other_thread_lock) {
        backupPrint("!! CRISIS AVERT !! Failed to lock other thread. Data is safe, but other thread may crash! \n");
    } else {
        backupPrint("!! CRISIS AVERT !! Other Mutex Locked!\n");
    }
    if (is_OOM) {
        if (!other_thread_lock) {
            backupPrint("!! CRISIS AVERT !! Out Of Memory, but cannot safely free the programs memory. Continuing without freeing.\n");
        } else {
            sprint_master_global.free(); // Frees nearly the entire program (not ancillary)
            backupPrint("!! CRISIS AVERT !! World memory cleared\n");
        }
    }
    while (true) {
        ancillary.dumpPoints() catch |err| {
            if (!is_OOM) {
                std.debug.print("!!! CRISIS AVERTER !!! FAILED TO DUMP POINTS, ERR: {}, LOOPING, SOLVE IMMEDIATELY\n", .{err});
            } else {
                backupPrint("!!! CRISIS AVERTER !!! FAILED TO DUMP POINTS, CANNOT PRINT ERROR, LOOPING, SOLVE IMMEDIATELY\n");
            }
            continue;
        };
        break;
    }
    backupPrint("!! CRISIS AVERT !! Points dumped\n");
    ancillary.dumpLog() catch {
        @panic("Crisis Averted, program terminated; Could not dump logs\n");
    };

    @panic("Crisis Averted, program terminated\n");
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=DegraderAncillaryLogTypeAncillary;;
test {
    @import("std").testing.refAllDecls(Degrader);
    @import("std").testing.refAllDecls(AncillaryLogType);
    @import("std").testing.refAllDecls(Ancillary);
}
//LUAENDDONOTDELETE
