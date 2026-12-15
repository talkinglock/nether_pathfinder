// The "protocol" in which Rust and Zig communicate
#ifndef PROTOCOL
#define PROTOCOL

#include <stdbool.h>
#include <stdint.h>
typedef struct RawWorld {
  const void *raw_world; // This contains the actual pointer to the real rust
                         // object, we treat it has a void pointer because we do
                         // not need it to explicity cross the boundary
} RawWorld;

typedef struct RawChunk {
  const void *raw_chunk;
} RawChunk;

RawWorld WORLDnewWorld();
void WORLDfree(RawWorld *);
void WORLDrangedAlloc(RawWorld *, int32_t, int32_t, int32_t, int32_t);
RawChunk WORLDGetChunk(RawWorld *, int32_t, int32_t);
uint8_t RAWCHUNKGetBlock(RawChunk *, int32_t, int32_t, int32_t);

#endif /* ifndef MACRO */

// 'Block':
/*
   Nothing,
   Air,
   Something,
   Lava(LavaState),
   SoulSand,
   SoulSoil,
   Basalt,
   Netherrack,
   AncientDebris,
   Bedrock,
   Gravel,
   Magma,
   NetherGoldOre,
   Blackstone,
   WarpedWartBlock,
   NetherWartBlock,
   WarpedNylium,
   WarpedStem,
   Shroomlight,
   CrimsonNylium,
   CrimsonStem,
   Glowstone,
   Indestructable,
   NetherSprouts,
   WeepingVines,
   fortress
   NetherBrick,
   NetherBrickFence,
   NetherBrickStairs,
   NetherWart,
   Spawner
   */
