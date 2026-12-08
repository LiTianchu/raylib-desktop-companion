const std = @import("std");
const rl = @import("raylib");
const res = @import("resource.zig");
const asset = @import("asset.zig");
const helper = @import("helper.zig");

pub const ImageRenderer = struct {
    const Self = @This();
    texture_id: res.TextureId,
    spritesheet_config: ?asset.SpritesheetConfig,

    pub fn init(
        texture_id: res.TextureId,
        spritesheet_config: ?asset.SpritesheetConfig,
    ) Self {
        return .{
            .texture_id = texture_id,
            .spritesheet_config = spritesheet_config,
        };
    }

    pub fn drawJob(
        self: *const Self,
        texture_db: *const asset.TextureDatabase,
        position: rl.Vector2,
        z_order: isize,
    ) !DrawJob {
        const texture_res: *asset.TextureResource = try texture_db.getTextureById(self.texture_id);
        return .{
            .texture_id = self.texture_id,
            .texture_res = texture_res,
            .draw_position = position,
            .z_order = z_order,
            .rect = null,
        };
    }

    pub fn frameDrawJob(
        self: *const Self,
        texture_db: *const asset.TextureDatabase,
        position: rl.Vector2,
        z_order: isize,
        rect: rl.Rectangle,
    ) !DrawJob {
        var draw_job: DrawJob = try self.drawJob(texture_db, position, z_order);
        draw_job.rect = rect;
        return draw_job;
    }
};

pub fn draw(draw_job: *const DrawJob) void {
    const texture_res = draw_job.texture_res;
    switch (texture_res.pivot) {
        asset.Pivot.top_left => {
            if (draw_job.rect == null) {
                rl.drawTextureV(texture_res.texture, helper.roundVector2(draw_job.draw_position), .white);
            } else {}
        },
        asset.Pivot.bottom_center => {
            if (draw_job.rect == null) {
                const h_w: f32 = @floatFromInt(@divTrunc(texture_res.texture.width, 2));
                const t_h: f32 = @floatFromInt(texture_res.texture.height);
                const pos = rl.Vector2.init(@round(draw_job.draw_position.x - h_w), @round(draw_job.draw_position.y - t_h));
                rl.drawTextureV(texture_res.texture, pos, .white);
            } else {
                // std.debug.print("draw job rect: {any}\n", .{draw_job.rect.?});
                const draw_dest: rl.Rectangle =
                    .{
                        .x = draw_job.draw_position.x,
                        .y = draw_job.draw_position.y,
                        .width = draw_job.rect.?.width,
                        .height = draw_job.rect.?.height,
                    };
                // std.debug.print("draw dest rect: {any}\n", .{draw_dest});
                rl.drawTexturePro(
                    texture_res.texture,
                    draw_job.rect.?,
                    draw_dest,
                    .{ .x = draw_job.rect.?.width / 2.0, .y = draw_job.rect.?.height },
                    0,
                    .white,
                );
            }
        },
    }
}

fn drawJobComparator(_: void, x: DrawJob, y: DrawJob) bool {
    // sort by z first
    if (x.z_order != y.z_order) {
        return x.z_order < y.z_order;
    }

    // for same z, use y sorting
    return x.draw_position.y < y.draw_position.y;
}

pub fn sortDrawJobs(draw_jobs: *std.ArrayList(DrawJob)) void {
    std.mem.sort(DrawJob, draw_jobs.items, {}, drawJobComparator);
}

pub const DrawJob = struct {
    const Self = @This();
    texture_id: res.TextureId,
    texture_res: *const asset.TextureResource,
    draw_position: rl.Vector2,
    z_order: isize,
    rect: ?rl.Rectangle,

    pub fn init(
        texture_id: res.TextureId,
        texture_res: *const asset.TextureResource,
        draw_position: rl.Vector2,
        z_order: isize,
        rect: ?rl.Rectangle,
    ) Self {
        return .{
            .texture_id = texture_id,
            .texture_res = texture_res,
            .draw_position = draw_position,
            .z_order = z_order,
            .rect = rect,
        };
    }
};
