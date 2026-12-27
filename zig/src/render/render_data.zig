const std = @import("std");
const queue = @import("../sprintmaster.zig").status_queue;
const render_com = @import("render_com.zig");
const pos = @import("../common/util/pos.zig");
// Data portion of the render thread
const SIMD_LEN = std.simd.suggestVectorLength(u32) orelse 4;
const Vec = @Vector(SIMD_LEN, u32);

pub const FakeSprint = struct {
    id: u16,
    origin: pos.Chunk,
    render_bank: std.ArrayList(u32),

    fn isDupe(self: *@This(), item: u32) bool {
        const items = self.render_bank.items;
        var i = 0;
        while (i + SIMD_LEN <= items.len) : (i += SIMD_LEN) {
            const vec: Vec = items[i..][0..SIMD_LEN].*;
            const equality = @reduce(.Or, vec == item);
            if (equality) return true;
        }
        for (items[i..]) |item_b| {
            if (item == item_b) return true;
        }
        return false;
    }
};

pub const RenderData = struct {};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=FakeSprintRenderData;;
test {
    @import("std").testing.refAllDecls(FakeSprint);
    @import("std").testing.refAllDecls(RenderData);
}
//LUAENDDONOTDELETE
