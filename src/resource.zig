pub const Entity = usize;
pub const TextureId = usize;

pub const WeightedEntity = struct {
    const Self = @This();
    weight: f32,
    entity: Entity,

    pub fn init(weight: f32, entity: Entity) Self {
        return .{
            .weight = weight,
            .entity = entity,
        };
    }
};
