const std = @import("std");
const asset = @import("asset.zig");
const rl = @import("raylib");

pub const StoryEvent = struct {
    const Self = @This();
    gpa: std.mem.Allocator,
    paragraphs: std.ArrayList([:0]const u8),
    progress_required: f32,

    pub fn init(gpa: std.mem.Allocator, progress_required: f32) Self {
        return .{
            .gpa = gpa,
            .paragraphs = .empty,
            .progress_required = progress_required,
        };
    }

    pub fn deinit(self: *Self) void {
        for (self.paragraphs.items) |p| {
            self.gpa.free(p);
        }
        self.paragraphs.deinit(self.gpa);
    }

    pub fn addParagraph(self: *Self, text: [:0]const u8) !void {
        try self.paragraphs.append(self.gpa, text);
    }

    pub fn fromJson(
        gpa: std.mem.Allocator,
        source: []const u8,
    ) !Self {
        const Definition = struct { paragraphs: [][:0]const u8, progress_required: f32 };

        const parsed = try std.json.parseFromSlice(Definition, gpa, source, .{});
        defer parsed.deinit();
        const definition = parsed.value;

        if (!std.math.isFinite(definition.progress_required) or definition.progress_required < 0) {
            return error.InvalidStoryEventProgressRequired;
        }

        var event: StoryEvent = .init(
            gpa,
            definition.progress_required,
        );
        for (definition.paragraphs) |para| {
            try event.addParagraph(try gpa.dupeSentinel(u8, para, 0));
        }
        return event;
    }
};

pub fn loadStoryEventsFromFolder(
    gpa: std.mem.Allocator,
    result: *std.ArrayList(StoryEvent),
    folder_path: [:0]const u8,
) !void {
    var paths: std.ArrayList([:0]const u8) = .empty;
    defer asset.freeFileList(gpa, &paths);
    try asset.getFileListFromFolder(gpa, &paths, folder_path, ".json", true);
    if (paths.items.len == 0) return error.NoStoryEventDefinitions;

    const original_len = result.items.len;
    errdefer result.shrinkRetainingCapacity(original_len);
    for (paths.items) |path| {
        const source = rl.loadFileText(path);
        defer rl.unloadFileText(source);
        const story_data = try StoryEvent.fromJson(gpa, source);
        try result.append(gpa, story_data);
    }
}
