const std = @import("std");
const tmu = @import("thread_management.zig");
const cmu = @import("chunk_management.zig");
const cto = @import("chunk_thread_manager.zig");

const THIS_CONFIG = @import("../config.zig").BOOTSTRAP_CONFIG;

const err = @import("../err.zig");

var __SAFE_ALLOCATOR__: std.heap.SafeAllocator = undefined;
pub fn letThereBeLight() void {
    err.ancillary.init();
    const allocator = switch (THIS_CONFIG.ALLOCATOR) {
        .Safe => blk: {
            __SAFE_ALLOCATOR__ = std.heap.SafeAllocator.init(std.heap.page_allocator, .{});
            break :blk __SAFE_ALLOCATOR__.allocator();
        },
        .Smp => std.heap.smp_allocator,
    };

    err.ancillary.addLog("|BTSTRAP| Ancillary system initialized", .Info);
    err.ancillary.addLog("|BTSTRAP| Let There Be Light!", .Info);
    err.ancillary.addLog("|BTSTRAP| Initializing Thread Management Unit", .Info);
    tmu.init();
    err.ancillary.addLog("|BTSTRAP| Initializing Chunk Thread Orchestrator", .Info);
    cto.init(allocator);
    err.ancillary.addLog("|BTSTRAP| Initializing Chunk Management Unit", .Info);
    cmu.init(allocator);
}
