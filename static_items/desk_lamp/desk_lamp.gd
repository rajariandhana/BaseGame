extends Interactable
class_name DeskLamp

@export var is_on: bool = false
@export var light: Light3D
@export var bulb: MeshInstance3D

var bulb_material: StandardMaterial3D

func _ready_interactable() -> void:
	bulb_material = bulb.material_override.duplicate()
	bulb.material_override = bulb_material
	for child: Node in get_children():
		if child is MeshInstance3D:
			Utils.create_collision_from_mesh(self, child)
	apply_state()

func interact(action: Inputs.Keys, body: Node) -> void:
	if action == Inputs.Keys.E:
		is_on = !is_on
		apply_state()

func apply_state() -> void:
	interactions[Inputs.Keys.E] = "Turn off" if is_on else "Turn on"
	light.visible = is_on
	bulb_material.emission_enabled = is_on
