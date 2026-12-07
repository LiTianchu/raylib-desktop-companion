const rl = @import("raylib");
const res = @import("resource.zig");
const asset = @import("asset.zig");
pub const ImageRenderer = struct {
    const Self = @This();
    texture_id: res.TextureId,

    pub fn init(texture_id: res.TextureId) Self {
        return .{ .texture_id = texture_id };
    }

    pub fn draw_job(self: *const Self, texture_db: *const asset.TextureDatabase, position: rl.Vector2) !DrawJob {
        const texture_res: *asset.TextureResource = try texture_db.getTextureById(self.texture_id);
        return .{
            .texture_id = self.texture_id,
            .texture_res = texture_res,
            .draw_position = position,
        };
    }
};

fn draw(draw_job: *const DrawJob) void {
    const texture_res = draw_job.texture_res;
    switch (texture_res.pivot) {
        asset.Pivot.top_left => {
            rl.drawTextureV(texture_res.texture, draw_job.draw_position, .white);
        },
        asset.Pivot.bottom_center => {
            const h_w: f32 = @floatFromInt(@divTrunc(texture_res.texture.width, 2));
            const t_h: f32 = @floatFromInt(texture_res.texture.height);
            const pos = rl.Vector2.init(draw_job.draw_position.x - h_w, draw_job.draw_position.y - t_h);
            rl.drawTextureV(texture_res.texture, pos, .white);
        },
    }
}

pub const DrawJob = struct {
    const Self = @This();
    texture_id: res.TextureId,
    texture_res: *const asset.TextureResource,
    draw_position: rl.Vector2,

    pub fn init(texture_id: res.TextureId, texture_res: *const asset.TextureResource, draw_position: rl.Vector2) Self {
        return .{
            .texture_id = texture_id,
            .texture_res = texture_res,
            .draw_position = draw_position,
        };
    }
};
