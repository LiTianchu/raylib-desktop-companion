const anim = @import("animation.zig");
const render = @import("renderer.zig");
pub const Character = struct {
    const Self = @This();
    anim_image: anim.AnimatedImage,

    pub fn init(anim_image: anim.AnimatedImage) Self {
        return .{ .anim_image = anim_image };
    }
};
