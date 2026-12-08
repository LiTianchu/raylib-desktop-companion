const std = @import("std");
const render = @import("renderer.zig");
pub const AnimationError = error{
    ClipTagNotFound,
    InvalidAnimationClip,
};
pub const AnimatedImage = struct {
    const Self = @This();
    default_clip: [:0]const u8,
    renderer: render.ImageRenderer,
    clips: std.StringHashMap(AnimationClipConfig),
    current_clip: [:0]const u8,
    current_clip_progress_sec: f32,
    is_playing_animation: bool,

    pub fn init(gpa: std.mem.Allocator, default_clip: [:0]const u8, renderer: render.ImageRenderer, is_playing_animation: bool) Self {
        if (renderer.spritesheet_config == null) {
            @panic("ImageRenderer used by AnimatedImage must have a SpritesheetConfig!");
        }

        return .{
            .default_clip = default_clip,
            .clips = .init(gpa),
            .renderer = renderer,
            .current_clip = default_clip,
            .current_clip_progress_sec = 0,
            .is_playing_animation = is_playing_animation,
        };
    }

    pub fn deinit(self: *Self) void {
        self.clips.deinit();
    }

    pub fn addClip(self: *Self, tag: [:0]const u8, clip: AnimationClipConfig) !void {
        try self.clips.put(tag, clip);
    }

    pub fn update(self: *Self, delta_time: f32) !void {
        if (!self.is_playing_animation) {
            return;
        }
        self.current_clip_progress_sec += delta_time;
        const total_sec = try self.getClipTotalSec(self.current_clip);
        if (self.current_clip_progress_sec >= total_sec) {
            self.is_playing_animation = false;
            std.debug.print("Animation finished, total sec: {}!\n", .{self.current_clip_progress_sec});
        }
    }

    pub fn getClipTotalSec(self: *const Self, tag: [:0]const u8) AnimationError!f32 {
        const clip_ptr = self.clips.getPtr(tag) orelse return AnimationError.ClipTagNotFound;
        std.debug.assert(self.renderer.spritesheet_config != null);
        return try clip_ptr.totalSec(self.renderer.spritesheet_config.?.cols);
    }
};

pub const AnimationClipConfig = struct {
    const Self = @This();
    start_cell_x: usize,
    start_cell_y: usize,
    end_cell_x: usize,
    end_cell_y: usize,
    frame_per_sec: f32,

    pub fn init(start_cell_x: usize, start_cell_y: usize, end_cell_x: usize, end_cell_y: usize, frame_per_sec: f32) Self {
        if (end_cell_x < start_cell_x or end_cell_y < start_cell_y) {
            @panic("AnimationClipConfig end_cell must be larger than start_cell!");
        }
        return .{
            .start_cell_x = start_cell_x,
            .start_cell_y = start_cell_y,
            .end_cell_x = end_cell_x,
            .end_cell_y = end_cell_y,
            .frame_per_sec = frame_per_sec,
        };
    }

    pub fn totalFrames(self: *const Self, cells_per_row: usize) AnimationError!usize {
        if (self.end_cell_x < self.start_cell_x or self.end_cell_y < self.start_cell_y) {
            return AnimationError.InvalidAnimationClip;
        }
        const x = self.end_cell_x - self.start_cell_x + 1;
        const y = self.end_cell_y - self.start_cell_y + 1;

        if (self.end_cell_x == cells_per_row) {
            return x * y;
        } else {
            return x * y - (cells_per_row - self.end_cell_x);
        }
    }

    pub fn totalSec(self: *const Self, cells_per_row: usize) !f32 {
        const total_frames: f32 = @floatFromInt(try self.totalFrames(cells_per_row));
        return total_frames / self.frame_per_sec;
    }
};
