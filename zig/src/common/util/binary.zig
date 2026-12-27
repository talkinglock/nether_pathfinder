const std = @import("std");
/// Creates a mask
/// example:
/// shiftover of 2 gives
/// 00000011
/// shiftover of 4 gives
/// 00001111
/// and so on
pub fn binaryMask(shiftover: comptime_int) comptime_int {
    if (shiftover == 0) return 0;
    var byte: @Int(.unsigned, shiftover) = 0;
    byte = ~byte;
    return @intCast(byte);
}
