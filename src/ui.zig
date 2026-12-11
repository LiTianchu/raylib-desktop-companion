const std = @import("std");
const rl = @import("raylib");
const rgui = @import("raygui");
const helper = @import("helper.zig");
const item = @import("item.zig");
const asset = @import("asset.zig");
const player = @import("player.zig");
const story = @import("story.zig");

const shop_cells_x: usize = 3;
const shop_cells_y: usize = 5;
const shop_cell_size: f32 = 100;
const shop_panel_offset: rl.Vector2 = .init(0, 55);

fn hoveredShopCell(mouse_pos: rl.Vector2) ?usize {
    const x = mouse_pos.x - shop_panel_offset.x;
    const y = mouse_pos.y - shop_panel_offset.y;
    if (x < 0 or y < 0 or x >= shop_cells_x * shop_cell_size or y >= shop_cells_y * shop_cell_size) {
        return null;
    }

    const column: usize = @intFromFloat(x / shop_cell_size);
    const row: usize = @intFromFloat(y / shop_cell_size);
    return row * shop_cells_x + column;
}

fn hoveredShopItem(state: *const PanelState) ?*const item.InventoryItem {
    if (state.selected_story != null) {
        return null;
    }
    const index = hoveredShopCell(state.mouse_pos.*) orelse return null;
    if (index >= state.inventory_items.items.len) {
        return null;
    }
    return &state.inventory_items.items[index];
}

fn previewItemEffects(selected: *const item.InventoryItem, current: player.PlayerState) player.PlayerState {
    var preview = current;
    for (selected.effects.items) |effect| {
        effect.takeEffect(&preview);
    }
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

pub fn computeFuelBarColor(state: *const PanelState, fuel: f32) rl.Color {
    var col = computeBarColor(fuel, .{ .x = 100, .y = 0.5, .z = 0.95 });
    if (state.should_dim_fuelbar.*) {
        col.a = 69;
    }
    return col;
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

pub fn drawProductivityLabel(
    panel_state: *PanelState,
    player_state: *const player.PlayerState,
    rect: rl.Rectangle,
) !void {
    const productivity: f32 = player_state.productivity();
    const side_padding: f32 = 20;

    rl.drawRectangleRounded(rect, 0.5, 6, .black);
    panel_state.hoverRegion("productivity_label", rect);
    drawTextPivoted(
        panel_state.body_font.*,
        "Productivity: ",
        Direction.left,
        .init(rect.x + side_padding, rect.y + rect.height / 2),
        0,
        panel_state.body_font_size.*,
        panel_state.body_font_spacing.*,
        panel_state.body_font_color.*,
    );

    var productivity_buf: [64]u8 = undefined;
    const productivity_text = try std.mem.printSentinel(&productivity_buf, "{d:.1}%", .{productivity * 100}, 0);

    drawTextPivoted(
        panel_state.body_font.*,
        productivity_text,
        Direction.right,
        .init(rect.x + rect.width - side_padding, rect.y + rect.height / 2),
        0,
        panel_state.body_font_size.*,
        panel_state.body_font_spacing.*,
        panel_state.info_font_color.*,
    );
}

pub fn drawPlayerBars(
    panel_state: *PanelState,
    player_state: *const player.PlayerState,
    head_position: rl.Vector2,
) !void {
    if (!rl.isWindowFocused()) {
        return;
    }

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
        .{ .name = "Happiness:", .progress = player_state.happiness, .preview = preview.happiness, .full_hsv = .{ .x = 100, .y = 0.5, .z = 0.95 } },
        .{ .name = "Nutrition:", .progress = player_state.nutrition, .preview = preview.nutrition, .full_hsv = .{ .x = 40, .y = 0.5, .z = 0.95 } },
        .{ .name = "Hydration:", .progress = player_state.hydration, .preview = preview.hydration, .full_hsv = .{ .x = 210, .y = 0.5, .z = 0.95 } },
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

    const prod_label_offset_y = 85;
    const prod_label_height = 70;
    const prod_label_rect: rl.Rectangle = .init(panel_rect.x, panel_rect.y - prod_label_offset_y, panel_rect.width, prod_label_height);
    try drawProductivityLabel(panel_state, player_state, prod_label_rect);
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
            panel_state,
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
    script_title_font: *const rl.Font,
    script_font_size: *const f32,
    script_font_spacing: *const f32,
    body_font_color: *const rl.Color,
    script_font_color: *const rl.Color,
    accent_font_color: *const rl.Color,
    danger_font_color: *const rl.Color,
    info_font_color: *const rl.Color,
    disabled_font_color: *const rl.Color,
    paper_color: *const rl.Color,
    time_passed: *f32,
    happiness: *f32,
    nutrition: *f32,
    hydration: *f32,
    currency: *usize,
    fuel: *f32,
    fuel_bar_alpha: *f32,
    fuel_bar_fill_color: *rl.Color,
    fuel_bar_size: *const rl.Vector2,
    fuel_bar_fade_config: *const UiFadeConfig,
    inventory_items: *const std.ArrayList(item.InventoryItem),
    story_events: *const std.ArrayList(story.StoryEvent),
    selected_story: ?usize = null,
    story_scroll: f32 = 0,
    story_list_scroll: f32 = 0,
    texture_db: *const asset.TextureDatabase,
    hover_texts: *const std.StringHashMap([:0]const u8),
    hover_text: ?[:0]const u8 = null,
    should_dim_fuelbar: *bool,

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
        @as(f32, @floatFromInt(state.screen_height.*)) - 15 - state.fuel_bar_size.*.y,
        state.fuel_bar_size.*.x,
        state.fuel_bar_size.*.y,
    );
    drawStyledBar(
        state,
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

pub fn drawStyledBar(state: *const PanelState, progress: f32, rect: rl.Rectangle, alpha: f32, fill_color: rl.Color) void {
    var display_progress = std.math.clamp(progress, 0.0, 1.0);
    const old_fill = rgui.getStyle(.slider, .base_color_pressed);

    var final_alpha = alpha;
    if (state.should_dim_fuelbar.*) {
        final_alpha *= 0.3;
    }

    rgui.setAlpha(final_alpha);
    rgui.setStyle(.slider, .base_color_pressed, rl.colorToInt(fill_color));

    rgui.lock();
    _ = rgui.sliderBar(rect, null, null, &display_progress, 0.0, 1.0);
    rgui.unlock();

    rgui.setStyle(.slider, .base_color_pressed, old_fill);
    rgui.setAlpha(1.0);
}

fn drawStyledBarPreview(state: *const PanelState, progress: f32, rect: rl.Rectangle, alpha: f32, fill_color: rl.Color, preview: f32) void {
    drawStyledBar(state, progress, rect, alpha, fill_color);
    const current = std.math.clamp(progress, 0.0, 1.0);
    const target = std.math.clamp(preview, 0.0, 1.0);
    if (current == target) {
        return;
    }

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

    const grid_rect: rl.Rectangle = .init(shop_panel_offset.x, shop_panel_offset.y, cell_size * cells_x, cell_size * cells_y);
    _ = rgui.grid(
        grid_rect,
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

    const selected_cell_index: isize = if (state.selected_story == null) (if (hoveredShopCell(state.mouse_pos.*)) |index| @intCast(index) else -1) else -1;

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

        const w_f: f32 = @floatFromInt(texture_res.texture.width);
        const h_f: f32 = @floatFromInt(texture_res.texture.height);
        const src_rect: rl.Rectangle = .init(
            0,
            0,
            w_f,
            h_f,
        );
        const longer_side: f32 = @max(w_f, h_f);
        const draw_area_side_len: f32 = cell_size - cell_padding * 2;
        const ratio: f32 = draw_area_side_len / longer_side;

        const new_size: rl.Vector2 = .init(@round(ratio * w_f), @round(ratio * h_f));
        const cell_top_left: rl.Vector2 = .init(
            @as(f32, @floatFromInt(x)) * cell_size + shop_panel_offset.x,
            @as(f32, @floatFromInt(y)) * cell_size + shop_panel_offset.y,
        );
        const cell_center: rl.Vector2 = .init(cell_top_left.x + cell_size / 2, cell_top_left.y + cell_size / 2);
        const dst_rect: rl.Rectangle = .init(
            cell_center.x,
            cell_center.y,
            new_size.x,
            new_size.y,
        );
        rl.drawTexturePro(texture_res.texture, src_rect, dst_rect, .init(new_size.x / 2, new_size.y / 2), 0, .white);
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
        const longest_text_width: f32 = computeLongestTextWidth(state.body_font.*, &texts, state.body_font_size.*, state.body_font_spacing.*);
        const info_box_side_padding = 20;

        const dynamic_box_width = longest_text_width + info_box_side_padding * 2;
        rl.drawRectangle(
            @trunc(info_box_rect.x),
            @trunc(info_box_rect.y),
            @trunc(dynamic_box_width),
            @trunc(info_box_rect.height),
            .black,
        );
        const dynamic_info_box_rect: rl.Rectangle = .init(info_box_rect.x, info_box_rect.y, dynamic_box_width, info_box_rect.height);
        state.hoverRegion("shop", dynamic_info_box_rect);

        const aligned_x = cell_size * cells_x + shop_panel_offset.x + info_box_side_padding;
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
        drawRectLinesSides(dynamic_info_box_rect, 2, .ray_white, false, true, false, true);
    }
    drawRectLinesSides(grid_rect, 2, .ray_white, false, true, false, true);
}

pub fn drawStoryPanel(state: *PanelState, player_state: *const player.PlayerState) void {
    if (!rl.isWindowFocused()) {
        return;
    }
    if (rl.isKeyPressed(.x) or rl.isMouseButtonPressed(.right)) {
        state.selected_story = null;
        state.story_scroll = 0;
    }

    const screen_width: f32 = @floatFromInt(state.screen_width.*);
    const screen_height: f32 = @floatFromInt(state.screen_height.*);
    const font_size = state.body_font_size.*;
    const spacing = state.body_font_spacing.*;
    const button_width = @min(500, screen_width * 0.23);
    const button_height = font_size * 2;
    const gap: f32 = 8;
    const list_x = screen_width - button_width;
    const header_y: f32 = 55;
    const story_count_label_pos: rl.Vector2 = .init(@as(f32, @floatFromInt(state.screen_width.*)) - 20, 10);

    const list_rect: rl.Rectangle = .init(
        list_x,
        header_y,
        button_width,
        @max(1, screen_height - header_y - font_size * 3 - 70),
    );

    const content_height = @as(f32, @floatFromInt(player_state.unlocked_stories)) * (button_height + gap);
    const wheel = rl.getMouseWheelMove();

    if (rl.checkCollisionPointRec(state.mouse_pos.*, list_rect)) {
        state.story_list_scroll -= wheel * button_height;
    }

    state.story_list_scroll = std.math.clamp(
        state.story_list_scroll,
        0,
        @max(0, content_height - list_rect.height),
    );

    rl.beginScissorMode(
        @intFromFloat(list_rect.x),
        @intFromFloat(list_rect.y),
        @intFromFloat(list_rect.width),
        @intFromFloat(list_rect.height),
    );
    var row: usize = 0;

    for (0..player_state.unlocked_stories) |index| {
        if (index >= state.story_events.items.len) {
            continue;
        }

        const event = state.story_events.items[index];

        const rect: rl.Rectangle = .init(list_x, list_rect.y + @as(f32, @floatFromInt(row)) * (button_height + gap) - state.story_list_scroll, button_width, button_height);
        row += 1;

        if (rect.y + rect.height <= list_rect.y or rect.y >= list_rect.y + list_rect.height) {
            continue;
        }

        const hovered = rl.checkCollisionPointRec(state.mouse_pos.*, rect) and
            rl.checkCollisionPointRec(state.mouse_pos.*, list_rect);

        if (hovered and rl.isMouseButtonReleased(.left)) {
            state.selected_story = index;
            state.story_scroll = 0;
        }

        const selected = state.selected_story == index;
        rl.drawRectangleRec(rect, if (selected) .blue else if (hovered) .sky_blue else .black);
        drawRectLinesSides(rect, 2, .ray_white, false, true, true, false);

        const name_width = rl.measureTextEx(state.body_font.*, event.name, font_size, spacing).x;
        // auto rescale fontsize to fit
        const fit = @min(1, (button_width - 20) / @max(1, name_width));
        drawTextPivoted(
            state.body_font.*,
            event.name,
            .center,
            .init(rect.x + rect.width / 2, rect.y + rect.height / 2),
            0,
            font_size * fit,
            spacing * fit,
            state.body_font_color.*,
        );
    }
    if (player_state.getCurrentStoryEventProgress(state.story_events)) |next_story_progress| {
        const next_story_rect: rl.Rectangle = .init(
            list_x,
            list_rect.y + @as(f32, @floatFromInt(row)) * (button_height + gap) - state.story_list_scroll,
            button_width,
            button_height,
        );
        drawNextStoryUnlockProgressBar(state, &next_story_progress, next_story_rect);
        if (rl.checkCollisionPointRec(state.mouse_pos.*, list_rect)) {
            state.hoverRegion("next_event_unlocking", next_story_rect);
        }
    }
    rl.endScissorMode();

    const full_list_rect: rl.Rectangle = .init(
        list_x,
        header_y,
        button_width,
        @min(list_rect.height, @max(0, content_height - state.story_list_scroll - gap)),
    );

    state.hoverRegion("story_unlocked_list", full_list_rect);
    // row = 0 means no story unlocked
    if (row == 0) {
        const text = "No record unlocked yet...";
        const ts = rl.measureTextEx(state.body_font.*, text, font_size, spacing);
        drawTextPivoted(
            state.body_font.*,
            text,
            Direction.top_right,
            story_count_label_pos,
            0,
            font_size,
            spacing,
            state.body_font_color.*,
        );
        state.hoverRegion("story_unlocked_label", .init(story_count_label_pos.x - ts.x, story_count_label_pos.y, ts.x, ts.y));
    } else {
        var status_buffer: [128]u8 = undefined;
        const status = std.mem.printSentinel(
            &status_buffer,
            "Unlocked Records: {}",
            .{player_state.unlocked_stories},
            0,
        ) catch unreachable;

        const ts = rl.measureTextEx(state.body_font.*, status, font_size, spacing);
        drawTextPivoted(
            state.body_font.*,
            status,
            Direction.top_right,
            story_count_label_pos,
            0,
            font_size,
            spacing,
            state.body_font_color.*,
        );

        state.hoverRegion("story_unlocked_label", .init(story_count_label_pos.x - ts.x, story_count_label_pos.y, ts.x, ts.y));
    }

    const selected_index = state.selected_story orelse return;
    const event = &state.story_events.items[selected_index];
    drawEventPagePanel(state, event, wheel);
}

fn drawEventPagePanel(state: *PanelState, event: *const story.StoryEvent, wheel: f32) void {
    const screen_width: f32 = @floatFromInt(state.screen_width.*);
    const screen_height: f32 = @floatFromInt(state.screen_height.*);
    const font_size = state.body_font_size.*;
    const box: rl.Rectangle = .init(
        screen_width * 0.3,
        75,
        screen_width * 0.4,
        screen_height * 0.6,
    );
    const padding = font_size;
    const text_width = box.width - padding * 2;
    const title_size = font_size * 1.25;
    rl.drawRectangleRounded(box, 0.05, 16, state.paper_color.*);

    const title_height = drawWrappedStoryText(
        state.script_title_font.*,
        state,
        event.name,
        .init(box.x + padding, box.y + padding),
        text_width,
        title_size,
        true,
    );

    const body: rl.Rectangle = .init(
        box.x + padding,
        box.y + padding + title_height + padding / 2,
        text_width,
        @max(1, box.height - padding * 3.5 - title_height),
    );
    var text_height: f32 = 0;
    for (event.paragraphs.items) |paragraph| {
        text_height += drawWrappedStoryText(
            state.script_font.*,
            state,
            paragraph,
            .zero(),
            body.width,
            state.script_font_size.*,
            false,
        ) + padding / 2;
    }

    const illustration_res: *asset.TextureResource = state.texture_db.getTextureById(event.texture_id) catch unreachable;
    const illus_width: f32 = @floatFromInt(illustration_res.texture.width);
    const illus_height: f32 = @floatFromInt(illustration_res.texture.height);
    const story_content_height = text_height + padding + illus_height;

    if (rl.checkCollisionPointRec(state.mouse_pos.*, body)) {
        state.story_scroll -= wheel * state.script_font_size.* * 3;
    }

    state.story_scroll = std.math.clamp(state.story_scroll, 0, @max(0, story_content_height - body.height));

    rl.beginScissorMode(@intFromFloat(body.x), @intFromFloat(body.y), @intFromFloat(body.width), @intFromFloat(body.height));
    // draw paragraphs
    var text_y = body.y - state.story_scroll;
    for (event.paragraphs.items) |paragraph| {
        text_y += drawWrappedStoryText(
            state.script_font.*,
            state,
            paragraph,
            .init(body.x, text_y),
            body.width,
            state.script_font_size.*,
            true,
        ) + padding / 2;
    }
    rl.drawLineDashed(.init(body.x, text_y), .init(body.x + body.width, text_y), 6, 3, state.script_font_color.*);
    // draw image

    const illus_src: rl.Rectangle = .init(0, 0, @min(illus_width, text_width), illus_height);
    const illus_dst: rl.Rectangle = .init(body.x, text_y + padding / 2, @min(illus_width, text_width), illus_height);
    rl.drawTexturePro(
        illustration_res.texture,
        illus_src,
        illus_dst,
        .zero(),
        0,
        .white,
    );
    const illus_bottom_y = text_y + padding / 2 + illus_height;
    rl.drawLineDashed(.init(body.x, illus_bottom_y), .init(body.x + body.width, illus_bottom_y), 6, 3, state.script_font_color.*);
    rl.endScissorMode();

    drawTextPivoted(
        state.script_font.*,
        if (story_content_height > body.height) "Press X or R-Click to Close | Scroll to read" else "Press X or R-Click to Close",
        Direction.bottom_left,
        .init(box.x + padding, box.y + box.height - padding / 2),
        0,
        state.script_font_size.*,
        state.script_font_spacing.*,
        state.script_font_color.*,
    );
}

fn drawNextStoryUnlockProgressBar(
    panel_state: *const PanelState,
    next_story_progress: *const story.StoryEventProgress,
    rect: rl.Rectangle,
) void {
    rl.drawRectangleRec(rect, .dark_gray);
    drawRectLinesSides(rect, 2, panel_state.info_font_color.*, false, true, true, false);

    const progress_thickness = 10;

    // std.debug.print("Progress ratio: {}\n", .{next_story_progress.progressRatio()});
    const progress_rect: rl.Rectangle = .init(
        rect.x,
        rect.y + rect.height - progress_thickness,
        rect.width * next_story_progress.progressRatio(),
        progress_thickness,
    );
    const text_left_padding: f32 = 20;
    drawTextPivoted(
        panel_state.body_font.*,
        "??????",
        Direction.left,
        .init(rect.x + text_left_padding, rect.y + rect.height / 2),
        0,
        panel_state.body_font_size.*,
        panel_state.body_font_spacing.*,
        panel_state.disabled_font_color.*,
    );

    rl.drawRectangleRec(progress_rect, panel_state.accent_font_color.*);
}

fn drawWrappedStoryText(
    font: rl.Font,
    state: *const PanelState,
    text: []const u8,
    origin: rl.Vector2,
    width: f32,
    font_size: f32,
    draw: bool,
) f32 {
    const line_height = font_size * 1.5;
    var x: f32 = 0;
    var y: f32 = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    var first_line = true;
    while (lines.next()) |line| {
        if (!first_line) {
            x = 0;
            y += line_height;
        }
        first_line = false;
        var words = std.mem.tokenizeAny(u8, line, " \t\r");
        while (words.next()) |word| {
            const view = std.unicode.Utf8View.init(word) catch continue;
            var measure = view.iterator();
            var word_width: f32 = 0;
            while (measure.nextCodepointSlice()) |bytes| word_width += storyGlyphWidth(state, bytes, font_size);
            const space_width = storyGlyphWidth(state, " ", font_size);
            // check if the whole word fits in current line, if not, move it to next line
            if (x > 0) {
                if (x + space_width + word_width > width) {
                    x = 0;
                    y += line_height;
                } else x += space_width;
            }
            var codepoints = view.iterator();
            while (codepoints.nextCodepointSlice()) |bytes| {
                const advance = storyGlyphWidth(state, bytes, font_size);
                // check if the current glyph fits current line, if not, move it to next line
                // only matter when the word is longer than the total width of the textbox
                if (x > 0 and x + advance > width) {
                    x = 0;
                    y += line_height;
                }
                if (draw) {
                    rl.drawTextCodepoint(
                        font,
                        std.unicode.utf8Decode(bytes) catch unreachable,
                        .init(origin.x + x, origin.y + y),
                        font_size,
                        state.script_font_color.*,
                    );
                }
                x += advance;
            }
        }
    }
    return y + line_height;
}

fn storyGlyphWidth(state: *const PanelState, bytes: []const u8, font_size: f32) f32 {
    var buffer: [5]u8 = undefined;
    @memcpy(buffer[0..bytes.len], bytes);
    buffer[bytes.len] = 0;
    return rl.measureTextEx(state.script_font.*, buffer[0..bytes.len :0], font_size, 0).x +
        state.script_font_spacing.*;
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
    if (!rl.isWindowFocused()) {
        return;
    }

    if (state.hover_text) |text| {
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
        "Unfocus this APP to hide the Panels!",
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

pub fn computeLongestTextWidth(font: rl.Font, texts: []const [:0]const u8, font_size: f32, spacing: f32) f32 {
    var width: f32 = 0;
    for (texts) |txt| {
        const measure: f32 = rl.measureTextEx(font, txt, font_size, spacing).x;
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
    rgui.setStyle(.default, .border_width, 2);
    rgui.setStyle(.default, .border_color_normal, rl.colorToInt(.ray_white));
    rgui.setStyle(.default, .border_color_disabled, rl.colorToInt(.ray_white));
}

pub fn drawRectLinesSides(rect: rl.Rectangle, thickness: f32, color: rl.Color, top: bool, bottom: bool, left: bool, right: bool) void {
    if (top) {
        // Top
        rl.drawLineEx(.init(rect.x, rect.y), .init(rect.x + rect.width, rect.y), thickness, color);
    }
    if (bottom) {
        // Bottom
        rl.drawLineEx(.init(rect.x, rect.y + rect.height), .init(rect.x + rect.width, rect.y + rect.height), thickness, color);
    }

    if (left) {
        // Left
        rl.drawLineEx(.init(rect.x, rect.y), .init(rect.x, rect.y + rect.height), thickness, color);
    }

    if (right) {
        // Right
        rl.drawLineEx(.init(rect.x + rect.width, rect.y), .init(rect.x + rect.width, rect.y + rect.height), thickness, color);
    }
}
