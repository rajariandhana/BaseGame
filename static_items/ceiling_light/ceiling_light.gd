extends Node3D
class_name CeilingLight

@export var is_on: bool = false
@export var light_range: float = 4.0
@export var light_energy: float = 0.4
@export var light_color: Color = Color(1.0, 0.95, 0.88)
@export var cast_shadows: bool = false

@onready var shade: MeshInstance3D = $Shade
@onready var light: OmniLight3D = $OmniLight3D

var shade_material: StandardMaterial3D

func _ready() -> void:
	shade_material = shade.material_override.duplicate()
	shade.material_override = shade_material
	# the glowing shade takes the light's colour
	shade_material.emission = light_color
	light.omni_range = light_range
	light.light_energy = light_energy
	light.light_color = light_color
	light.shadow_enabled = cast_shadows
	set_on(is_on)

func set_on(on: bool) -> void:
	is_on = on
	light.visible = on
	shade_material.emission_enabled = on
