const std = @import("std");
const BootstrapConfig = struct {
    ALLOCATOR: enum {
        Safe,
        Smp,
    } = .Safe,
};
pub const BOOTSTRAP_CONFIG = BootstrapConfig{};

const MasterConfig = struct {
    const Window = struct {
        WINDOW_Z_DIAMETER: comptime_int = 128,
        WINDOW_X_DIAMETER: comptime_int = 64,
    };
    WINDOW: Window = .{},
};
pub const MASTER_CONFIG = MasterConfig{};

const ChunkManager = struct {
    // const ChunkMatrixCONF = struct {};
    // CHUNK_MATRIX: ChunkMatrixCONF = .{},

    /// Appends this many matrices to each end of the Stack
    ADDITIONAL_MATRICES_COUNT: comptime_int = 4,
    MATRIX_DIAMETER: comptime_int = 32,
    MATRIX_COUNT: comptime_int = 8,
};
pub const CHUNK_MANAGER_CONFIG = ChunkManager{};

const ThreadManager = struct {
    THREAD_CHECK_COOLDOWN_NANO: comptime_int = 100,
};
pub const THREAD_MANAGER_CONFIG = ThreadManager{};

const ConfThreadConf = @import("../src/async/command_queue.zig").CommandQueueCreationConfig;
const ChunkThreadManager = struct {
    QUEUE_CONF: ConfThreadConf = .{
        .buffer_size = 64,
    },
    THREAD_WAIT_TIME_NANO: comptime_int = 100,
};
pub const CHUNK_THREAD_MANAGER_CONFIG = ChunkThreadManager{};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=BootstrapConfigMasterConfigWindowChunkManagerThreadManagerChunkThreadManager;;
test {
    @import("std").testing.refAllDecls(BootstrapConfig);
    @import("std").testing.refAllDecls(MasterConfig);
    @import("std").testing.refAllDecls(ChunkManager);
    @import("std").testing.refAllDecls(ThreadManager);
    @import("std").testing.refAllDecls(ChunkThreadManager);
}
//LUAENDDONOTDELETE
