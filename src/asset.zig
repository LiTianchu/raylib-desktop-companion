const std = @import("std");
const rl = @import("raylib");
const res = @import("resource.zig");

pub const AssetDatabase = struct {
    const Self = @This();
    texture_db: TextureDatabase,
    pub fn init(texture_db: TextureDatabase) Self {
        return .{ .texture_db = texture_db };
    }
};

pub const TextureDatabase = struct {
    const Self = @This();
    gpa: std.mem.Allocator,
    map: std.AutoHashMap(res.TextureId, rl.Image),
    pub fn init(gpa: std.mem.Allocator) Self {
        return .{ .gpa = gpa, .map = .init(gpa) };
    }
};
