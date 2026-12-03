extends Interactable
class_name SlidingDoor

# Attach to the moving panel (AnimatableBody3D). Slides along its local X axis.
@export var slide_distance: float = 0.85
@export var duration: float = 0.7

var is_open: bool = false
var is_moving: bool = false
var closed_position: Vector3

func _ready_interactable() -> void:
	closed_position = position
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
	var target: Vector3 = closed_position
	if is_open:
		target += transform.basis.x.normalized() * slide_distance
	set_moving(true)
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", target, duration)
	await tween.finished
	set_moving(false)
	interactions[Inputs.Keys.E] = "Close" if is_open else "Open"
	is_moving = false
