extends Node

# Autoload "AudioManager": every sound goes through here.
#
# Buses (audio/bus_layout.tres):
#   Master      not a setting: fixed at 100%, silent while the window is unfocused
#   ├── Music       crossfading music player
#   └── SFX
#       ├── World   doors, items, footsteps (usually 3D)
#       ├── UI      clicks, panels
#       └── Voice   dialogue blips
#
# Volumes are 0..1 per bus in VOLUME_STEP steps (they go through linear_to_db so
# the steps sound even); 0 mutes the bus. They are saved to user://settings.cfg.

const SETTINGS_PATH: String = "user://settings.cfg"
# The buses the player can adjust, in menu order
const ADJUSTABLE: Array[StringName] = [&"Music", &"SFX"]
const BUSES: Array = [
	[&"Music", &"Master"], [&"SFX", &"Master"],
	[&"World", &"SFX"], [&"UI", &"SFX"], [&"Voice", &"SFX"],
]
const VOLUME_STEP: float = 0.25 # five settings: 0, 25, 50, 75, 100 %
const DEFAULT_VOLUME: float = 0.75
const FADE_TIME: float = 1.5
const SILENT_DB: float = -60.0
const POOL_3D: int = 16
const POOL_2D: int = 8
# Music drops by this much while a conversation is open
const DUCK_DB: float = -8.0
const DUCK_TIME: float = 0.4
# Cutoff of the Music bus's low-pass while the pause menu is open
const MUFFLE_HZ: float = 700.0

const UI_CLICK: SoundData = preload("res://audio/sfx/ui/ui_click.tres")

var volumes: Dictionary[StringName, float] = {}
var mute_when_unfocused: bool = true

# Two players so one track can fade out while the next fades in
var music_players: Array[AudioStreamPlayer] = []
var music_fade: Tween

var pool_3d: Array[AudioStreamPlayer3D] = []
var pool_2d: Array[AudioStreamPlayer] = []
var next_3d: int = 0
var next_2d: int = 0
var last_played: Dictionary[SoundData, int] = {}

var duck_db: float = 0.0
var duck_tween: Tween
var focused: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_buses()
	for i in 2:
		music_players.append(make_player(&"Music"))
	for i in POOL_3D:
		var player := AudioStreamPlayer3D.new()
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(player)
		pool_3d.append(player)
	for i in POOL_2D:
		pool_2d.append(make_player(&"UI"))
	load_settings()
	# every button anywhere clicks
	get_tree().node_added.connect(_on_node_added)
	# a scene change mid-pause or mid-conversation mustn't leave the music muffled or ducked
	get_tree().scene_changed.connect(func() -> void:
		set_muffled(false)
		if duck_db != 0.0:
			duck(false))

# Let go of the streams on quit, so Godot doesn't report them as leaked
func _exit_tree() -> void:
	for player: Node in get_children():
		player.stop()
		player.stream = null

func make_player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

# The buses normally come from audio/bus_layout.tres; this adds any that are
# missing so the game still works with a different layout
func ensure_buses() -> void:
	for pair: Array in BUSES:
		if AudioServer.get_bus_index(pair[0]) == -1:
			AudioServer.add_bus()
			var index: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, pair[0])
			AudioServer.set_bus_send(index, pair[1])
	var music: int = AudioServer.get_bus_index(&"Music")
	if muffle_effect() == -1:
		var low_pass := AudioEffectLowPassFilter.new()
		low_pass.cutoff_hz = MUFFLE_HZ
		AudioServer.add_bus_effect(music, low_pass)
		AudioServer.set_bus_effect_enabled(music, AudioServer.get_bus_effect_count(music) - 1, false)

# ---------------------------------------------------------------------------
# Volume, mute and settings

func get_volume(bus: StringName) -> float:
	return volumes.get(bus, DEFAULT_VOLUME)

func set_volume(bus: StringName, linear: float) -> void:
	volumes[bus] = clampf(snappedf(linear, VOLUME_STEP), 0.0, 1.0)
	apply(bus)

func apply(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var linear: float = get_volume(bus)
	var db: float = linear_to_db(maxf(linear, 0.0001))
	if bus == &"Music":
		db += duck_db
	AudioServer.set_bus_volume_db(index, db)
	AudioServer.set_bus_mute(index, linear <= 0.001)

# Master isn't a setting: it stays at full volume and only goes silent while
# the window is unfocused
func apply_master() -> void:
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, not focused and mute_when_unfocused)

func apply_all() -> void:
	apply_master()
	for bus: StringName in ADJUSTABLE:
		apply(bus)

func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH) # keep other sections, if any
	for bus: StringName in ADJUSTABLE:
		config.set_value("audio", "%s_volume" % bus.to_lower(), get_volume(bus))
	config.set_value("audio", "mute_when_unfocused", mute_when_unfocused)
	config.save(SETTINGS_PATH)

func load_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH) # missing file: every value below falls back to its default
	for bus: StringName in ADJUSTABLE:
		volumes[bus] = clampf(snappedf(config.get_value("audio", "%s_volume" % bus.to_lower(), DEFAULT_VOLUME), VOLUME_STEP), 0.0, 1.0)
	mute_when_unfocused = config.get_value("audio", "mute_when_unfocused", true)
	apply_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
		apply_master()

# ---------------------------------------------------------------------------
# Music

# Crossfades to `stream`. Asking for the track that's already playing does nothing,
# so a level can call this every time it loads without restarting the song.
func play_music(stream: AudioStream, fade: float = FADE_TIME) -> void:
	music_fade = crossfade(music_players, stream, fade, music_fade)

func stop_music(fade: float = FADE_TIME) -> void:
	music_fade = crossfade(music_players, null, fade, music_fade)

# players[0] is always the one playing (or about to play) the current track
func crossfade(players: Array[AudioStreamPlayer], stream: AudioStream, fade: float, running: Tween) -> Tween:
	var current: AudioStreamPlayer = players[0]
	if current.stream == stream and (current.playing or stream == null):
		return running
	if running:
		running.kill()
	var old: AudioStreamPlayer = players[0]
	var new: AudioStreamPlayer = players[1]
	players.reverse()
	var tween: Tween = create_tween().set_parallel()
	if stream:
		new.stream = stream
		new.volume_db = SILENT_DB
		new.play()
		tween.tween_property(new, "volume_db", 0.0, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		new.stop()
		new.stream = null
	if old.playing:
		tween.tween_property(old, "volume_db", SILENT_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(old.stop)
	return tween

# Lowers the music while a conversation is open
func duck(on: bool) -> void:
	if duck_tween:
		duck_tween.kill()
	duck_tween = create_tween()
	duck_tween.tween_method(func(db: float) -> void:
		duck_db = db
		apply(&"Music"), duck_db, DUCK_DB if on else 0.0, DUCK_TIME)

# Muffles the music while the pause menu is open
func set_muffled(on: bool) -> void:
	var effect: int = muffle_effect()
	if effect != -1:
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"Music"), effect, on)

# Index of the Music bus's low-pass effect, or -1
func muffle_effect() -> int:
	var music: int = AudioServer.get_bus_index(&"Music")
	for i in AudioServer.get_bus_effect_count(music):
		if AudioServer.get_bus_effect(music, i) is AudioEffectLowPassFilter:
			return i
	return -1

# ---------------------------------------------------------------------------
# Sound effects

# Plays a SoundData or a plain AudioStream once. With a position it's a 3D sound
# placed there; without, it plays flat (UI, the player's own sounds). `bus`
# overrides where a plain stream goes (default: World for 3D, UI for flat).
func play_sfx(sound: Resource, at: Variant = null, bus: StringName = &"") -> void:
	var stream: AudioStream
	var volume_db: float = 0.0
	var pitch: float = 1.0
	var max_distance: float = 20.0
	var target_bus: StringName = bus
	if sound is SoundData:
		var data: SoundData = sound
		var now: int = Time.get_ticks_msec()
		if now - last_played.get(data, -100000) < int(data.cooldown * 1000.0):
			return
		last_played[data] = now
		stream = data.pick()
		volume_db = data.volume_db
		pitch = randf_range(data.pitch_min, data.pitch_max)
		max_distance = data.max_distance
		if target_bus.is_empty():
			target_bus = data.bus
	elif sound is AudioStream:
		stream = sound
	if stream == null:
		return
	if target_bus.is_empty():
		target_bus = &"World" if at is Vector3 else &"UI"
	if at is Vector3:
		var player: AudioStreamPlayer3D = pool_3d[next_3d]
		next_3d = (next_3d + 1) % POOL_3D
		player.global_position = at
		player.max_distance = max_distance
		player.unit_size = 3.0
		play_on(player, stream, volume_db, pitch, target_bus)
	else:
		var player: AudioStreamPlayer = pool_2d[next_2d]
		next_2d = (next_2d + 1) % POOL_2D
		play_on(player, stream, volume_db, pitch, target_bus)

# The pools are rings: when every player is busy, the oldest sound is cut off
func play_on(player: Node, stream: AudioStream, volume_db: float, pitch: float, bus: StringName) -> void:
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = bus
	player.play()

func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)
	elif node is PopupMenu and not node.id_pressed.is_connected(_on_menu_id_pressed):
		node.id_pressed.connect(_on_menu_id_pressed)

func _on_button_pressed() -> void:
	play_sfx(UI_CLICK)

func _on_menu_id_pressed(_id: int) -> void:
	play_sfx(UI_CLICK)
