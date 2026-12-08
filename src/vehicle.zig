const std = @import("std");
const render = @import("renderer.zig");
const rl = @import("raylib");
const asset = @import("asset.zig");
pub const Vehicle = struct {
    const Self = @This();
    move_speed: f32,
    next_move_time: f32,
    position: rl.Vector2,
    fuel: f32,
    fuel_reduce_speed: f32,
    renderer: render.ImageRenderer,

    pub fn init(
        move_speed: f32,
        next_move_time: f32,
        position: rl.Vector2,
        fuel: f32,
        fuel_reduce_speed: f32,
        renderer: render.ImageRenderer,
    ) Self {
        return .{
            .move_speed = move_speed,
            .next_move_time = next_move_time,
            .position = position,
            .fuel = fuel,
            .fuel_reduce_speed = fuel_reduce_speed,
            .renderer = renderer,
        };
    }

    pub fn addFuel(self: *Self, amount: f32) void {
        self.fuel += amount;
        self.fuel = @max(0.0, @min(1.0, self.fuel));
        std.debug.print("Fuel: {}\n", .{self.fuel});
    }

    pub fn drawJob(self: *const Self, texture_db: *const asset.TextureDatabase, vehicle_z_order: isize) !render.DrawJob {
        const job = try self.renderer.drawJob(texture_db, self.position, vehicle_z_order);
        return job;
    }
};
