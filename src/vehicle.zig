const std = @import("std");
const render = @import("renderer.zig");
const rl = @import("raylib");
const asset = @import("asset.zig");
const helper = @import("helper.zig");
const player = @import("player.zig");
pub const Vehicle = struct {
    const Self = @This();
    move_speed: f32,
    next_move_time: f32,
    prev_move_time: f32,
    position: rl.Vector2,
    fuel: *f32,
    fuel_reduce_speed: f32,
    max_speed_fuel_threshold: f32,
    renderer: render.ImageRenderer,
    player_character: *player.Character,

    pub fn init(
        move_speed: f32,
        next_move_time: f32,
        position: rl.Vector2,
        fuel: *f32, // connected to player_state
        fuel_reduce_speed: f32,
        max_speed_fuel_threshold: f32,
        renderer: render.ImageRenderer,
        player_character: *player.Character,
    ) Self {
        return .{
            .move_speed = move_speed,
            .next_move_time = next_move_time,
            .prev_move_time = 0,
            .position = position,
            .fuel = fuel,
            .fuel_reduce_speed = fuel_reduce_speed,
            .max_speed_fuel_threshold = max_speed_fuel_threshold,
            .renderer = renderer,
            .player_character = player_character,
        };
    }

    pub fn addFuel(self: *Self, amount: f32) void {
        self.fuel.* += amount;
        self.fuel.* = @max(0.0, @min(1.0, self.fuel.*));
        // std.debug.print("Fuel: {}\n", .{self.fuel});
    }

    pub fn consumeFuel(self: *Self, delta_time: f32) bool {
        const had_fuel = self.fuel.* > 0;
        self.addFuel(-self.fuel_reduce_speed * delta_time);
        return had_fuel and self.fuel.* == 0;
    }

    pub fn computeNextMoveCooldown(self: *Self, min_cd: f32, max_cd: f32) void {
        const x = std.math.clamp(self.fuel.* / self.max_speed_fuel_threshold, 0.0, 1.0);
        const t = helper.easeInOutSine(x); // sine
        const added = rl.math.lerp(min_cd, max_cd, t);
        self.next_move_time = self.prev_move_time + added;
    }

    pub fn drawJob(self: *const Self, texture_db: *const asset.TextureDatabase, vehicle_z_order: isize) !render.DrawJob {
        const job = try self.renderer.drawJob(texture_db, self.position, vehicle_z_order);
        return job;
    }
};
