const std = @import("std");
const render = @import("renderer.zig");
pub const AnimatedImage = struct {
    const Self = @This();
    default_clip: [:0]const u8,
    renderer: render.ImageRenderer,
    clips: std.StringHashMap(AnimationClipConfig),

    pub fn init(gpa: std.mem.Allocator, default_clip: [:0]const u8, renderer: render.ImageRenderer) Self {
        if (renderer.spritesheet_config == null) {
            @panic("ImageRenderer used by AnimatedImage must have a SpritesheetConfig!");
        }

        return .{
            .default_clip = default_clip,
            .clips = .init(gpa),
            .renderer = renderer,
        };
    }

    pub fn deinit(self: *Self) void {
        self.clips.deinit();
    }

    pub fn addClip(self: *Self, tag: [:0]const u8, clip: AnimationClipConfig) !void {
        try self.clips.put(tag, clip);
    }
};

pub const AnimationClipConfig = struct {
    const Self = @This();
    start_cell_x: usize,
    start_cell_y: usize,
    x_cells: usize,
    y_cells: usize,

    pub fn init(start_cell_x: usize, start_cell_y: usize, x_cells: usize, y_cells: usize) Self {
        return .{
            .start_cell_x = start_cell_x,
            .start_cell_y = start_cell_y,
            .x_cells = x_cells,
            .y_cells = y_cells,
        };
    }
};
