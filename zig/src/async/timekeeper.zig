const std = @import("std");
const io = &@import("../main.zig").IO;
pub const TimeKeeper = struct {
    last_time: u64,
    stagger: u64,
    interval: u64,

    pub fn getTimeMsecs() u64 {
        const timestamp = std.Io.Clock.awake.now(io.io);
        return @intCast(
            timestamp.toMilliseconds(),
        );
    }

    pub fn calcIsTime(self: *@This()) bool {
        const time = getTimeMsecs();
        const deltaTime = time - self.last_time;
        if (deltaTime >= self.interval) {
            self.last_time = time;
            return true;
        }
        return false;
    }

    pub fn start(info: TimeKeeperStartInfo) @This() {
        return .{
            .last_time = getTimeMsecs(),
            .interval = info.interval,
            .stagger = info.stagger,
        };
    }
};

pub const TimeKeeperStartInfo = struct {
    interval: u64,
    stagger: u64,
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=TimeKeeperTimeKeeperStartInfo;;
test {
    @import("std").testing.refAllDecls(TimeKeeper);
    @import("std").testing.refAllDecls(TimeKeeperStartInfo);
}
//LUAENDDONOTDELETE

