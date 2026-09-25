extends Interactable
class_name Drawer

# Attach to the drawer body (AnimatableBody3D). Pulls out along local +Z.
@export var pull_distance: float = 0.35
@export var duration: float = 0.3

var is_pulled: bool = false
var is_moving: bool = false
var closed_position: Vector3

func _ready_interactable() -> void:
	closed_position = position
	interactions[Inputs.Keys.E] = "Pull"
	for child: Node in get_children():
		if child is MeshInstance3D:
			Utils.create_collision_from_mesh(self, child)

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.E:
		toggle_pull()

func toggle_pull() -> void:
	if is_moving:
		return
	is_moving = true
	is_pulled = !is_pulled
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
	interactions[Inputs.Keys.E] = "Push" if is_pulled else "Pull"
	is_moving = false
