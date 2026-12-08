const anim = @import("animation.zig");
const render = @import("renderer.zig");
pub const Character = struct {
    const Self = @This();
    anim_image: anim.AnimatedImage,

    pub fn init(anim_image: anim.AnimatedImage) Self {
        return .{ .anim_image = anim_image };
    }
    pub fn updateAnimation(self: *Self, delta_time: f32) !void {
        try self.anim_image.update(delta_time);
    }
};
