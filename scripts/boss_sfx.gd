extends RefCounted

## Shared one-shot audio helper for boss main attacks and area attacks.

static func create_player(owner: Node, stream: AudioStream, player_name: String, volume_db: float) -> AudioStreamPlayer:
	if owner == null or stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.stream = stream
	player.volume_db = volume_db
	player.max_polyphony = 2
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	owner.add_child(player)
	return player

static func play(player: AudioStreamPlayer, pitch_scale: float = 1.0, volume_db: float = -5.0) -> void:
	if player == null or not is_instance_valid(player) or player.stream == null:
		return
	player.pitch_scale = clampf(pitch_scale, 0.72, 1.35)
	player.volume_db = volume_db
	player.play()
