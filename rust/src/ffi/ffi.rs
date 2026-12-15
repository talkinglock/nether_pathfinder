use std::ptr::read;

use nether_generator::{
    chunk_access::{ChunkAccessData, ChunkGenerationStep},
    util::{block::Block, hashvec::HashVec, helper::ChunkPos},
    world::{self, World, ranged_alloc},
};

use crate::ffi::structs::{RawChunk, RawWorld, new_raw_world, null_raw_chunk};

unsafe extern "C" {}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn WORLDnewWorld() -> RawWorld {
    let world = world::World::new();
    let boxed = Box::into_raw(Box::new(world));
    new_raw_world(boxed)
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn WORLDrangedAlloc(
    raw_world: *mut RawWorld,
    x: i32,
    z: i32,
    radius_x: i32,
    radius_y: i32,
) {
    if !raw_world.is_null() {
        unsafe {
            let world = (*raw_world).world;
            if world.is_null() {
                println!("[FFI] Attempt to ranged alloc undefined pointer");
                return;
            }
            let updated_world = ranged_alloc(
                std::ptr::read(world),
                &ChunkPos { x, z },
                radius_x,
                radius_y,
                nether_generator::chunk_access::ChunkGenerationStep::FluidProjection,
            );
            std::ptr::write(world, updated_world);
        }
    } else {
        println!("[FFI] Attempt to ranged alloc undefined pointer");
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn WORLDfree(raw_world: *mut RawWorld) {
    if !raw_world.is_null() {
        unsafe {
            drop(Box::from_raw((*raw_world).world));
        }
    } else {
        println!("[FFI] Attempt to destroy undefined pointer");
    }
}

// God would look down upon my soul
// upon viewing this function
// You may be asking "Why is it doing that" or "Why is it doing this"
// Because fuck you
#[unsafe(no_mangle)]
pub unsafe extern "C" fn WORLDGetChunk(raw_world: *mut RawWorld, x: i32, z: i32) -> RawChunk {
    let hash_vec: *mut HashVec<ChunkPos, ChunkAccessData> = unsafe {
        let world = (*raw_world).world;
        let world = &mut *world;
        &mut world.chunks
    };
    if !hash_vec.is_null() {
        unsafe {
            let raw = &mut *hash_vec;
            match raw.get_mut(&ChunkPos { x, z }) {
                Some(val) => {
                    if val.current_goal_step < ChunkGenerationStep::FluidProjection {
                        return null_raw_chunk();
                    }
                    let mutable_ptr: *mut ChunkAccessData = &mut *val;
                    let result = RawChunk { chunk: mutable_ptr };
                    result
                }
                None => null_raw_chunk(),
            }
        }
    } else {
        println!("[FFI] Attempt to get undefined pointer");
        null_raw_chunk()
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn RAWCHUNKGetBlock(
    raw_chunk: *mut RawChunk,
    x: i32,
    y: i32,
    z: i32,
) -> Block {
    let raw_chunk = unsafe { *raw_chunk };
    let access = unsafe { &mut *raw_chunk.chunk };
    let block = access.get_block_state(nether_generator::util::helper::BlockPos { x, y, z });
    // Block is represented as a U8 (via #[repr(u8)]), which is what the protocol specifies
    block
}
