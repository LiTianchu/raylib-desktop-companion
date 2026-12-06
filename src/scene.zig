const std = @import("std");
const rl = @import("raylib");
pub const Scene = struct {
    const Self = @This();
    gpa: std.mem.Allocator,
    parallax_ratio: f32,
    spawned_entities: std.ArrayList(SpawnedEntity),

    pub fn init(gpa: std.mem.Allocator, parallax_ratio: f32) Self {
        return .{ .gpa = gpa, .parallax_ratio = parallax_ratio, .spawned_entities = .empty };
    }

    pub fn deinit(_: *Self) !void {}
    pub fn moveScene(_: *Self) !void {}
};

pub const SceneBlock = struct {
    const Self = @This();
    position: rl.Vector2,
    size: rl.Vector2,

    pub fn init(position: rl.Vector2, size: rl.Vector2) Self {
        return .{ .position = position, .size = size };
    }
};

pub const SpawnedEntity = struct {
    const Self = @This();
    entity: Entity,
    position: rl.Vector2,

    pub fn init(entity: Entity, position: rl.Vector2) Self {
        return .{
            .entity = entity,
            .position = position,
        };
    }
};

pub const Entity = struct {
    const Self = @This();
    id: usize,
    pub fn init(id: usize) Self {
        return .{ .id = id };
    }
};

pub const WeightedEntity = struct {
    const Self = @This();
    weight: f32,
    entity: Entity,

    pub fn init(weight: f32, entity: Entity) Self {
        return .{
            .weight = weight,
            .entity = entity,
        };
    }
};
