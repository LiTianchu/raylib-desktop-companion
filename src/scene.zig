const std = @import("std");
const rl = @import("raylib");
const res = @import("resource.zig");
const render = @import("renderer.zig");
const asset = @import("asset.zig");
const SceneError = error{
    ResourceNotInitialized,
    BlockNotFound,
    TextureNotFound,
};

pub const Scene = struct {
    const Self = @This();
    gpa: std.mem.Allocator,
    y: f32,
    scene_width: f32,
    parallax_ratio: f32,
    scene_blocks: std.Deque(SceneBlock),
    spawned_entities: std.ArrayList(SpawnedEntity),

    pub fn init(gpa: std.mem.Allocator, y: f32, scene_width: f32, parallax_ratio: f32) Self {
        return .{ .gpa = gpa, .y = y, .scene_width = scene_width, .parallax_ratio = parallax_ratio, .scene_blocks = .empty, .spawned_entities = .empty };
    }

    pub fn deinit(self: *Self) void {
        self.scene_blocks.deinit(self.gpa);
        self.spawned_entities.deinit(self.gpa);
    }

    pub fn setup_blocks(self: *Self, rand: std.Random, block_size: rl.Vector2, texture_ids: *const std.ArrayList(res.TextureId)) anyerror!void {
        if (texture_ids.items.len == 0) {
            return SceneError.ResourceNotInitialized;
        }

        var x: f32 = 0;
        while (x < self.scene_width + block_size.x) {
            const rand_index = rand.intRangeAtMost(usize, 0, texture_ids.items.len - 1);
            const texture_id = texture_ids.items[rand_index];
            const new_block = SceneBlock.init(rl.Vector2.init(x, self.y), rl.Vector2.init(block_size.x, block_size.y), render.ImageRenderer.init(texture_id));
            try self.scene_blocks.pushBack(self.gpa, new_block);
            x += new_block.size.x;
        }
    }

    pub fn move(self: *Self, move_amount: f32) anyerror!void {
        for (0..self.scene_blocks.len) |i| {
            var blk: *SceneBlock = self.scene_blocks.atPtr(i);
            blk.position.x -= move_amount;
        }

        const front: SceneBlock = self.scene_blocks.front() orelse return SceneError.BlockNotFound;
        if (front.position.x + front.size.x < 0) {
            try self.pave();
        }
    }
    pub fn draw(self: *const Self, texture_db: *const asset.TextureDatabase) void {
        for (0..self.scene_blocks.len) |i| {
            const blk = self.scene_blocks.atPtr(i);
            blk.renderer.draw(texture_db, blk.position);
        }
    }

    fn pave(self: *Self) anyerror!void {
        var unloaded_front: SceneBlock = self.scene_blocks.popFront() orelse return SceneError.BlockNotFound;
        const back: SceneBlock = self.scene_blocks.back() orelse return SceneError.BlockNotFound;

        unloaded_front.position.x = back.position.x + back.size.x;
        try self.scene_blocks.pushBack(self.gpa, unloaded_front);
    }
};

pub const SceneBlock = struct {
    const Self = @This();
    position: rl.Vector2,
    size: rl.Vector2,
    renderer: render.ImageRenderer,

    pub fn init(position: rl.Vector2, size: rl.Vector2, renderer: render.ImageRenderer) Self {
        return .{ .position = position, .size = size, .renderer = renderer };
    }
};

pub const SpawnedEntity = struct {
    const Self = @This();
    entity: res.Entity,
    position: rl.Vector2,

    pub fn init(entity: res.Entity, position: rl.Vector2) Self {
        return .{
            .entity = entity,
            .position = position,
        };
    }
};
