const std = @import("std");
const rl = @import("raylib");
const rgui = @import("raygui");
const helper = @import("helper.zig");

pub fn drawFuelBar(fuel: *f32, rect: rl.Rectangle, alpha: f32, fill_color: rl.Color) void {
    const old_fill = rgui.getStyle(.slider, .base_color_pressed);

    rgui.setAlpha(alpha);
    rgui.setStyle(.slider, .base_color_pressed, rl.colorToInt(fill_color));

    rgui.lock();
    _ = rgui.sliderBar(rect, null, null, fuel, 0.0, 1.0);
    rgui.unlock();

    rgui.setStyle(.slider, .base_color_pressed, old_fill);
    rgui.setAlpha(1.0);
}

pub fn computeFuelBarColor(fuel: f32) rl.Color {
    const hsv_green: rl.Vector3 = .{ .x = 100, .y = 0.5, .z = 0.95 };
    const hsv_red: rl.Vector3 = .{ .x = 5, .y = 0.5, .z = 0.95 };
    const lerped_hsv: rl.Vector3 = .{ .x = rl.math.lerp(hsv_red.x, hsv_green.x, fuel), .y = hsv_green.y, .z = hsv_green.z };

    const rgb = rl.colorFromHSV(lerped_hsv.x, lerped_hsv.y, lerped_hsv.z);
    return rgb;
}

pub fn computeUiAlpha(
    config: UiFadeConfig,
    sec_passed_since_show: f32,
) f32 {
    const t = sec_passed_since_show;
    const fade_in = helper.easeInOutSine(helper.progress(t, config.fade_in_start_sec, config.fade_in_end_sec));
    const fade_out = 1.0 - helper.easeInOutSine(helper.progress(t, config.fade_out_start_sec, config.fade_out_end_sec));
    return fade_in * fade_out;
}

pub const UiFadeConfig = struct {
    const Self = @This();
    fade_in_start_sec: f32,
    fade_in_end_sec: f32,
    fade_out_start_sec: f32,
    fade_out_end_sec: f32,
    pub fn init(in_start_sec: f32, in_end_sec: f32, out_start_sec: f32, out_end_sec: f32) Self {
        return .{
            .fade_in_start_sec = in_start_sec,
            .fade_in_end_sec = in_end_sec,
            .fade_out_start_sec = out_start_sec,
            .fade_out_end_sec = out_end_sec,
        };
    }
};
