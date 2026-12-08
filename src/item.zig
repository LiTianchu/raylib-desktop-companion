pub const ItemId = usize;

pub const Item = struct {
    const Self = @This();
    item_id: ItemId,

    pub fn init(item_id: ItemId) Self {
        return .{
            .item_id = item_id,
        };
    }
};
