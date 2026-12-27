pub const PathNode = struct {
    a: u8,
    pub fn serialize(self: *@This()) []const u8 {
        _ = self;
        return "test";
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=PathNode;;
test {
    @import("std").testing.refAllDecls(PathNode);
}
//LUAENDDONOTDELETE

