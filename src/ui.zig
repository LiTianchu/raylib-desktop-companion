const std = @import("std");
const rl = @import("raylib");
const rgui = @import("raygui");
const helper = @import("helper.zig");
const item = @import("item.zig");
const asset = @import("asset.zig");
const player = @import("player.zig");

pub const Direction = enum {
    top_left,
    top,
    top_right,
    left,
    center,
    right,
    bottom_left,
    bottom,
    bottom_right,
};

pub fn computeFuelBarColor(fuel: f32) rl.Color {
    return computeBarColor(fuel, .{ .x = 100, .y = 0.5, .z = 0.95 });
}

fn computeBarColor(progress: f32, full_hsv: rl.Vector3) rl.Color {
    const hsv_red: rl.Vector3 = .{ .x = 5, .y = 0.5, .z = 0.95 };
    const t = std.math.clamp(progress, 0.0, 1.0);
    const lerped_hsv: rl.Vector3 = .{
        .x = rl.math.lerp(hsv_red.x, full_hsv.x, t),
        .y = rl.math.lerp(hsv_red.y, full_hsv.y, t),
        .z = rl.math.lerp(hsv_red.z, full_hsv.z, t),
    };

    const rgb = rl.colorFromHSV(lerped_hsv.x, lerped_hsv.y, lerped_hsv.z);
    return rgb;
}

pub fn drawPlayerBars(panel_state: *const PanelState, player_state: *const player.PlayerState, head_position: rl.Vector2) !void {
    if (!rl.isWindowFocused()) return;

    const bar_size: rl.Vector2 = .init(150, 18);
    const bar_spacing: f32 = 10;
    const head_offset: f32 = 20;
    const padding: f32 = 25;
    const label_spacing: f32 = 20;
    const font = panel_state.body_font.*;
    const font_size: f32 = panel_state.body_font_size.*;
    const font_spacing: f32 = panel_state.body_font_spacing.*;
    const row_height = @max(font_size, bar_size.y);
    const bars = [_]struct { name: [:0]const u8, progress: f32, full_hsv: rl.Vector3 }{
        .{ .name = "Wellness", .progress = player_state.wellness, .full_hsv = .{ .x = 100, .y = 0.5, .z = 0.95 } },
        .{ .name = "Hunger", .progress = player_state.hunger, .full_hsv = .{ .x = 40, .y = 0.5, .z = 0.95 } },
        .{ .name = "Thirst", .progress = player_state.thirst, .full_hsv = .{ .x = 210, .y = 0.5, .z = 0.95 } },
    };
    var label_width: f32 = 0;
    for (bars) |bar| {
        label_width = @max(label_width, rl.measureTextEx(font, bar.name, font_size, font_spacing).x);
    }
    const panel_width = padding * 2 + label_width + label_spacing + bar_size.x;
    const panel_height = padding * 2 + row_height * bars.len + bar_spacing * (bars.len - 1);
    const panel_rect: rl.Rectangle = .init(
        @round(head_position.x - panel_width / 2),
        @round(head_position.y - head_offset - panel_height),
        panel_width,
        panel_height,
    );
    rl.drawRectangleRounded(panel_rect, 0.2, 6, .black);

    for (bars, 0..) |bar, i| {
        const row_y = panel_rect.y + padding + @as(f32, @floatFromInt(i)) * (row_height + bar_spacing);
        rl.drawTextEx(font, bar.name, .init(panel_rect.x + padding, row_y), font_size, font_spacing, .ray_white);
        drawStyledBar(
            bar.progress,
            .init(
                panel_rect.x + padding + label_width + label_spacing,
                @round(row_y + (row_height - bar_size.y) / 2),
                bar_size.x,
                bar_size.y,
            ),
            1.0,
            computeBarColor(bar.progress, bar.full_hsv),
        );
    }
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
    body_font: *const rl.Font,
    body_font_size: *const f32,
    body_font_color: *const rl.Color,
    accent_font_color: *const rl.Color,
    body_font_spacing: *const f32,
    time_passed: *f32,
    wellness: *f32,
    hunger: *f32,
    thirst: *f32,
    currency: *usize,
    fuel: *f32,
    fuel_bar_alpha: *f32,
    fuel_bar_fill_color: *rl.Color,
    fuel_bar_size: *const rl.Vector2,
    fuel_bar_fade_config: *const UiFadeConfig,
    inventory_items: *const std.ArrayList(item.InventoryItem),
    texture_db: *const asset.TextureDatabase,

    pub fn halfScreenWidth(self: *const Self) i32 {
        return @divTrunc(self.screen_width.*, 2);
    }
    pub fn halfScreenHeight(self: *const Self) i32 {
        return @divTrunc(self.screen_height.*, 2);
    }
};

pub fn drawGamePanel(state: *const PanelState) !void {
    if (rl.isWindowFocused()) {
        try drawTopBarBg(state);
    }
    drawStyledBar(
        state.fuel.*,
        .init(
            @as(f32, @floatFromInt(state.screen_width.*)) / 2 - state.fuel_bar_size.*.x / 2,
            15,
            state.fuel_bar_size.*.x,
            state.fuel_bar_size.*.y,
        ),
        state.fuel_bar_alpha.*,
        state.fuel_bar_fill_color.*,
    );
    if (rl.isWindowFocused()) {
        try drawShopInventory(state);
        try drawStandaloneLabels(state);
    }
}

pub fn drawTopBarBg(state: *const PanelState) !void {
    rl.drawRectangle(0, 0, state.screen_width.*, 50, .black);
    rl.drawRectangle(0, 50, state.screen_width.*, 5, .dark_blue);
}

pub fn drawStyledBar(progress: f32, rect: rl.Rectangle, alpha: f32, fill_color: rl.Color) void {
    var display_progress = std.math.clamp(progress, 0.0, 1.0);
    const old_fill = rgui.getStyle(.slider, .base_color_pressed);

    rgui.setAlpha(alpha);
    rgui.setStyle(.slider, .base_color_pressed, rl.colorToInt(fill_color));

    rgui.lock();
    _ = rgui.sliderBar(rect, null, null, &display_progress, 0.0, 1.0);
    rgui.unlock();

    rgui.setStyle(.slider, .base_color_pressed, old_fill);
    rgui.setAlpha(1.0);
}

pub fn drawShopInventory(state: *const PanelState) !void {
    var hover_cell: rl.Vector2 = .init(0, 0);
    const cells_x: usize = 3;
    const cells_y: usize = 5;
    const cell_padding: f32 = 10;
    const shop_panel_offset: rl.Vector2 = .init(0, 55);
    const cell_size: f32 = 100;

    rl.drawRectangle(
        @trunc(shop_panel_offset.x),
        @trunc(shop_panel_offset.y),
        @trunc(cells_x * cell_size),
        @trunc(cells_y * cell_size),
        .black,
    );

    _ = rgui.grid(
        .init(shop_panel_offset.x, shop_panel_offset.y, cell_size * cells_x, cell_size * cells_y),
        "",
        cell_size,
        1,
        &hover_cell,
    );

    const info_box_rect: rl.Rectangle = .init(
        cells_x * cell_size + shop_panel_offset.x,
        shop_panel_offset.y,
        700,
        400,
    );

    const selected_cell_index: isize = @as(isize, @trunc(hover_cell.x)) +
        @as(isize, @trunc(hover_cell.y)) * cells_x;

    if (hover_cell.x >= 0) {
        rl.drawRectangle(
            @trunc(hover_cell.x * cell_size + shop_panel_offset.x),
            @trunc(hover_cell.y * cell_size + shop_panel_offset.y),
            cell_size,
            cell_size,
            .sky_blue,
        );
    }

    // inventory icons
    for (state.inventory_items.items, 0..) |it, i| {
        const x = i % cells_x;
        const y = @divTrunc(i, cells_x);
        const texture_res: *asset.TextureResource = try state.texture_db.getTextureById(it.texture_id);
        const src_rect: rl.Rectangle = .init(
            0,
            0,
            @floatFromInt(texture_res.texture.width),
            @floatFromInt(texture_res.texture.height),
        );

        const dst_rect: rl.Rectangle = .init(
            @as(f32, @floatFromInt(x)) * cell_size + shop_panel_offset.x + cell_padding,
            @as(f32, @floatFromInt(y)) * cell_size + shop_panel_offset.y + cell_padding,
            cell_size - cell_padding * 2,
            cell_size - cell_padding * 2,
        );
        rl.drawTexturePro(texture_res.texture, src_rect, dst_rect, rl.Vector2.zero(), 0, .white);
    }

    if (selected_cell_index >= 0 and
        selected_cell_index < state.inventory_items.items.len)
    {
        const index = @as(usize, @intCast(selected_cell_index));
        const selected_item = state.inventory_items.items[index];
        var item_name_text_buf: [64]u8 = undefined;
        const item_name_text = try std.mem.printSentinel(
            &item_name_text_buf,
            "{s}",
            .{selected_item.name},
            0,
        );

        var item_desc_text_buf: [256]u8 = undefined;
        const item_desc_text = try std.mem.printSentinel(
            &item_desc_text_buf,
            "Information: \n{s}",
            .{selected_item.desc},
            0,
        );

        var item_effect_desc_text_buf: [256]u8 = undefined;
        const item_effect_desc_text = try std.mem.printSentinel(
            &item_effect_desc_text_buf,
            "Effect: \n{s}",
            .{selected_item.effect_desc},
            0,
        );

        var item_cost_text_buf: [64]u8 = undefined;
        const item_cost_text = try std.mem.printSentinel(
            &item_cost_text_buf,
            "Cost: {} Empty Bullet Shells",
            .{selected_item.cost},
            0,
        );

        const texts = [_][:0]const u8{ item_name_text, item_desc_text, item_cost_text, item_effect_desc_text };
        const longest_text_width: f32 = computeLongestTextWidth(&texts, state.body_font_size.*);

        rl.drawRectangle(
            @trunc(info_box_rect.x),
            @trunc(info_box_rect.y),
            @trunc(longest_text_width),
            @trunc(info_box_rect.height),
            .black,
        );

        const aligned_x = cell_size * cells_x + shop_panel_offset.x + 20;
        drawTextPivoted(
            state.body_font.*,
            item_name_text,
            Direction.top_left,
            .init(
                aligned_x,
                shop_panel_offset.y + 10,
            ),
            0,
            state.body_font_size.*,
            state.body_font_spacing.*,
            state.accent_font_color.*,
        );

        drawTextPivoted(
            state.body_font.*,
            item_desc_text,
            Direction.top_left,
            .init(
                aligned_x,
                shop_panel_offset.y + 10 + 50,
            ),
            0,
            state.body_font_size.*,
            state.body_font_spacing.*,
            state.body_font_color.*,
        );

        drawTextPivoted(
            state.body_font.*,
            item_effect_desc_text,
            Direction.top_left,
            .init(
                aligned_x,
                shop_panel_offset.y + 10 + 170,
            ),
            0,
            state.body_font_size.*,
            state.body_font_spacing.*,
            state.body_font_color.*,
        );

        drawTextPivoted(
            state.body_font.*,
            item_cost_text,
            Direction.top_left,
            .init(
                aligned_x,
                shop_panel_offset.y + 10 + 300,
            ),
            0,
            state.body_font_size.*,
            state.body_font_spacing.*,
            state.body_font_color.*,
        );
    }
}

pub fn drawStandaloneLabels(state: *const PanelState) !void {
    var currency_text_buf: [64]u8 = undefined;
    const currency: usize = state.currency.*;
    const currency_text = try std.mem.printSentinel(
        &currency_text_buf,
        "Empty Bullet Shells: {}",
        .{currency},
        0,
    );
    var mouse_pos_text_buf: [64]u8 = undefined;
    const mouse_pos: rl.Vector2 = rl.getMousePosition();
    const mouse_pos_text = try std.mem.printSentinel(
        &mouse_pos_text_buf,
        "Mouse position: ({}, {})",
        .{ mouse_pos.x, mouse_pos.y },
        0,
    );
    var time_text_buf: [64]u8 = undefined;
    const time_text = try std.mem.printSentinel(
        &time_text_buf,
        "Time Passed: {d:.0} Secs",
        .{state.time_passed.*},
        0,
    );

    drawTextPivoted(
        state.body_font.*,
        currency_text,
        Direction.top_left,
        .init(20, 10),
        0,
        state.body_font_size.*,
        state.body_font_spacing.*,
        state.body_font_color.*,
    );

    drawTextPivoted(
        state.body_font.*,
        mouse_pos_text,
        Direction.bottom_left,
        helper.vector2FromInts(20, state.screen_height.* - 10),
        0,
        state.body_font_size.*,
        state.body_font_spacing.*,
        state.body_font_color.*,
    );

    drawTextPivoted(
        state.body_font.*,
        time_text,
        Direction.bottom_right,
        helper.vector2FromInts(state.screen_width.* - 20, state.screen_height.* - 10),
        0,
        state.body_font_size.*,
        state.body_font_spacing.*,
        state.body_font_color.*,
    );

    drawTextPivoted(
        state.body_font.*,
        "Unfocus this app to hide the Text & Panels!",
        Direction.bottom,
        helper.vector2FromInts(state.halfScreenWidth(), state.screen_height.* - 10),
        0,
        state.body_font_size.*,
        state.body_font_spacing.*,
        state.body_font_color.*,
    );

    // rl.drawFPS(@divTrunc(state.screen_width.*, 2) - 30, 32);
}

pub fn drawTextPivoted(
    font: rl.Font,
    text: [:0]const u8,
    pivot: Direction,
    position: rl.Vector2,
    rotation: f32,
    font_size: f32,
    spacing: f32,
    tint: rl.Color,
) void {
    const text_size: rl.Vector2 = rl.measureTextEx(font, text, font_size, spacing);
    const text_pivot_pos = computePivotPosition(pivot, text_size);
    rl.drawTextPro(
        font,
        text,
        position,
        text_pivot_pos,
        rotation,
        font_size,
        spacing,
        tint,
    );
}

pub fn computePivotPosition(pivot: Direction, size: rl.Vector2) rl.Vector2 {
    return switch (pivot) {
        Direction.top_left => .init(0, 0),
        Direction.top => .init(size.x / 2, 0),
        Direction.top_right => .init(size.x, 0),
        Direction.left => .init(0, size.y / 2),
        Direction.center => .init(size.x / 2, size.y / 2),
        Direction.right => .init(size.x, size.y / 2),
        Direction.bottom_left => .init(0, size.y),
        Direction.bottom => .init(size.x / 2, size.y),
        Direction.bottom_right => .init(size.x, size.y),
    };
}

pub fn computeLongestTextWidth(texts: []const [:0]const u8, font_size: f32) f32 {
    var width: f32 = 0;
    for (texts) |txt| {
        const measure: f32 = @floatFromInt(rl.measureText(txt, @trunc(font_size)));
        if (measure > width and measure > 0) {
            width = measure;
        }
    }
    return width;
}
