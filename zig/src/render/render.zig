const std = @import("std");
const rl = @import("../main.zig").rl;
const render_com = @import("render_com.zig");
const RenderCommand = render_com.RenderCommand;
const SprintStatusQueue = render_com.SprintStatusQueue;
const TimeKeeper = @import("../async/timekeeper.zig").TimeKeeper;
const TimeKeeperStartInfo = @import("../async/timekeeper.zig").TimeKeeperStartInfo;
const ancillary = &@import("../err.zig").ancillary;

var IO = &@import("../main.zig").IO;

pub var render_info_global: RenderInfo = undefined;
pub const RenderInfo = struct {
    screen_info: struct {
        width: i32 = 800,
        height: i32 = 800,
    } = .{},
};

pub fn startRender(startInfo: RenderInfo) !void {
    @import("../async/helper.zig").thread_name = .Renderer;
    ancillary.render_mutex.lockUncancelable(IO.io);
    ancillary.addLog("Render Thread Started", .Info);
    render_info_global = startInfo;
    const self = &render_info_global;
    rl.initWindow(
        self.screen_info.width,
        self.screen_info.height,
        "Nether Star",
    );
    defer rl.closeWindow();
    ancillary.render_mutex.unlock(IO.io);
    while (!rl.windowShouldClose()) {
        const lock = ancillary.render_mutex.tryLock();
        if (!lock) continue;
        defer ancillary.render_mutex.unlock(IO.io);
        rl.beginDrawing();
        defer rl.endDrawing();
        rl.clearBackground(.white);
    }
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=RenderInfo;;
test {
    @import("std").testing.refAllDecls(RenderInfo);
}
//LUAENDDONOTDELETE
