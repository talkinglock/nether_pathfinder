pub threadlocal var thread_name: ThreadName = undefined;

pub const ThreadName = enum {
    SprintMaster,
    Renderer,
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=ThreadName;;
test {
    @import("std").testing.refAllDecls(ThreadName);
}
//LUAENDDONOTDELETE

