extends Resource
class_name SoundData

# One sound effect and how it plays: a random pick from `streams`, a slight random
# pitch, a bus and, for 3D sounds, how far it carries. Play it with
# AudioManager.play_sfx(sound) (or play_sfx(sound, position) for a 3D sound).
# A plain AudioStream can be played too; SoundData is for when variation helps
# (footsteps, clicks, impacts) or a sound needs its own settings.

@export var streams: Array[AudioStream] = []
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db: float = 0.0
@export_range(0.5, 2.0, 0.01) var pitch_min: float = 0.95
@export_range(0.5, 2.0, 0.01) var pitch_max: float = 1.05
# World, UI or Voice (all under SFX); Music has its own players
@export var bus: StringName = &"World"
# 3D only: distance at which it fades out completely
@export var max_distance: float = 20.0
# Ignores replays sooner than this, so a sound fired many times at once doesn't stack
@export_range(0.0, 1.0, 0.01, "suffix:s") var cooldown: float = 0.03

var last_index: int = -1

# A random stream, never the same one twice in a row when there's a choice
func pick() -> AudioStream:
	if streams.is_empty():
		return null
	if streams.size() == 1:
		return streams[0]
	var index: int = randi() % (streams.size() - 1)
	if index >= last_index:
		index += 1
	last_index = index
	return streams[index]
