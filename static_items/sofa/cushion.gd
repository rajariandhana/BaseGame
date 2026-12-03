extends Interactable
class_name Cushion

# A seat cushion the player can lift ([E]) to look underneath, and put back down.
# Lifted, it stands up against the backrest. Attach to an AnimatableBody3D whose
# origin is the cushion's back bottom edge, with the cushion extending along +Z.

@export var lift_time: float = 0.35
# How far it slides forward while lifted, so it clears the backrest as it tips up
# on its back edge (a bit more than the cushion's thickness)
@export var lift_slide: float = 0.15
const LIFT_ANGLE: float = -80.0

var is_lifted: bool = false
var is_moving: bool = false
var rest_position: Vector3

func _ready_interactable() -> void:
	rest_position = position
	interactions[Inputs.Keys.E] = "Lift"

func interact(action: Inputs.Keys, _body: Node) -> void:
	if action == Inputs.Keys.E and not is_moving:
		toggle_lift()

func toggle_lift() -> void:
	is_moving = true
	is_lifted = not is_lifted
	var forward: Vector3 = transform.basis.z.normalized()
	var target_position: Vector3 = rest_position + (forward * lift_slide if is_lifted else Vector3.ZERO)
	var target_angle: float = deg_to_rad(LIFT_ANGLE) if is_lifted else 0.0
	set_moving(true)
	var tween: Tween = create_tween().set_parallel()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target_position, lift_time)
	tween.tween_property(self, "rotation:x", target_angle, lift_time)
	await tween.finished
	set_moving(false)
	interactions[Inputs.Keys.E] = "Put down" if is_lifted else "Lift"
	is_moving = false
