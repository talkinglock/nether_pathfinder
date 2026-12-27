const std = @import("std");
const pos = @import("../common/util/pos.zig");
const tmu = @import("thread_management.zig");
const err = @import("../err.zig");
const ffi = @import("raw_rust");

const World = @import("../ffi/world.zig").World;

const CONFIG = @import("../config.zig");
const THIS_CONFIG = CONFIG.CHUNK_THREAD_MANAGER_CONFIG;

const IO = &@import("../main.zig").IO;

const GenQueue = @import("../async/command_queue.zig").CommandQueue(
    GenCommand,
    THIS_CONFIG.QUEUE_CONF,
);
const GenCommand = union(enum) {
    PrimeGeneration: struct {
        origin: pos.Chunk,
        radius_x: i32,
        radius_z: i32,
    },
    StartGeneration: struct {
        defendency_info: *ffi.DependencyPacket,
    },
};

const Args = struct {};

var gen_mutex: std.Io.Mutex = .init;
var thread_pool: tmu.ThreadPool = undefined;
var global_world: World = undefined;

var command_queue: GenQueue = undefined;

export fn GenHandshakeSpawnThreads(dependency: *ffi.DependencyPacket) void {
    const command = GenCommand{
        .StartGeneration = .{
            .defendency_info = dependency,
        },
    };
    command_queue.push(command) catch {
        err.ancillary.addLog("|CGTM| Queue full, undefined chunk behavior!", .Fatal);
        err.CrisisAvert(false);
    };
}

/// Thread safe, public interface to generate chunks
pub fn generateChunks(
    origin: pos.Chunk,
    radius_x: i32,
    radius_z: i32,
) !void {
    const command = GenCommand{
        .PrimeGeneration = .{
            .origin = origin,
            .radius_x = radius_x,
            .radius_z = radius_z,
        },
    };
    command_queue(command);
}

fn threadFunc(info: tmu.ThreadInfo, _: Args) void {
    const command_opt = command_queue.tryGetCommand(info.thread_id);

    if (command_opt) |cmd| {
        switch (cmd) {
            .StartGeneration => |data| {
                const depen = data.StartGeneration.defendency_info;
                ffi.GenHandshakeThread(
                    depen.passthrough,
                    depen.callback,
                    depen.data,
                    depen.vecs,
                    depen.len,
                    info.thread_id,
                );
            },
            .PrimeGeneration => |data| {
                if (info.thread_id == 0) {
                    // Control thread
                    const prime_info = data.PrimeGeneration;
                    ffi.GenHandshakeStart(
                        global_world,
                        prime_info.origin.vec.x,
                        prime_info.origin.vec.z,
                        prime_info.radius_x,
                        prime_info.radius_z,
                    );
                }
            },
        }
    }
    std.Io.sleep(
        IO.io,
        THIS_CONFIG.THREAD_WAIT_TIME_NANO,
    );
}

pub fn init(alloc: std.mem.Allocator) void {
    const threads = tmu.getAvailableThreads();
    command_queue = .new(alloc, threads);
    global_world = .new();
    thread_pool = tmu.allocateThreadPool(
        "CHUNK_POOL",
        alloc,
        threads,
        threadFunc,
        Args{},
    ) catch |error_a| {
        err.ancillary.tryFormattedLog(
            "|CMU| Thread pool error : {s}",
            .{@errorName(error_a)},
            .Err,
        ) catch {};
        err.initPanic(
            "Failed to init thread pool, error ",
            "CMU",
        );
    };
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=Args;;
test {
    @import("std").testing.refAllDecls(Args);
}
//LUAENDDONOTDELETE
