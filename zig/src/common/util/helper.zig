const Type = enum { Float, Int };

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
test{
@import("std").testing.refAllDecls(Type);
}
//LUAENDDONOTDELETE