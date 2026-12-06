const rl = @import("raylib");
const res = @import("resource.zig");
const asset = @import("asset.zig");
pub const ImageRenderer = struct {
    const Self = @This();
    texture_id: res.TextureId,

    pub fn init(texture_id: res.TextureId) Self {
        return .{ .texture_id = texture_id };
    }

    pub fn draw(self: *const Self, texture_db: *const asset.TextureDatabase, position: rl.Vector2) void {
        const texture_res = texture_db.getTextureById(self.texture_id) catch return;
        rl.drawTextureV(texture_res.texture, position, .white);
    }
};
