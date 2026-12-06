const std = @import("std");
const rl = @import("raylib");
const res = @import("resource.zig");
const set = @import("ziglangSet");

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
    map: std.AutoHashMap(res.TextureId, ImageResource),
    already_loaded: set.HashSet([:0]const u8),
    next_id: usize,

    pub fn init(gpa: std.mem.Allocator) Self {
        return .{ .gpa = gpa, .map = .init(gpa), .already_loaded = .empty, .next_id = 0 };
    }

    pub fn loadImage(self: *Self, path: [:0]const u8) void {
        const img: rl.Image = rl.loadImage(path);
        const img_res: ImageResource = ImageResource(img, path);
        self.map.put(self.next_id, img_res);
        self.next_id += 1;
    }
};

pub const ImageResource = struct {
    const Self = @This();
    image: rl.Image,
    path: [:0]const u8,
    pub fn init(image: rl.Image, path: [:0]const u8) void {
        return .{
            .image = image,
            .path = path,
        };
    }
};
