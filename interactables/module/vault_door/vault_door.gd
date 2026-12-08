extends Module

# A round steel vault door with three colour-coded inputs: red circle, green
# triangle, blue square (vault_lock_panel). `code` is their numbers in that order;
# dialling it swings the door open on its hinge.
# Origin: the hinge, at floor level on the back face. The door's front faces +X and
# it swings towards -X (into the vault), so it never hits the player.

@export var code: String = "934"

const OPEN_ANGLE: float = -95.0
const OPEN_TIME: float = 2.2

func _on_solved() -> void:
	AudioManager.play_sfx(preload("res://interactables/module/vault_door/vault_open.wav"), global_position)
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", deg_to_rad(OPEN_ANGLE), OPEN_TIME)
