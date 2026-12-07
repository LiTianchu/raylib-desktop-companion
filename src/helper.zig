const std = @import("std");
const GeneralError = error{
    NotFound,
    OutOfRange,
    EmptyCollection,
};

pub fn random_sample(
    rand_val: f32,
    weight_cumsum: *const std.ArrayList(f32),
) GeneralError!usize {
    if (weight_cumsum.items.len == 0) {
        return GeneralError.EmptyCollection;
    }

    if (rand_val < 0.0 or rand_val > (weight_cumsum.last() orelse 0)) {
        return GeneralError.OutOfRange;
    }

    var start: usize = 0;
    var end: usize = weight_cumsum.items.len - 1;
    while (start < end) {
        const mid: usize = start + @divTrunc(end - start, 2);
        if (weight_cumsum.items[mid] <= rand_val) {
            start = mid + 1;
        } else {
            end = mid;
        }
    }
    return start;
}
