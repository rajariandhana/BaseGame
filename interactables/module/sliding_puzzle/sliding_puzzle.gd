extends Module

# The puzzle box in the world: its indicator turns green once solved

const UNSOLVED_COLOR: Color = Color(0.9, 0.2, 0.15)
const SOLVED_COLOR: Color = Color(0.2, 0.9, 0.3)

@onready var indicator: MeshInstance3D = $Indicator

func _ready_module() -> void:
	set_indicator(UNSOLVED_COLOR)

func _on_solved() -> void:
	set_indicator(SOLVED_COLOR)

func set_indicator(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	indicator.material_override = material
