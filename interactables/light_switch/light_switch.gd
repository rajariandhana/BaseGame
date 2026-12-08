extends Interactable
class_name LightSwitch

# Each target is either a node with set_on(bool) (e.g. CeilingLight) or a Light3D
@export var targets: Array[Node] = []
@export var is_on: bool = false

@onready var rocker: MeshInstance3D = $Rocker

const ROCKER_ANGLE: float = 12.0
const CLICK_SOUND: AudioStream = preload("res://audio/sfx/world/light_switch.wav")

func _ready_interactable() -> void:
	apply_state()

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.E:
		is_on = !is_on
		AudioManager.play_sfx(CLICK_SOUND, global_position)
		apply_state()

func apply_state() -> void:
	interactions[Inputs.Keys.E] = "Turn off" if is_on else "Turn on"
	rocker.rotation_degrees.x = -ROCKER_ANGLE if is_on else ROCKER_ANGLE
	for target: Node in targets:
		if target == null:
			continue
		if target.has_method("set_on"):
			target.set_on(is_on)
		elif target is Node3D:
			target.visible = is_on
