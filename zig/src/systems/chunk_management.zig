const std = @import("std");
const math = std.math;
const bin = @import("../common/util/binary.zig");
const pos = @import("../common/util/pos.zig");
const err = @import("../err.zig");
const helper = @import("../common/util/helper.zig");
const builtin = @import("builtin");

const CONFIG = @import("../config.zig");

const World = @import("../ffi/world.zig").World;
const Chunk = @import("../ffi/chunk.zig").Chunk;
const MobiusStack = @import("../datastructs/mobiusstack.zig").MobiusStack;

var ancil = &err.ancillary;

//
// Responsible for the chunks
//

// (z & (window - 1)) >> (math.log(window / matrixCount, 2))

const MASTER_CONFIG = CONFIG.MASTER_CONFIG;
const THIS_CONFIG = CONFIG.CHUNK_MANAGER_CONFIG;

const MATRIX_COUNT_TOTAL = THIS_CONFIG.MATRIX_COUNT + THIS_CONFIG.ADDITIONAL_MATRICES_COUNT;

const MATRIX_Z_DIAMETER = THIS_CONFIG.MATRIX_DIAMETER;
const MATRIX_Z_DIAMETER_LOG = math.log2(MATRIX_Z_DIAMETER);

const CM_Z_SPAN = MATRIX_COUNT_TOTAL * MATRIX_Z_DIAMETER;

const CHUNK_COUNT = MATRIX_Z_DIAMETER * MATRIX_Z_DIAMETER;
const CHUNK_COUNT_LOG = math.log2(CHUNK_COUNT);

const IndexType = helper.getSmallestFittingInt(CHUNK_COUNT);
const CHUNK_COORD_MASK: IndexType = bin.binaryMask(CHUNK_COUNT_LOG);

const ChunkMatrix = struct {
    mem: []?Chunk,

    pub fn get(self: *@This(), position: pos.Chunk) ?*Chunk {
        const x = position.vec.x & CHUNK_COORD_MASK;
        const z = position.vec.z & CHUNK_COORD_MASK;
        const pack = x | (z >> CHUNK_COORD_MASK);
        switch (builtin.mode) {
            .debug => {
                if (pack >= self.mem.len) {
                    @panic("Out of bounds");
                }
            },
            else => {},
        }
        return &self.mem[pack];
    }

    pub fn reset(self: *@This()) void {
        @memset(self.mem, null);
    }

    pub fn init(alloc: std.mem.Allocator) @This() {
        const mem = alloc.alloc(?Chunk, CHUNK_COUNT) catch {
            err.initPanic("OOM", "Chunk Matrix");
        };
        return .{
            .mem = mem,
        };
    }
};

var matrices: [MATRIX_COUNT_TOTAL]ChunkMatrix = undefined;

var step_counter: u8 = 0;
pub fn stepUp() void {
    matrices[step_counter].reset();
    step_counter += 1;
    if (step_counter >= matrices.len) {
        step_counter = 0;
    }
}

pub fn stepDown() void {
    matrices[step_counter].reset();
    if (step_counter != 0) {
        step_counter -= 1;
    }
}

pub fn getMatrixIndex(position: pos.Chunk) IndexType {
    const bounded = position.vec.z & (CM_Z_SPAN - 1);
    const matrix_index = bounded >> MATRIX_Z_DIAMETER_LOG;
    return matrix_index;
}

pub fn init(alloc: std.mem.Allocator) void {
    ancil.addLog("|CMS| Creating matrices");
    var i: usize = 0;
    while (i < MATRIX_COUNT_TOTAL) : (i += 1) {
        const matrix: ChunkMatrix = .init(alloc);
        matrices[i] = matrix;
    }
    ancil.addLog("|CMS| Creating World");
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=ChunkMatrix;;
test {
    @import("std").testing.refAllDecls(ChunkMatrix);
}
//LUAENDDONOTDELETE
