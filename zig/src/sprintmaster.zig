const std = @import("std");
const Sprint = @import("datastructs/sprint.zig").Sprint;
const Stack = @import("datastructs/mobiusstack.zig").Stack;
const pos = @import("common/util/pos.zig");
const ArenaAllocator = std.heap.ArenaAllocator;
const PathNode = @import("datastructs/pathnode.zig").PathNode;
const CrisisAvert = @import("err.zig").CrisisAvert;
const render = @import("render/render.zig");
const INITIAL_SEED: u64 = 1;
const OOMCooldown = 100;
var IO = &@import("main.zig").IO;

pub var render_thread: std.Thread = undefined;
pub var SprintMasterGlobal: *const SprintMaster = undefined;
pub var status_queue: @import("render/render_com.zig").SprintStatusQueue = undefined;
pub var ancillary = &@import("err.zig").ancillary;

pub const SprintMaster = struct {
    sprints: Stack,
    allocator: std.heap.SafeAllocator,
    rng: std.Random.Xoroshiro128,
    status: SprintStatus,
    pub fn free(self: *SprintMaster) void {
        self.sprints.free(self.allocator.allocator());
        std.debug.print("[INFO] Master Allocator Leaks: {} \n", .{self.allocator.deinit()});
    }
};
const SprintBegin = struct {
    start_pos: pos.Chunk,
};

const SprintNormal = struct {
    additional_runs: u16 = 0,
};

const SPRINT_CONF = struct {
    comptime total_add_runs: u16 = 200,
    comptime sprint_creation_fail_clear_count: u8 = 5,
}{};

const SprintStatus = union(enum) {
    Ready,
    Normal: SprintNormal,
    SprintDone,
    Start: SprintBegin,
};

// Any of these has the potential to cause a CrisisAversion
const FatalError = error{
    OutOfMemory,
};

pub fn trans(
    info: *SprintMaster,
    new_state: SprintStatus,
) void {
    ancillary.addLog("State Change", .Info);
    info.status = new_state;
}

fn analyzeTopNode(info: *SprintMaster, norm_data: *SprintNormal, sprint: *Sprint) FatalError!void {
    const sprint_result = sprint.step() catch |err| {
        switch (err) {
            error.OutOfMemory => {
                ancillary.addLog("!!OOM!! Trace in Sprint Step Result", .Fatal);
                return FatalError.OutOfMemory;
            },
        }
    };
    switch (sprint_result) {
        .Finished => {
            if (norm_data.additional_runs > SPRINT_CONF.total_add_runs) {
                trans(info, SprintStatus.SprintDone);
            }
        },
        .Unfinished => {},
    }
}

fn clearSprintSpace(info: *SprintMaster, amount: u8) void {
    if (amount > info.sprints.len) {
        info.sprints.killBottom(info.sprints.len);
    } else {
        info.sprints.killBottom(amount);
    }
}

fn update(info: *SprintMaster) FatalError!void {
    switch (info.status) {
        .Ready => {},
        .Normal => |*data| {
            const sprint_pot = info.sprints.topPtr();
            if (sprint_pot) |sprint| {
                _ = analyzeTopNode(info, data, sprint) catch |err| {
                    switch (err) {
                        FatalError.OutOfMemory => {
                            ancillary.addLog("!! OOM !! Trace in Normal Path analyzeTopNode()", .Fatal);
                            return FatalError.OutOfMemory;
                        },
                    }
                };
            } else {
                ancillary.addLog("! Invalid State ! Expected non-empty stack", .Err);
            }
        },
        .Start => |start_data| {
            CrisisAvert(true);
            _ = start_data;
        },
        // .Start => |start_data| {
        //     _ = Sprint.createExpensive(
        //         .default,
        //         start_data.start_pos,
        //         &info.sprints,
        //         info.allocator.allocator(),
        //         &info.rng,
        //     ) catch |err| {
        //         switch (err) {
        //             error.NoSprintSpace => {
        //                 ancillary.addLog("! Invalid State ! Unexpected sprint creation failure", .Err);
        //                 clearSprintSpace(info, SPRINT_CONF.sprint_creation_fail_clear_count);
        //             },
        //         }
        //     };
        //     info.status = SprintStatus{ .Normal = .{} };
        // },
        .SprintDone => {},
    }
}

pub fn begin(start_pos: pos.Chunk) void {
    @import("async/helper.zig").thread_name = .SprintMaster;
    ancillary.init();
    ancillary.addLog("Ancillary system initiated", .Info);
    ancillary.addLog("Bootstrapping Globals", .Info);
    var central_allocator = std.heap.SafeAllocator.init(std.heap.page_allocator, .{});
    const rng = std.Random.Xoroshiro128.init(INITIAL_SEED);
    const alloc = central_allocator.allocator();
    const stack = Stack.init(alloc) catch {
        @panic("Failed to init, out of memory");
    };
    var info: SprintMaster = .{
        .status = .{
            .Start = .{
                .start_pos = start_pos,
            },
        },
        .sprints = stack,
        .allocator = central_allocator,
        .rng = rng,
    };
    SprintMasterGlobal = &info;
    defer info.free();
    var queue = @import("render/render_com.zig").SprintStatusQueue{
        .allocator = info.allocator.allocator(),
    };
    defer queue.free();
    status_queue = queue;
    render_thread = std.Thread.spawn(
        .{},
        render.startRender,
        .{render.RenderInfo{}},
    ) catch |err| {
        std.debug.print("Failed to init program render thread. Reason: {}", .{err});
        @panic("Terminated");
    };
    ancillary.addLog("Globals init", .Info);
    while (true) {
        ancillary.sprint_master_mutex.lockUncancelable(IO.io);
        defer ancillary.sprint_master_mutex.unlock(IO.io);
        _ = update(&info) catch |err| {
            switch (err) {
                FatalError.OutOfMemory => {
                    ancillary.addLog("!! OOM !! Landed in begin()", .Fatal);
                    CrisisAvert(true);
                },
            }
        };
    }
}

fn stderr(txt: *const []u8, io: std.process.Init) void {
    std.Io.File.stderr().writeStreamingAll(io, txt);
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=SprintMasterSprintBeginSprintNormal;;
test {
    @import("std").testing.refAllDecls(SprintMaster);
    @import("std").testing.refAllDecls(SprintBegin);
    @import("std").testing.refAllDecls(SprintNormal);
}
//LUAENDDONOTDELETE
