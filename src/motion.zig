const std = @import("std");

pub const FixedStep = struct {
    pub const fixed_step_seconds: f64 = 1.0 / 60.0;
    pub const delta_time: f32 = @floatCast(fixed_step_seconds);

    pending_seconds: f64 = 0,

    pub fn addFrame(self: *FixedStep, frame_seconds: f64) void {
        self.pending_seconds += std.math.clamp(frame_seconds, 0, 0.25);
    }

    pub fn tick(self: *FixedStep) bool {
        if (self.pending_seconds < fixed_step_seconds) {
            return false;
        }
        self.pending_seconds -= fixed_step_seconds;
        return true;
    }

    pub fn stepProgress(self: *const FixedStep) f32 {
        return @floatCast(self.pending_seconds / fixed_step_seconds);
    }
};

pub const PixelScroll = struct {
    fractional_scroll_pixels: f64 = 0,
    last_step_scroll_pixels: f32 = 0,

    pub fn advance(self: *PixelScroll, distance_pixels: f32) f32 {
        self.last_step_scroll_pixels = distance_pixels;
        self.fractional_scroll_pixels += distance_pixels;
        const whole_pixels = @floor(self.fractional_scroll_pixels + 0.5); // @round() but ensure non-negative result
        self.fractional_scroll_pixels -= whole_pixels;
        return @floatCast(whole_pixels);
    }

    pub fn drawOffsetX(self: *const PixelScroll, step_progress: f32) f32 {
        // how much of the latest movement to temporarily undo when drawing
        // as draw may happen between updates
        const rewind_pixels = self.last_step_scroll_pixels * (1.0 - step_progress);

        // also need to compensate for pixel lost
        return @floatCast(@floor(rewind_pixels - self.fractional_scroll_pixels + 0.5));
    }
};
