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

pub const PanelState = struct {
    const Self = @This();
    screen_width: *const i32,
    screen_height: *const i32,
    was_key_down: *bool,
};

pub fn drawGamePanel(state: PanelState) !void {
    var mouse_pos_text_buf: [64]u8 = undefined;
    const mouse_pos: rl.Vector2 = rl.getMousePosition();
    const mouse_pos_text = try std.mem.printSentinel(
        &mouse_pos_text_buf,
        "Mouse pos: ({}, {})",
        .{ mouse_pos.x, mouse_pos.y },
        0,
    );
    var key_down_text_buf: [64]u8 = undefined;
    const key_down_text = try std.mem.printSentinel(
        &key_down_text_buf,
        "Key Down: {}",
        .{state.was_key_down},
        0,
    );
    rl.drawText(mouse_pos_text, 30, state.screen_height.* - 40, 32, .sky_blue);
    rl.drawText(key_down_text, state.screen_width.* - 200, state.screen_height.* - 40, 32, .sky_blue);
    rl.drawFPS(@divTrunc(state.screen_width.*, 2) - 30, 32);
}
