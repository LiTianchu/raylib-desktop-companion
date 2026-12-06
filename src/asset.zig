const std = @import("std");
const rl = @import("raylib");
const res = @import("resource.zig");

const AssetError = error{
    AssetNotLoaded,
};

pub const AssetDatabase = struct {
    const Self = @This();
    texture_db: TextureDatabase,
    pub fn init(texture_db: TextureDatabase) Self {
        return .{ .texture_db = texture_db };
    }
    pub fn deinit(self: *Self) void {
        self.texture_db.deinit();
    }
};

pub const TextureDatabase = struct {
    const Self = @This();
    gpa: std.mem.Allocator,
    map: std.AutoHashMap(res.TextureId, ImageResource),
    already_loaded: std.StringHashMap(res.TextureId),
    next_id: usize,

    pub fn init(gpa: std.mem.Allocator) Self {
        return .{ .gpa = gpa, .map = .init(gpa), .already_loaded = .init(gpa), .next_id = 0 };
    }

    pub fn deinit(self: *Self) void {
        var it = self.map.valueIterator();
        while (it.next()) |img_ptr| {
            img_ptr.unloadImage();
        }
        self.map.deinit();
        self.already_loaded.deinit();
    }

    pub fn getOrLoadImagesByPaths(self: *Self, gpa: std.mem.Allocator, result: *std.ArrayList(res.TextureId), paths: *const std.ArrayList([:0]const u8)) anyerror!void {
        for (paths.items) |p| {
            const texture_id: res.TextureId = try self.getOrLoadImageByPath(p);
            try result.append(gpa, texture_id);
        }
    }

    pub fn getOrLoadImageByPath(self: *Self, path: [:0]const u8) anyerror!usize {
        if (self.already_loaded.contains(path)) {
            return self.already_loaded.get(path) orelse return error.NotFound;
        }
        const id = self.next_id;
        const img: rl.Image = try rl.loadImage(path);
        const img_res: ImageResource = ImageResource.init(img, path);
        try self.map.put(id, img_res);
        try self.already_loaded.put(path, id);
        self.next_id += 1;
        return id;
    }

    pub fn getImageById(self: *Self, id: res.TextureId) AssetError!ImageResource {
        if (!self.map.contains(id)) {
            return AssetError.AssetNotLoaded;
        }

        return self.map[id];
    }
};

pub const ImageResource = struct {
    const Self = @This();
    image: rl.Image,
    path: [:0]const u8,
    pub fn init(image: rl.Image, path: [:0]const u8) Self {
        return .{
            .image = image,
            .path = path,
        };
    }

    pub fn unloadImage(self: *Self) void {
        rl.unloadImage(self.image);
    }
};
