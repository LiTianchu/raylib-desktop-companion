const std = @import("std");
const rl = @import("raylib");
const rgui = @import("raygui");
const helper = @import("helper.zig");
const item = @import("item.zig");
const asset = @import("asset.zig");
const player = @import("player.zig");

const shop_cells_x: usize = 3;
const shop_cells_y: usize = 5;
const shop_cell_size: f32 = 100;
const shop_panel_offset: rl.Vector2 = .init(0, 55);

fn hoveredShopCell(mouse_pos: rl.Vector2) ?usize {
    const x = mouse_pos.x - shop_panel_offset.x;
    const y = mouse_pos.y - shop_panel_offset.y;
    if (x < 0 or y < 0 or x >= shop_cells_x * shop_cell_size or y >= shop_cells_y * shop_cell_size) return null;

    const column: usize = @intFromFloat(x / shop_cell_size);
    const row: usize = @intFromFloat(y / shop_cell_size);
    return row * shop_cells_x + column;
}

fn hoveredShopItem(state: *const PanelState) ?*const item.InventoryItem {
    const index = hoveredShopCell(state.mouse_pos.*) orelse return null;
    if (index >= state.inventory_items.items.len) return null;
    return &state.inventory_items.items[index];
}

fn previewItemEffects(selected: *const item.InventoryItem, current: player.PlayerState) player.PlayerState {
    var preview = current;
    for (selected.effects.items) |effect| effect.takeEffect(&preview);
    return preview;
}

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

pub fn drawPlayerBars(panel_state: *PanelState, player_state: *const player.PlayerState, head_position: rl.Vector2) !void {
    if (!rl.isWindowFocused()) return;

    const bar_size: rl.Vector2 = .init(150, 18);
    const bar_spacing: f32 = 10;
    const head_offset: f32 = 30;
    const padding: f32 = 25;
    const label_spacing: f32 = 20;
    const font = panel_state.body_font.*;
    const font_size: f32 = panel_state.body_font_size.*;
    const font_spacing: f32 = panel_state.body_font_spacing.*;
    const row_height = @max(font_size, bar_size.y);
    const preview = if (hoveredShopItem(panel_state)) |selected| previewItemEffects(selected, player_state.*) else player_state.*;
    const bars = [_]struct { name: [:0]const u8, progress: f32, preview: f32, full_hsv: rl.Vector3 }{
        .{ .name = "Wellness", .progress = player_state.wellness, .preview = preview.wellness, .full_hsv = .{ .x = 100, .y = 0.5, .z = 0.95 } },
        .{ .name = "Hunger", .progress = player_state.hunger, .preview = preview.hunger, .full_hsv = .{ .x = 40, .y = 0.5, .z = 0.95 } },
        .{ .name = "Thirst", .progress = player_state.thirst, .preview = preview.thirst, .full_hsv = .{ .x = 210, .y = 0.5, .z = 0.95 } },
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
    panel_state.hoverRegion("status_bars", panel_rect);

    const bubble_tail_width: f32 = 14;
    const bubble_tail_length: f32 = 23;
    const panel_base_y = panel_rect.height + panel_rect.y;
    const panel_mid_x = panel_rect.width / 2 + panel_rect.x;

    // bubble tail
    rl.drawTriangle(
        .init(panel_mid_x - bubble_tail_width / 2, panel_base_y),
        .init(panel_mid_x, panel_base_y + bubble_tail_length),
        .init(panel_mid_x + bubble_tail_width / 2, panel_base_y),
        .black,
    );

    for (bars, 0..) |bar, i| {
        const row_y = panel_rect.y + padding + @as(f32, @floatFromInt(i)) * (row_height + bar_spacing);
        rl.drawTextEx(font, bar.name, .init(panel_rect.x + padding, row_y), font_size, font_spacing, .ray_white);
        drawStyledBarPreview(
            bar.progress,
            .init(
                panel_rect.x + padding + label_width + label_spacing,
                @round(row_y + (row_height - bar_size.y) / 2),
                bar_size.x,
                bar_size.y,
            ),
            1.0,
            computeBarColor(bar.progress, bar.full_hsv),
            bar.preview,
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
    mouse_pos: *rl.Vector2,
    was_key_down: *bool,
    body_font: *const rl.Font,
    body_font_size: *const f32,
    body_font_spacing: *const f32,
    script_font: *const rl.Font,
    script_font_size: *const f32,
    script_font_spacing: *const f32,
    body_font_color: *const rl.Color,
    accent_font_color: *const rl.Color,
    danger_font_color: *const rl.Color,
    info_font_color: *const rl.Color,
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
    hover_texts: *const std.StringHashMap([:0]const u8),
    hover_text: ?[:0]const u8 = null,

    pub fn hoverRegion(self: *Self, key: []const u8, rect: rl.Rectangle) void {
        if (rl.checkCollisionPointRec(self.mouse_pos.*, rect)) {
            self.hover_text = self.hover_texts.get(key);
        }
    }

    pub fn halfScreenWidth(self: *const Self) i32 {
        return @divTrunc(self.screen_width.*, 2);
    }
    pub fn halfScreenHeight(self: *const Self) i32 {
        return @divTrunc(self.screen_height.*, 2);
    }
    pub fn screenCenter(self: *const Self) rl.Vector2 {
        return .init(@floatFromInt(self.halfScreenWidth()), @floatFromInt(self.halfScreenHeight()));
    }
};

pub fn drawGamePanel(state: *PanelState, player_state: *player.PlayerState) !void {
    if (rl.isWindowFocused()) {
        try drawTopBarBg(state);
    }
    const fuel_rect: rl.Rectangle = .init(
        @as(f32, @floatFromInt(state.screen_width.*)) / 2 - state.fuel_bar_size.*.x / 2,
        15,
        state.fuel_bar_size.*.x,
        state.fuel_bar_size.*.y,
    );
    drawStyledBar(
        state.fuel.*,
        fuel_rect,
        state.fuel_bar_alpha.*,
        state.fuel_bar_fill_color.*,
    );
    if (rl.isWindowFocused()) {
        state.hoverRegion("fuel_bar", fuel_rect);
        try drawShopInventory(state, player_state);
        try drawStandaloneLabels(state);
    }
}

pub fn drawTopBarBg(state: *const PanelState) !void {
    rl.drawRectangle(0, 0, state.screen_width.*, 50, .black);
    rl.drawRectangle(0, 50, state.screen_width.*, 5, .ray_white);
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

fn drawStyledBarPreview(progress: f32, rect: rl.Rectangle, alpha: f32, fill_color: rl.Color, preview: f32) void {
    drawStyledBar(progress, rect, alpha, fill_color);
    const current = std.math.clamp(progress, 0.0, 1.0);
    const target = std.math.clamp(preview, 0.0, 1.0);
    if (current == target) return;

    const border: f32 = @floatFromInt(rgui.getStyle(.slider, .border_width));
    const padding: f32 = @floatFromInt(rgui.getStyle(.slider, .slider_padding));
    const inner_width = @max(0, rect.width - 2 * border);
    rl.drawRectangleRec(.init(
        rect.x + border + @min(current, target) * inner_width,
        rect.y + border + padding,
        @abs(target - current) * inner_width,
        @max(0, rect.height - 2 * (border + padding)),
    ), rl.fade(if (target < current) .red else .blue, alpha));
}

pub fn drawShopInventory(state: *PanelState, player_state: *player.PlayerState) !void {
    var hover_cell: rl.Vector2 = .init(0, 0);
    const cells_x = shop_cells_x;
    const cells_y = shop_cells_y;
    const cell_padding: f32 = 10;
    const cell_size = shop_cell_size;
    state.hoverRegion("shop", .init(shop_panel_offset.x, shop_panel_offset.y, cells_x * cell_size, cells_y * cell_size));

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
        420,
    );

    const selected_cell_index: isize = if (hoveredShopCell(state.mouse_pos.*)) |index| @intCast(index) else -1;

    if (selected_cell_index >= 0) {
        hover_cell = .init(
            @floatFromInt(@mod(selected_cell_index, cells_x)),
            @floatFromInt(@divTrunc(selected_cell_index, cells_x)),
        );
        var hover_color: rl.Color = .sky_blue;

        if (rl.isMouseButtonReleased(.left)) {
            hover_color = .blue;
            if (isItemHovered(selected_cell_index, state)) {
                const selected: *const item.InventoryItem = try getSelectedItem(selected_cell_index, state);
                if (player.purchaseShopItem(selected, player_state)) {
                    std.debug.print("Purchased: {s}\n", .{selected.name});
                } else {
                    std.debug.print("Purchase {s} failed, not enough currency\n", .{selected.name});
                }
            }
        }

        rl.drawRectangle(
            @trunc(hover_cell.x * cell_size + shop_panel_offset.x),
            @trunc(hover_cell.y * cell_size + shop_panel_offset.y),
            cell_size,
            cell_size,
            hover_color,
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

    if (isItemHovered(selected_cell_index, state)) {
        const selected_item: *const item.InventoryItem = try getSelectedItem(selected_cell_index, state);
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
            "Cost: \n{} Empty Bullet Shells",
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
        state.hoverRegion("shop", .init(info_box_rect.x, info_box_rect.y, longest_text_width, info_box_rect.height));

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
            state.info_font_color.*,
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
            if (player.canAffordShopItem(selected_item, player_state)) state.body_font_color.* else state.danger_font_color.*,
        );
    }
}

pub fn drawStandaloneLabels(state: *PanelState) !void {
    var currency_text_buf: [64]u8 = undefined;
    const currency: usize = state.currency.*;
    const currency_text = try std.mem.printSentinel(
        &currency_text_buf,
        "Empty Bullet Shells: {}",
        .{currency},
        0,
    );

    var time_text_buf: [64]u8 = undefined;
    const total_seconds: u64 = @intFromFloat(state.time_passed.*);
    const time_text = try std.mem.printSentinel(
        &time_text_buf,
        "{d:0>2}:{d:0>2}:{d:0>2}",
        .{ total_seconds / 3600, (total_seconds / 60) % 60, total_seconds % 60 },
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
    const currency_size = rl.measureTextEx(state.body_font.*, currency_text, state.body_font_size.*, state.body_font_spacing.*);
    state.hoverRegion("currency_label", .init(20, 10, currency_size.x, currency_size.y));

    if (hoveredShopItem(state)) |selected| {
        var cost_text_buf: [64]u8 = undefined;
        const cost_text = try std.mem.printSentinel(&cost_text_buf, "(-{})", .{selected.cost}, 0);
        const currency_width = rl.measureTextEx(state.body_font.*, currency_text, state.body_font_size.*, state.body_font_spacing.*).x;
        drawTextPivoted(
            state.body_font.*,
            cost_text,
            Direction.top_left,
            .init(20 + currency_width + 10, 10),
            0,
            state.body_font_size.*,
            state.body_font_spacing.*,
            state.danger_font_color.*,
        );
    }

    drawTextPivoted(
        state.body_font.*,
        "Time Passed: ",
        Direction.bottom_right,
        helper.vector2FromInts(state.screen_width.* - 170, state.screen_height.* - 10),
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

    // rl.drawFPS(@divTrunc(state.screen_width.*, 2) - 30, 32);
}

pub fn drawHoverText(state: *const PanelState) !void {
    if (!rl.isWindowFocused()) return;

    if (state.hover_text) |text| {
        // Wrap into the left half of the footer, leaving room for the clock.
        const max_width = @max(1, @as(f32, @floatFromInt(state.halfScreenWidth())) - 40);
        var buffer: [1024]u8 = undefined;
        var length: usize = 0;
        var line_start: usize = 0;
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        while (words.next()) |word| {
            const separator = length;
            const candidate = try std.mem.printSentinel(buffer[length..], "{s}{s}", .{ if (length == 0) "" else " ", word }, 0);
            length += candidate.len;
            const line_width = rl.measureTextEx(state.body_font.*, buffer[line_start..length :0], state.body_font_size.*, state.body_font_spacing.*).x;
            if (separator > line_start and line_width > max_width) {
                buffer[separator] = '\n';
                line_start = separator + 1;
            }
        }
        buffer[length] = 0;
        const wrapped_text = buffer[0..length :0];
        drawTextPivoted(
            state.body_font.*,
            wrapped_text,
            Direction.bottom_left,
            helper.vector2FromInts(20, state.screen_height.* - 10),
            0,
            state.body_font_size.*,
            state.body_font_spacing.*,
            state.body_font_color.*,
        );
        return;
    }

    drawTextPivoted(
        state.body_font.*,
        "Unfocus this APP to hide the Panels | Press ESC to exit",
        Direction.bottom_left,
        helper.vector2FromInts(20, state.screen_height.* - 10),
        0,
        state.body_font_size.*,
        state.body_font_spacing.*,
        state.body_font_color.*,
    );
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

pub fn isItemHovered(selected_cell_index: isize, state: *const PanelState) bool {
    return selected_cell_index >= 0 and
        selected_cell_index < state.inventory_items.items.len;
}

pub fn getSelectedItem(selected_cell_index: isize, state: *const PanelState) !*const item.InventoryItem {
    const index = @as(usize, @intCast(selected_cell_index));

    if (index < 0 or index >= state.inventory_items.items.len) {
        return error.ItemIndexOutOfBound;
    }

    const selected_item: *const item.InventoryItem = &state.inventory_items.items[index];
    return selected_item;
}

pub fn drawConfirmPanel(state: *const PanelState, text: [:0]const u8, comptime on_yes: fn () void, comptime on_no: fn () void) void {
    if (!rl.isWindowFocused()) {
        return;
    }
    const panel_size: rl.Vector2 = .init(500, 300);
    const button_size: rl.Vector2 = .init(150, 50);
    const button_gap_x: f32 = 70;
    const screen_center: rl.Vector2 = state.screenCenter();
    const panel_rect: rl.Rectangle = .init(screen_center.x - panel_size.x / 2, screen_center.y - panel_size.y / 2, panel_size.x, panel_size.y);
    const button_y: f32 = panel_rect.y + panel_rect.height - 100;
    const panel_mid_x: f32 = panel_rect.x + panel_rect.width / 2;

    rl.drawRectangleRounded(panel_rect, 0.2, 6, .black);

    drawTextPivoted(
        state.body_font.*,
        text,
        Direction.top,
        .init(panel_mid_x, panel_rect.y + 50),
        0,
        state.body_font_size.*,
        state.body_font_spacing.*,
        state.body_font_color.*,
    );

    const no_btn_rect: rl.Rectangle = .init(
        panel_mid_x - button_gap_x / 2 - button_size.x,
        button_y,
        button_size.x,
        button_size.y,
    );
    const yes_btn_rect: rl.Rectangle = .init(
        panel_mid_x + button_gap_x / 2,
        button_y,
        button_size.x,
        button_size.y,
    );

    const no_clicked: bool = rgui.button(no_btn_rect, "NO");
    const yes_clicked: bool = rgui.button(yes_btn_rect, "YES");

    if (yes_clicked) {
        on_yes();
        return;
    }
    if (no_clicked) {
        on_no();
        return;
    }
}

pub fn setGuiGlobalTheme(state: *const PanelState) void {
    rgui.setFont(state.body_font.*);
    rgui.setStyle(.default, .text_size, @trunc(state.body_font_size.*));
    rgui.setStyle(.default, .text_spacing, @trunc(state.body_font_spacing.*));
    rgui.setStyle(.button, .text_color_normal, rl.colorToInt(.black));
    rgui.setStyle(.button, .text_color_pressed, rl.colorToInt(.black));
    rgui.setStyle(.button, .text_color_focused, rl.colorToInt(.black));
}
