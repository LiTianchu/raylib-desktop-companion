const anim = @import("animation.zig");
const render = @import("renderer.zig");
const rl = @import("raylib");
const asset = @import("asset.zig");

pub const Character = struct {
    const Self = @This();
    anim_image: anim.AnimatedImage,
    position: rl.Vector2,

    pub fn init(anim_image: anim.AnimatedImage, position: rl.Vector2) Self {
        return .{ .anim_image = anim_image, .position = position };
    }
    pub fn updateAnimation(self: *Self, delta_time: f32) !void {
        try self.anim_image.update(delta_time);
    }

    pub fn frameDrawJob(self: *Self, texture_db: *const asset.TextureDatabase, z_order: isize) !render.DrawJob {
        return try self.anim_image.frameDrawJob(texture_db, self.position, z_order);
    }
};
