const std = @import("std");
const math = std.math;
const Type = enum { Float, Int };

/// For use at compile time
pub fn getSmallestFittingInt(maximum_value: comptime_int) type {
    if (maximum_value < math.powi(u128, 2, 4)) {
        return u4;
    }
    if (maximum_value < math.powi(u128, 2, 8)) {
        return u4;
    }
    if (maximum_value < math.powi(u128, 2, 16)) {
        return u16;
    }
    if (maximum_value < math.powi(u128, 2, 32)) {
        return u32;
    }
    if (maximum_value < math.powi(u128, 2, 64)) {
        return u64;
    }
    if (maximum_value < math.powi(u128, 2, 128)) {
        return u128;
    }
    @compileError("Absurdley large number");
}

pub fn numToType(object: anytype, new_type: type) new_type {
    const object_type = switch (@typeInfo(@TypeOf(object))) {
        .int, .comptime_int => Type.Int,
        .float, .comptime_float => Type.Float,
        else => @compileError("Expected NUMBER type, got " ++ @typeName(@TypeOf(object)) ++ " and " ++ @typeName(new_type)),
    };

    const new_type_type = switch (@typeInfo(new_type)) {
        .int, .comptime_int => Type.Int,
        .float, .comptime_float => Type.Float,
        else => @compileError("Expected NUMBER type, got " ++ @typeName(@TypeOf(object)) ++ " and " ++ @typeName(new_type)),
    };

    if (new_type_type == object_type) {
        if (object_type == Type.Int) {
            return @intCast(object);
        } else {
            return @floatCast(object);
        }
    } else {
        if (object_type == Type.Int) {
            return @floatFromInt(object);
        } else {
            return @intFromFloat(object);
        }
    }
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=Type;;
test {
    @import("std").testing.refAllDecls(Type);
}
//LUAENDDONOTDELETE
