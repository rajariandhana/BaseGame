extends Item
class_name UVFlashlight

# A small UV torch. While equipped, [LMB] turns it on and off. Its violet beam shows
# hidden UV ink (see levels/level_0/uv_writing.gd, which finds it in the "uv_light"
# group). Points along -Z, like the camera, so it shines where the player looks.

@export var is_on: bool = false

@onready var beam: SpotLight3D = $Beam
@onready var lens: MeshInstance3D = $Lens

var lens_material: StandardMaterial3D

func _ready_item() -> void:
	add_to_group("uv_light")
	lens_material = lens.mesh.surface_get_material(0)
	apply()

func use_primary() -> void:
	toggle()

func use_primary_on_object(_target: Interactable) -> void:
	toggle()

func toggle() -> void:
	is_on = not is_on
	apply()

func apply() -> void:
	beam.visible = is_on
	lens_material.emission_enabled = is_on

# Cosine of the beam's half angle: points inside the cone have a larger dot product
func cone_cos() -> float:
	return cos(deg_to_rad(beam.spot_angle))
