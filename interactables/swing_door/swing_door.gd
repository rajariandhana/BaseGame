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
	var target: float = closed_rotation_y
	if is_open:
		target += deg_to_rad(open_angle_deg)
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", target, duration)
	await tween.finished
	interactions[Inputs.Keys.E] = "Close" if is_open else "Open"
	is_moving = false
