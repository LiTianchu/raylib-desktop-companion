const std = @import("std");
pub const Scene = struct {
    const Self = @This();
    gpa: std.mem.Allocator,

    pub fn init(gpa: std.mem.Allocator) Self {
        return .{
            .gpa = gpa,
        };
    }

    pub fn deinit(_: *Self) !void {}

    pub fn moveScene(_: *Self) !void {}
};
