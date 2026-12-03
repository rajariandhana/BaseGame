extends Module

# The puzzle box in the world: its indicator turns green once solved

# Optional: tiles show pieces of this square picture instead of only numbers
@export var picture: Texture2D

const UNSOLVED_COLOR: Color = Color(0.9, 0.2, 0.15)
const SOLVED_COLOR: Color = Color(0.2, 0.9, 0.3)

@onready var indicator: MeshInstance3D = $Indicator

func _ready_module() -> void:
	set_indicator(UNSOLVED_COLOR)

func _on_solved() -> void:
	set_indicator(SOLVED_COLOR)
	# a picture puzzle can be looked at again once solved (it may hold a clue)
	if picture:
		interactions[Inputs.Keys.E] = "Look"

func can_open() -> bool:
	return panel_scene != null and (not is_solved or picture != null)

func set_indicator(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	indicator.material_override = material
