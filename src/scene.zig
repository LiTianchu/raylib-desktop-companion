const std = @import("std");
const rl = @import("raylib");
const res = @import("resource.zig");
const render = @import("renderer.zig");
const asset = @import("asset.zig");
const helper = @import("helper.zig");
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
    disabled_entities: std.Deque(usize),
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
            .disabled_entities = .empty,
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
        texture_db: *const asset.TextureDatabase,
        block_texture_ids: *const std.ArrayList(res.TextureId),
        object_texture_ids: *const std.ArrayList(res.TextureId),
        weight_cumsum: *const std.ArrayList(f32),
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

            try self.spawn(
                rand,
                new_block.position,
                rl.Vector2.init(new_block.size.x, 2),
                texture_db,
                object_texture_ids,
                weight_cumsum,
            );

            x += new_block.size.x;
        }
    }

    pub fn move(
        self: *Self,
        rand: std.Random,
        move_amount: f32,
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        weight_cumsum: *const std.ArrayList(f32),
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
            try self.pave(rand, texture_db, object_texture_ids, weight_cumsum);
        }
        self.disable_offscreen_entities();
    }

    pub fn draw(self: *const Self, texture_db: *const asset.TextureDatabase) void {
        for (0..self.scene_blocks.len) |i| {
            const blk = self.scene_blocks.atPtr(i);
            blk.renderer.draw(texture_db, blk.position);
        }
        for (self.spawned_entities.items) |e| {
            if (!e.enabled) {
                continue;
            }
            e.renderer.draw(texture_db, e.position);
        }
    }

    fn pave(
        self: *Self,
        rand: std.Random,
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        weight_cumsum: *const std.ArrayList(f32),
    ) anyerror!void {
        var unloaded_front: SceneBlock = self.scene_blocks.popFront() orelse return SceneError.BlockNotFound;
        const back: SceneBlock = self.scene_blocks.back() orelse return SceneError.BlockNotFound;

        unloaded_front.position.x = back.position.x + back.size.x;
        try self.scene_blocks.pushBack(self.gpa, unloaded_front);
        try self.spawn(
            rand,
            unloaded_front.position,
            rl.Vector2.init(unloaded_front.size.x, 2),
            texture_db,
            object_texture_ids,
            weight_cumsum,
        );
    }

    fn spawn(
        self: *Self,
        rand: std.Random,
        position: rl.Vector2,
        size: rl.Vector2,
        texture_db: *const asset.TextureDatabase,
        object_texture_ids: *const std.ArrayList(res.TextureId),
        weight_cumsum: *const std.ArrayList(f32),
    ) anyerror!void {
        const spawn_count = rand.intRangeAtMost(usize, self.min_entity_count_per_block, self.max_entity_count_per_block);
        const cell_size = helper.compute_cell_size(size, self.stratified_cells_x, self.stratified_cells_y);

        for (0..spawn_count) |_| {
            const rand_val: f32 = rand.float(f32) * (weight_cumsum.last() orelse 0);
            std.debug.print("Sampling at rand val: {}\n", .{rand_val});
            const rand_index: usize = try helper.sample_weighted_cumsum(rand_val, weight_cumsum);
            std.debug.print("Chosen rand index: {}\n", .{rand_index});
            const texture_id: usize = object_texture_ids.items[rand_index];

            const strat_x: f32 = @floatFromInt(rand.intRangeAtMost(usize, 0, self.stratified_cells_x - 1));
            const strat_y: f32 = @floatFromInt(rand.intRangeAtMost(usize, 0, self.stratified_cells_y - 1));
            const cell_x = rand.float(f32) * cell_size.x;
            const cell_y = rand.float(f32) * cell_size.y;
            const pos_in_blk = rl.Vector2.init(cell_size.x * strat_x + cell_x, cell_size.y * strat_y + cell_y);
            const pos_in_scene = pos_in_blk.add(position);

            const texture_res = texture_db.map.get(texture_id) orelse unreachable;
            const texture_size: rl.Vector2 = .init(
                @floatFromInt(texture_res.texture.width),
                @floatFromInt(texture_res.texture.height),
            );
            const spawned: SpawnedEntity = SpawnedEntity.init(
                self.curr_entity_id,
                pos_in_scene,
                texture_size,
                render.ImageRenderer.init(texture_id),
                true,
            );
            try self.spawned_entities.append(self.gpa, spawned);
            self.curr_entity_id += 1;
        }
    }

    fn disable_offscreen_entities(self: *Self) void {
        for (self.spawned_entities.items) |*e| {
            if (!helper.is_rect_offscreen(e.position, e.size)) {
                continue;
            }
            e.enabled = false;
        }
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
    size: rl.Vector2,
    renderer: render.ImageRenderer,
    enabled: bool,

    pub fn init(entity: res.Entity, position: rl.Vector2, size: rl.Vector2, renderer: render.ImageRenderer, enabled: bool) Self {
        return .{
            .entity = entity,
            .position = position,
            .size = size,
            .renderer = renderer,
            .enabled = enabled,
        };
    }
};
