extends Module

# The lock box in the world: opens a 3D panel with three number dials.
# Its lamp turns green once the right code is dialled.

@export var code: String = "314"

const LOCKED_COLOR: Color = Color(0.9, 0.2, 0.15)
const OPEN_COLOR: Color = Color(0.2, 0.9, 0.3)

@onready var lamp: MeshInstance3D = $Lamp

func _ready_module() -> void:
	LowPoly.flatten(self)
	set_lamp(LOCKED_COLOR)

func _on_solved() -> void:
	set_lamp(OPEN_COLOR)

func set_lamp(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	lamp.material_override = material
