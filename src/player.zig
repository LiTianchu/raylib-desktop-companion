const std = @import("std");
const anim = @import("animation.zig");
const render = @import("renderer.zig");
const rl = @import("raylib");
const asset = @import("asset.zig");
const item = @import("item.zig");

pub const Character = struct {
    const Self = @This();
    anim_image: anim.AnimatedImage,
    position: rl.Vector2,
    collider: rl.Rectangle,

    pub fn init(anim_image: anim.AnimatedImage, position: rl.Vector2, collider: rl.Rectangle) Self {
        return .{
            .anim_image = anim_image,
            .position = position,
            .collider = collider,
        };
    }
    pub fn updateAnimation(self: *Self, delta_time: f32) !void {
        try self.anim_image.update(delta_time);
    }

    pub fn frameDrawJob(self: *Self, texture_db: *const asset.TextureDatabase, z_order: isize) !render.DrawJob {
        return try self.anim_image.frameDrawJob(texture_db, self.position, z_order);
    }
};

pub const PlayerState = struct {
    const Self = @This();
    wellness: f32,
    hunger: f32,
    thirst: f32,
    fuel: f32,
    currency: usize,
    story_progress: f32,
    unlocked_stories: usize,

    pub fn init(
        wellness: f32,
        hunger: f32,
        thirst: f32,
        fuel: f32,
        currency: usize,
        story_progress: f32,
        unlocked_stories: usize,
    ) Self {
        return .{
            .wellness = wellness,
            .hunger = hunger,
            .thirst = thirst,
            .fuel = fuel,
            .currency = currency,
            .story_progress = story_progress,
            .unlocked_stories = unlocked_stories,
        };
    }

    pub fn deplete(self: *Self, delta_time: f32) void {
        const wellness_depletion_per_sec: f32 = 1.0 / (120.0 * 60.0);
        const hunger_depletion_per_sec: f32 = 1.0 / (90.0 * 60.0);
        const thirst_depletion_per_sec: f32 = 1.0 / (60.0 * 60.0);

        self.wellness = std.math.clamp(self.wellness - wellness_depletion_per_sec * delta_time, 0.0, 1.0);
        self.hunger = std.math.clamp(self.hunger - hunger_depletion_per_sec * delta_time, 0.0, 1.0);
        self.thirst = std.math.clamp(self.thirst - thirst_depletion_per_sec * delta_time, 0.0, 1.0);
    }
};

pub fn handlePickup(item_data: *const item.CollectibleItem, player_state: *PlayerState) void {
    item_data.effect.takeEffect(player_state);
    // std.debug.print("Item {} picked up, current wellness: {}\n", .{ item_data.item_id, player_state.wellness });
}

pub fn canAffordShopItem(it: *const item.InventoryItem, player_state: *const PlayerState) bool {
    return player_state.currency >= it.cost;
}

pub fn purchaseShopItem(it: *const item.InventoryItem, player_state: *PlayerState) bool {
    if (!canAffordShopItem(it, player_state)) {
        return false;
    }

    player_state.currency -= it.cost;

    for (it.effects.items) |e| {
        e.takeEffect(player_state);
    }

    return true;
}
