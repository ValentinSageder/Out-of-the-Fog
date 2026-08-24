class_name CollisionLayers
extends RefCounted

## Keep physics identity (layers) separate from interaction intent (masks).
const WORLD: int = 1 << 0
const ACTORS: int = 1 << 1
const PLAYER: int = 1 << 2
const PLAYER_ATTACK: int = 1 << 3

const ACTOR_MOVEMENT_MASK: int = WORLD | ACTORS | PLAYER
const PLAYER_MOVEMENT_MASK: int = WORLD | ACTORS

