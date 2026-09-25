extends Interactable
class_name SwingDoor

# Attach to the hinge body (AnimatableBody3D). Children are the leaf meshes,
# placed so the hinge axis is at this node's origin.
# Positive angle swings the leaf toward local -Z, negative toward +Z.
@export var open_angle_deg: float = 90.0
@export var duration: float = 0.5

var is_open: bool = false
var is_moving: bool = false
var closed_rotation_y: float
# How far the door is currently swung open, in radians. Tracked here instead of reading
# rotation.y back, because Godot wraps it to [-180, 180] and the tween would then take
# the long way round (e.g. 270 degrees) when closing.
var open_angle: float = 0.0

func _ready_interactable() -> void:
	closed_rotation_y = rotation.y
	interactions[Inputs.Keys.E] = "Open"
	for child: Node in get_children():
		if child is MeshInstance3D:
			Utils.create_collision_from_mesh(self, child)

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.E:
		toggle_open()

func toggle_open() -> void:
	if is_moving:
		return
	is_moving = true
	is_open = !is_open
	var target: float = deg_to_rad(open_angle_deg) if is_open else 0.0
	set_moving(true)
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(set_open_angle, open_angle, target, duration)
	await tween.finished
	set_moving(false)
	interactions[Inputs.Keys.E] = "Close" if is_open else "Open"
	is_moving = false

func set_open_angle(angle: float) -> void:
	open_angle = angle
	rotation.y = closed_rotation_y + angle
