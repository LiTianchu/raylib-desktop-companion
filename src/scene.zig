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
    min_entity_count_per_block: usize,
    max_entity_count_per_block: usize,
    stratified_cells_x: usize,
    stratified_cells_y: usize,
    spawned_entities: std.ArrayList(SpawnedEntity),
    curr_entity_id: usize,

    pub fn init(
        gpa: std.mem.Allocator,
        y: f32,
        scene_width: f32,
        parallax_ratio: f32,
        min_entity_count_per_block: usize,
        max_entity_count_per_block: usize,
        stratified_cells_x: usize,
        stratified_cells_y: usize,
    ) Self {
        return .{
            .gpa = gpa,
            .y = y,
            .scene_width = scene_width,
            .parallax_ratio = parallax_ratio,
            .min_entity_count_per_block = min_entity_count_per_block,
            .max_entity_count_per_block = max_entity_count_per_block,
            .stratified_cells_x = stratified_cells_x,
            .stratified_cells_y = stratified_cells_y,
            .scene_blocks = .empty,
            .spawned_entities = .empty,
            .curr_entity_id = 0,
        };
    }

    pub fn deinit(self: *Self) void {
        self.scene_blocks.deinit(self.gpa);
        self.spawned_entities.deinit(self.gpa);
    }

    pub fn setup_blocks(
        self: *Self,
        rand: std.Random,
        block_size: rl.Vector2,
        block_texture_ids: *const std.ArrayList(res.TextureId),
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        object_weights: *const std.StringHashMap(f32),
    ) anyerror!void {
        if (block_texture_ids.items.len == 0) {
            return SceneError.ResourceNotInitialized;
        }

        var x: f32 = 0;
        while (x < self.scene_width + block_size.x) {
            const rand_index = rand.intRangeAtMost(usize, 0, block_texture_ids.items.len - 1);
            const texture_id = block_texture_ids.items[rand_index];
            const new_block = SceneBlock.init(rl.Vector2.init(x, self.y), rl.Vector2.init(
                block_size.x,
                block_size.y,
            ), render.ImageRenderer.init(texture_id));
            try self.scene_blocks.pushBack(self.gpa, new_block);
            try self.spawn(rand, new_block.position, rl.Vector2.init(new_block.size.x, 2), texture_db, object_texture_ids, object_weights);
            x += new_block.size.x;
        }
    }

    pub fn move(
        self: *Self,
        rand: std.Random,
        move_amount: f32,
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        object_weights: *const std.StringHashMap(f32),
    ) anyerror!void {
        for (0..self.scene_blocks.len) |i| {
            var blk: *SceneBlock = self.scene_blocks.atPtr(i);
            blk.position.x -= move_amount;
        }

        for (self.spawned_entities.items) |*e| {
            e.position.x -= move_amount;
        }

        const front: SceneBlock = self.scene_blocks.front() orelse return SceneError.BlockNotFound;
        if (front.position.x + front.size.x < 0) {
            try self.pave(rand, texture_db, object_texture_ids, object_weights);
        }
    }

    pub fn draw(self: *const Self, texture_db: *const asset.TextureDatabase) void {
        for (0..self.scene_blocks.len) |i| {
            const blk = self.scene_blocks.atPtr(i);
            blk.renderer.draw(texture_db, blk.position);
        }
        for (self.spawned_entities.items) |e| {
            e.renderer.draw(texture_db, e.position);
        }
    }

    fn pave(
        self: *Self,
        rand: std.Random,
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        object_weights: *const std.StringHashMap(f32),
    ) anyerror!void {
        var unloaded_front: SceneBlock = self.scene_blocks.popFront() orelse return SceneError.BlockNotFound;
        const back: SceneBlock = self.scene_blocks.back() orelse return SceneError.BlockNotFound;

        unloaded_front.position.x = back.position.x + back.size.x;
        try self.scene_blocks.pushBack(self.gpa, unloaded_front);
        try self.spawn(rand, unloaded_front.position, rl.Vector2.init(unloaded_front.size.x, 2), texture_db, object_texture_ids, object_weights);
    }

    fn spawn(
        self: *Self,
        rand: std.Random,
        position: rl.Vector2,
        size: rl.Vector2,
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        object_weights: *const std.StringHashMap(f32),
    ) anyerror!void {
        const spawn_count = rand.intRangeAtMost(usize, self.min_entity_count_per_block, self.max_entity_count_per_block);
        const cell_size = self.sample_cell_size(size);
        var weight_cumsum: [6]f32 = undefined;
        for (object_texture_ids.items, 0..) |id, i| {
            const texture_res: asset.TextureResource = texture_db.map.get(id) orelse unreachable;
            std.debug.print("Spawned texture: {s}", .{texture_res.path});
            const weight = object_weights.get(texture_res.path) orelse unreachable;
            if (i > 0) {
                weight_cumsum[i] = weight_cumsum[i - 1] + weight;
            } else {
                weight_cumsum[i] = weight;
            }
        }

        for (0..spawn_count) |_| {
            const rand_index = rand.intRangeAtMost(usize, 0, object_texture_ids.items.len - 1);
            const texture_id = object_texture_ids.items[rand_index];

            const strat_x: f32 = @floatFromInt(rand.intRangeAtMost(usize, 0, self.stratified_cells_x - 1));
            const strat_y: f32 = @floatFromInt(rand.intRangeAtMost(usize, 0, self.stratified_cells_y - 1));
            const cell_x = rand.float(f32) * cell_size.x;
            const cell_y = rand.float(f32) * cell_size.y;
            const pos_in_blk = rl.Vector2.init(cell_size.x * strat_x + cell_x, cell_size.y * strat_y + cell_y);
            const pos_in_scene = pos_in_blk.add(position);

            const spawned: SpawnedEntity = SpawnedEntity.init(
                self.curr_entity_id,
                pos_in_scene,
                render.ImageRenderer.init(texture_id),
            );
            try self.spawned_entities.append(self.gpa, spawned);
            self.curr_entity_id += 1;
        }
    }

    fn sample_cell_size(
        self: *const Self,
        block_size: rl.Vector2,
    ) rl.Vector2 {
        const strat_x_f: f32 = @floatFromInt(self.stratified_cells_x);
        const strat_y_f: f32 = @floatFromInt(self.stratified_cells_y);
        return rl.Vector2.init(
            block_size.x / strat_x_f,
            block_size.y / strat_y_f,
        );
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
    renderer: render.ImageRenderer,

    pub fn init(entity: res.Entity, position: rl.Vector2, renderer: render.ImageRenderer) Self {
        return .{ .entity = entity, .position = position, .renderer = renderer };
    }
};
