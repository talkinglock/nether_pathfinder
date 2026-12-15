// NOTE!! This is missing the NOTHING field,
// When converting from rust ALWAYS SUBTRACT 1 from the base u8
pub const Block = enum(u8) {
    Air,
    Something,
    Lava,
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
    NetherBrick,
    NetherBrickFence,
    NetherBrickStairs,
    NetherWart,
    Spawner,
};

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=Block;;
test {
    @import("std").testing.refAllDecls(Block);
}
//LUAENDDONOTDELETE
