const std = @import("std");
const rl = @import("raylib");
const rgui = @import("raygui");

pub fn drawFuelBar(fuel: *f32, rect: rl.Rectangle) void {
    _ = rgui.sliderBar(rect, null, null, fuel, 0.0, 1.0);
}
