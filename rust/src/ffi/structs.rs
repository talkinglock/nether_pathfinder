use nether_generator::{
    chunk_access::ChunkAccessData,
    util::{hashvec::HashVec, helper::ChunkPos},
    world::World,
};

// Raw struct as it gets passed to the C ABI -> ZIG
// As defined in the PROTOCOL.H header file

#[derive(Clone, Copy)]
#[repr(C)]
pub struct RawWorld {
    pub world: *mut World,
}
pub fn new_raw_world(world: *mut World) -> RawWorld {
    RawWorld { world }
}

#[derive(Clone, Copy)]
#[repr(C)]
pub struct RawChunk {
    pub chunk: *mut ChunkAccessData,
}
pub fn null_raw_chunk() -> RawChunk {
    RawChunk {
        chunk: std::ptr::null_mut(),
    }
}
