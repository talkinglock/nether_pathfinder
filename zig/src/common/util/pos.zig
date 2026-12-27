const std = @import("std");
const helper = @import("helper.zig");
const math = std.math;

pub const I2 = Vector2(i32);
pub const I3 = Vector(i32);
pub const F3 = Vector(f64); // Double precision is needed for various reasons, namely pathfinding aproaches the precision limit

pub const VectorZeroErr = error{VectorZero};

pub const Chunk = struct {
    vec: Vector(i32),

    pub fn new(x: i32, z: i32) Chunk {
        return .{
            .vec = .new(x, 0, z),
        };
    }
    pub fn toBlock(self: *const @This()) Block {
        return Block.new(self.vec.x << 4, 0, self.vec.z << 4);
    }
};
pub const Block = struct {
    vec: Vector(i32),
    pub fn fromVec(vec: Vector(i32)) Block {
        return .{ .vec = vec };
    }
    pub fn new(x: i32, y: i32, z: i32) Block {
        return .{
            .vec = .new(x, y, z),
        };
    }
    pub fn toChunk(self: *const @This()) Chunk {
        return Chunk.new(self.vec.x >> 4, self.vec.z >> 4);
    }
};
pub fn Vector2(comptime T: type) type {
    return struct {
        x: T,
        z: T,
        pub fn new(x: T, z: T) Vector2(T) {
            return .{ .x = x, .z = z };
        }

        pub fn mul_scalar(self: *const Vector2(T), scalar: anytype) Vector2(T) {
            return self.mul(Vector2(T).new(scalar, scalar));
        }
        pub fn mul(self: *const Vector2(T), other: anytype) Vector2(T) {
            return Vector2(T).new(self.x * other.x, self.z * other.z);
        }
        pub fn sub(self: *const Vector2(T), other: anytype) Vector2(T) {
            return Vector2(T).new(self.x - other.x, self.z - other.z);
        }
        pub fn add(self: *const Vector2(T), other: anytype) Vector2(T) {
            return Vector2(T).new(self.x + other.x, self.z + other.z);
        }
        pub fn toType(self: *const @This(), new_type: type) Vector2(new_type) {
            const x: new_type = helper.numToType(self.x, new_type);
            const z: new_type = helper.numToType(self.z, new_type);
            return Vector2(new_type).new(x, z);
        }
        pub fn lengthSquared(self: *const Vector2(T), goal_type: type) goal_type {
            const floated = self.toType(goal_type);
            const x = floated.x;
            const z = floated.z;
            return x * x + z * z;
        }
        pub fn length(self: *const Vector2(T), goal_type: anytype) goal_type {
            return math.sqrt(self.lengthSquared(goal_type));
        }
        pub fn normalize(self: *const @This(), goalType: type) VectorZeroErr!Vector(goalType) {
            const mag = self.length(goalType);
            if (std.math.approxEqAbs(goalType, mag, 0.0, std.math.floatEps(goalType))) {
                return error.VectorZero;
            }
            const new_vec = self.toType(goalType);
            const x = new_vec.x / mag;
            const z = new_vec.z / mag;
            return Vector2(goalType).new(x, z);
        }
    };
}
// Generic
pub fn Vector(comptime T: type) type {
    return struct {
        x: T,
        y: T,
        z: T,
        pub fn new(x: T, y: T, z: T) Vector(T) {
            return .{ .x = x, .y = y, .z = z };
        }

        pub fn mul_scalar(self: *const Vector(T), scalar: anytype) Vector(T) {
            return self.mul(Vector(T).new(scalar, scalar, scalar));
        }
        pub fn mul(self: *const Vector(T), other: anytype) Vector(T) {
            return Vector(T).new(self.x * other.x, self.y * other.y, self.z * other.z);
        }
        pub fn sub(self: *const Vector(T), other: anytype) Vector(T) {
            return Vector(T).new(self.x - other.x, self.y - other.y, self.z - other.z);
        }
        pub fn add(self: *const Vector(T), other: anytype) Vector(T) {
            return Vector(T).new(self.x + other.x, self.y + other.y, self.z + other.z);
        }
        pub fn toType(self: *const @This(), new_type: type) Vector(new_type) {
            const x: new_type = helper.numToType(self.x, new_type);
            const y: new_type = helper.numToType(self.y, new_type);
            const z: new_type = helper.numToType(self.z, new_type);
            return Vector(new_type).new(x, y, z);
        }
        pub fn lengthSquared(self: *const Vector(T), goal_type: type) goal_type {
            const floated = self.toType(goal_type);
            const x = floated.x;
            const y = floated.y;
            const z = floated.z;
            return x * x + y * y + z * z;
        }
        pub fn length(self: *const Vector(T), goal_type: anytype) goal_type {
            return math.sqrt(self.lengthSquared(goal_type));
        }
        pub fn normalize(self: *const @This(), goalType: type) VectorZeroErr!Vector(goalType) {
            const mag = self.length(goalType);
            if (std.math.approxEqAbs(goalType, mag, 0.0, std.math.floatEps(goalType))) {
                return error.VectorZero;
            }
            const new_vec = self.toType(goalType);
            const x = new_vec.x / mag;
            const y = new_vec.y / mag;
            const z = new_vec.z / mag;
            return Vector(goalType).new(x, y, z);
        }
    };
}

//LUASTARTDONOTDELETE
//DELETE_THIS_LINE_ONLY_TO_REBULD=ChunkBlockVector2Vector;;
test {
    @import("std").testing.refAllDecls(Chunk);
    @import("std").testing.refAllDecls(Block);
    @import("std").testing.refAllDecls(Vector2(i32));
    @import("std").testing.refAllDecls(Vector(i32));
}
//LUAENDDONOTDELETE

