pub const Vehicle = struct {
    const Self = @This();
    move_speed: f32,
    fuel: f32,
    fuel_reduce_speed: f32,

    pub fn init(move_speed: f32, fuel: f32, fuel_reduce_speed: f32) Self {
        return .{
            .move_speed = move_speed,
            .fuel = fuel,
            .fuel_reduce_speed = fuel_reduce_speed,
        };
    }

    pub fn deinit(_: *Self) !void {}
};
