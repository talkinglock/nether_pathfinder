const std = @import("std");
const ffi = @import("raw_rust");
const pos = @import("../common/util/pos.zig");
const Block = @import("block.zig").Block;

/// STACK ALLOCATED
/// A wrapper of *a pointer!!! to rusts struct
/// Clone all you like, it wont change the underlying reference
/// Size of one pointer
/// Lifetime: As long as the world struct you got it from
pub const Chunk = struct {
    pos: pos.Chunk,
    raw_chunk: ffi.RawChunk,

    pub fn getPos(self: *@This()) pos.Chunk {
        return self.pos;
    }
    pub fn getBlock(self: *const Chunk, block_pos: *const pos.Block) ?Block {
        const ptr: [*c]ffi.RawChunk = @ptrCast(@constCast(&self.raw_chunk));
        const block_result_raw = ffi.RAWCHUNKGetBlock(
            ptr,
            block_pos.vec.x,
            block_pos.vec.y,
            block_pos.vec.z,
        );
        if (block_result_raw == 0) {
            return null;
        }
        // see block.zig for why we do - 1
        // unless you want everything to be fucked dont change it
        return @fromBackingInt(@intCast(block_result_raw - 1));
    }
    pub fn new(position: pos.Chunk, raw: ffi.RawChunk) Chunk {
        return .{ .pos = position, .raw_chunk = raw };
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=Chunk;;
test {
    @import("std").testing.refAllDecls(Chunk);
}
//LUAENDDONOTDELETE
