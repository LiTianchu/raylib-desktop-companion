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
        const texture_res: asset.TextureResource = texture_db.getTextureById(self.texture_id) catch return;
        switch (texture_res.pivot) {
            asset.Pivot.top_left => {
                rl.drawTextureV(texture_res.texture, position, .white);
            },
            asset.Pivot.bottom_center => {
                const h_w: f32 = @floatFromInt(@divTrunc(texture_res.texture.width, 2));
                const t_h: f32 = @floatFromInt(texture_res.texture.height);
                const pos = rl.Vector2.init(position.x - h_w, position.y - t_h);
                rl.drawTextureV(texture_res.texture, pos, .white);
            },
        }
    }
};
