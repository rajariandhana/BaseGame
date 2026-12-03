extends Interactable
class_name ReadingLamp

# An arc floor lamp: the pole stands at the origin and the arm reaches along -X to a
# shade hanging over whatever is there (a coffee table). [E] turns it on and off.

@export var is_on: bool = true

@onready var light: SpotLight3D = $Light
@onready var bulb: MeshInstance3D = $Bulb

var bulb_material: StandardMaterial3D

func _ready_interactable() -> void:
	bulb_material = bulb.mesh.surface_get_material(0)
	set_on(is_on)

func interact(action: Inputs.Keys, _body: Node) -> void:
	if action == Inputs.Keys.E:
		set_on(not is_on)

func set_on(on: bool) -> void:
	is_on = on
	light.visible = on
	bulb_material.emission_enabled = on
	interactions[Inputs.Keys.E] = "Turn off" if on else "Turn on"
