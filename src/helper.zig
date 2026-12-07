const std = @import("std");
const rl = @import("raylib");
const GeneralError = error{
    NotFound,
    OutOfRange,
    EmptyCollection,
    InvalidCollection,
};

pub fn is_rect_offscreen(_: rl.Vector2, _: rl.Vector2) bool {
    return false;
}

pub fn compute_cell_size(full_grid_size: rl.Vector2, cell_count_x: usize, cell_count_y: usize) rl.Vector2 {
    const x_f: f32 = @floatFromInt(cell_count_x);
    const y_f: f32 = @floatFromInt(cell_count_y);
    return rl.Vector2.init(
        full_grid_size.x / x_f,
        full_grid_size.y / y_f,
    );
}

pub fn sample_weighted_cumsum(
    rand_val: f32,
    weight_cumsum: *const std.ArrayList(f32),
) GeneralError!usize {
    if (weight_cumsum.items.len == 0) {
        return GeneralError.EmptyCollection;
    }

    const total = weight_cumsum.last() orelse 0;

    if (!(total > 0.0)) {
        return GeneralError.InvalidCollection;
    }

    if (rand_val < 0.0 or rand_val > total) {
        return GeneralError.OutOfRange;
    }

    var final_rand_val: f32 = rand_val;
    // fix edge case where the first weight is a zero weight
    if (final_rand_val == 0.0) {
        final_rand_val += 0.000001;
    }

    var start: usize = 0;
    var end: usize = weight_cumsum.items.len - 1;
    while (start < end) {
        const mid: usize = start + @divTrunc(end - start, 2);
        if (weight_cumsum.items[mid] < final_rand_val) {
            start = mid + 1;
        } else {
            end = mid;
        }
    }
    return start;
}
