extends Interactable
class_name TV

# Turned on/off by the TV remote (see items/remote/remote.gd) through the "tv" group
@export var is_on: bool = false
@export var screen: MeshInstance3D
@export var screen_light: OmniLight3D
@export var screen_on_material: Material
@export var screen_off_material: Material

func _ready_interactable() -> void:
	for child: Node in get_children():
		if child is MeshInstance3D:
			Utils.create_collision_from_mesh(self, child)
	apply_power()

func toggle_power() -> void:
	is_on = !is_on
	apply_power()

func apply_power() -> void:
	screen.material_override = screen_on_material if is_on else screen_off_material
	screen_light.visible = is_on
	set_process(is_on)

func _process(delta: float) -> void:
	screen_light.light_energy = randf_range(0.15, 0.3)
