pub const ffi = @import("raw_rust");
const pos = @import("../common/util/pos.zig");
const Chunk = @import("chunk.zig").Chunk;
const builtin = @import("builtin");

/// STACK ALLOCATED
/// A wrapper of a *pointer!!! to rusts world struct
/// Clone all you like, it wont change the underlying reference
/// Size of one pointer
/// Lifetime: until you call free
pub const World = struct {
    raw_pointer: ffi.RawWorld,

    pub fn new() World {
        const raw = ffi.WORLDnewWorld();
        return World{ .raw_pointer = raw };
    }
    // Returns false if in debug mode *and* the free was unsafe
    pub fn rangedFree(self: *World, chunk_pos: *const pos.Chunk, radius_x: i32, radius_z: i32) bool {
        const is_debug = switch (builtin.mode) {
            .debug => true,
            else => false,
        };
        const ptr: [*c]ffi.RawWorld = @ptrCast(&self.raw_pointer);
        const result = ffi.WORLDrangedFree(
            ptr,
            chunk_pos.vec.x,
            chunk_pos.vec.z,
            radius_x,
            radius_z,
            is_debug,
        );
        return switch (builtin.mode) {
            .debug => result,
            else => false,
        };
    }
    pub fn rangedAlloc(self: *World, chunk_pos: *const pos.Chunk, radius_x: i32, radius_z: i32) void {
        const ptr: [*c]ffi.RawWorld = @ptrCast(&self.raw_pointer);
        ffi.WORLDrangedAlloc(ptr, chunk_pos.vec.x, chunk_pos.vec.z, radius_x, radius_z);
    }
    pub fn getChunk(self: *World, chunk_pos: pos.Chunk) ?Chunk {
        const ptr: [*c]ffi.RawWorld = @ptrCast(&self.raw_pointer);
        const raw_chunk: ffi.RawChunk = ffi.WORLDGetChunk(ptr, chunk_pos.vec.x, chunk_pos.vec.z);
        if (raw_chunk.raw_chunk == null) {
            return null;
        }
        const chunk: Chunk = Chunk.new(chunk_pos, raw_chunk);
        return chunk;
    }
    pub fn free(self: *World) void {
        const ptr: [*c]ffi.RawWorld = @ptrCast(&self.raw_pointer);
        ffi.WORLDfree(ptr);
    }
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=World;;
test {
    @import("std").testing.refAllDecls(World);
}
//LUAENDDONOTDELETE
