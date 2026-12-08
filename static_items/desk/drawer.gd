extends Interactable
class_name Drawer

# Attach to the drawer body (AnimatableBody3D). Pulls out along local +Z.
@export var pull_distance: float = 0.35
@export var duration: float = 0.3
# A locked drawer only rattles; a Key with door_id == lock_id locks/unlocks it
@export var locked: bool = false
@export var lock_id: String = ""

const OPEN_SOUND: AudioStream = preload("res://audio/sfx/world/drawer_open.wav")
const CLOSE_SOUND: AudioStream = preload("res://audio/sfx/world/drawer_close.wav")
const LOCKED_SOUND: AudioStream = preload("res://audio/sfx/world/door_locked.wav")
const UNLOCK_SOUND: AudioStream = preload("res://audio/sfx/world/unlock.wav")

var is_pulled: bool = false
var is_moving: bool = false
var closed_position: Vector3

func _ready_interactable() -> void:
	closed_position = position
	update_prompt()
	for child: Node in get_children():
		if child is MeshInstance3D:
			Utils.create_collision_from_mesh(self, child)

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.E:
		if locked:
			rattle()
		else:
			toggle_pull()

# Called by items/key/key.gd
func toggle_lock(key_id: String) -> void:
	if key_id != lock_id or lock_id.is_empty() or is_pulled or is_moving:
		return
	locked = not locked
	AudioManager.play_sfx(UNLOCK_SOUND, global_position)
	update_prompt()

func update_prompt() -> void:
	if locked:
		interactions[Inputs.Keys.E] = "Locked"
	else:
		interactions[Inputs.Keys.E] = "Push" if is_pulled else "Pull"

# A short tug that stops against the lock
func rattle() -> void:
	if is_moving:
		return
	is_moving = true
	AudioManager.play_sfx(LOCKED_SOUND, global_position)
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position", closed_position + transform.basis.z.normalized() * 0.012, 0.05)
	tween.tween_property(self, "position", closed_position, 0.08)
	await tween.finished
	is_moving = false

func toggle_pull() -> void:
	if is_moving:
		return
	is_moving = true
	is_pulled = !is_pulled
	AudioManager.play_sfx(OPEN_SOUND if is_pulled else CLOSE_SOUND, global_position)
	var target: Vector3 = closed_position
	if is_pulled:
		target += transform.basis.z.normalized() * pull_distance
	set_moving(true)
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, duration)
	await tween.finished
	set_moving(false)
	is_moving = false
	update_prompt()
