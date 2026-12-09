const std = @import("std");
const rl = @import("raylib");
const asset = @import("asset.zig");
const player = @import("player.zig");
const res = @import("resource.zig");
pub const CollectibleItemId = usize;
pub const InventoryItemId = usize;

pub const CurrencyIncrease = struct {
    const Self = @This();
    increase_amount: usize,

    pub fn init(increase_amount: usize) Self {
        return .{ .increase_amount = increase_amount };
    }

    pub fn takeEffect(self: *const Self, player_state: *player.PlayerState) void {
        player_state.currency += self.increase_amount;
        player_state.currency = std.math.clamp(player_state.currency, 0, 99999999);
    }
};

pub const ThirstRecover = struct {
    const Self = @This();
    recover_amount: f32,

    pub fn init(recover_amount: f32) Self {
        return .{ .recover_amount = recover_amount };
    }

    pub fn takeEffect(self: *const Self, player_state: *player.PlayerState) void {
        player_state.wellness += self.recover_amount;
        player_state.wellness = std.math.clamp(player_state.wellness, 0.0, 1.0);
    }
};

pub const HungerRecover = struct {
    const Self = @This();
    recover_amount: f32,

    pub fn init(recover_amount: f32) Self {
        return .{ .recover_amount = recover_amount };
    }

    pub fn takeEffect(self: *const Self, player_state: *player.PlayerState) void {
        player_state.wellness += self.recover_amount;
        player_state.wellness = std.math.clamp(player_state.wellness, 0.0, 1.0);
    }
};

pub const WellnessRecover = struct {
    const Self = @This();
    recover_amount: f32,

    pub fn init(recover_amount: f32) Self {
        return .{ .recover_amount = recover_amount };
    }

    pub fn takeEffect(self: *const Self, player_state: *player.PlayerState) void {
        player_state.wellness += self.recover_amount;
        player_state.wellness = std.math.clamp(player_state.wellness, 0.0, 1.0);
    }
};

pub const FuelRecover = struct {
    const Self = @This();
    recover_amount: f32,

    pub fn init(recover_amount: f32) Self {
        return .{ .recover_amount = recover_amount };
    }
    pub fn takeEffect(self: *const Self, player_state: *player.PlayerState) void {
        player_state.fuel += self.recover_amount;
        player_state.fuel = std.math.clamp(player_state.fuel, 0.0, 1.0);
    }
};

pub const ItemEffect = union(enum) {
    const Self = @This();
    currency_increase: CurrencyIncrease,
    wellness_recover: WellnessRecover,
    hunger_recover: HungerRecover,
    thirst_recover: ThirstRecover,
    fuel_recover: FuelRecover,

    pub fn takeEffect(self: *const Self, player_state: *player.PlayerState) void {
        return switch (self.*) {
            inline else => |s| s.takeEffect(player_state),
        };
    }
};

pub const InventoryItem = struct {
    const Self = @This();
    item_id: InventoryItemId,
    texture_id: res.TextureId,
    effect: ItemEffect,
    cost: usize,

    pub fn init(item_id: InventoryItemId, texture_id: res.TextureId, effect: ItemEffect, cost: usize) Self {
        return .{
            .item_id = item_id,
            .texture_id = texture_id,
            .effect = effect,
            .cost = cost,
        };
    }

    pub fn fromJson(gpa: std.mem.Allocator, source: []const u8, texture_db: *const asset.TextureDatabase) !Self {
        const Definition = struct {
            item_id: InventoryItemId,
            texture_path: []const u8,
            effect: ItemEffect,
            cost: usize,
        };
        const parsed = try std.json.parseFromSlice(Definition, gpa, source, .{});
        defer parsed.deinit();
        const definition = parsed.value;

        if (definition.cost < 0) {
            return error.InvalidInventoryItemCost;
        }
        switch (definition.effect) {
            .currency_increase => {},
            inline .wellness_recover, .fuel_recover, .hunger_recover, .thirst_recover => |effect| {
                if (!std.math.isFinite(effect.recover_amount) or effect.recover_amount < 0) {
                    return error.InvalidRecoverAmount;
                }
            },
        }
        const texture_id = texture_db.already_loaded.get(definition.texture_path) orelse return error.ItemTextureNotLoaded;
        return .init(definition.item_id, texture_id, definition.effect, definition.cost);
    }
};

pub const CollectibleItem = struct {
    const Self = @This();
    item_id: CollectibleItemId,
    texture_id: res.TextureId,
    effect: ItemEffect,
    random_weight: f32,

    pub fn init(item_id: CollectibleItemId, texture_id: res.TextureId, effect: ItemEffect, random_weight: f32) Self {
        return .{
            .item_id = item_id,
            .texture_id = texture_id,
            .effect = effect,
            .random_weight = random_weight,
        };
    }

    pub fn fromJson(gpa: std.mem.Allocator, source: []const u8, texture_db: *const asset.TextureDatabase) !Self {
        const Definition = struct {
            item_id: CollectibleItemId,
            texture_path: []const u8,
            effect: ItemEffect,
            random_weight: f32,
        };
        const parsed = try std.json.parseFromSlice(Definition, gpa, source, .{});
        defer parsed.deinit();
        const definition = parsed.value;
        if (!std.math.isFinite(definition.random_weight) or definition.random_weight < 0) {
            return error.InvalidItemWeight;
        }
        switch (definition.effect) {
            .currency_increase => {},
            inline .wellness_recover, .fuel_recover, .hunger_recover, .thirst_recover => |effect| {
                if (!std.math.isFinite(effect.recover_amount) or effect.recover_amount < 0) {
                    return error.InvalidRecoverAmount;
                }
            },
        }
        const texture_id = texture_db.already_loaded.get(definition.texture_path) orelse return error.ItemTextureNotLoaded;
        return .init(definition.item_id, texture_id, definition.effect, definition.random_weight);
    }
};

pub fn loadCollectibleItemsFromFolder(
    gpa: std.mem.Allocator,
    result: *std.ArrayList(CollectibleItem),
    texture_db: *const asset.TextureDatabase,
    folder_path: [:0]const u8,
) !void {
    var paths: std.ArrayList([:0]const u8) = .empty;
    defer asset.freeFileList(gpa, &paths);
    try asset.getFileListFromFolder(gpa, &paths, folder_path, ".json", true);
    if (paths.items.len == 0) return error.NoItemDefinitions;

    const original_len = result.items.len;
    errdefer result.shrinkRetainingCapacity(original_len);
    for (paths.items) |path| {
        const source = rl.loadFileText(path);
        defer rl.unloadFileText(source);
        const item_data = try CollectibleItem.fromJson(gpa, source, texture_db);
        for (result.items) |existing| {
            if (existing.item_id == item_data.item_id) return error.DuplicateCollectibleItemId;
        }
        try result.append(gpa, item_data);
    }
}

pub fn loadInventoryItemsFromFolder(
    gpa: std.mem.Allocator,
    result: *std.ArrayList(InventoryItem),
    texture_db: *const asset.TextureDatabase,
    folder_path: [:0]const u8,
) !void {
    var paths: std.ArrayList([:0]const u8) = .empty;
    defer asset.freeFileList(gpa, &paths);
    try asset.getFileListFromFolder(gpa, &paths, folder_path, ".json", true);
    if (paths.items.len == 0) return error.NoItemDefinitions;

    const original_len = result.items.len;
    errdefer result.shrinkRetainingCapacity(original_len);
    for (paths.items) |path| {
        const source = rl.loadFileText(path);
        defer rl.unloadFileText(source);
        const item_data = try InventoryItem.fromJson(gpa, source, texture_db);
        for (result.items) |existing| {
            if (existing.item_id == item_data.item_id) return error.DuplicateCollectibleItemId;
        }
        try result.append(gpa, item_data);
    }
}
